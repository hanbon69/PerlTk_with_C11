use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $table = $mw->Table (
    -lazycells  => 1,
    -scrollbars => 'se',
);
$table->Subwidget ('canvas')->configure ( -width => 200, -height => 100 );
$table->pack ( -fill => 'both', -expand => 1 );
for my $row ( 0 .. 19 ) {
    for my $column ( 0 .. 9 ) {
        $table->put ( $row, $column, "r${row}c${column}" );
    }
}
$mw->update;
is     ( $table->cget ('-lazycells'), 1, 'lazycells option is exposed' );
cmp_ok ( scalar( $table->visibleCells ), '<', 200, 'lazy table only realizes viewport cells' );

my $far = $table->get ( 19, 9 );
isa_ok ( $far, 'Tk86::Table::Cell', 'lazy cell proxy' );
ok     ( !defined $far->{widget}, 'offscreen lazy cell is not realized' );
is     ( $far->text,           'r19c9', 'proxy keeps the cell text' );
is     ( $far->cget ('-text'), 'r19c9', 'proxy cget realizes the cell' );
ok     ( defined $far->{widget}, 'cget creates the backing widget' );
$table->put ( 19, 9, 'changed' );
is ( $far->text,           'changed', 'updating a proxy changes its value' );
is ( $far->cget ('-text'), 'changed', 'updating a realized proxy updates the label' );

$table->see ( 19, 9 );
$mw->update;
ok ( defined $far->{widget},                  'scrolling into view realizes the cell' );
ok ( !defined $table->get ( 0, 0 )->{widget}, 'cells leaving the viewport are unrealized' );
is_deeply (
    [ $table->Posn ( $far->{widget} ) ],
    [ 19, 9 ],
    'Posn finds the realized backing widget'
);

my $near = $table->get ( 0, 0 );
$table->clear;
ok ( $near->{destroyed},       'clear destroys the proxy' );
ok ( !defined $near->{widget}, 'clear does not realize an offscreen proxy' );

$mw->destroy;
done_testing ();
