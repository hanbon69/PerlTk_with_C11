use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 high level grid' );

require Tk86::Wm;
is_deeply (
    [ Tk86::Wm::AnchorAdjust ( 'se', 10, 20, 100, 50 ) ],
    [ 110, 70 ],
    'AnchorAdjust aligns the south-east anchor'
);
is_deeply (
    [ Tk86::Wm::AnchorAdjust ( 'nw', 10, 20, 100, 50 ) ],
    [ 10, 20 ],
    'AnchorAdjust aligns the north-west anchor'
);

my $icon_top = $mw->Toplevel;
$icon_top->iconposition ('10,20');
is ( join( ' ', Tk86::splitList ( $icon_top->iconposition ) ),
    '10 20', 'iconposition accepts x,y form' );
$icon_top->iconposition ('+30+40');
is ( join( ' ', Tk86::splitList ( $icon_top->iconposition ) ),
    '30 40', 'iconposition accepts +x+y form' );
$icon_top->destroy;

my $popup_base = $mw->Frame ( -width => 20, -height => 10 )->pack;
$mw->update;
my $popup = $mw->Toplevel (
    -popover    => $popup_base,
    -popanchor  => 'nw',
    -overanchor => 'se',
);
is (
    $popup->cget ('-popover')->PathName,
    $popup_base->PathName,
    'Toplevel stores a popup base widget'
);
is ( $popup->cget ('-popanchor'),  'nw', 'Toplevel popanchor option' );
is ( $popup->cget ('-overanchor'), 'se', 'Toplevel overanchor option' );
$popup->Label ( -text => 'popup' )->pack;
$popup->Popup;
ok ( $popup->state eq 'normal' || $popup->state eq 'zoomed', 'Popup deiconifies the toplevel' );
$popup->destroy;

my $screen_popup = $mw->Toplevel;
$screen_popup->Label ( -text => 'screen popup' )->pack;
$screen_popup->Popup;
ok ( $screen_popup->state eq 'normal' || $screen_popup->state eq 'zoomed',
    'Popup places a screen-centered toplevel' );
$screen_popup->destroy;

my $cursor_popup = $mw->Toplevel ( -popover => 'cursor' );
$cursor_popup->Label ( -text => 'cursor popup' )->pack;
$cursor_popup->Popup;
ok ( $cursor_popup->state eq 'normal' || $cursor_popup->state eq 'zoomed',
    'Popup supports cursor positioning' );
$cursor_popup->destroy;

my $grid_master = $mw->Frame;
$grid_master->pack;
my $grid_child = $grid_master->Frame ( -width => 20, -height => 20 );
$grid_child->grid ( -row => 0, -column => 0 );
$grid_master->update;
is ( $grid_child->manager, 'grid', 'grid child is managed' );
my @grid_size = $grid_master->gridSize;
is ( scalar(@grid_size), 2, 'gridSize returns row/column counts' );
my @grid_bbox = $grid_master->gridBbox;
is ( scalar(@grid_bbox), 4, 'gridBbox returns four coordinates' );
my @grid_location = $grid_master->gridLocation ( 10, 10 );
is ( scalar(@grid_location), 2, 'gridLocation returns row/column' );
$grid_master->gridRowconfigure    ( 0, -weight => 1 );
$grid_master->gridColumnconfigure ( 0, -weight => 1 );
is ( Tk86::invoke ( 'grid', 'rowconfigure', $grid_master->PathName, 0, '-weight' ),
    1, 'gridRowconfigure sets row weight' );
is ( Tk86::invoke ( 'grid', 'columnconfigure', $grid_master->PathName, 0, '-weight' ),
    1, 'gridColumnconfigure sets column weight' );
$grid_child->gridConfigure ( -row => 1, -column => 1 );
my %grid_info = $grid_child->gridInfo;
is ( $grid_info{-row},    1, 'gridConfigure updates row' );
is ( $grid_info{-column}, 1, 'gridConfigure updates column' );
$grid_child->gridRemove;
is ( $grid_child->manager, '', 'gridRemove removes the child' );
$grid_child->grid;
is ( $grid_child->manager, 'grid', 'grid restores the child' );

my $pack_child = $mw->Frame;
$pack_child->pack;
$pack_child->packConfigure ( -side => 'left' );
my %pack_info = $pack_child->packInfo;
is ( $pack_info{-side}, 'left', 'packConfigure updates pack options' );

my $place_master = $mw->Frame;
$place_master->pack;
my $place_child = $place_master->Frame;
$place_child->place          ( -x => 10, -y => 10 );
$place_child->placeConfigure ( -x => 20 );
my %place_info = $place_child->placeInfo;
is ( $place_info{-x}, 20, 'placeConfigure updates place options' );

$mw->eventAdd ( '<<Tk86Submethod>>', '<Control-Key-j>' );
like ( $mw->eventInfo ('<<Tk86Submethod>>'), qr/Control-Key-j/, 'eventAdd and eventInfo' );
$mw->eventDelete ('<<Tk86Submethod>>');
ok ( $mw->can ('grabGlobal'),      'grabGlobal convenience exists' );
ok ( defined( $mw->focusLastfor ), 'focusLastfor convenience' );

my $main_destroy_hits = 0;
my $last_child        = $mw->Frame;
$last_child->OnDestroy ( sub { $main_destroy_hits++ } );
$mw->destroy;
is ( $main_destroy_hits, 1, 'MainWindow destroy runs child OnDestroy callbacks' );
done_testing;
