use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk::Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw      = Tk::Tk86::MainWindow->new;
my $cleanup = 0;
my $dialog  = $mw->ErrorDialog (
    -cleanupcode     => sub { $cleanup++ },
    -appendtraceback => 0
);
isa_ok ( $dialog, 'Tk::Tk86::ErrorDialog' );
isa_ok ( $dialog->Subwidget ('error_dialog'),
    'Tk::Tk86::Dialog', 'ErrorDialog owns its message dialog' );

my $watchdog = $mw->after (
    100,
    sub {
        return $dialog->Subwidget ('error_dialog')->SelectButton ('Stack trace');
    }
);
$mw->after (
    1,
    sub {
        return $dialog->Subwidget ('error_dialog')->SelectButton ('Stack trace');
    }
);
my $answer = Tk::Tk86::Error ( $mw, "callback boom\n", "frame one" );
$mw->afterCancel ($watchdog);
is ( $answer, 'Stack trace', 'ErrorDialog returns the selected action' );
like (
    $dialog->Subwidget ('text')->Get ( '1.0', 'end-1c' ),
    qr/callback boom/,
    'ErrorDialog records the error traceback'
);
is ( $cleanup, 1, 'ErrorDialog invokes its cleanup callback' );
ok ( $dialog->Exists, 'Stack trace window exists after selection' );
$dialog->withdraw;
$dialog->destroy;
is ( callback_count (), 0, 'ErrorDialog releases dialog and binding callbacks' );
$mw->destroy;
done_testing;
