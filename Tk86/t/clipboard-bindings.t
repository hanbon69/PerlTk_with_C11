use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $entry = $mw->Entry;
$entry->pack;
$mw->update;
$entry->insert         ( 0, 'abcdef' );
$entry->selectionRange ( 0, 2 );
$entry->eventGenerate  ('<<Copy>>');
is ( $entry->clipboardGet, 'ab', 'Entry <<Copy>> copies the selection' );

$entry->delete        ( 0, 'end' );
$entry->icursor       (0);
$entry->eventGenerate ('<<Paste>>');
is ( $entry->get, 'ab', 'Entry <<Paste>> inserts clipboard text' );

$entry->delete         ( 0, 'end' );
$entry->insert         ( 0, 'abcdef' );
$entry->selectionRange ( 0, 2 );
$entry->eventGenerate  ('<<Cut>>');
is ( $entry->get,          'cdef', 'Entry <<Cut>> removes the selection' );
is ( $entry->clipboardGet, 'ab',   'Entry <<Cut>> keeps the cut text' );

my $text = $mw->Text;
$text->pack;
$mw->update;
$text->Insert        ( '1.0', 'hello world' );
$text->tagAdd        ( 'sel', '1.0', '1.5' );
$text->eventGenerate ('<<Copy>>');
is ( $text->clipboardGet, 'hello', 'Text <<Copy>> copies the selection' );

$text->delete        ( '1.0', 'end' );
$text->eventGenerate ('<<Paste>>');
is ( $text->Get ( '1.0', 'end-1c' ), 'hello', 'Text <<Paste>> inserts clipboard text' );

$mw->destroy;
done_testing ();
