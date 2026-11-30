use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $value = 0;
my $bar   = $mw->ProgressBar (
    -bd       => 3,
    -relief   => 'raised',
    -fg       => 'blue',
    -variable => \$value,
)->pack;
isa_ok ( $bar, 'Tk::Tk86::ProgressBar' );
ok     ( defined( tied($value) ), 'variable is tied' );
is     ( $bar->cget ('-from'), 0,   'from option' );
is     ( $bar->cget ('-to'),   100, 'to option' );

$value = 23;
is ( $bar->cget ('-value'), 23, 'cget follows the variable' );
is ( $bar->value,           23, 'value follows the variable' );

$bar->configure ( -colors => [ 0, 'red' ], -length => 100 );
$mw->update;
my $width1 = $bar->Width;
$bar->configure ( -length => 200 );
$mw->update;
cmp_ok ( $bar->Width, '>', $width1, 'length changes the widget width' );

my $percent;
my $bar2 = $mw->ProgressBar (
    -width    => 20,
    -length   => 200,
    -anchor   => 's',
    -from     => 0,
    -to       => 100,
    -blocks   => 10,
    -colors   => [ 0, 'green', 50, 'yellow', 80, 'red' ],
    -variable => \$percent,
);
$bar2->value (50);
is ( $percent, 50, 'value writes the linked variable' );

$bar->destroy;
ok ( !defined( tied($value) ), 'destroy releases the variable' );
$mw->destroy;
done_testing ();
