use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk86::MainWindow->new;
my $balloon = $mw->Balloon;
my $client  = $mw->Toplevel;
$client->overrideredirect (1);
my $screen_width  = $mw->screenwidth;
my $screen_height = $mw->screenheight;
$client->geometry ( '+' . ( $screen_width - 20 ) . '+' . ( $screen_height - 20 ) );
$client->update;

my $message = 'A wide balloon hint message that must be kept on screen';
$balloon->attach ( $client, -msg => $message );
$balloon->{_client} = $client;
$balloon->show;
$mw->updateIdletasks;

my $geometry = $balloon->geometry;
my ( $width, $height, $x, $y ) = $geometry =~ /^(\d+)x(\d+)\+(-?\d+)\+(-?\d+)$/;
ok     ( defined $x, "balloon geometry is readable ($geometry)" );
cmp_ok ( $x + $width,  '<=', $screen_width,  'balloon stays inside the screen width' );
cmp_ok ( $y,           '>=', 0,              'balloon y coordinate is not negative' );
cmp_ok ( $y + $height, '<=', $screen_height, 'balloon stays inside the screen height' );

$balloon->hide;
is ( $balloon->state, 'withdrawn', 'hide withdraws the balloon' );

$mw->destroy;
done_testing ();
