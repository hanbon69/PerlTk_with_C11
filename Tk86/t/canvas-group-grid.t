use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub nums {
    my @values = @_ == 1 ? Tk86::splitList ( $_[0] ) : @_;
    return [ map { $_ + 0 } @values ];
}

my $mw     = Tk86::MainWindow->new ( -title => 'Tk86 canvas group and grid' );
my $canvas = $mw->Canvas ( -width => 200, -height => 100 )->pack;
$mw->update;

$canvas->configure ( -autoscrollregion => 1 );
is ( $canvas->cget ('-autoscrollregion'), 1, 'autoscrollregion option is exposed' );
my $grid = $canvas->createGrid ( 0, 0, 20, 20, -color => 'blue', -lines => 1, -tags => 'gridtag' );
my @auto_region = Tk86::splitList ( $canvas->cget ('-scrollregion') );
cmp_ok    ( $auto_region[2], '>=', 20, 'createGrid updates the auto scrollregion' );
is        ( $canvas->type ($grid), 'grid', 'createGrid returns a grid item' );
is_deeply ( nums ( $canvas->coords ($grid) ), [ 0, 0, 20, 20 ], 'grid coords round trip' );
is        ( $canvas->itemcget ( $grid, '-color' ), 'blue', 'grid color option' );
is        ( $canvas->itemCget ( $grid, '-fill' ),  'blue', 'grid fill alias' );
is        ( $canvas->itemcget ( $grid, '-lines' ), 1,      'grid lines option' );
$canvas->itemconfigure ( $grid, '-color', 'red' );
is ( $canvas->itemcget ( $grid, '-color' ), 'red', 'grid itemconfigure updates color' );
$canvas->itemConfigure ( $grid, '-fill', 'green' );
is ( $canvas->itemcget ( $grid, '-color' ), 'green', 'grid itemConfigure fill alias' );
is ( scalar @{ [ Tk86::splitList ( $canvas->bbox ($grid) ) ] }, 4, 'grid bbox' );
is_deeply ( [ Tk86::splitList ( $canvas->find ( 'withtag', 'gridtag' ) ) ],
    [$grid], 'grid find with tag' );
is_deeply ( [ Tk86::splitList ( $canvas->find ('all') ) ],
    [$grid], 'grid parts are hidden behind the grid id' );

$canvas->itemconfigure ( $grid, -lines => 0 );
is ( $canvas->itemcget ( $grid, '-lines' ), 0, 'grid switches to dots' );
$canvas->move ( $grid, 5, 0 );
is_deeply ( nums ( $canvas->coords ($grid) ), [ 5, 0, 25, 20 ], 'grid move updates coords' );
my @moved_region = Tk86::splitList ( $canvas->cget ('-scrollregion') );
cmp_ok ( $moved_region[0], '>=', 0, 'grid move updates the auto scrollregion' );
$canvas->coords ( $grid, 0, 0, 10, 10 );
is_deeply ( nums ( $canvas->coords ($grid) ), [ 0, 0, 10, 10 ], 'grid coords setter' );
$canvas->scale ( $grid, 0, 0, 2, 2 );
is_deeply ( nums ( $canvas->coords ($grid) ), [ 0, 0, 20, 20 ], 'grid scale updates coords' );
$canvas->delete ($grid);
is_deeply ( [ Tk86::splitList ( $canvas->find ('all') ) ], [], 'grid delete removes hidden parts' );

my $left  = $canvas->createRectangle ( 10, 10, 30, 30, -fill => 'red' );
my $right = $canvas->createOval      ( 50, 20, 80, 50, -fill => 'green' );
my $group = $canvas->createGroup     ( 0, 0, -members => [ $left, $right ], -tags => 'grouptag' );
is ( $canvas->type ($group), 'group', 'createGroup returns a group item' );
my $group_members = $canvas->itemcget ( $group, '-members' );
is        ( ref($group_members), 'ARRAY', 'group members scalar arrayref' );
is_deeply ( [ map { 0 + $_ } @{$group_members} ], [ $left, $right ], 'group members option' );
is_deeply (
    [ map { 0 + $_ } $canvas->itemcget ( $group, '-members' ) ],
    [ $left, $right ],
    'group members list'
);
is_deeply ( nums ( $canvas->coords ($group) ), [ 0, 0 ], 'group position' );
my @left_box  = Tk86::splitList ( $canvas->bbox ($left) );
my @right_box = Tk86::splitList ( $canvas->bbox ($right) );
is_deeply (
    nums ( $canvas->bbox ($group) ),
    [ $left_box[0], $left_box[1], $right_box[2], $right_box[3] ],
    'group bbox is the union of members'
);
is_deeply ( [ Tk86::splitList ( $canvas->find ( 'withtag', 'grouptag' ) ) ],
    [$group], 'group find with tag' );

$canvas->move ( $group, 5, 5 );
is_deeply ( nums ( $canvas->coords ($left) ), [ 15, 15, 35, 35 ], 'group move translates members' );
is_deeply ( nums ( $canvas->coords ($group) ), [ 5, 5 ], 'group move updates position' );
$canvas->coords ( $group, 0, 0 );
is_deeply (
    nums ( $canvas->coords ($left) ),
    [ 10, 10, 30, 30 ],
    'group coords setter translates members'
);
$canvas->scale ( $group, 0, 0, 2, 2 );
is_deeply ( nums ( $canvas->coords ($right) ), [ 100, 40, 160, 100 ],
    'group scale scales members' );
$canvas->itemconfigure ( $group, '-members', [$right] );
my $replaced_members = $canvas->itemcget ( $group, '-members' );
is        ( ref($replaced_members), 'ARRAY', 'replaced group members scalar arrayref' );
is_deeply ( [ map { 0 + $_ } @{$replaced_members} ], [$right], 'group members can be replaced' );
$canvas->delete ($group);
is ( $canvas->type ($left), 'rectangle', 'group delete keeps its members' );

my $again = $canvas->createGrid ( 0, 0, 10, 10 );
ok ( defined $again, 'grid can be recreated after group delete' );
my @before = Tk86::splitList ( $canvas->find ('all') );
ok ( ( grep { $_ eq $again } @before ), 'recreated grid is visible' );
$canvas->delete ('all');
is_deeply ( [ Tk86::splitList ( $canvas->find ('all') ) ],
    [], 'delete all clears canvas and compatibility registry' );
ok ( length( $canvas->postscript ), 'compatibility canvas produces postscript' );
is ( $canvas->AutoScrollRegion, 1, 'AutoScrollRegion getter' );
$canvas->updateScrollRegion (5);
pass 'updateScrollRegion accepts padding';

$canvas->configure ( -scrollregion => [ 0, 0, 400, 200 ] );
$canvas->xview     ( 'moveto', 0 );
$canvas->yview     ( 'moveto', 0 );
my @corners = $canvas->get_corners;
is     ( $corners[0], 0, 'get_corners starts at the top-left x' );
is     ( $corners[1], 0, 'get_corners starts at the top-left y' );
cmp_ok ( $corners[2], '>', 0, 'get_corners reports the right edge' );
cmp_ok ( $corners[3], '>', 0, 'get_corners reports the bottom edge' );

my $hint_item = $canvas->createText ( 10, 10, -text => 'hint item' );
my $balloon   = $mw->Balloon;
$balloon->attach ( $canvas, -balloonmsg => { $hint_item => 'item hint' } );
$mw->update;
$canvas->eventGenerate ( '<Motion>', -x => 10, -y => 10 );
$mw->update;
is ( $canvas->BalloonInfo ( $balloon, 10, 10, '-balloonmsg' ),
    'item hint', 'Canvas BalloonInfo reads the current item hint' );
$canvas->delete  ($hint_item);
$balloon->attach ( $canvas, -balloonmsg => 'plain hint' );
is ( $canvas->BalloonInfo ( $balloon, 10, 10, '-balloonmsg' ),
    'plain hint', 'Canvas BalloonInfo returns a scalar option value' );

$mw->destroy;
done_testing;
