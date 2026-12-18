use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $edit = $mw->TextEdit ( -width => 30, -height => 5 );
$edit->pack;
$mw->update;
isa_ok ( $edit, 'Tk86::TextEdit' );
isa_ok ( $edit, 'Tk86::TextUndo' );

$edit->Insert ( '1.0', "one\ntwo\nthree" );
is ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree", 'Insert records text' );

$edit->tagAdd ( 'sel', '1.0', '2.0' );
$edit->IndentSelectedLines;
is ( $edit->Get ( '1.0', 'end-1c' ), "\tone\n\ttwo\nthree", 'IndentSelectedLines' );
$edit->UnindentSelectedLines;
is ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree", 'UnindentSelectedLines' );

$edit->tagAdd ( 'sel', '1.0', '2.0' );
$edit->CommentSelectedLines;
is ( $edit->Get ( '1.0', 'end-1c' ), "# one\n# two\nthree", 'CommentSelectedLines' );
$edit->UncommentSelectedLines;
is     ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree", 'UncommentSelectedLines' );
cmp_ok ( $edit->numberChanges, '>', 0, 'TextEdit still records undo history' );

my $called = 0;
$edit->SetGUICallbacks ( [ sub { $called++ } ] );
$edit->CallNextGUICallback;
is ( $called, 1, 'GUI callback queue runs' );

$edit->SetGUICallbacks     ( [ sub { $called++ }, sub { $called += 10 } ] );
$edit->SetGUICallbackIndex (0);
is ( $edit->IncrementGUICallbackIndex, 1, 'IncrementGUICallbackIndex advances the index' );
is ( $edit->GetGUICallbackIndex,       1, 'GetGUICallbackIndex reports the index' );
$edit->cancel_current_gui_callback_and_restart_from_beginning;
is ( $edit->GetGUICallbackIndex, 0, 'cancel restarts the callback queue' );
ok ( defined $edit->{UPDATE_WIDGET_AFTER_REFERENCE}, 'cancel schedules the queue again' );
if ( my $id = delete $edit->{UPDATE_WIDGET_AFTER_REFERENCE} ) {
    $edit->afterCancel ($id);
}

$edit->SetGUICallbacks     ( [ sub { $called++ } ] );
$edit->SetGUICallbackIndex (1);
$edit->insert              ( 'end', 'x' );
is ( $edit->GetGUICallbackIndex, 0, 'TextEdit insert restarts the GUI callback queue' );
ok ( defined( $edit->{UPDATE_WIDGET_AFTER_REFERENCE} ), 'TextEdit insert schedules callbacks' );
if ( my $id = delete $edit->{UPDATE_WIDGET_AFTER_REFERENCE} ) {
    $edit->afterCancel ($id);
}
$edit->SetGUICallbackIndex (1);
$edit->delete              ( 'end-1c', 'end' );
is ( $edit->GetGUICallbackIndex, 0, 'TextEdit delete restarts the GUI callback queue' );
ok ( defined( $edit->{UPDATE_WIDGET_AFTER_REFERENCE} ), 'TextEdit delete schedules callbacks' );
if ( my $id = delete $edit->{UPDATE_WIDGET_AFTER_REFERENCE} ) {
    $edit->afterCancel ($id);
}
$edit->SetGUICallbackIndex (1);
is ( $edit->OverstrikeMode (1),  1, 'TextEdit OverstrikeMode setter returns the mode' );
is ( $edit->GetGUICallbackIndex, 0, 'TextEdit OverstrikeMode restarts the callback queue' );
if ( my $id = delete $edit->{UPDATE_WIDGET_AFTER_REFERENCE} ) {
    $edit->afterCancel ($id);
}
$edit->OverstrikeMode (0);

$edit->tagAdd    ( 'sel', '1.0', '1.2' );
$edit->SetCursor ('2.1');
is ( $edit->Index ('insert'), '2.1', 'SetCursor moves the insert mark' );
is_deeply ( [ Tk86::splitList ( $edit->tagRanges ('sel') ) ], [],
    'SetCursor clears the selection' );

$edit->Delete  ( '1.0', 'end' );
$edit->Insert  ( '1.0', "foo (bar) baz\n{x} [y]\n\"hi\" 'yo'" );
$edit->markSet ( 'insert', '1.6' );
Tk86::invoke ( 'focus', '-force', $edit->PathName );
$edit->eventGenerate ( '<KeyRelease>', -keysym => 'a' );
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_PARENS') ) ],
    [ '1.4', '1.5', '1.8', '1.9' ],
    'KeyRelease automatically highlights the bracketing pair'
);
$edit->HighlightParenthesisAroundCursor;
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_PARENS') ) ],
    [ '1.4', '1.5', '1.8', '1.9' ],
    'parenthesis pair is highlighted'
);

$edit->markSet ( 'insert', '2.1' );
$edit->HighlightCurlyBracesAroundCursor;
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_CURLIES') ) ],
    [ '2.0', '2.1', '2.2', '2.3' ],
    'curly brace pair is highlighted'
);

$edit->markSet ( 'insert', '2.5' );
$edit->HighlightBracesAroundCursor;
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_BRACES') ) ],
    [ '2.4', '2.5', '2.6', '2.7' ],
    'square bracket pair is highlighted'
);

$edit->markSet ( 'insert', '3.1' );
$edit->HighlightDoubleQuotesAroundCursor;
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_DOUBLEQUOTE') ) ],
    [ '3.0', '3.1', '3.3', '3.4' ],
    'double quote pair is highlighted'
);

$edit->markSet ( 'insert', '3.6' );
$edit->HighlightSingleQuotesAroundCursor;
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_SINGLEQUOTE') ) ],
    [ '3.5', '3.6', '3.8', '3.9' ],
    'single quote pair is highlighted'
);

$edit->Insert  ( 'end', "\n(a) [b] {c} \"d\" 'e'" );
$edit->markSet ( 'insert', '4.1' );
$edit->HighlightAllPairsBracketingCursor;
is_deeply (
    [ Tk86::splitList ( $edit->tagRanges ('CURSOR_HIGHLIGHT_PARENS') ) ],
    [ '4.0', '4.1', '4.2', '4.3' ],
    'HighlightAllPairs highlights the bracketing pair'
);
ok ( defined( $edit->tagCget ( 'CURSOR_HIGHLIGHT_PARENS', '-background' ) ),
    'highlight tag has a default background' );

$edit->Delete ( '1.0', 'end' );
$edit->Insert ( '1.0', '(a(b)c)' );
is ( $edit->searchForBaseCharacterInPair ( '1.0', '1.1', 'end', '-forward', '(', ')', '[()]' ),
    '1.6', 'searchForBaseCharacterInPair finds the enclosing close' );
is ( $edit->searchForBaseCharacterInPair ( '1.0', '1.5', 'end', '-backward', '(', ')', '[()]' ),
    '1.0', 'searchForBaseCharacterInPair finds the enclosing open' );

ok ( $edit->IndicesLookGood ( '1.4',  '1.8' ), 'ordered indices look good' );
ok ( !$edit->IndicesLookGood ( '1.8', '1.4' ), 'reversed indices are rejected' );
ok ( !$edit->IndicesLookGood ( '1.4', '2.0', 1 ), 'single-line pair across lines is rejected' );

is ( $edit->InitObject, $edit, 'TextEdit InitObject returns the widget' );
$edit->{INDENT_STRING} = '  ';
$edit->InitObject;
is ( $edit->{INDENT_STRING}, "\t", 'TextEdit InitObject resets defaults' );
ok ( !defined $edit->debug_code_f1, 'TextEdit debug_code_f1 stub completes' );
ok ( !defined $edit->debug_code_f2, 'TextEdit debug_code_f2 stub completes' );

$edit->Delete ( '1.0', 'end' );
$edit->Insert ( '1.0', "alpha\nbeta" );
$edit->tagAdd ( 'sel', '1.0', '2.0' );
Tk86::invoke ( 'focus', '-force', $edit->PathName );
$mw->update;
is ( Tk86::TextEdit->ClassInit ($mw), 'Tk86::TextEdit', 'TextEdit ClassInit returns the class' );
ok (
    length( Tk86::invoke ( 'bind', 'Tk86::TextEdit', '<F5>' ) ),
    'TextEdit ClassInit binds F5 on the class tag'
);
$edit->eventGenerate ('<F5>');
is ( $edit->Get ( '1.0', 'end-1c' ),
    "\talpha\n\tbeta", 'TextEdit F5 class binding indents selected lines' );
$edit->eventGenerate ('<F6>');
is ( $edit->Get ( '1.0', 'end-1c' ),
    "alpha\nbeta", 'TextEdit F6 class binding unindents selected lines' );
$edit->eventGenerate ('<F7>');
is (
    $edit->Get ( '1.0', 'end-1c' ),
    "# alpha\n# beta",
    'TextEdit F7 class binding comments selected lines'
);
$edit->eventGenerate ('<F8>');
is ( $edit->Get ( '1.0', 'end-1c' ),
    "alpha\nbeta", 'TextEdit F8 class binding uncomments selected lines' );

$mw->destroy;
done_testing ();
