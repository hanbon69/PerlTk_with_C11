use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 Tix behavior' );

my ( $browse_hit, $command_hit );
my $hlist = $mw->HList (
    -separator        => ':',
    -indent           => 10,
    -selectmode       => 'multiple',
    -selectbackground => 'red',
    -browsecmd        => sub { $browse_hit  = $_[1] },
    -command          => sub { $command_hit = $_[1] },
);
$hlist->add ('root');
$hlist->add ( 'root:child', -text => 'child' );
is_deeply ( [ $hlist->infoChildren ('root') ], ['root:child'],
    'custom separator defines children' );
is ( $hlist->info ( 'parent', 'root:child' ), 'root', 'custom separator defines parent' );

my @root_bbox  = $hlist->info ( 'bbox', 'root' );
my @child_bbox = $hlist->info ( 'bbox', 'root:child' );
is ( $child_bbox[0] - $root_bbox[0], 10, 'indent controls child x offset' );

$hlist->_button1 (0);
$hlist->_button1 (20);
is_deeply (
    [ $hlist->selection ('get') ],
    [ 'root', 'root:child' ],
    'multiple selection keeps two entries'
);
$hlist->selection ( 'deselect', 'root' );
is_deeply ( [ $hlist->selection ('get') ], ['root:child'], 'selection deselect' );
is        ( $browse_hit, 'root:child', 'browsecmd receives the selected entry' );
$hlist->_double1 (20);
is ( $command_hit, 'root:child', 'command receives the double-clicked entry' );

my $added = $hlist->addchild ('root');
ok ( ( grep { $_ eq $added } $hlist->infoChildren ('root') ), 'addchild creates a child entry' );
$hlist->delete ( 'entry', 'root' );
ok ( !$hlist->infoExists ('root:child'), 'deleting a parent removes descendants' );
is ( $hlist->cget ('-separator'), ':', 'HList custom option cget' );
$hlist->configure ( -separator => ':' );
is ( $hlist->cget ('-separator'), ':', 'HList custom option configure' );

my $tlist = $mw->TList (
    -font             => 'TkFixedFont',
    -selectbackground => 'red',
    -height           => 3,
    -width            => 20,
);
$tlist->insert ( 'end', 'one', 'two' );
is ( $tlist->cget ('-font'),   'TkFixedFont', 'TList custom option cget' );
is ( $tlist->cget ('-height'), 3,             'TList height option' );
$tlist->configure ( -selectmode => 'extended' );
is ( $tlist->cget ('-selectmode'), 'extended', 'TList selectmode option' );
$tlist->entryconfigure ( 0, -background => 'red' );
is ( $tlist->entrycget ( 0, '-background' ), 'red', 'TList entry itemconfigure' );
$tlist->anchor    ( 'set', 0 );
$tlist->selection ( 'set', 1 );
is        ( $tlist->info ('anchor'), 0, 'TList selection does not replace the anchor' );
is_deeply ( [ $tlist->info ('selection') ], [1], 'TList selection set keeps the selected row' );

my $grid = $mw->TixGrid;
$grid->set ( 0, 0, -text => 'left' );
$grid->set ( 2, 0, -text => 'right' );
is_deeply ( [ $grid->nearest ( 84, 2 ) ], [ 1, 0 ], 'nearest returns an empty cell within bounds' );
is        ( $grid->dragsite ( 'set', 1, 2 ), undef, 'dragsite set returns undef' );
is_deeply ( [ $grid->dragsite ('get') ], [ 1, 2 ], 'dragsite get returns coordinates' );
is        ( $grid->dropsite ( 'set', 3, 4 ), undef, 'dropsite set returns undef' );
is_deeply ( [ $grid->dropsite ('get') ], [ 3, 4 ], 'dropsite get returns coordinates' );
my $direct_format = eval { $grid->format ( 'grid', -color => '#ff0000' ); 1 };
ok   ( !$direct_format, 'TixGrid format is restricted to -formatcmd' );
like ( $@, qr/-formatcmd handler/, 'TixGrid direct format reports restriction' );
$grid->configure ( -gridded => 1 );
is ( $grid->cget ('-gridded'), 1, 'TixGrid gridded option' );

$mw->destroy;
done_testing;
