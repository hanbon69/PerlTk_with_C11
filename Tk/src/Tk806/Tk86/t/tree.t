use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $tree = $mw->Tree;
isa_ok ( $tree, 'Tk::Tk86::Tree' );
$tree->add ( 'root',   -text => 'root' );
$tree->add ( 'root.a', -text => 'a' );
$tree->add ( 'root.b', -text => 'b' );
is_deeply ( [ $tree->infoChildren ('root') ], [ 'root.a', 'root.b' ], 'children' );
is ( $tree->info ( 'parent', 'root.a' ), 'root', 'parent' );
is ( $tree->infoExists ('root.a'),       1,      'infoExists' );

$tree->setmode ( 'root', 'close' );
is ( $tree->getmode ('root'),      'close', 'getmode close' );
is ( $tree->infoHidden ('root.a'), 1,       'close hides child' );
ok ( $tree->indicatorExists ('root'), 'close creates indicator' );

$tree->OpenCmd ('root');
is ( $tree->getmode ('root'),      'open', 'OpenCmd sets open' );
is ( $tree->infoHidden ('root.a'), 0,      'OpenCmd shows child' );
$tree->CloseCmd ('root');
is ( $tree->infoHidden ('root.a'), 1, 'CloseCmd hides child' );

$tree->add_pathimage ( 'root.*', 'minusarm', 'plusarm' );
is ( scalar @{ $tree->{Images} }, 1, 'add_pathimage' );

$mw->destroy;
done_testing ();
