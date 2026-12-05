use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw     = Tk::Tk86::MainWindow->new;
my $value  = 'A';
my $widget = $mw->LabRadiobutton (
    -radiobuttons => [ 'A', 'B', 'C' ],
    -variable     => \$value,
);
isa_ok ( $widget,                  'Tk::Tk86::LabRadiobutton' );
isa_ok ( $widget->Subwidget ('A'), 'Tk::Tk86::Radiobutton', 'first radiobutton' );
isa_ok ( $widget->Subwidget ('C'), 'Tk::Tk86::Radiobutton', 'last radiobutton' );
my @buttons = $widget->buttons;
is ( scalar(@buttons),            3,       'all radiobuttons are exposed' );
is ( $widget->cget ('-variable'), \$value, 'variable retains its Perl reference' );

$widget->Subwidget ('B')->invoke;
is ( $value, 'B', 'invoking a child updates the variable' );
$widget->configure ( -state => 'disabled' );
is ( $widget->Subwidget ('C')->cget ('-state'), 'disabled', 'configure delegates to children' );

$mw->update;
$mw->destroy;
done_testing ();
