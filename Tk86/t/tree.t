use v5.44;
use Test::More;
use Time::HiRes qw(sleep);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $tree = $mw->Tree;
isa_ok ( $tree, 'Tk86::Tree' );
$tree->add ( 'root',   -text => 'root' );
$tree->add ( 'root.a', -text => 'a' );
$tree->add ( 'root.b', -text => 'b' );
is_deeply ( [ $tree->infoChildren ('root') ], [ 'root.a', 'root.b' ], 'children' );
is ( $tree->info ( 'parent', 'root.a' ), 'root', 'parent' );
is ( $tree->infoExists ('root.a'),       1,      'infoExists' );

$tree->setmode ( 'root', 'open' );
is ( $tree->getmode ('root'),      'open', 'getmode open' );
is ( $tree->infoHidden ('root.a'), 0,      'setmode open leaves children visible' );
ok ( $tree->indicatorExists ('root'), 'open creates indicator' );
is ( $tree->indicatorCget ( 'root', '-text' ), '+', 'open indicator shows plus' );

$tree->open ('root');
is ( $tree->getmode ('root'),                  'close', 'open shows children and sets close mode' );
is ( $tree->infoHidden ('root.a'),             0,       'open shows child' );
is ( $tree->indicatorCget ( 'root', '-text' ), '-',     'close indicator shows minus' );
$tree->close ('root');
is ( $tree->getmode ('root'),      'open', 'close hides children and sets open mode' );
is ( $tree->infoHidden ('root.a'), 1,      'close hides child' );

$tree->OpenCmd ('root');
is ( $tree->getmode ('root'),      'open', 'OpenCmd keeps mode' );
is ( $tree->infoHidden ('root.a'), 0,      'OpenCmd shows child' );
$tree->CloseCmd ('root');
is ( $tree->getmode ('root'),      'open', 'CloseCmd keeps mode' );
is ( $tree->infoHidden ('root.a'), 1,      'CloseCmd hides child' );

is ( $tree->add_pathimage ( '^root$', 'openImage', 'closeImage' ),
    1, 'add_pathimage returns image spec count' );
is ( scalar @{ $tree->{Images} }, 1, 'add_pathimage' );

my $open_image  = $mw->Photo ( -width => 8, -height => 8 );
my $close_image = $mw->Photo ( -width => 8, -height => 8 );
$tree->{Images} = [];
$tree->add_pathimage ( '^root$', $open_image, $close_image );
$tree->setmode       ( 'root', 'close' );
my $close_indicator = $tree->_entry ('root')->{indicator}{-image};
is ( $close_indicator->Name, $open_image->Name, 'close mode uses the first path image' );
$tree->setmode ( 'root', 'open' );
my $open_indicator = $tree->_entry ('root')->{indicator}{-image};
is ( $open_indicator->Name, $close_image->Name, 'open mode uses the second path image' );

my @canvas_items = Tk86::splitList ( $tree->Subwidget ('canvas')->find ('all') );
my @image_items  = grep { $tree->Subwidget ('canvas')->type ($_) eq 'image' } @canvas_items;
ok ( scalar @image_items, 'indicator images are drawn on the canvas' );

$tree->setmode ( 'root.a', 'open' );
my $text_indicator = $tree->_entry ('root.a')->{indicator}{-text};
is ( $text_indicator, '+', 'unmatched entry falls back to a text indicator' );

$tree->add_pathimage ( '^root.b$', $open_image, $close_image );
$tree->setmode       ( 'root.b', 'close' );
is ( $tree->_entry ('root.b')->{indicator}{-image}->Name,
    $open_image->Name, 'path regex selects the image by entry path' );

$tree->setmode   ( 'root', 'close' );
$tree->OpenCmd   ('root');
$tree->selection ( 'set', 'root.a' );
is ( $tree->UpDown (1),     'root.b', 'Down selects the next visible entry' );
is ( $tree->UpDown (-1),    'root.a', 'Up selects the previous visible entry' );
is ( $tree->LeftRight (-1), 'root',   'Left selects the parent entry' );
is ( $tree->LeftRight (1),  'root.a', 'Right selects the first child' );
$tree->selection ( 'set', 'root' );
$tree->LeftRight (-1);
is ( $tree->getmode ('root'),      'open', 'Left closes an expanded parent' );
is ( $tree->infoHidden ('root.a'), 1,      'Left hides collapsed parent children' );
$tree->LeftRight (1);
is ( $tree->getmode ('root'),      'close', 'Right opens a collapsed parent' );
is ( $tree->infoHidden ('root.a'), 0,       'Right shows opened parent children' );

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
ok ( length( Tk86::invoke ( 'bind', $canvas->PathName, '<Up>' ) ),
    'Up key is bound on the tree canvas' );
ok ( length( Tk86::invoke ( 'bind', $canvas->PathName, '<Return>' ) ),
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
$dynamic->close   ('r');
is ( $close_hits,             1,      'closecmd runs when closing' );
is ( $dynamic->getmode ('r'), 'open', 'closecmd leaves entry reopenable' );
$dynamic->open ('r');
is ( $open_hits, 1, 'opencmd runs when opening' );
ok ( $dynamic->infoExists ('r.dyn'), 'opencmd can add a dynamic child' );
is ( $dynamic->infoHidden ('r.dyn'), 0,       'dynamic child is shown after open' );
is ( $dynamic->getmode ('r'),        'close', 'open sets expanded mode after callback' );

{
    my $hits  = 0;
    my $async = $mw->Tree (
        -openwait => 30,
        -opencmd  => sub {
            my ( $widget, $entry ) = @_;
            $hits++;
            my $child = "$entry.c";
            $widget->add ( $child, -text => 'child' )
                unless $widget->infoExists ($child);
        },
    );
    is ( $async->cget ('-openwait'), 30, 'openwait option is exposed' );
    $async->add     ('r');
    $async->setmode ( 'r', 'open' );
    $async->open    ('r');
    ok ( $async->is_loading ('r'), 'open is deferred while loading' );
    is ( $async->getmode ('r'), 'open', 'mode stays openable while loading' );
    ok ( !$async->infoExists ('r.c'), 'child is not added before the wait' );
    $async->open ('r');
    is ( $hits, 0, 'opencmd has not run yet' );
    sleep 0.05;
    $mw->update;
    $mw->update;
    ok ( !$async->is_loading ('r'), 'loading flag clears after the wait' );
    is ( $hits, 1, 'opencmd runs exactly once' );
    ok ( $async->infoExists ('r.c'),  'child is added after the wait' );
    ok ( !$async->infoHidden ('r.c'), 'child is visible after async open' );
    is ( $async->getmode ('r'), 'close', 'mode is expanded after the callback' );

    my $gone = $mw->Tree ( -openwait => 100, -opencmd => sub { return } );
    $gone->add     ('x');
    $gone->setmode ( 'x', 'open' );
    $gone->open    ('x');
    ok ( $gone->is_loading ('x'), 'second tree starts loading' );
    $gone->destroy;
    $mw->update;
    pass ('destroy cancels a pending asynchronous open');
}

{
    my $batched = $mw->Tree;
    $batched->add ('r');
    for my $index ( 1 .. 5 ) {
        $batched->add ( "r.c$index", -text => "child $index" );
    }
    $batched->setmode ( 'r', 'close' );
    $batched->close   ('r');
    is ( $batched->infoHidden ("r.c$_"), 1, "child c$_ is hidden before OpenCmd" ) for 1 .. 5;
    my $draw_before = $batched->drawCount;
    $batched->OpenCmd ('r');
    is ( $batched->drawCount - $draw_before, 1, 'OpenCmd redraws once for multiple children' );
    is ( scalar( @{ [ $batched->info ( 'children', 'r' ) ] } ),
        5, 'OpenCmd keeps every child entry' );
}

$mw->destroy;
done_testing ();
