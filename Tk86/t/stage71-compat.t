use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Xrm;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage71 xrm' );

is ( Tk86::Xrm->clear (), 'Tk86::Xrm', 'Xrm clear all returns class' );

# 1. Xrm wildcard/class patterns, priority, and same-priority recency.
{
    Tk86::Xrm->add ( '*background', 'green', 40 );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Test', 'fallback' ),
        'green',
        'Xrm wildcard option matches any class'
    );
    is (
        Tk86::Xrm->get ( 'missing', 'Tk86Test', 'fallback' ),
        'fallback',
        'Xrm returns default for missing option'
    );

    Tk86::Xrm->add ( '*Tk86Test.background', 'red', 60 );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Test', 'fallback' ),
        'red',
        'Xrm class-specific pattern matches class'
    );
    is (
        Tk86::Xrm->get ( 'background', 'OtherClass', 'fallback' ),
        'green',
        'Xrm class-specific pattern does not match another class'
    );

    Tk86::Xrm->add ( '*Tk86Test.background', 'blue', 40 );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Test', 'fallback' ),
        'red',
        'Xrm higher priority wins over later lower priority'
    );

    Tk86::Xrm->add ( '*Tk86Test.background', 'yellow', 60 );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Test', 'fallback' ),
        'yellow',
        'Xrm same priority uses most recently added value'
    );

    Tk86::Xrm->add ( '*Tk86Test.background', 'lime', 80 );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Test', 'fallback' ),
        'lime',
        'Xrm higher priority beats same-priority latest'
    );

    Tk86::Xrm->add ( '*.foreground',         'orange', 50 );
    Tk86::Xrm->add ( '*Tk86Test.foreground', 'purple', 60 );
    is (
        Tk86::Xrm->get ( 'foreground', 'Tk86Test', 'fallback' ),
        'purple',
        'Xrm dot-leading wildcard and class pattern coexist'
    );

    Tk86::Xrm->add ( 'Tk86Tight.selection', 'cyan', 50 );
    is ( Tk86::Xrm->get ( 'selection', 'Tk86Tight', 'fallback' ),
        'cyan', 'Xrm tight class pattern matches' );
}

# 2. Symbolic priorities and invalid priorities.
{
    Tk86::Xrm->clear ();
    Tk86::Xrm->add   ( '*Button.background', 'red',   'widgetDefault' );
    Tk86::Xrm->add   ( '*Button.background', 'green', 'userDefault' );
    is (
        Tk86::Xrm->get ( 'background', 'Button', 'fallback' ),
        'green',
        'Xrm userDefault priority beats widgetDefault'
    );

    Tk86::Xrm->add ( '*Button.background', 'blue', 'interactive' );
    is (
        Tk86::Xrm->get ( 'background', 'Button', 'fallback' ),
        'blue',
        'Xrm interactive priority beats userDefault'
    );

    Tk86::Xrm->add ( '*Button.background', 'yellow', 'inter' );
    is (
        Tk86::Xrm->get ( 'background', 'Button', 'fallback' ),
        'yellow',
        'Xrm accepts abbreviated symbolic priority'
    );

    my $odd_ok = eval {
        Tk86::Xrm->add ( '*Button.background', 'nope', 'not-a-priority' );
        1;
    };
    ok   ( !$odd_ok, 'Xrm rejects invalid priority' );
    like ( $@, qr/invalid Tk86 option priority/i, 'Xrm invalid priority error' );
    is (
        Tk86::Xrm->get ( 'background', 'Button', 'fallback' ),
        'yellow',
        'Xrm invalid priority does not change stored resource'
    );
}

# 3. Clear by pattern rebuilds remaining Tcl options including wildcards.
{
    Tk86::Xrm->clear ();
    Tk86::Xrm->add   ( '*background',          'green',  40 );
    Tk86::Xrm->add   ( '*Tk86Keep.foreground', 'red',    50 );
    Tk86::Xrm->add   ( '*Tk86Drop.background', 'yellow', 50 );
    Tk86::Xrm->add   ( '*Tk86Drop.background', 'orange', 60 );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Drop', 'fallback' ),
        'orange',
        'Xrm clear setup selects class priority value'
    );

    is ( Tk86::Xrm->clear ('*Tk86Drop.background'), 'Tk86::Xrm',
        'Xrm clear pattern returns class' );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Drop', 'fallback' ),
        'green',
        'Xrm clear pattern exposes remaining wildcard resource'
    );
    is (
        Tk86::Xrm->get ( 'foreground', 'Tk86Keep', 'fallback' ),
        'red',
        'Xrm clear pattern keeps unrelated class resource'
    );
    is (
        Tk86::Xrm->get ( 'background', 'UnknownClass', 'fallback' ),
        'green',
        'Xrm wildcard remains after pattern rebuild'
    );

    Tk86::Xrm->clear ();
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Drop', 'fallback' ),
        'fallback',
        'Xrm clear all removes wildcard and class resources'
    );
}

# 4. Raw Tcl option database fallback and Tk/Widget option wrappers.
{
    Tk86::Xrm->clear ();
    Tk86::invoke ( 'option', 'add', '*stage71raw', 'rawvalue', 60 );
    is (
        Tk86::Xrm->get ( 'stage71raw', 'Stage71Raw', 'fallback' ),
        'rawvalue',
        'Xrm falls back to Tcl option database'
    );
    Tk86::invoke ( 'option', 'clear' );

    Tk86::Tk->optionClear ('*ignored-pattern');
    Tk86::Tk->optionAdd   ( '*stage71tk', 'tclvalue', 60 );
    is (
        Tk86::Tk->optionGet ( 'stage71tk', 'Stage71Tk' ),
        'tclvalue',
        'Tk optionAdd/optionGet contract'
    );
    is ( Tk86::Tk->optionClear (), undef, 'Tk optionClear returns undef' );
    is ( Tk86::Tk->optionGet ( 'stage71tk', 'Stage71Tk' ),
        undef, 'Tk optionClear removes added option' );

    my $frame = $mw->Frame;
    $frame->optionAdd ( '*stage71widget', 'widgetvalue', 60 );
    is ( $frame->optionGet ( 'stage71widget', 'Stage71Widget' ),
        'widgetvalue', 'Widget optionAdd/optionGet uses widget path' );
    is ( $frame->optionClear ('*ignored-pattern'),
        undef, 'Widget optionClear accepts compatibility pattern argument and returns undef' );
    $frame->destroy;
}

# 5. eventInfo and caret list context compatibility.
{
    $mw->eventAdd ( '<<Stage71Event>>', '<Control-Key-k>' );
    my $event_string = $mw->eventInfo ('<<Stage71Event>>');
    like ( $event_string, qr/Control-Key-k/, 'eventInfo scalar returns raw script list' );
    my @event_list = $mw->eventInfo ('<<Stage71Event>>');
    is_deeply ( \@event_list, ['<Control-Key-k>'],
        'eventInfo list context returns event sequence list' );
    my @all_events = $mw->eventInfo;
    ok (
        ( grep { $_ eq '<<Stage71Event>>' } @all_events ),
        'eventInfo list context with no args lists virtual events'
    );
    $mw->eventDelete ('<<Stage71Event>>');
    my @deleted_list = $mw->eventInfo ('<<Stage71Event>>');
    is_deeply ( \@deleted_list, [], 'eventInfo deleted event list empty' );
    my $deleted_string = $mw->eventInfo ('<<Stage71Event>>');
    is ( $deleted_string, '', 'eventInfo deleted event scalar empty' );

    $mw->caret ( -x => 11, -y => 7, -height => 18 );
    my @caret_options = Tk86::Tk->caret ( $mw->PathName );
    is ( scalar(@caret_options) % 2, 0, 'caret list context returns option/value pairs' );
    my %caret;
    for ( my $index = 0 ; $index < @caret_options ; $index += 2 ) {
        $caret{ $caret_options[$index] } = $caret_options[ $index + 1 ];
    }
    is ( $caret{-x},      11, 'caret list context x' );
    is ( $caret{-y},      7,  'caret list context y' );
    is ( $caret{-height}, 18, 'caret list context height' );
    my $caret_scalar = Tk86::Tk->caret ( $mw->PathName );
    like ( $caret_scalar, qr/-x\s+11/, 'caret scalar context raw option list' );
}

$mw->destroy;
done_testing ();
