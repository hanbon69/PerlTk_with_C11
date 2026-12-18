use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $text = $mw->Text;
$text->pack;
$mw->update;

$text->Insert ( '1.0', "one two\nthree four" );
$text->selectAll;
like ( $text->getSelected, qr/one two\nthree four/, 'selectAll selects the text' );
$text->unselectAll;
is ( $text->getSelected, '', 'unselectAll clears the selection' );

$text->markSet ( 'insert', '1.5' );
$text->selectWord;
is ( $text->getSelected, 'two', 'selectWord selects the current word' );

$text->markSet ( 'insert', '2.3' );
$text->selectLine;
is ( $text->getSelected, 'three four', 'selectLine selects the current line' );

$text->tagRemove ( 'sel', '1.0', 'end' );
$text->markSet   ( 'insert', '2.6' );
$text->deleteBefore;
is (
    $text->Get ( '1.0', 'end-1c' ),
    "one two\nthreefour",
    'deleteBefore removes the previous character'
);

$text->tagAdd  ( 'sel', '1.0', '1.3' );
$text->markSet ( 'insert', '1.3' );
$text->Backspace;
is ( $text->Get ( '1.0', 'end-1c' ), " two\nthreefour", 'Backspace removes the selection' );

$text->delete         ( '1.0', 'end' );
$text->Insert         ( '1.0', 'abcd' );
$text->markSet        ( 'insert', '1.2' );
$text->OverstrikeMode (1);
$text->InsertKeypress ('X');
is ( $text->Get ( '1.0', 'end-1c' ), 'abXd', 'OverstrikeMode replaces the character at insert' );
ok ( !$text->ToggleInsertMode, 'ToggleInsertMode switches back to insert mode' );

$text->delete         ( '1.0', 'end' );
$text->Insert         ( '1.0', "one\ntwo\nthree" );
$text->GotoLineNumber (3);
is ( $text->Index ('insert'), '3.0', 'GotoLineNumber moves the insert mark' );

$text->tagAdd ( 'multi', '1.0', '1.2' );
$text->tagAdd ( 'multi', '3.0', '3.2' );
is ( $text->GetTextTaggedWith ('multi'), "on\nth", 'GetTextTaggedWith joins tagged ranges' );
$text->DeleteTextTaggedWith ('multi');
is ( $text->Get ( '1.0', 'end-1c' ),
    "e\ntwo\nree", 'DeleteTextTaggedWith removes all tagged ranges' );

ok ( $text->markExists ('insert'),   'markExists sees the insert mark' );
ok ( !$text->markExists ('missing'), 'markExists rejects a missing mark' );

$text->delete  ( '1.0', 'end' );
$text->Insert  ('ab');
$text->markSet ( 'insert', '1.1' );
$text->insertTab;
is ( $text->Get ( '1.0', 'end-1c' ), "a\tb", 'insertTab inserts a tab at the cursor' );

$text->delete  ( '1.0', 'end' );
$text->Insert  ("one\ntwo");
$text->markSet ( 'insert', '1.1' );
$text->deleteToEndofLine;
is ( $text->Get ( '1.0', 'end-1c' ), "o\ntwo", 'deleteToEndofLine removes to the line end' );

$text->delete  ( '1.0', 'end' );
$text->Insert  ("one\ntwo\nthree");
$text->markSet ( 'insert', '2.3' );
$text->deleteToEndofLine;
is ( $text->Get ( '1.0', '1.3' ), 'one',      'deleteToEndofLine keeps the first line' );
is ( $text->Get ( '2.0', '2.8' ), 'twothree', 'deleteToEndofLine joins the following line' );

$text->delete  ( '1.0', 'end' );
$text->Insert  ('ab');
$text->markSet ( 'insert', '1.1' );
$text->openLine;
is ( $text->Get ( '1.0', 'end-1c' ), "a\nb", 'openLine inserts a newline at the cursor' );
is ( $text->Index ('insert'),        '1.1',  'openLine leaves the cursor at the newline' );

$text->delete ( '1.0', 'end' );
$text->Insert ("one\n\ntwo\n\nthree");
is ( $text->NextPara ('1.0'), '3.0', 'NextPara jumps to the next paragraph' );
$text->markSet ( 'insert', '3.0' );
is ( $text->PrevPara, '1.0', 'PrevPara jumps to the previous paragraph' );

ok ( defined( $text->ScrollPages (1) ),  'ScrollPages returns the new pointer index' );
ok ( defined( $text->ScrollPages (-1) ), 'ScrollPages scrolls backwards' );

$text->Contents ("one two\nthree");
is ( $text->Contents, "one two\nthree", 'Contents replaces and returns all text' );
$text->markSet   ( 'anchor', '1.0' );
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->SelectTo  ( '1.3', 'char' );
is ( $text->getSelected, 'one', 'SelectTo char selects between anchor and index' );
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->markSet   ( 'anchor', '1.0' );
$text->SelectTo  ( '1.5', 'word' );
is ( $text->getSelected, 'one two', 'SelectTo word expands to word boundaries' );
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->markSet   ( 'anchor', '1.0' );
$text->SelectTo  ( '2.2', 'line' );
is ( $text->getSelected, "one two\nthree\n", 'SelectTo line expands to full lines' );

$text->tagRemove   ( 'sel', '1.0', 'end' );
$text->ResetAnchor ('1.2');
is ( $text->Index ('anchor'), '1.2', 'ResetAnchor sets the anchor without a selection' );
$text->tagAdd      ( 'sel', '1.0', '1.3' );
$text->ResetAnchor ('1.7');
is ( $text->Index ('anchor'), '1.0', 'ResetAnchor uses the selection start after it' );
$text->tagRemove   ( 'sel', '1.0', 'end' );
$text->tagAdd      ( 'sel', '1.9', '2.4' );
$text->ResetAnchor ('1.0');
is ( $text->Index ('anchor'), '2.4', 'ResetAnchor uses the selection end before it' );

$text->Contents ('abcd');
$text->markSet  ( 'insert', '1.2' );
$text->Transpose;
is ( $text->Get ( '1.0', 'end-1c' ), 'acbd', 'Transpose swaps characters around the cursor' );
$text->Contents ('abcd');
$text->markSet  ( 'insert', 'end' );
$text->Transpose;
is ( $text->Get ( '1.0', 'end-1c' ), 'abdc',
    'Transpose swaps the last two characters at line end' );

is_deeply ( [ $text->MenuLabels ], [qw(~File ~Edit ~Search ~View)], 'MenuLabels lists the menus' );
my $search_items = $text->SearchMenuItems;
is        ( scalar( @{$search_items} ), 4,       'SearchMenuItems describes four entries' );
is        ( $search_items->[0][1],      '~Find', 'SearchMenuItems labels the first entry' );
is_deeply ( $search_items->[0][3], [ $text, 'FindPopUp' ], 'SearchMenuItems binds the Find popup' );
isa_ok    ( $text->GetMenu, 'Tk86::Menu', 'GetMenu returns the text menu' );

$text->Contents  ('abcdef');
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->markSet   ( 'insert', '1.2' );
$text->KeySelect ('1.5');
is ( $text->getSelected,      'cde', 'Text KeySelect starts a keyboard selection' );
is ( $text->Index ('insert'), '1.5', 'Text KeySelect moves the cursor' );
$text->KeySelect ('1.3');
is ( $text->getSelected,      'c',   'Text KeySelect adjusts the selection' );
is ( $text->Index ('insert'), '1.3', 'Text KeySelect moves the adjusted cursor' );
$text->Delete;
is ( $text->Get ( '1.0', 'end-1c' ), 'abdef', 'Text Delete removes the current selection' );
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->markSet   ( 'insert', '1.0' );
$text->Delete;
is ( $text->Get ( '1.0', 'end-1c' ), 'bdef', 'Text Delete removes the character at insert' );
$text->Delete ( '1.0', '1.1' );
is ( $text->Get ( '1.0', 'end-1c' ), 'def', 'Text Delete keeps the Tcl index form' );

$text->tagRemove ( 'mark', '1.0', 'end' );
my $tag_object = $text->Tag ( 'mark', -foreground => 'red' );
is ( "$tag_object",                     'mark', 'Text Tag stringifies to the tag name' );
is ( $tag_object->cget ('-foreground'), 'red',  'Text Tag cget reads the tag option' );
$tag_object->configure ( -foreground => 'blue' );
is ( $tag_object->cget ('-foreground'), 'blue', 'Text Tag configure updates the tag' );
$tag_object->add ( '1.0', '1.2' );
is_deeply ( [ $text->tag ( 'ranges', 'mark' ) ], [ '1.0', '1.2' ], 'Text Tag add tags a range' );
is        ( $text->Tag ('mark'), $tag_object, 'Text Tag caches tag objects' );
my @all_tags = $text->Tags;
ok ( ( grep { "$_" eq 'mark' } @all_tags ), 'Text Tags returns tag objects' );

my $tied_text = $mw->Text;
my $tied_fh   = Symbol::gensym;
tie *$tied_fh, 'Tk86::Text', $tied_text;
print $tied_fh "alpha\n", 'beta';
is ( $tied_text->Contents, "alpha\nbeta", 'Text PRINT writes to the widget' );
printf $tied_fh '%s=%d', 'x', 3;
is ( $tied_text->Contents, "alpha\nbetax=3", 'Text PRINTF formats into the widget' );
syswrite $tied_fh, 'ZZZZ', 2, 1;
is ( $tied_text->Contents, "alpha\nbetax=3ZZ", 'Text WRITE appends the requested slice' );
$tied_text->destroy;

my $scroll_text = $mw->Text ( -height => 4 );
$scroll_text->pack;
$scroll_text->insert ( '1.0', join( "\n", map { "row$_" } 1 .. 40 ) );
$mw->update;
my @text_view_before = Tk86::splitList ( $scroll_text->yview );
$scroll_text->B1_Leave ( 0, 1000 );
$mw->update;
my @text_view_after = Tk86::splitList ( $scroll_text->yview );
cmp_ok ( $text_view_after[0], '>', $text_view_before[0], 'Text B1_Leave AutoScan scrolls down' );
ok (
    length( $scroll_text->tag ( 'ranges', 'sel' ) ),
    'Text AutoScan extends the selection toward the pointer'
);
$scroll_text->AutoScan ( 0, 0 );
$scroll_text->destroy;

$text->Contents ("one\ntwo\nthree\nfour");
$text->markSet  ( 'insert', '2.0' );
my $goto_after = Tk86::after (
    50,
    sub {
        my $popup = $text->{GOTO_LINE_NUMBER_POPUP} or return;
        my $entry = $popup->Subwidget ('entry');
        $entry->delete    ( 0, 'end' );
        $entry->insert    ( 0, '4' );
        $popup->Subwidget ('B_Ok')->invoke;
        return;
    }
);
$text->GotoLineNumberPopUp;
Tk86::afterCancel ($goto_after);
is ( $text->Index ('insert'), '4.0', 'Text GotoLineNumberPopUp moves to the entered line' );
ok ( defined( $text->{GOTO_LINE_NUMBER_POPUP} ) && $text->{GOTO_LINE_NUMBER_POPUP}->Exists,
    'Text GotoLineNumberPopUp caches a reusable dialog' );

$text->markSet ( 'insert', '2.3' );
my $what_after = Tk86::after (
    50,
    sub {
        my $popup = $text->{WHAT_LINE_NUMBER_POPUP} or return;
        $popup->Subwidget ('B_OK')->invoke;
        return;
    }
);
my $what_result = $text->WhatLineNumberPopUp;
Tk86::afterCancel ($what_after);
is                ( $what_result, 'ok', 'Text WhatLineNumberPopUp reports the OK result' );
is (
    $text->{WHAT_LINE_NUMBER_POPUP}->Subwidget ('message')->cget ('-text'),
    'The cursor is on line 2 (column is 3)',
    'Text WhatLineNumberPopUp shows the cursor line and column'
);
my $cleanup_text = $mw->Text;
$cleanup_text->Tag ('temp');
ok ( exists $cleanup_text->{_Tags_}, 'Text Tag cache exists before Destroy' );
$cleanup_text->Destroy;
ok ( !exists $cleanup_text->{_Tags_}, 'Text Destroy clears the tag cache' );
$cleanup_text->destroy;

my $view_items = $text->ViewMenuItems;
is ( scalar( @{$view_items} ), 3,               'ViewMenuItems describes three entries' );
is ( $view_items->[0][1],      'Goto ~Line...', 'ViewMenuItems includes Goto Line' );
is ( $view_items->[1][1],      '~Which Line?',  'ViewMenuItems includes Which Line' );
my $wrap_cascade = $view_items->[2];
is ( $wrap_cascade->[1], 'Wrap', 'ViewMenuItems includes the Wrap cascade' );
my $wrap_items = $wrap_cascade->[5];
is ( $wrap_items->[0][1], 'Word',      'ViewMenuItems Wrap includes Word' );
is ( $wrap_items->[1][1], 'Character', 'ViewMenuItems Wrap includes Character' );
is ( $wrap_items->[2][1], 'None',      'ViewMenuItems Wrap includes None' );

$text->Contents  ('abcdef');
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->tagAdd    ( 'sel', '1.1', '1.3' );
$text->markSet   ( 'insert', '1.2' );
$text->Insert    ('X');
is ( $text->Get ( '1.0', 'end-1c' ),
    'aXdef', 'Text Insert replaces a selection containing the cursor' );
$text->Contents  ('abcdef');
$text->tagRemove ( 'sel', '1.0', 'end' );
$text->tagAdd    ( 'sel', '1.1', '1.3' );
$text->clipboardColumnCopy;
like ( $text->clipboardGet, qr/^bc/, 'Text clipboardColumnCopy copies the selected column' );
$text->Column_Copy_or_Cut (0);
like ( $text->clipboardGet, qr/^bc/, 'Text Column_Copy_or_Cut copies the selected column' );
$text->Contents     ('');
$text->markSet      ( 'insert', '1.0' );
$text->clipboardSet ( '--', 'pasted' );
$text->clipboardPaste;
is ( $text->Get ( '1.0', 'end-1c' ), 'pasted', 'Text clipboardPaste inserts clipboard text' );

$text->Contents ("one\ntwo\nthree");
$text->markSet  ( 'insert', '1.1' );
my $down_line = $text->UpDownLine (1);
is ( $down_line, '2.1', 'Text UpDownLine moves to the next display line' );
$text->markSet ( 'insert', $down_line );
is ( $text->UpDownLine (-1), '1.1', 'Text UpDownLine moves back to the previous line' );
$text->Contents     ('abcdef');
$text->tagRemove    ( 'sel', '1.0', 'end' );
$text->tagAdd       ( 'sel', '1.1', '1.4' );
$text->adjustSelect ('1.5');
is ( $text->getSelected, 'bcde', 'Text adjustSelect adjusts the selection from the anchor' );

$text->Contents ('one two three');
$text->pack;
$mw->update;
my @mouse_bbox = Tk86::splitList ( $text->bbox ('1.0') );
$text->Button1 ( $mouse_bbox[0] + 1, $mouse_bbox[1] + 1 );
is (
    $text->Index ('anchor'),
    $text->Index ('insert'),
    'Text Button1 places insert and anchor together'
);
my @mouse_target = Tk86::splitList ( $text->bbox ('1.4') );
$text->B1_Motion ( $mouse_target[0] + 1, $mouse_target[1] + 1 );
ok ( length( $text->tag ( 'ranges', 'sel' ) ), 'Text B1_Motion extends the selection' );
$text->Button2 ( 5, 5 );
$text->Motion2 ( 60, 5 );
ok ( $text->{_mouse_moved}, 'Text Motion2 records scan movement' );
$text->ButtonRelease2 ( 5, 5 );
pass ('Text ButtonRelease2 completes');

$mw->destroy;
done_testing ();
