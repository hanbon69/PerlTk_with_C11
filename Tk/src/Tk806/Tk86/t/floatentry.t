use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new;
my $got;
my $entry = $mw->FloatEntry ( -command => sub { $got = $_[1] } );
isa_ok ( $entry, 'Tk::Tk86::FloatEntry' );
$entry->value ('floating');
is ( $entry->get,   'floating', 'value sets entry text' );
is ( $entry->value, 'floating', 'value reads entry text' );
$entry->invoke;
is ( $got, 'floating', 'invoke calls the command callback' );

$entry->post ( 10, 10, 100, 24 );
is ( $entry->manager, 'place', 'post places the entry' );
$entry->unpost;
is ( $entry->manager, '', 'unpost removes the place manager' );

$mw->update;
$mw->destroy;
done_testing ();
