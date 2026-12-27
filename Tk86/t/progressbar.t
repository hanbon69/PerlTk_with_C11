use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $value = 0;
my $bar   = $mw->ProgressBar (
    -bd       => 3,
    -relief   => 'raised',
    -fg       => 'blue',
    -variable => \$value,
)->pack;
isa_ok ( $bar, 'Tk86::ProgressBar' );
ok     ( defined( tied($value) ), 'variable is tied' );
is     ( $bar->cget ('-from'), 0,   'from option' );
is     ( $bar->cget ('-to'),   100, 'to option' );

$value = 23;
is ( $bar->cget ('-value'), 23, 'cget follows the variable' );
is ( $bar->value,           23, 'value follows the variable' );

$bar->configure ( -colors => [ 0, 'red' ], -length => 100 );
$mw->update;
my $width1 = $bar->ReqWidth;
$bar->configure ( -length => 200 );
$mw->update;
cmp_ok ( $bar->ReqWidth, '>', $width1, 'length changes the widget width' );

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

my $blocked_value = 0;
my $blocks_bar    = $mw->ProgressBar (
    -width    => 20,
    -length   => 200,
    -blocks   => 10,
    -gap      => 2,
    -from     => 0,
    -to       => 100,
    -variable => \$blocked_value,
)->pack;
$mw->update;
$blocks_bar->value (23);
my @items_23 = Tk86::splitList ( $blocks_bar->find ('all') );
is ( scalar @items_23, 4, '23 percent fills three blocks plus the trough' );
$blocked_value = 80;
my @items_80 = Tk86::splitList ( $blocks_bar->find ('all') );
is ( scalar @items_80,              9,  'variable trace redraws eight filled blocks' );
is ( $blocks_bar->cget ('-blocks'), 10, 'blocks option' );
is ( $blocks_bar->cget ('-gap'),    2,  'gap option' );

my $reverse_value = 0;
my $reverse_bar   = $mw->ProgressBar (
    -width    => 20,
    -length   => 200,
    -anchor   => 'e',
    -blocks   => 2,
    -gap      => 0,
    -from     => 0,
    -to       => 100,
    -variable => \$reverse_value,
)->pack;
$reverse_value = 50;
$mw->update;
my @reverse_items = Tk86::splitList ( $reverse_bar->find ('all') );
my @reverse_box   = Tk86::splitList ( $reverse_bar->bbox ( $reverse_items[-1] ) );
ok ( $reverse_box[2] > 150, 'east anchor fills from the right edge' );

my $resolved_value = 0;
my $resolved_bar   = $mw->ProgressBar (
    -width      => 20,
    -length     => 200,
    -blocks     => 10,
    -gap        => 1,
    -resolution => 10,
    -from       => 0,
    -to         => 100,
    -variable   => \$resolved_value,
)->pack;
$resolved_value = 23;
$mw->update;
my @resolved_items = Tk86::splitList ( $resolved_bar->find ('all') );
is ( scalar @resolved_items,              3,  'resolution rounds the drawn value' );
is ( $resolved_bar->cget ('-resolution'), 10, 'resolution option' );

cmp_ok ( $mw->pixels ('1i'), '>', 0, 'pixels converts screen units' );
my $unit_bar = $mw->ProgressBar ( -length => '1i', -width => 0 )->pack;
$mw->update;
cmp_ok ( $unit_bar->ReqWidth,  '>=', 90, 'length screen units size the bar' );
cmp_ok ( $unit_bar->ReqHeight, '>=', 10, 'zero width falls back to a usable thickness' );
my $auto_bar = $mw->ProgressBar ( -length => 0, -width => 0, -from => 0, -to => 50 )->pack;
$mw->update;
cmp_ok ( $auto_bar->ReqWidth,  '>',  50, 'zero length falls back to the value range' );
cmp_ok ( $auto_bar->ReqHeight, '>=', 10, 'zero width auto-sizes the thickness' );
$unit_bar->destroy;
$auto_bar->destroy;

my $api_bar = $mw->ProgressBar ( -from => 0, -to => 100, -value => 15 )->pack;
$mw->update;
is ( $api_bar->anchor ('n'),     'w', 'anchor returns the previous anchor' );
is ( $api_bar->cget ('-anchor'), 'n', 'anchor configures the bar' );
is ( $api_bar->anchor ('s'),     'n', 'anchor returns the updated anchor' );
my $bad_anchor = eval { $api_bar->anchor ('x'); 1 };
ok ( !$bad_anchor, 'anchor rejects an invalid position' );
my $api_value = 30;
my $old_value = $api_bar->variable ( \$api_value );
is ( $old_value, undef, 'variable returns undef when no previous variable existed' );
is ( $api_value, undef, 'variable clears the new variable when swapping from no variable' );
$api_bar->value (40);
is ( $api_value, '40', 'value updates the configured variable' );
$api_bar->destroy;

$blocks_bar->destroy;
$reverse_bar->destroy;
$resolved_bar->destroy;
$bar->destroy;
ok ( !defined( tied($value) ), 'destroy releases the variable' );
$mw->destroy;
done_testing ();
