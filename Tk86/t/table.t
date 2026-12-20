use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $table = $mw->Table (
    -rows         => 10,
    -columns      => 10,
    -scrollbars   => 'se',
    -fixedrows    => 1,
    -fixedcolumns => 1,
);
isa_ok ( $table, 'Tk86::Table' );
$table->pack ( -fill => 'both', -expand => 1 );

my $label = $table->put ( 0, 0, 'Simple Label' );
isa_ok ( $label, 'Tk86::Label' );
is     ( $table->get ( 0, 0 )->cget ('-text'), 'Simple Label', 'put/get string cell' );

my $button = $table->Button ( -text => 'Simple Button' );
$table->put ( 1, 1, $button );
is ( $table->get ( 1, 1 ), $button, 'put/get widget cell' );
is ( $table->totalRows,    2,       'totalRows counts occupied rows' );
is ( $table->totalColumns, 2,       'totalColumns counts occupied columns' );
is_deeply ( [ $table->Posn ($button) ], [ 1, 1 ], 'Posn finds a widget cell' );

$table->see ( 0, 0 );
$table->see ($button);
is ( $table->Subwidget ('xscrollbar'), undef, 'scrollbars are lazy' );
$table->update;
isa_ok ( $table->Subwidget ('xscrollbar'), 'Tk86::Scrollbar', 'x scrollbar created' );
isa_ok ( $table->Subwidget ('yscrollbar'), 'Tk86::Scrollbar', 'y scrollbar created' );

my $second = $table->Button ( -text => 'Second' );
$table->put ( 0, 1, $second );
ok ( $second->Exists, 'cell widget exists before clear' );
$table->clear;
ok ( !$second->Exists, 'clear destroys cell widgets' );
is ( $table->totalRows, 0, 'clear resets rows' );

is ( $table->cget ('-rows'),         10, 'rows option' );
is ( $table->cget ('-columns'),      10, 'columns option' );
is ( $table->cget ('-fixedrows'),    1,  'fixedrows option' );
is ( $table->cget ('-fixedcolumns'), 1,  'fixedcolumns option' );
is ( $table->rows,                   10, 'rows getter' );
is ( $table->columns,                10, 'columns getter' );
is ( $table->fixedrows,              1,  'fixedrows getter' );
is ( $table->fixedcolumns,           1,  'fixedcolumns getter' );

my $created = $table->Create ( 2, 2, 'Label', -text => 'created' );
isa_ok ( $created, 'Tk86::Label', 'Create builds a widget cell' );
is     ( $table->get ( 2, 2 ), $created, 'Create stores the widget cell' );

$table->put  ( 5, 0, 'drop-row' );
$table->put  ( 0, 5, 'drop-column' );
$table->rows (5);
is ( $table->totalRows,    3,     'rows shrinks the occupied row range' );
is ( $table->get ( 5, 0 ), undef, 'rows destroys cells outside the range' );
$table->columns (5);
is ( $table->totalColumns, 3,     'columns shrinks the occupied column range' );
is ( $table->get ( 0, 5 ), undef, 'columns destroys cells outside the range' );
$table->fixedrows (2);
is ( $table->fixedrows, 2, 'fixedrows setter stores the value' );
$table->fixedcolumns (2);
is ( $table->fixedcolumns, 2, 'fixedcolumns setter stores the value' );

$table->scrollbars ('s');
$table->update;
isa_ok ( $table->Subwidget ('xscrollbar'),
    'Tk86::Scrollbar', 'scrollbars setter creates the x bar' );
ok ( !defined( $table->Subwidget ('yscrollbar') ), 'scrollbars setter omits the y bar' );
$table->scrollbars ('se');
$table->update;
isa_ok ( $table->Subwidget ('canvas'), 'Tk86::Canvas', 'canvas viewport' );

my $scroll = $mw->Table (
    -rows       => 20,
    -columns    => 20,
    -scrollbars => 'se',
)->pack ( -fill => 'both', -expand => 1 );
for my $row ( 0 .. 19 ) {
    for my $column ( 0 .. 19 ) {
        $scroll->put ( $row, $column, "r${row}c${column}" );
    }
}
$mw->update;
my $canvas = $scroll->Subwidget ('canvas');
my @region = Tk86::splitList ( $canvas->cget ('-scrollregion') );
cmp_ok ( $region[2], '>', $canvas->Width,           'scrollregion is wider than the viewport' );
cmp_ok ( $region[3], '>', $canvas->Height,          'scrollregion is taller than the viewport' );
cmp_ok ( scalar( $scroll->visibleCells ), '<', 200, 'off-viewport table cells are not placed' );

my ( $x0, $x0end ) = $scroll->xview;
my ( $y0, $y0end ) = $scroll->yview;
$scroll->see ( 19, 19 );
my ( $x1, $x1end ) = $scroll->xview;
my ( $y1, $y1end ) = $scroll->yview;
cmp_ok ( $x1, '>', $x0, 'see scrolls horizontally' );
cmp_ok ( $y1, '>', $y0, 'see scrolls vertically' );
$scroll->xview ( 'moveto', 0 );
$scroll->yview ( 'moveto', 0 );
my ( $x2, $x2end ) = $scroll->xview;
my ( $y2, $y2end ) = $scroll->yview;
cmp_ok ( $x2, '<=', $x1, 'xview moveto returns to the left edge' );
cmp_ok ( $y2, '<=', $y1, 'yview moveto returns to the top edge' );

$scroll->configure ( -scrollbars => '' );
ok ( !defined( $scroll->Subwidget ('xscrollbar') ), 'configure removes the x scrollbar' );
ok ( !defined( $scroll->Subwidget ('yscrollbar') ), 'configure removes the y scrollbar' );
$scroll->configure ( -scrollbars => 's' );
$scroll->update;
ok ( defined( $scroll->Subwidget ('xscrollbar') ),  's scrollbar creates only x' );
ok ( !defined( $scroll->Subwidget ('yscrollbar') ), 's scrollbar omits y' );
$scroll->configure ( -scrollbars => 'e' );
$scroll->update;
ok ( !defined( $scroll->Subwidget ('xscrollbar') ), 'e scrollbar omits x' );
ok ( defined( $scroll->Subwidget ('yscrollbar') ),  'e scrollbar creates only y' );

my $plain = $mw->Table ( -scrollbars => '' );
$plain->update;
ok ( !defined( $plain->Subwidget ('xscrollbar') ), 'empty scrollbars create no x bar' );
ok ( !defined( $plain->Subwidget ('yscrollbar') ), 'empty scrollbars create no y bar' );

$scroll->clear;
is ( $scroll->totalRows, 0, 'scroll table clear resets rows' );

my $fixed = $mw->Table (
    -rows         => 20,
    -columns      => 20,
    -scrollbars   => 'se',
    -fixedrows    => 1,
    -fixedcolumns => 1,
);
$fixed->Subwidget ('canvas')->configure ( -width => 300, -height => 150 );
$fixed->pack ( -fill => 'both', -expand => 1 );

for my $row ( 0 .. 19 ) {
    for my $column ( 0 .. 9 ) {
        $fixed->put ( $row, $column, "cell-${row}-${column}-long" );
    }
}
$mw->update;
cmp_ok ( $fixed->{_scroll_x}, '==', 0, 'fixed table starts unscrolled horizontally' );
cmp_ok ( $fixed->{_scroll_y}, '==', 0, 'fixed table starts unscrolled vertically' );
my $corner = $fixed->get ( 0, 0 );
my $top    = $fixed->get ( 0, 5 );
my $left   = $fixed->get ( 5, 0 );
cmp_ok ( $corner->x, '==', 0, 'corner cell starts at the left edge' );
cmp_ok ( $corner->y, '==', 0, 'corner cell starts at the top edge' );

$fixed->see ( 19, 9 );
$mw->update;
cmp_ok ( $fixed->{_scroll_x}, '>',  0, 'fixed table scrolls horizontally' );
cmp_ok ( $fixed->{_scroll_y}, '>',  0, 'fixed table scrolls vertically' );
cmp_ok ( $corner->x,          '==', 0, 'corner cell stays at the left edge' );
cmp_ok ( $corner->y,          '==', 0, 'corner cell stays at the top edge' );
ok     ( $top->manager ne 'place',  'off-viewport fixed-row cell is unmapped' );
ok     ( $left->manager ne 'place', 'off-viewport fixed-column cell is unmapped' );
my $top_visible  = $fixed->get ( 0,  9 );
my $left_visible = $fixed->get ( 19, 0 );
cmp_ok ( $top_visible->y,  '==', 0, 'visible fixed row stays at the top edge' );
cmp_ok ( $left_visible->x, '==', 0, 'visible fixed column stays at the left edge' );
cmp_ok ( scalar( $fixed->visibleCells ),
    '<', 200, 'only viewport cells are placed in the fixed table' );
is ( $fixed->{_top_mask}->manager,  'place', 'fixed row mask is placed' );
is ( $fixed->{_left_mask}->manager, 'place', 'fixed column mask is placed' );

$fixed->xview ( 'moveto', 0 );
$fixed->yview ( 'moveto', 0 );
$mw->update;
cmp_ok ( $fixed->{_scroll_x}, '==', 0, 'xview moveto returns the fixed table left edge' );
cmp_ok ( $fixed->{_scroll_y}, '==', 0, 'yview moveto returns the fixed table top edge' );

is ( Tk86::Table::total ( [ 1, 2, 3 ] ),       6, 'Table total sums the values' );
is ( Tk86::Table::sizeN ( 2, [ 1, 2, 3, 4 ] ), 7, 'Table sizeN finds the largest window sum' );
my $scroll = 0;
Tk86::Table::constrain ( \$scroll, [ 10, 20, 30 ], 35, 0 );
is                     ( $scroll, 0, 'Table constrain keeps the scroll position at the start' );
my $moved_scroll = 1;
Tk86::Table::constrain ( \$moved_scroll, [ 10, 20, 30 ], 100, 0 );
is ( $moved_scroll, 0, 'Table constrain resets the position when everything fits' );

# Geometry manager/Derived compatibility hooks
is ( Tk86::Table::_SlaveSize (),   1,  'Table _SlaveSize constant' );
is ( Tk86::Table::_SlaveChange (), 2,  'Table _SlaveChange constant' );
is ( Tk86::Table::_ViewChange (),  4,  'Table _ViewChange constant' );
is ( Tk86::Table::_ConfigEvent (), 8,  'Table _ConfigEvent constant' );
is ( Tk86::Table::_ScrollBars (),  32, 'Table _ScrollBars constant' );
is ( Tk86::Table::_RowColCount (), 16, 'Table _RowColCount constant' );

my $geom = $mw->Table ( -rows => 3, -columns => 3, -scrollbars => '' );
$geom->pack ( -fill => 'both', -expand => 1 );
is ( scalar( $geom->FocusChildren ),
    undef, 'Table FocusChildren hides children when takefocus is on' );
$geom->configure ( -takefocus => 0 );
ok ( scalar( $geom->FocusChildren ) > 0,
    'Table FocusChildren exposes children when takefocus is off' );

my $gcell = $geom->put ( 0, 0, 'geometry cell' );
ok ( $geom->{LayoutPending} & Tk86::Table::_SlaveChange (),
    'Table put queues a slave-change layout' );
is ( $geom->{Row}[0][0], $gcell, 'Table compatibility Row table tracks the cell' );
is_deeply (
    $geom->{Slave}{ $gcell->PathName },
    [ 0, 0 ],
    'Table compatibility Slave table tracks the widget path'
);
ok (
    defined( $geom->{Width}[0] ) && $geom->{Width}[0] > 0,
    'Table compatibility Width table tracks column width'
);
ok (
    defined( $geom->{Height}[0] ) && $geom->{Height}[0] > 0,
    'Table compatibility Height table tracks row height'
);

$geom->Layout;
is ( $geom->{LayoutPending}, 0, 'Table Layout clears pending flags' );
$geom->QueueLayout ( Tk86::Table::_SlaveSize () );
ok (
    $geom->{LayoutPending} & Tk86::Table::_SlaveSize (),
    'Table QueueLayout records the reason bits'
);
$mw->updateIdletasks;
is ( $geom->{LayoutPending}, 0, 'Table QueueLayout runs Layout on idle' );

$geom->SlaveGeometryRequest ($gcell);
ok (
    $geom->{LayoutPending} & Tk86::Table::_SlaveSize (),
    'Table SlaveGeometryRequest queues a slave-size layout'
);
$mw->updateIdletasks;

my $view_pos = 0;
$geom->_view ( \$view_pos, 10, [ 1, 2, 3, 4 ], 'moveto', 0.5, 'units' );
is ( $view_pos, 2, 'Table _view moveto computes the new offset' );
ok (
    $geom->{LayoutPending} & Tk86::Table::_ViewChange (),
    'Table _view queues a view-change layout'
);
$mw->updateIdletasks;
$geom->_view ( \$view_pos, 10, [ 1, 2, 3, 4 ], 'scroll', 1, 'units' );
is ( $view_pos, 3, 'Table _view scroll advances the offset' );
$mw->updateIdletasks;

$geom->LostSlave ($gcell);
ok ( !defined $geom->get ( 0, 0 ),               'Table LostSlave removes the cell' );
ok ( !exists $geom->{Slave}{ $gcell->PathName }, 'Table LostSlave removes the slave entry' );
ok (
    $geom->{LayoutPending} & Tk86::Table::_SlaveChange (),
    'Table LostSlave queues a slave-change layout'
);
$mw->updateIdletasks;
$geom->_init;
is ( scalar @{ $geom->{Row} }, 0, 'Table _init resets compatibility rows' );
is ( $geom->{LayoutPending},   0, 'Table _init resets layout pending state' );
$geom->destroy;

$mw->destroy;
done_testing ();
