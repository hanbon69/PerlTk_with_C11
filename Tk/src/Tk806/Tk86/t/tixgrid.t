use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $grid = $mw->TixGrid;
isa_ok ( $grid, 'Tk::Tk86::TixGrid' );
isa_ok ( $grid->Subwidget ('canvas'), 'Tk::Tk86::Canvas', 'canvas subwidget' );
is     ( $grid->grid, $grid, 'grid returns the widget' );

$grid->set ( 0, 0, -itemtype => 'text', -text => '(0,0)' );
$grid->set ( 1, 0, -itemtype => 'text', -text => '(1,0)' );
$grid->set ( 0, 1, -itemtype => 'text', -text => '(0,1)' );
is ( $grid->get ( 1, 0, '-text' ),       '(1,0)', 'get text' );
is ( $grid->entrycget ( 0, 1, '-text' ), '(0,1)', 'entrycget text' );
is ( $grid->size ('column'),             2,       'column size' );
is ( $grid->size ('row'),                2,       'row size' );

$grid->configure ( -selectunit => 'column' );
$grid->selection ( 'set', 1, 0 );
ok ( $grid->selection ( 'includes', 1, 0 ), 'column selection includes' );
ok ( $grid->selection ( 'includes', 1, 0, 1, 10 ), 'column range selection' );
$grid->selectionClear ( 1, 0 );
ok ( !$grid->selection ( 'includes', 1, 0 ), 'column selection clear' );

$grid->configure ( -selectunit => 'row' );
$grid->selection ( 'set', 0, 1 );
ok ( $grid->selection ( 'includes', 0, 1, 10, 1 ), 'row range selection' );

$grid->configure ( -selectunit => 'cell' );
$grid->selection ( 'set', 0, 0 );
ok ( $grid->selection ( 'includes', 0, 0 ), 'cell selection includes' );
ok ( !$grid->selection ( 'includes', 1, 1 ), 'cell selection excludes other cell' );

my @nearest = $grid->nearest ( 4, 2 );
is_deeply ( \@nearest, [ 0, 0 ], 'nearest finds populated cell' );
my @none = $grid->nearest ( 4, 200 );
is ( scalar(@none), 0, 'nearest empty outside populated cells' );

my @got = $grid->selection ('get');
is ( scalar(@got), 2, 'selection get returns cell coordinates' );

$grid->delete ( 'row', 0 );
is ( $grid->size ('row'), 2, 'delete row keeps remaining row index' );
$grid->delete ('all');
is ( $grid->size ('column'), 0, 'delete all' );

$mw->destroy;
done_testing ();
