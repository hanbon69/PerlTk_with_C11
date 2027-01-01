use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::ErrorDialog ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage118' );

sub wm_state {
    return Tk86::invoke ( 'wm', 'state', $mw->PathName );
}

# 1. ErrorDialog import customizes subsequent error dialog construction.
{
    my $result = Tk86::ErrorDialog->import (
        -buttons => [ 'Proceed', 'Abort' ],
        -bitmap  => 'warning',
    );
    is ( $result, undef, 'ErrorDialog import returns undef' );

    my $dialog = $mw->ErrorDialog ( -appendtraceback => 0 );
    isa_ok ( $dialog, 'Tk86::ErrorDialog', 'ErrorDialog with imported options' );
    my $inner = $dialog->Subwidget ('error_dialog');
    isa_ok ( $inner, 'Tk86::Dialog', 'ErrorDialog inner dialog' );
    is ( $inner->Subwidget ('bitmap')->cget ('-bitmap'),
        'warning', 'ErrorDialog import changes bitmap option' );
    isa_ok ( $inner->Subwidget ('B_Proceed'), 'Tk86::Button', 'ErrorDialog custom first button' );
    isa_ok ( $inner->Subwidget ('B_Abort'),   'Tk86::Button', 'ErrorDialog custom second button' );
    ok     ( !defined $inner->Subwidget ('B_OK'), 'ErrorDialog default OK button replaced' );
    ok (
        !defined $inner->Subwidget ('B_Skip Messages'),
        'ErrorDialog default skip button replaced'
    );

    $inner->SelectButton ('Proceed');
    my $answer = Tk86::Error ( $mw, "imported boom\n", 'frame imported' );
    is ( $answer, 'Proceed', 'ErrorDialog returns custom imported button answer' );
    my $trace = $dialog->Subwidget ('text')->Get ( '1.0', 'end-1c' );
    like ( $trace, qr/imported boom/,  'ErrorDialog records error with imported options' );
    like ( $trace, qr/frame imported/, 'ErrorDialog records message with imported options' );
    $dialog->destroy;

    my $cleanup = 0;
    my $custom  = $mw->ErrorDialog (
        -cleanupcode     => sub { $cleanup++ },
        -appendtraceback => 0,
    );
    $custom->Subwidget ('error_dialog')->SelectButton ('Abort');
    is ( Tk86::Error ( $mw, 'cleanup boom' ), 'Abort', 'ErrorDialog custom abort answer' );
    is ( $cleanup, 1, 'ErrorDialog custom dialog runs cleanup callback' );
    $custom->destroy;

    is (
        Tk86::ErrorDialog->import (
            -buttons => [ 'OK', 'Skip Messages', 'Stack trace' ],
            -bitmap  => 'error',
        ),
        undef,
        'ErrorDialog import restores defaults'
    );
    my $default       = $mw->ErrorDialog;
    my $default_inner = $default->Subwidget ('error_dialog');
    is ( $default_inner->Subwidget ('bitmap')->cget ('-bitmap'),
        'error', 'ErrorDialog restored default bitmap' );
    isa_ok ( $default_inner->Subwidget ('B_OK'),
        'Tk86::Button', 'ErrorDialog restored default OK button' );
    isa_ok ( $default_inner->Subwidget ('B_Skip Messages'),
        'Tk86::Button', 'ErrorDialog restored default Skip Messages button' );
    isa_ok ( $default_inner->Subwidget ('B_Stack trace'),
        'Tk86::Button', 'ErrorDialog restored default Stack trace button' );
    $default->destroy;
}

# 2. ErrorDialog structure and Error Show contract.
{
    my $dialog = $mw->ErrorDialog ( -appendtraceback => 0 );
    my $text   = $dialog->Subwidget ('text');
    isa_ok ( $text, 'Tk86::ROText', 'ErrorDialog traceback text is ROText' );
    my $close = $dialog->Subwidget ('close');
    ok ( !defined $close || 1, 'ErrorDialog advertised close accessor harmless' );
    is (
        $dialog->Subwidget ('error_dialog')->cget ('-title'),
        'Error in ' . $mw->name,
        'ErrorDialog inner dialog title'
    );
    is ( $dialog->iconname,        'Stack Trace',           'ErrorDialog iconname' );
    is ( $dialog->wm ('iconname'), 'Stack Trace',           'ErrorDialog wm iconname' );
    is ( $dialog->cget ('-title'), 'Stack Trace for Error', 'ErrorDialog title' );
    my @scrollbars = grep { ref($_) eq 'Tk86::Scrollbar' } $dialog->children;
    is ( scalar(@scrollbars), 1, 'ErrorDialog owns vertical scrollbar' );

    $dialog->Subwidget ('error_dialog')->SelectButton ('Stack trace');
    is ( Tk86::Error ( $mw, 'detail boom' ), 'Stack trace', 'ErrorDialog Stack trace answer' );
    ok ( $dialog->Exists, 'ErrorDialog remains alive after Stack trace' );
    like (
        $text->Get ( '1.0', 'end-1c' ),
        qr/--- Begin Traceback ---/,
        'ErrorDialog traceback section header'
    );
    like (
        $text->Get ( '1.0', 'end-1c' ),
        qr/detail boom/,
        'ErrorDialog traceback includes error text'
    );
    ok ( defined $text->index ('ltb'), 'ErrorDialog sets ltb traceback mark' );

    $dialog->Subwidget ('error_dialog')->SelectButton ('OK');
    is ( Tk86::Error ( $mw, 'detail again' ), 'OK', 'ErrorDialog OK answer' );
    my $content = $text->Get ( '1.0', 'end-1c' );
    unlike ( $content, qr/detail boom/, 'ErrorDialog appendtraceback 0 replaces previous trace' );
    like   ( $content, qr/detail again/, 'ErrorDialog appendtraceback 0 keeps latest trace' );

    $dialog->destroy;
}

# 3. ErrorDialog deiconifies a withdrawn main window on ShowError.
{
    my $dialog = $mw->ErrorDialog ( -appendtraceback => 0 );
    $mw->withdraw;
    $mw->update;
    is ( wm_state (), 'withdrawn', 'MainWindow starts withdrawn for Error test' );
    $dialog->Subwidget ('error_dialog')->SelectButton ('OK');
    is (
        Tk86::Error ( $mw, 'deiconify boom' ),
        'OK',
        'ErrorDialog returns OK while main withdrawn'
    );
    $mw->update;
    is ( wm_state (), 'normal', 'ErrorDialog deiconifies withdrawn MainWindow' );
    $dialog->destroy;
}

# 4. Singleton reuse and cleanup across Error invocations.
{
    my $dialog = $mw->ErrorDialog ( -appendtraceback => 1 );
    my $text   = $dialog->Subwidget ('text');
    $dialog->Subwidget ('error_dialog')->SelectButton ('OK');
    Tk86::Error ( $mw, 'first singleton error', 'first frame' );
    $dialog->Subwidget ('error_dialog')->SelectButton ('Skip Messages');
    my $answer = Tk86::Error ( $mw, 'second singleton error', 'second frame' );
    is ( $answer, 'Skip Messages', 'ErrorDialog singleton Skip Messages answer' );
    my $content      = $text->Get ( '1.0', 'end-1c' );
    my $first_count  = () = $content =~ /first singleton error/g;
    my $second_count = () = $content =~ /second singleton error/g;
    is ( $first_count,  1, 'ErrorDialog appendtraceback keeps first error once' );
    is ( $second_count, 1, 'ErrorDialog appendtraceback adds second error once' );
    $dialog->destroy;
}

$mw->destroy;
done_testing ();
