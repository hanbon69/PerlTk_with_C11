use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TextList;
$list->pack;
$list->insert ( 'end', 'one', 'two', 'three' );
$mw->update;

$list->selectAll;
is_deeply ( [ $list->getSelected ], [ 'one', 'two', 'three' ], 'selectAll selects all lines' );
$list->unselectAll;
is_deeply ( [ $list->getSelected ], [], 'unselectAll clears selection' );

$list->selection ( 'set', 0, 1 );
is_deeply ( [ $list->getSelected ], [ 'one', 'two' ], 'getSelected returns selected lines' );
is        ( $list->getSelected, 'one', 'getSelected returns the first line in scalar context' );
$list->clipboardCopy;
like ( $list->clipboardGet, qr/one.*two/s, 'clipboardCopy stores selected lines' );

$list->clipboardCut;
is ( $list->size,    1,       'clipboardCut removes selected lines' );
is ( $list->get (0), 'three', 'clipboardCut keeps unselected lines' );

$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
is ( $list->get (1), 'alpha', 'clipboardPaste appends the first line' );
is ( $list->get (2), 'beta',  'clipboardPaste appends subsequent lines' );

$mw->destroy;
done_testing ();
