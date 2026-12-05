use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk::Tk86::MainWindow->new;
my $menu    = $mw->Menu;
my $submenu = $mw->Menu;
my $image   = $mw->Photo ( -width => 10, -height => 10 );
my $check   = 0;
my $radio   = 'a';
my $hits    = 0;

$menu->command (
    -label    => 'Command',
    -image    => $image,
    -compound => 'left',
    -command  => sub { $hits++ },
);
$menu->checkbutton (
    -label    => 'Check',
    -variable => \$check,
    -onvalue  => 1,
    -offvalue => 0,
);
$menu->radiobutton (
    -label    => 'Radio',
    -variable => \$radio,
    -value    => 'b',
);
$menu->cascade (
    -label => 'Cascade',
    -menu  => $submenu,
);
$menu->separator;

my $clone = $menu->clone;
is ( $clone->entrycget ( 0, '-label' ),    'Command',    'clone copies label' );
is ( $clone->entrycget ( 0, '-image' ),    $image->Name, 'clone copies image' );
is ( $clone->entrycget ( 0, '-compound' ), 'left',       'clone copies compound' );
is ( $clone->entrycget ( 1, '-label' ),    'Check',      'clone copies checkbutton' );
is (
    refaddr ( $clone->entrycget ( 1, '-variable' ) ),
    refaddr ( \$check ),
    'clone shares the checkbutton variable'
);
is (
    refaddr ( $clone->entrycget ( 2, '-variable' ) ),
    refaddr ( \$radio ),
    'clone shares the radiobutton variable'
);
is ( $clone->entrycget ( 3, '-menu' ), $submenu->PathName, 'clone copies the submenu path' );

$clone->invoke (0);
is ( $hits, 1, 'clone command shares the original callback' );

$clone->invoke (1);
is ( $check, 1, 'clone checkbutton writes the shared variable' );
$clone->invoke (2);
is ( $radio, 'b', 'clone radiobutton writes the shared variable' );

my $other_check = '';
$menu->entryconfigure ( 2, -variable => \$other_check );
is (
    refaddr ( $menu->entrycget ( 2, '-variable' ) ),
    refaddr ( \$other_check ),
    'entryconfigure switches the variable'
);
is (
    refaddr ( $clone->entrycget ( 1, '-variable' ) ),
    refaddr ( \$check ),
    'clone keeps its previous variable'
);

is ( $menu->insert ( 1, 'command', -label => 'Inserted' ), 1, 'insert returns the numeric index' );
is ( $menu->entrycget ( 2, '-label' ), 'Command',             'insert shifts menu entries' );
is (
    refaddr ( $menu->entrycget ( 3, '-variable' ) ),
    refaddr ( \$other_check ),
    'insert shifts variable metadata'
);

$mw->destroy;
ok ( !defined( tied($check) ), 'menu destroy releases the original variable' );
done_testing;
