use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $text = $mw->Text;
$text->pack;
$mw->update;

my $find = $text->FindPopUp;
isa_ok ( $find, 'Tk86::Toplevel', 'FindPopUp creates a toplevel' );
is     ( $find->wmTitle, 'Find', 'FindPopUp sets its title' );
$find->destroy;

my $replace = $text->FindAndReplacePopUp;
isa_ok ( $replace, 'Tk86::Toplevel', 'FindAndReplacePopUp creates a toplevel' );
is     ( $replace->wmTitle, 'Find and Replace', 'FindAndReplacePopUp sets its title' );
$replace->destroy;

my $again = $text->FindPopUp;
isa_ok ( $again, 'Tk86::Toplevel', 'popup can be recreated' );
$again->destroy;

$mw->destroy;
done_testing ();
