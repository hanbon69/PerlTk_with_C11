use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $tiler = $mw->Tiler ( -rows => 2, -columns => 2 );
isa_ok ( $tiler, 'Tk86::Tiler' );
is     ( Tk86::Tiler->ClassInit ($mw), 'Tk86::Tiler', 'Tiler ClassInit returns the class' );
is     ( $tiler->FocusIn,              $tiler,        'Tiler FocusIn returns the tiler' );
ok     ( length( Tk86::invoke ( 'bind', 'Tk86::Tiler', '<Configure>' ) ),
    'Tiler ClassInit binds Configure' );
ok ( length( Tk86::invoke ( 'bind', 'Tk86::Tiler', '<Next>' ) ),
    'Tiler ClassInit binds Next paging' );

my @labels = map { $tiler->Label ( -text => "item $_" ) } 1 .. 6;
$tiler->Manage (@labels);
is ( $labels[0]->manager, 'grid', 'first cell is managed' );
is ( $labels[3]->manager, 'grid', 'last visible cell is managed' );
is ( $labels[4]->manager, '',     'overflow cell is hidden' );

my %info = $labels[3]->gridInfo;
is ( $info{-row},    1, 'grid row is calculated' );
is ( $info{-column}, 1, 'grid column is calculated' );

$tiler->moveto (1);
is ( $labels[0]->manager, '',     'moveto hides earlier rows' );
is ( $labels[5]->manager, 'grid', 'moveto exposes later rows' );
my ( $top, $bottom ) = $tiler->yview;
cmp_ok ( $top,    '>=', 0, 'yview top is in range' );
cmp_ok ( $bottom, '<=', 1, 'yview bottom is in range' );

$tiler->moveto (0);
is ( $labels[0]->manager, 'grid', 'moveto can return to the first row' );

is ( Tk86::invoke ( 'grid', 'rowconfigure', $tiler->PathName, 0, '-weight' ),
    1, 'first tiler row has weight' );
is ( Tk86::invoke ( 'grid', 'columnconfigure', $tiler->PathName, 1, '-weight' ),
    1, 'tiler columns have weight' );
$tiler->rows (1);
is ( Tk86::invoke ( 'grid', 'rowconfigure', $tiler->PathName, 0, '-weight' ),
    1, 'shrunk tiler keeps first row weight' );
is ( Tk86::invoke ( 'grid', 'rowconfigure', $tiler->PathName, 1, '-weight' ),
    0, 'shrunk tiler clears removed row weight' );
$tiler->columns (3);
is ( Tk86::invoke ( 'grid', 'columnconfigure', $tiler->PathName, 2, '-weight' ),
    1, 'grown tiler adds column weight' );

my $scrolled = $mw->ScrlTiler ( -rows => 2, -columns => 2, -scrollbars => 'e' );
isa_ok ( $scrolled, 'Tk86::Scrolled', 'ScrlTiler returns a Scrolled container' );
isa_ok ( $scrolled->Subwidget ('scrolled'), 'Tk86::Tiler', 'ScrlTiler wraps a Tiler' );
$scrolled->destroy;

my $t2 = $mw->Tiler ( -rows => 1, -columns => 2 );
is ( $t2->cget ('-rows'),    1, 'cget rows' );
is ( $t2->cget ('-columns'), 2, 'cget columns' );
$t2->configure ( -columns => 3 );
is ( $t2->columns,           3, 'configure updates columns' );
is ( $t2->cget ('-columns'), 3, 'cget reflects configured columns' );

my @cells = map { $t2->Label ( -text => "cell $_" ) } 1 .. 3;
$t2->ManageGeometry ( $cells[0] );
is ( $cells[0]->manager, 'grid', 'ManageGeometry manages a widget' );
$t2->ManageGeometry ( $cells[0] );
is ( scalar @{ $t2->{_slaves} }, 1, 'ManageGeometry ignores duplicates' );
$t2->ManageGeometry ( $cells[1] );
is ( scalar @{ $t2->{_slaves} }, 2, 'ManageGeometry appends widgets' );
$t2->Forget ( $cells[0] );
is ( $cells[0]->manager,                      '',  'Forget removes a widget' );
is ( scalar @{ $t2->{_slaves} },              1,   'Forget updates the slave list' );
is ( $t2->SlaveGeometryRequest ( $cells[1] ), $t2, 'SlaveGeometryRequest re-lays out the tiler' );

my ( $ys_first, $ys_last );
$t2->configure (
    -yscrollcommand => sub {
        ( $ys_first, $ys_last ) = @_;
        return;
    }
);
$t2->ManageGeometry ( $cells[2] );
ok     ( defined($ys_first) && defined($ys_last), 'yscrollcommand receives yview fractions' );
cmp_ok ( $ys_first, '>=', 0, 'yscrollcommand first fraction is in range' );
cmp_ok ( $ys_last,  '<=', 1, 'yscrollcommand last fraction is in range' );

$t2->configure ( -propagate => 0 );
is ( Tk86::invoke ( 'grid', 'propagate', $t2->PathName ),
    0, 'propagate 0 disables grid propagation' );
$t2->configure ( -propagate => 1 );
is ( Tk86::invoke ( 'grid', 'propagate', $t2->PathName ),
    1, 'propagate 1 enables grid propagation' );

$mw->destroy;
done_testing ();
