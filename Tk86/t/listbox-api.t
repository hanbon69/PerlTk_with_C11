use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->Listbox ( -selectmode => 'extended' );
$list->pack;
$mw->update;

$list->SetList ( 'one', 'two', 'three' );
is ( $list->size,    3,     'SetList replaces contents' );
is ( $list->get (0), 'one', 'SetList inserts items' );

$list->selectAll;
is_deeply ( [ $list->getSelected ], [ 'one', 'two', 'three' ], 'selectAll selects every item' );
$list->unselectAll;
my @none = $list->curselection;
is ( scalar(@none), 0, 'unselectAll clears the selection' );

$list->selectionSet ( 0, 1 );
is_deeply ( [ $list->getSelected ], [ 'one', 'two' ], 'getSelected returns selected items' );
is        ( $list->getSelected, 'one', 'getSelected returns the first item in scalar context' );
$list->deleteSelected;
is ( $list->get (0), 'three', 'deleteSelected removes selected items' );

$list->activate     (0);
$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
is ( $list->get (0), 'alpha', 'clipboardPaste inserts the first clipboard line' );
is ( $list->get (1), 'beta',  'clipboardPaste inserts subsequent clipboard lines' );

$list->selectionSet ( 0, 1 );
$list->clipboardCopy;
like ( $list->clipboardGet, qr/alpha/, 'clipboardCopy captures selected items' );
$list->clipboardCut;
is ( $list->size, 1, 'clipboardCut removes selected items' );

$list->SetList       ( 'x', 'y' );
$list->selectionSet  (0);
$list->eventGenerate ('<<Cut>>');
is ( $list->get (0), 'y', '<<Cut>> removes the selected listbox item' );
$list->eventGenerate ('<<Paste>>');
ok ( $list->size >= 2, '<<Paste>> inserts clipboard items' );
$list->selectionSet  ( 0, 'end' );
$list->eventGenerate ('<<Clear>>');
is ( $list->size, 0, '<<Clear>> removes selected listbox items' );

my $balloon = $mw->Balloon;
$list->SetList ( 'zero', 'one', 'two' );
$mw->update;
$balloon->attach (
    $list,
    -balloonmsg => [ 'zero hint', 'one hint', 'two hint' ],
    -statusmsg  => [ 's0',        's1',       's2' ],
);
my @balloon_bbox = Tk86::splitList ( $list->bbox (1) );
my $balloon_x    = ( $balloon_bbox[0] // 0 ) + 2;
my $balloon_y    = ( $balloon_bbox[1] // 20 ) + 2;
is ( $list->BalloonInfo ( $balloon, $balloon_x, $balloon_y, '-balloonmsg' ),
    'one hint', 'Listbox BalloonInfo returns the item balloon message' );
is ( $list->BalloonInfo ( $balloon, $balloon_x, $balloon_y, '-statusmsg' ),
    's1', 'Listbox BalloonInfo indexes status arrays' );
is ( $list->BalloonInfo ( $balloon, $balloon_x, $balloon_y, '-missing' ),
    undef, 'Listbox BalloonInfo ignores unknown options' );

$mw->destroy;
done_testing ();
