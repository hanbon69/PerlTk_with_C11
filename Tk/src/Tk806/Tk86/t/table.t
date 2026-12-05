use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $table = $mw->Table (
    -rows         => 10,
    -columns      => 10,
    -scrollbars   => 'se',
    -fixedrows    => 1,
    -fixedcolumns => 1,
);
isa_ok ( $table, 'Tk::Tk86::Table' );
$table->pack ( -fill => 'both', -expand => 1 );

my $label = $table->put ( 0, 0, 'Simple Label' );
isa_ok ( $label, 'Tk::Tk86::Label' );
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
isa_ok ( $table->Subwidget ('xscrollbar'), 'Tk::Tk86::Scrollbar', 'x scrollbar created' );
isa_ok ( $table->Subwidget ('yscrollbar'), 'Tk::Tk86::Scrollbar', 'y scrollbar created' );

my $second = $table->Button ( -text => 'Second' );
$table->put ( 0, 1, $second );
ok ( $second->Exists, 'cell widget exists before clear' );
$table->clear;
ok ( !$second->Exists, 'clear destroys cell widgets' );
is ( $table->totalRows, 0, 'clear resets rows' );

is     ( $table->cget ('-rows'),         10, 'rows option' );
is     ( $table->cget ('-columns'),      10, 'columns option' );
is     ( $table->cget ('-fixedrows'),    1,  'fixedrows option' );
is     ( $table->cget ('-fixedcolumns'), 1,  'fixedcolumns option' );
isa_ok ( $table->Subwidget ('canvas'), 'Tk::Tk86::Canvas', 'canvas viewport' );

my $scroll = $mw->Table (
    -rows       => 20,
    -columns    => 20,
    -scrollbars => 'se',
)->pack ( -fill => 'both', -expand => 1 );
for my $row ( 0 .. 19 ) {
    for my $column ( 0 .. 9 ) {
        $scroll->put ( $row, $column, "r${row}c${column}" );
    }
}
$mw->update;
my $canvas = $scroll->Subwidget ('canvas');
my @region = Tk::Tk86::splitList ( $canvas->cget ('-scrollregion') );
cmp_ok ( $region[2], '>', $canvas->Width,  'scrollregion is wider than the viewport' );
cmp_ok ( $region[3], '>', $canvas->Height, 'scrollregion is taller than the viewport' );

my ( $x0,  $y0 )  = Tk::Tk86::splitList ( $canvas->xview );
my ( $xd0, $yd0 ) = Tk::Tk86::splitList ( $canvas->yview );
$scroll->see ( 19, 9 );
my ( $x1,  $y1 )  = Tk::Tk86::splitList ( $canvas->xview );
my ( $xd1, $yd1 ) = Tk::Tk86::splitList ( $canvas->yview );
cmp_ok ( $x1,  '>', $x0,  'see scrolls horizontally' );
cmp_ok ( $yd1, '>', $yd0, 'see scrolls vertically' );
$scroll->see ( 0, 0 );
my ( $x2,  $y2 )  = Tk::Tk86::splitList ( $canvas->xview );
my ( $xd2, $yd2 ) = Tk::Tk86::splitList ( $canvas->yview );
cmp_ok ( $x2,  '<=', $x1,  'see returns to the left edge' );
cmp_ok ( $yd2, '<=', $yd1, 'see returns to the top edge' );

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

$mw->destroy;
done_testing ();
