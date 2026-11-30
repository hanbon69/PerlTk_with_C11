use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw          = Tk::Tk86::MainWindow->new;
my $listcmdHits = 0;
my $browseHits  = 0;
my $browseValue;
my $text = '';
my $be   = $mw->BrowseEntry (
    -choices      => [ 'alpha', 'beta', 'gamma' ],
    -textvariable => \$text,
    -listcmd      => sub { $listcmdHits++ },
    -browsecmd    => sub { $browseHits++; $browseValue = $_[1] },
);
isa_ok ( $be,                         'Tk::Tk86::BrowseEntry' );
isa_ok ( $be->Subwidget ('entry'),    'Tk::Tk86::LabEntry', 'entry subwidget' );
isa_ok ( $be->Subwidget ('arrow'),    'Tk::Tk86::Button',   'arrow subwidget' );
isa_ok ( $be->Subwidget ('slistbox'), 'Tk::Tk86::Scrolled', 'scrolled listbox subwidget' );
isa_ok ( $be->Subwidget ('slistbox')->Subwidget ('listbox'),
    'Tk::Tk86::Listbox', 'inner listbox subwidget' );
is ( $be->size, 3, 'choices initialize the listbox' );
my @first = $be->get (0);
is ( $first[0], 'alpha', 'listbox get delegates' );

$be->insert ( 'end', 'delta' );
is ( $be->size, 4, 'insert adds a choice' );
$be->BtnDown;
is ( $listcmdHits,      1,      'listcmd runs when the popup opens' );
is ( $be->LbChoose (1), 'beta', 'LbChoose returns the selected value' );
is ( $text,             'beta', 'selection updates the textvariable' );
is ( $browseHits,       1,      'browsecmd runs on selection' );
is ( $browseValue,      'beta', 'browsecmd receives the selected value' );

$be->configure ( -state => 'disabled' );
is ( $be->state, 'disabled', 'state can be configured' );
$be->configure ( -choices => [ 'one', 'two' ] );
is ( $be->size, 2, 'choices can be replaced' );

$mw->update;
$mw->destroy;
done_testing ();
