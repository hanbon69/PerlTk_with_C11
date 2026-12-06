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

$entry->SeeInsert;
pass ('SeeInsert completes');

$mw->destroy;
done_testing ();
