use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new;
my $le = $mw->LabEntry ( -label => 'Name', -width => 20 );
isa_ok ( $le,                      'Tk::Tk86::LabEntry' );
isa_ok ( $le->Subwidget ('entry'), 'Tk::Tk86::Entry', 'entry subwidget' );
isa_ok ( $le->Subwidget ('label'), 'Tk::Tk86::Label', 'label subwidget' );
is     ( $le->cget ('-label'), 'Name', 'label option' );
$le->Insert ( 'end', 'value' );
is ( $le->Get, 'value', 'entry methods are delegated' );

$le->configure ( -label => 'Changed', -width => 30 );
is ( $le->cget ('-label'), 'Changed', 'configure updates the label' );
is ( $le->cget ('-width'), 30,        'configure updates the entry' );
$le->label ('Again');
is ( $le->label, 'Again', 'label method updates the label' );

my $text     = 'Variable';
my $variable = $mw->LabEntry ( -labelVariable => \$text );
is ( $variable->Subwidget ('label')->cget ('-textvariable'),
    \$text, 'labelVariable retains the Perl reference' );

my $scrolled = $mw->LabEntry ( -label => 'Scroll', -scrollbars => 's' );
isa_ok ( $scrolled->Subwidget ('xscrollbar'), 'Tk::Tk86::Scrollbar', 'LabEntry scrollbars' );
$mw->update;

$mw->destroy;
done_testing ();
