use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::After    ();
use Tk86::TextEdit ();
use Tk86::TextUndo ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $edit = $mw->TextEdit ( -width => 30, -height => 5 );
$edit->pack;
$mw->update;

sub cleanup_queue ($widget) {
    if ( my $id = delete $widget->{UPDATE_WIDGET_AFTER_REFERENCE} ) {
        $widget->afterCancel ($id);
    }
    return;
}

# 1. TextEdit default GUI callback queue contracts.
{
    isa_ok ( $edit, 'Tk86::TextEdit', 'TextEdit class' );
    isa_ok ( $edit, 'Tk86::TextUndo', 'TextEdit inherits TextUndo' );
    is ( $edit->GetGUICallbacks,          undef, 'default GUI callback list is undef' );
    is ( $edit->GetGUICallbackIndex,      0,     'default GUI callback index is zero' );
    is ( $edit->NoMoreGUICallbacksToCall, 0,     'NoMore is false for undefined callback list' );
    is ( $edit->schedule_next_callback,
        undef, 'schedule_next_callback safely no-ops without callback list' );
    ok (
        !defined $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        'no timer is registered without callback list'
    );
    is ( $edit->IncrementGUICallbackIndex, 1, 'IncrementGUICallbackIndex returns new index' );
    is ( $edit->GetGUICallbackIndex,       1, 'IncrementGUICallbackIndex stored new index' );
    is ( $edit->SetGUICallbackIndex (0),   0, 'SetGUICallbackIndex returns assigned index' );
    is ( $edit->GetGUICallbackIndex,       0, 'SetGUICallbackIndex stored assigned index' );
    is ( $edit->CallNextGUICallback, 1, 'CallNext safely advances index without callback list' );
    is ( $edit->GetGUICallbackIndex, 1, 'CallNext advanced undefined callback index' );
    $edit->SetGUICallbackIndex (0);
}

# 2. GUI callback setter/query, invocation, scheduling, and restart returns.
{
    my @calls;
    my $first  = sub { push @calls, 'first';  return };
    my $second = sub { push @calls, 'second'; return };
    is ( $edit->SetGUICallbacks ( [ $first, $second ] ),
        0, 'SetGUICallbacks returns reset callback index zero' );
    is ( ref( $edit->GetGUICallbacks ),   'ARRAY', 'GetGUICallbacks returns arrayref' );
    is ( $edit->GetGUICallbacks->[0],     $first,  'first callback is stored' );
    is ( $edit->GetGUICallbacks->[1],     $second, 'second callback is stored' );
    is ( $edit->GetGUICallbackIndex,      0,       'SetGUICallbacks resets index to zero' );
    is ( $edit->NoMoreGUICallbacksToCall, '', 'NoMore returns empty false with pending callbacks' );
    is ( $edit->IncrementGUICallbackIndex, 1, 'Increment advances callback index' );
    is ( $edit->GetGUICallbackIndex,       1, 'incremented index is queryable' );

    is ( $edit->SetGUICallbackIndex (2), 2, 'SetGUICallbackIndex returns two' );
    is ( $edit->GetGUICallbackIndex,     2, 'SetGUICallbackIndex stores two' );
    ok ( $edit->NoMoreGUICallbacksToCall, 'NoMore is true at end of callback list' );
    is ( $edit->CallNextGUICallback, undef, 'CallNext returns undef when exhausted' );
    is ( scalar(@calls),             0,     'exhausted callback list does not invoke callbacks' );

    $edit->SetGUICallbackIndex (0);
    is        ( $edit->CallNextGUICallback, 1, 'CallNext returns incremented index' );
    is_deeply ( \@calls, ['first'], 'CallNext invokes first callback' );
    is        ( $edit->GetGUICallbackIndex, 1, 'CallNext stores incremented index' );
    is        ( $edit->CallNextGUICallback, 2, 'CallNext returns final incremented index' );
    is_deeply ( \@calls, [ 'first', 'second' ], 'CallNext invokes second callback' );
    is        ( $edit->GetGUICallbackIndex, 2,     'final callback index is stored' );
    is        ( $edit->CallNextGUICallback, undef, 'CallNext returns undef after final callback' );
    is        ( scalar(@calls),             2,     'CallNext does not run callbacks past the end' );

    $edit->SetGUICallbacks     ( [$first] );
    $edit->SetGUICallbackIndex (0);
    my $scheduled = $edit->schedule_next_callback;
    isa_ok ( $scheduled, 'Tk86::After', 'schedule_next_callback returns After object' );
    is ( $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        $scheduled, 'scheduled After object is stored on the widget' );
    is ( $edit->schedule_next_callback,
        undef, 'schedule_next_callback returns undef while timer is pending' );
    $edit->SetGUICallbackIndex (1);
    my $restarted = $edit->cancel_current_gui_callback_and_restart_from_beginning;
    isa_ok ( $restarted, 'Tk86::After', 'cancel/restart returns newly scheduled After object' );
    isnt   ( $restarted, $scheduled, 'cancel/restart replaces previous timer object' );
    is     ( $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        $restarted, 'cancel/restart stores replacement timer' );
    is ( $edit->GetGUICallbackIndex, 0, 'cancel/restart resets callback index' );
    cleanup_queue ($edit);

    is ( $edit->SetGUICallbacks ( [] ), 0, 'SetGUICallbacks empty returns zero' );
    ok ( $edit->NoMoreGUICallbacksToCall, 'empty callback array has no more callbacks' );
    is ( $edit->schedule_next_callback,
        undef, 'schedule_next_callback returns undef for empty callback array' );
    is ( $edit->SetGUICallbacks (undef), 0,     'SetGUICallbacks undef returns zero' );
    is ( $edit->GetGUICallbacks,         undef, 'SetGUICallbacks undef clears callback list' );
}

# 3. Text changes and cursor helpers restart the queue and keep return contracts.
{
    my $called = 0;
    $edit->SetGUICallbacks ( [ sub { $called++; return } ] );
    $edit->Delete          ( '1.0', 'end' );
    cleanup_queue          ($edit);
    $edit->SetGUICallbackIndex (1);
    $edit->insert              ( '1.0', 'abc' );
    is ( $edit->GetGUICallbackIndex, 0, 'insert restarts callback queue index' );
    isa_ok ( $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        'Tk86::After', 'insert schedules a fresh callback timer' );
    cleanup_queue ($edit);

    $edit->SetGUICallbackIndex (1);
    $edit->delete              ( '1.2', '1.3' );
    is ( $edit->GetGUICallbackIndex, 0, 'delete restarts callback queue index' );
    isa_ok ( $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        'Tk86::After', 'delete schedules a fresh callback timer' );
    cleanup_queue ($edit);

    $edit->SetGUICallbackIndex (1);
    is     ( $edit->SetCursor ('1.0'),   undef, 'SetCursor returns undef' );
    is     ( $edit->GetGUICallbackIndex, 0,     'SetCursor restarts callback queue index' );
    isa_ok ( $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        'Tk86::After', 'SetCursor schedules a fresh callback timer' );
    cleanup_queue ($edit);

    $edit->SetGUICallbackIndex (1);
    is     ( $edit->OverstrikeMode (1),  1, 'OverstrikeMode setter returns new mode' );
    is     ( $edit->GetGUICallbackIndex, 0, 'OverstrikeMode setter restarts callback queue index' );
    isa_ok ( $edit->{UPDATE_WIDGET_AFTER_REFERENCE},
        'Tk86::After', 'OverstrikeMode setter schedules a fresh callback timer' );
    cleanup_queue ($edit);
    is ( $edit->OverstrikeMode,     1, 'OverstrikeMode getter reflects set mode' );
    is ( $edit->OverstrikeMode (0), 0, 'OverstrikeMode reset returns zero' );
    cleanup_queue ($edit);
    is ( $edit->OverstrikeMode, 0, 'OverstrikeMode getter reflects reset' );
    is ( $called,               0, 'restarting timers does not synchronously call callbacks' );
    $edit->SetGUICallbacks     (undef);
    $edit->SetGUICallbackIndex (0);
}

# 4. GetScreenWindowCoordinates computes fractions from yview and returns bottom index.
{
    $edit->Delete ( '1.0', 'end' );
    $edit->Insert ( '1.0', join( "\n", map { "line$_" } 1 .. 200 ) );
    $edit->update;
    $edit->{WINDOW_PLUS_AND_MINUS_VALUE} = 10;
    $edit->yview ( 'moveto', 0 );
    $edit->update;

    my ( $top_frac, $bot_frac ) = $edit->yview;
    my $end_index    = $edit->Index ('end');
    my ($lines)      = split /\./, $end_index;
    my $expected_top = int( ( $top_frac * $lines ) - 10 );
    $expected_top = 0 if $expected_top < 0;
    my $expected_bot = int( ( $bot_frac * $lines ) + 10 );
    $expected_bot = $lines if $expected_bot > $lines;
    my $expected_top_index = "$expected_top.0";
    my $expected_bot_index = "$expected_bot.0";

    my ( $top, $bottom ) = ( '', '' );
    my $ret = $edit->GetScreenWindowCoordinates ( $top, $bottom );
    is     ( $top,    $expected_top_index, 'top screen coordinate starts at zero line' );
    is     ( $bottom, $expected_bot_index, 'bottom screen coordinate matches yview formula' );
    is     ( $ret,    $expected_bot_index, 'GetScreenWindowCoordinates returns bottom index' );
    like   ( $top,    qr/\A\d+\.0\z/, 'top screen coordinate is line.char index' );
    like   ( $bottom, qr/\A\d+\.0\z/, 'bottom screen coordinate is line.char index' );
    cmp_ok ( $expected_bot, '>', 0, 'bottom screen coordinate covers visible lines' );

    $edit->yview ( 'moveto', 0.5 );
    $edit->update;
    ( $top_frac, $bot_frac ) = $edit->yview;
    $expected_top       = int( ( $top_frac * $lines ) - 10 );
    $expected_top       = 0 if $expected_top < 0;
    $expected_bot       = int( ( $bot_frac * $lines ) + 10 );
    $expected_bot       = $lines if $expected_bot > $lines;
    $expected_top_index = "$expected_top.0";
    $expected_bot_index = "$expected_bot.0";
    ( $top, $bottom ) = ( '', '' );
    $ret = $edit->GetScreenWindowCoordinates ( $top, $bottom );
    is     ( $top,    $expected_top_index, 'scrolled top coordinate follows yview' );
    is     ( $bottom, $expected_bot_index, 'scrolled bottom coordinate follows yview' );
    is     ( $ret,    $expected_bot_index, 'scrolled return is bottom index' );
    cmp_ok ( $expected_top, '>', 0, 'scrolled top coordinate is inside the document' );

    my $noarg = $edit->GetScreenWindowCoordinates;
    is ( $noarg, $expected_bot_index,
        'GetScreenWindowCoordinates no-arg call returns bottom index' );
}

# 5. TextEdit helper return contracts and index validation.
{
    $edit->Delete ( '1.0', 'end' );
    $edit->Insert ( '1.0', "one\ntwo\nthree" );
    ok ( $edit->IndicesLookGood ( '1.0', '1.2' ),     'same-line ordered indices are valid' );
    ok ( $edit->IndicesLookGood ( '1.0', '2.2' ),     'multi-line ordered indices are valid' );
    ok ( !$edit->IndicesLookGood ( '1.2', '1.0' ),    'reversed indices are rejected' );
    ok ( !$edit->IndicesLookGood ( '1.0', '2.2', 1 ), 'single-line check rejects cross-line pair' );
    ok ( !$edit->IndicesLookGood ( undef, '1.0' ),    'undefined index is rejected' );
    ok ( $edit->IndicesLookGood ( '1.1', '1.1' ),     'equal indices are valid' );

    $edit->tagAdd ( 'sel', '1.0', '2.0' );
    is ( $edit->IndentSelectedLines, undef, 'IndentSelectedLines returns undef' );
    is ( $edit->Get ( '1.0', 'end-1c' ),
        "\tone\n\ttwo\nthree", 'IndentSelectedLines prefixes selected lines' );
    is ( $edit->UnindentSelectedLines, undef, 'UnindentSelectedLines returns undef' );
    is ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree",
        'UnindentSelectedLines removes prefix' );

    $edit->tagAdd ( 'sel', '1.0', '2.0' );
    is ( $edit->CommentSelectedLines, undef, 'CommentSelectedLines returns undef' );
    is (
        $edit->Get ( '1.0', 'end-1c' ),
        "# one\n# two\nthree",
        'CommentSelectedLines comments selected lines'
    );
    is ( $edit->UncommentSelectedLines, undef, 'UncommentSelectedLines returns undef' );
    is ( $edit->Get ( '1.0', 'end-1c' ),
        "one\ntwo\nthree", 'UncommentSelectedLines restores selected lines' );

    my ( $coord_top, $coord_bottom ) = ( '', '' );
    $edit->GetScreenWindowCoordinates ( $coord_top, $coord_bottom );
    my $single_top = '';
    my $single_ret = $edit->GetScreenWindowCoordinates ($single_top);
    is   ( $single_top, $coord_top,    'single-output coordinates update first index' );
    is   ( $single_ret, $coord_bottom, 'single-output coordinates return bottom index' );
    like ( $single_top, qr/\A\d+\.0\z/, 'single-output index has line.char form' );
    is   ( $edit->debug_code_f1, undef, 'debug_code_f1 returns undef' );
    is   ( $edit->debug_code_f2, undef, 'debug_code_f2 returns undef' );

    $edit->Delete ( '1.0', 'end' );
    $edit->Insert ( '1.0', '(a(b)c)' );
    is ( $edit->searchForBaseCharacterInPair ( '1.0', '1.1', 'end', '-forward', '(', ')', '[()]' ),
        '1.6', 'searchForBaseCharacterInPair returns matching forward index' );
    is (
        $edit->searchForBaseCharacterInPair ( '1.0', '1.5', 'end', '-backward', '(', ')', '[()]' ),
        '1.0',
        'searchForBaseCharacterInPair returns matching backward index'
    );
}

$edit->destroy;
$mw->destroy;
done_testing ();
