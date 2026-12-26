use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $grid = $mw->TixGrid;
$grid->pack ( -fill => 'both', -expand => 1 );
$grid->set  ( 0, 0, -text => 'source' );
$grid->set  ( 1, 1, -text => 'target' );
$mw->update;

$grid->dragsiteSet ( 0, 0 );
is_deeply ( [ $grid->dragsite ('get') ], [ 0, 0 ], 'dragsiteSet sets the source site' );
$grid->dropsiteSet ( 1, 1 );
is_deeply ( [ $grid->dropsite ('get') ], [ 1, 1 ], 'dropsiteSet sets the target site' );
$grid->dragsiteClear;
is_deeply ( [ $grid->dragsite ('get') ], [ -1, -1 ], 'dragsiteClear clears the source site' );
$grid->dropsiteClear;
is_deeply ( [ $grid->dropsite ('get') ], [ -1, -1 ], 'dropsiteClear clears the target site' );

my @drag;
my @drop;
$grid->configure (
    -dragcommand => sub { @drag = @_ },
    -dropcommand => sub { @drop = @_ },
);
my $canvas = $grid->Subwidget ('canvas');
my $sx     = 40 - $canvas->canvasx (0);
my $sy     = 10 - $canvas->canvasy (0);
my $tx     = 120 - $canvas->canvasx (0);
my $ty     = 30 - $canvas->canvasy (0);
$grid->_button_press ( $sx, $sy );
is ( Tk86::invoke ( 'selection', 'own', '-selection', 'PRIMARY' ),
    $grid->PathName, 'drag start owns the PRIMARY selection' );
is ( $grid->SelectionGet ( '-selection', 'PRIMARY' ),
    'source', 'drag start exports the source cell' );
$grid->_drag_motion  ( $tx, $ty );
$grid->_drag_release ( $tx, $ty );
$mw->update;

is_deeply ( \@drag, [ $grid, 0, 0, 1, 1 ], '-dragcommand alias drives drag callbacks' );
is_deeply ( \@drop, [ $grid, 0, 0, 1, 1 ], '-dropcommand alias drives drop callbacks' );
is        ( $grid->get ( 1, 1, '-text' ), 'target', 'external drag does not alter target cell' );

$grid->clipboardSet ( '--', 'pasted' );
is ( $grid->PasteCell ( 2, 2 ),    'pasted', 'PasteCell writes clipboard text' );
is ( $grid->get ( 2, 2, '-text' ), 'pasted', 'PasteCell creates the target cell' );
is ( $grid->CopyCell ( 2, 2 ),     'pasted', 'CopyCell returns the cell text' );
is ( $grid->clipboardGet,          'pasted', 'CopyCell updates the clipboard' );
is ( $grid->CutCell ( 2, 2 ),      'pasted', 'CutCell returns the cut text' );
ok ( !defined $grid->get ( 2, 2, '-text' ), 'CutCell removes the cell' );

$grid->clipboardSet ( '--', 'virtual' );
$grid->set          ( 3, 3, -text => 'old' );
$grid->{_dropsite} = [ 3, 3 ];
$canvas->eventGenerate ('<<Paste>>');
is ( $grid->get ( 3, 3, '-text' ), 'virtual', 'canvas <<Paste>> invokes PasteCell' );
$canvas->eventGenerate ('<<Copy>>');
is ( $grid->clipboardGet, 'virtual', 'canvas <<Copy>> invokes CopyCell' );

is ( $grid->SelectionOwnCell ( 0, 0 ), 'source', 'SelectionOwnCell exports cell text' );
is ( Tk86::invoke ( 'selection', 'own', '-selection', 'PRIMARY' ),
    $grid->PathName, 'TixGrid owns the PRIMARY selection' );
is ( $grid->SelectionGet ( '-selection', 'PRIMARY' ),
    'source', 'PRIMARY selection returns the cell text' );
$grid->SelectionClear ('PRIMARY');
is (
    Tk86::invoke ( 'selection', 'own', '-selection', 'PRIMARY' ),
    '',
    'SelectionClear releases PRIMARY ownership'
);

my $source = $mw->Label ( -text => 'external' );
$source->SelectionHandle ( 'PRIMARY', 'STRING', sub { return 'external-drop' } );
$source->SelectionOwn    ('PRIMARY');
is ( $grid->PasteSelection ( 2, 2 ), 'external-drop',
    'PasteSelection reads the PRIMARY selection' );
is ( $grid->get ( 2, 2, '-text' ),
    'external-drop', 'PasteSelection writes the PRIMARY text to the cell' );
$source->SelectionClear ('PRIMARY');
is ( $grid->DropSelection ( 3, 3, 'explicit-drop' ),
    'explicit-drop', 'DropSelection accepts explicit text' );
is ( $grid->get ( 3, 3, '-text' ), 'explicit-drop', 'DropSelection writes the dropped text' );

$mw->destroy;
done_testing ();
