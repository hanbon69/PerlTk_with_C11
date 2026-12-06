use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $tiler = $mw->Tiler ( -rows => 2, -columns => 2 );
isa_ok ( $tiler, 'Tk86::Tiler' );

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

$mw->destroy;
done_testing ();
