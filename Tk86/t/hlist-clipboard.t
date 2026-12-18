use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->HList;
$list->pack;
$list->add ( 'one',   -text => 'one' );
$list->add ( 'two',   -text => 'two' );
$list->add ( 'three', -text => 'three' );
$mw->update;

$list->selectAll;
is_deeply ( [ $list->getSelected ], [ 'one', 'two', 'three' ], 'selectAll selects entries' );
$list->unselectAll;
is_deeply ( [ $list->getSelected ], [], 'unselectAll clears selection' );

$list->selection ( 'set', 'one', 'two' );
is_deeply ( [ $list->getSelected ], [ 'one', 'two' ], 'getSelected returns selected texts' );
is ( $list->getSelected, 'one', 'getSelected returns the first text in scalar context' );
is ( $list->get ('two'), 'two', 'get returns an entry text' );
$list->clipboardCopy;
like ( $list->clipboardGet, qr/one.*two/s, 'clipboardCopy stores selected texts' );

$list->clipboardCut;
ok ( !$list->infoExists ('one'),  'clipboardCut removes the first selected entry' );
ok ( $list->infoExists ('three'), 'clipboardCut keeps unselected entries' );

$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
ok ( $list->infoExists ('alpha'), 'clipboardPaste creates the first entry' );
ok ( $list->infoExists ('beta'),  'clipboardPaste creates subsequent entries' );

my $canvas = $list->Subwidget ('canvas');
$list->selection       ( 'set', 'three' );
$canvas->eventGenerate ('<<Copy>>');
like ( $list->clipboardGet, qr/three/, 'canvas <<Copy>> invokes clipboardCopy' );
$canvas->eventGenerate ('<<Cut>>');
ok ( !$list->infoExists ('three'), 'canvas <<Cut>> invokes clipboardCut' );

$canvas->eventGenerate ('<<SelectAll>>');
is ( scalar( @{ [ $list->infoSelection ] } ), 2, 'canvas <<SelectAll>> selects entries' );
$canvas->eventGenerate ('<<Clear>>');
is ( scalar( @{ [ $list->infoSelection ] } ), 0, 'canvas <<Clear>> deletes selection' );

$mw->destroy;
done_testing ();
