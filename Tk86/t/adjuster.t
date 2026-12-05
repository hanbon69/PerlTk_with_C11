use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $frame = $mw->Frame;
$frame->pack ( -fill => 'both', -expand => 1 );
my $adjuster = $frame->Adjuster;
isa_ok ( $adjuster, 'Tk::Tk86::Adjuster' );
is     ( $adjuster->side, 'top', 'default adjuster side' );
$adjuster->pack ( -fill => 'x' );
is ( $adjuster->manager, 'pack', 'adjuster can be packed' );

my $top    = $frame->Label ( -text => 'top' );
my $bottom = $frame->Label ( -text => 'bottom' );
$top->packAdjust;
$bottom->pack;
is ( $top->manager,         'pack', 'packAdjust packs the target widget' );
is ( $top->adjuster->slave, $top,   'packAdjust creates an adjuster for the target' );

$mw->update;
$mw->destroy;
done_testing ();
