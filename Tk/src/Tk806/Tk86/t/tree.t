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

$tree->add_pathimage ( '^root$', 'openImage', 'closeImage' );
is ( scalar @{ $tree->{Images} }, 1, 'add_pathimage' );

my $open_image  = $mw->Photo ( -width => 8, -height => 8 );
my $close_image = $mw->Photo ( -width => 8, -height => 8 );
$tree->{Images} = [];
$tree->add_pathimage ( '^root$', $open_image, $close_image );
$tree->setmode       ( 'root', 'close' );
my $close_indicator = $tree->_entry ('root')->{indicator}{-image};
is ( $close_indicator->Name, $close_image->Name, 'close uses the close image' );
$tree->setmode ( 'root', 'open' );
my $open_indicator = $tree->_entry ('root')->{indicator}{-image};
is ( $open_indicator->Name, $open_image->Name, 'open uses the open image' );

my @canvas_items = Tk::Tk86::splitList ( $tree->Subwidget ('canvas')->find ('all') );
my @image_items  = grep { $tree->Subwidget ('canvas')->type ($_) eq 'image' } @canvas_items;
ok ( scalar @image_items, 'indicator images are drawn on the canvas' );

$tree->setmode ( 'root.a', 'close' );
my $text_indicator = $tree->_entry ('root.a')->{indicator}{-text};
is ( $text_indicator, '+', 'unmatched entry falls back to a text indicator' );

$tree->add_pathimage ( '^root.b$', $open_image, $close_image );
$tree->setmode       ( 'root.b', 'close' );
is ( $tree->_entry ('root.b')->{indicator}{-image}->Name,
    $close_image->Name, 'path regex selects the image by entry path' );

$mw->destroy;
done_testing ();
