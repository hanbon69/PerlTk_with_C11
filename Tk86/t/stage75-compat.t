use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Callback ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw     = Tk86::MainWindow->new;
my $button = $mw->Button ( -text => 'Bind target' )->pack;
$mw->update;

# 1. Callback Tcl-script mode.
{
    Tk86::eval ('set ::stage75_script 0');
    my $callback = Tk86::Callback->new ('set ::stage75_script 7');
    isa_ok ( $callback, 'Tk86::Callback', 'Callback wraps Tcl script' );
    is     ( $callback->as_string, 'set ::stage75_script 7', 'Tcl script Callback as_string' );
    is ( $callback->Call,                     7, 'Tcl script Callback Call returns Tcl result' );
    is ( Tk86::eval ('set ::stage75_script'), 7, 'Tcl script Callback Call runs script' );
    my $bad = eval { Tk86::Callback->new (''); 1 };
    ok   ( !$bad, 'Callback rejects empty Tcl script' );
    like ( $@, qr/requires a Tcl script/, 'Callback empty script error' );
}

# 2. Widget bind setter/query/clear/event return contracts.
{
    my $hits     = 0;
    my $callback = sub { $hits++ };
    is ( $button->eventAdd ( '<<Stage75Bind>>', '<Control-Key-b>' ),
        undef, 'eventAdd returns undef' );

    is ( $button->bind ( '<<Stage75Bind>>', $callback ), undef, 'bind setter returns undef' );
    my $query = $button->bind ('<<Stage75Bind>>');
    isa_ok ( $query, 'Tk86::Callback', 'bind query returns Callback object' );
    $query->Call;
    is ( $hits, 1, 'bind query Callback invokes bound code callback' );

    is ( $button->eventGenerate ( '<<Stage75Bind>>', -when => 'now' ),
        undef, 'eventGenerate returns undef' );
    $mw->update;
    is ( $hits, 2, 'generated virtual event invokes bound code callback' );

    my $array_hits     = 0;
    my $array_callback = sub { $array_hits++ };
    is ( $button->bind ( '<<Stage75Bind>>', [ $array_callback, 'extra' ] ),
        undef, 'bind array setter returns undef' );
    my $array_query = $button->bind ('<<Stage75Bind>>');
    isa_ok ( $array_query, 'Tk86::Callback', 'array bind query returns Callback' );
    $array_query->Call;
    is ( $array_hits, 1, 'array bind Callback invokes original array callback' );
    $button->eventGenerate ( '<<Stage75Bind>>', -when => 'now' );
    $mw->update;
    is ( $array_hits, 2, 'generated event invokes array bind callback' );

    Tk86::eval ('set ::stage75_raw 0');
    is ( $button->bind ( '<<Stage75Bind>>', 'incr ::stage75_raw' ),
        undef, 'bind Tcl script setter returns undef' );
    my $raw_query = $button->bind ('<<Stage75Bind>>');
    isa_ok ( $raw_query, 'Tk86::Callback', 'Tcl script bind query returns Callback' );
    is     ( $raw_query->as_string, 'incr ::stage75_raw', 'bind query reports Tcl script' );
    is     ( $raw_query->Call,                 1, 'Tcl script bind Callback Call returns result' );
    is     ( Tk86::eval ('set ::stage75_raw'), 1, 'Tcl script bind Callback runs script' );
    $button->eventGenerate ( '<<Stage75Bind>>', -when => 'now' );
    $mw->update;
    is ( Tk86::eval ('set ::stage75_raw'), 2, 'generated event runs Tcl script binding' );

    Tk86::invoke ( 'bind', $button->PathName, '<<Stage75Bind>>', 'set ::stage75_raw 9' );
    my $external_query = $button->bind ('<<Stage75Bind>>');
    isa_ok ( $external_query, 'Tk86::Callback', 'external Tcl bind query returns Callback' );
    is (
        $external_query->as_string,
        'set ::stage75_raw 9',
        'external Tcl bind query reports script'
    );

    is ( $button->bind ( '<<Stage75Bind>>', '' ), undef, 'bind clear returns undef' );
    is ( $button->bind ('<<Stage75Bind>>'),       undef, 'bind query after clear returns undef' );

    is ( $button->unbind ('<<Stage75Bind>>'),      undef, 'unbind returns undef' );
    is ( $button->bind ('<<Stage75Bind>>'),        undef, 'bind query after unbind returns undef' );
    is ( $button->eventDelete ('<<Stage75Bind>>'), undef, 'eventDelete returns undef' );

    is ( $button->eventGenerate ( '<Button-1>', -x => 2, -y => 3, -when => 'now' ),
        undef, 'eventGenerate physical event returns undef' );

    my @original_tags = $button->bindtags;
    is ( $button->bindtags ( \@original_tags ), undef, 'bindtags setter returns undef' );
    is_deeply ( [ $button->bindtags ], \@original_tags,
        'bindtags setter updates binding tag list' );
}

$mw->destroy;
done_testing ();
