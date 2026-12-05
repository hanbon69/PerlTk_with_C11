use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $style = $mw->ItemStyle ( 'text', -anchor => 'nw', -foreground => 'red' );
isa_ok ( $style, 'Tk::Tk86::ItemStyle' );
is     ( $style->type,             'text', 'ItemStyle type' );
is     ( $style->cget ('-anchor'), 'nw',   'ItemStyle cget' );
$style->configure ( -foreground => 'blue' );
is ( $style->configure ('-foreground'), 'blue', 'ItemStyle configure query' );

my $list = $mw->HList;
$list->add          ( 'one', -text => 'one' );
$list->headerCreate ( 0, -style => $style );
my $error = eval { $list->headerCreate ( 1, -style => 'missing' ); 1 };
ok   ( !$error, 'invalid style string is rejected' );
like ( $@, qr{Display style "missing" not found}, 'invalid style message' );

$mw->destroy;
done_testing ();
