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

$tree->setmode   ( 'root', 'open' );
$tree->selection ( 'set', 'root.a' );
is ( $tree->UpDown (1),     'root.b', 'Down selects the next visible entry' );
is ( $tree->UpDown (-1),    'root.a', 'Up selects the previous visible entry' );
is ( $tree->LeftRight (-1), 'root',   'Left selects the parent entry' );
is ( $tree->LeftRight (1),  'root.a', 'Right selects the first child' );
$tree->selection ( 'set', 'root' );
$tree->LeftRight (-1);
is ( $tree->getmode ('root'), 'close', 'Left closes an open parent' );
$tree->LeftRight (1);
is ( $tree->getmode ('root'), 'open', 'Right opens a closed parent' );

my ( $command_name, $return_name );
$tree->configure ( -command => sub { $command_name = $_[1] } );
$tree->selection ( 'set', 'root.b' );
is ( $tree->ReturnKey, 'root.b', 'Return runs the command for the selected entry' );
is ( $command_name,    'root.b', 'Return passes the entry name' );
$tree->configure ( -ignoreinvoke => 1 );
$return_name = $tree->ReturnKey;
ok ( !defined($return_name), 'ignoreinvoke suppresses Return command' );
$tree->configure ( -ignoreinvoke => 0 );

my $canvas = $tree->Subwidget ('canvas');
ok ( length( Tk::Tk86::invoke ( 'bind', $canvas->PathName, '<Up>' ) ),
    'Up key is bound on the tree canvas' );
ok ( length( Tk::Tk86::invoke ( 'bind', $canvas->PathName, '<Return>' ) ),
    'Return key is bound on the tree canvas' );

my ( $open_hits, $close_hits );
my $dynamic = $mw->Tree (
    -opencmd => sub {
        my ( $widget, $entry ) = @_;
        $open_hits++;
        my $child = $entry . '.dyn';
        $widget->add ( $child, -text => 'dyn' ) unless $widget->infoExists ($child);
    },
    -closecmd => sub { $close_hits++ },
);
$dynamic->add     ('r');
$dynamic->setmode ( 'r', 'close' );
$dynamic->open    ('r');
is ( $open_hits, 1, 'opencmd runs when opening' );
ok ( $dynamic->infoExists ('r.dyn'), 'opencmd can add a dynamic child' );
is ( $dynamic->infoHidden ('r.dyn'), 0, 'dynamic child is shown after open' );
$dynamic->close ('r');
is ( $close_hits, 1, 'closecmd runs when closing' );

$mw->destroy;
done_testing ();
