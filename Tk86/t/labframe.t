use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk::Tk86::MainWindow->new;
my $lab = $mw->LabFrame ( -label => 'Group' );
isa_ok ( $lab,                      'Tk::Tk86::LabFrame' );
isa_ok ( $lab->Subwidget ('frame'), 'Tk::Tk86::Frame', 'inner frame' );
isa_ok ( $lab->Subwidget ('label'), 'Tk::Tk86::Label', 'label widget' );
is     ( $lab->cget ('-label'), 'Group',     'label option' );
is     ( $lab->labelside,       'acrosstop', 'default label side' );

my $child = $lab->Label ( -text => 'Inside' )->pack;
is ( $child->Parent, $lab->Subwidget ('frame'), 'child widgets use the inner frame' );
$lab->configure ( -label => 'Changed', -labelside => 'top' );
is ( $lab->cget ('-label'), 'Changed', 'configure updates the label' );
is ( $lab->labelside,       'top',     'configure updates label side' );
$lab->label ('Again');
is ( $lab->label, 'Again', 'label method updates the label' );

$mw->update;
$mw->destroy;
done_testing ();
