use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TList;
$list->pack;
$list->insert ( 'end', 'one', 'two', 'three' );
$mw->update;

$list->selectAll;
is_deeply ( [ $list->getSelected ], [ 'one', 'two', 'three' ], 'selectAll selects all entries' );
$list->unselectAll;
is_deeply ( [ $list->getSelected ], [], 'unselectAll clears selection' );

$list->selection ( 'set', 0, 1 );
is_deeply ( [ $list->getSelected ], [ 'one', 'two' ], 'getSelected returns selected texts' );
is        ( $list->getSelected, 'one', 'getSelected returns the first text in scalar context' );
$list->clipboardCopy;
like ( $list->clipboardGet, qr/one.*two/s, 'clipboardCopy stores selected texts' );

$list->clipboardCut;
is ( $list->size,    1,       'clipboardCut removes selected entries' );
is ( $list->get (0), 'three', 'clipboardCut keeps unselected entries' );

$list->{_anchor} = 0;
$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
is ( $list->get (0), 'alpha', 'clipboardPaste inserts clipboard lines' );
is ( $list->get (1), 'beta',  'clipboardPaste inserts subsequent lines' );

$list->selection ( 'set', 0 );
my $listbox = $list->Subwidget ('listbox');
$listbox->eventGenerate ('<<Cut>>');
is ( $list->get (0), 'beta', '<<Cut>> virtual event cuts the selection' );

$list->selection        ( 'set', 0, 1 );
$listbox->eventGenerate ('<<Clear>>');
is ( $list->size, 0, '<<Clear>> virtual event deletes the selection' );

$mw->destroy;
done_testing ();
