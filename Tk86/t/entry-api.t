use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $entry = $mw->Entry;
$entry->pack;
$mw->update;

$entry->insert  ( 0, 'alpha beta gamma' );
$entry->icursor (7);
is ( $entry->wordstart, 6, 'wordstart finds the start of the current word' );
$entry->icursor (8);
is ( $entry->wordend, 10, 'wordend finds the end of the current word' );
$entry->icursor (8);
is ( $entry->deltainsert (2), 10, 'deltainsert offsets the insert index' );

$entry->icursor ('end');
$entry->Backspace;
is ( $entry->get, 'alpha beta gamm', 'Backspace removes the previous character' );

$entry->delete  ( 0, 'end' );
$entry->insert  ( 0, 'abcd' );
$entry->icursor ('end');
$entry->Transpose;
is ( $entry->get, 'abdc', 'Transpose swaps the last two characters' );

$entry->delete       ( 0, 'end' );
$entry->icursor      (0);
$entry->clipboardSet ( '--', 'XYZ' );
$entry->Paste;
is ( $entry->get, 'XYZ', 'Paste inserts clipboard text' );

$entry->delete         ( 0, 'end' );
$entry->insert         ( 0, 'abcdef' );
$entry->selectionRange ( 0, 2 );
is ( $entry->getSelected, 'ab', 'getSelected returns the selected text' );
$entry->icursor (2);
$entry->Backspace;
is ( $entry->get, 'cdef', 'Backspace deletes the current selection' );

$entry->delete ( 0, 'end' );
$entry->insert ( 0, 'abcdef' );
$mw->update;
my @first_bbox = Tk86::splitList ( $entry->bbox (0) );
my $left_x     = $first_bbox[0] + int( $first_bbox[2] / 4 );
is ( $entry->ClosestGap ($left_x), 0, 'ClosestGap returns the left character' );
my $right_x = $first_bbox[0] + $first_bbox[2];
is ( $entry->ClosestGap ($right_x), 1, 'ClosestGap returns the following gap' );

$entry->selectionRange ( 0, 2 );
$entry->SetCursor      (3);
is ( $entry->index ('insert'), 3, 'SetCursor moves the insertion cursor' );
ok ( !$entry->selectionPresent, 'SetCursor clears the selection' );

$entry->delete         ( 0, 'end' );
$entry->insert         ( 0, 'abcdef' );
$entry->icursor        (6);
$entry->selectionRange ( 0, 2 );
$entry->InsertSelection;
is ( $entry->get, 'abcdefab', 'InsertSelection inserts the selected text at the cursor' );

$entry->delete  ( 0, 'end' );
$entry->insert  ( 0, 'abcdef' );
$entry->icursor (1);
$entry->selectionClear;
$entry->KeySelect (4);
ok ( $entry->selectionPresent, 'KeySelect starts a keyboard selection' );
is ( $entry->index ('insert'), 4, 'KeySelect moves the cursor' );
$entry->KeySelect (2);
is ( $entry->index ('insert'), 2, 'KeySelect adjusts the selection' );

$entry->delete  ( 0, 'end' );
$entry->insert  ( 0, 'abc' );
$entry->icursor (1);
$entry->selectionClear;
$entry->Insert ('X');
is ( $entry->get, 'aXbc', 'Entry Insert inserts at the cursor in Tk form' );
$entry->icursor (1);
$entry->Delete;
is ( $entry->get, 'abc', 'Entry Delete removes selection or character at insert' );
$entry->Insert ( 0, 'ZZ' );
is ( $entry->get, 'ZZabc', 'Entry Insert keeps the Tcl index form' );
$entry->Delete ( 0, 2 );
is ( $entry->get, 'abc', 'Entry Delete keeps the Tcl index form' );

$entry->delete    ( 0, 'end' );
$entry->insert    ( 0, 'one two three' );
$entry->configure ( -width => 10 );
$mw->update;
my @entry_bbox = Tk86::splitList ( $entry->bbox (0) );
$entry->Button1     ( $entry_bbox[0] );
$entry->MouseSelect ( $entry->Width - 1 );
ok ( $entry->selectionPresent,      'Entry Button1/MouseSelect starts a selection' );
ok ( length( $entry->getSelected ), 'Entry MouseSelect selects characters' );
$entry->selectionClear;
my @entry_view_before = Tk86::splitList ( $entry->xview );
$entry->AutoScan ( $entry->Width + 20 );
my @entry_view_after = Tk86::splitList ( $entry->xview );
cmp_ok ( $entry_view_after[0], '>', $entry_view_before[0],
    'Entry AutoScan scrolls the entry horizontally' );
$entry->AutoScan (0);
$entry->Motion   ( 5, 0 );
pass ('Entry Motion completes');

$entry->SeeInsert;
pass ('SeeInsert completes');

$mw->destroy;
done_testing ();
