use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $lab = $mw->LabFrame ( -label => 'Group' );
isa_ok ( $lab,                      'Tk86::LabFrame' );
isa_ok ( $lab->Subwidget ('frame'), 'Tk86::Frame', 'inner frame' );
isa_ok ( $lab->Subwidget ('label'), 'Tk86::Label', 'label widget' );
is     ( $lab->cget ('-label'), 'Group',     'label option' );
is     ( $lab->labelside,       'acrosstop', 'default label side' );

my $child = $lab->Label ( -text => 'Inside' )->pack;
is ( $child->Parent, $lab->Subwidget ('frame'), 'child widgets use the inner frame' );
$lab->configure ( -label => 'Changed', -labelside => 'top' );
is ( $lab->cget ('-label'), 'Changed', 'configure updates the label' );
is ( $lab->labelside,       'top',     'configure updates label side' );
$lab->label ('Again');
is ( $lab->label, 'Again', 'label method updates the label' );

isa_ok ( $lab->Subwidget ('pad'), 'Tk86::Frame', 'pad widget' );
$lab->labelside ('acrosstop');
is ( $lab->Subwidget ('label')->manager,  'place', 'acrosstop places the label' );
is ( $lab->Subwidget ('border')->manager, 'place', 'acrosstop places the border' );
is ( $lab->Subwidget ('pad')->manager,    'place', 'acrosstop places the pad' );
is ( $lab->Subwidget ('frame')->manager,  'place', 'acrosstop places the content frame' );

$lab->configure ( -font => '-family Courier' );
is (
    $lab->cget ('-font'),
    $lab->Subwidget ('label')->cget ('-font'),
    'font option reaches the label'
);
$lab->configure ( -foreground => 'red' );
is ( $lab->cget ('-foreground'), 'red', 'foreground option reaches the label' );
$lab->configure ( -borderwidth => 4, -relief => 'flat' );
is ( $lab->Subwidget ('border')->cget ('-bd'),     4,      'borderwidth reaches the border' );
is ( $lab->Subwidget ('border')->cget ('-relief'), 'flat', 'relief reaches the border' );
$lab->configure ( -background => '#123456' );
is ( $lab->Subwidget ('label')->cget ('-background'), '#123456', 'background reaches the label' );

$lab->labelside ('left');
is ( $lab->Subwidget ('label')->manager,  'pack', 'left side packs the label' );
is ( $lab->Subwidget ('border')->manager, 'pack', 'left side packs the border' );
is ( $lab->Subwidget ('frame')->manager,  'pack', 'left side packs the frame' );
$lab->labelside ('acrosstop');
is ( $lab->Subwidget ('label')->manager, 'place', 'acrosstop restores place layout' );

$mw->update;
$mw->destroy;
done_testing ();
