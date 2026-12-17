use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $frame = $mw->Frame;
$frame->pack ( -fill => 'both', -expand => 1 );
my $adjuster = $frame->Adjuster;
isa_ok ( $adjuster, 'Tk86::Adjuster' );
is     ( $adjuster->side, 'top', 'default adjuster side' );
$adjuster->pack ( -fill => 'x' );
is ( $adjuster->manager, 'pack', 'adjuster can be packed' );

my $top    = $frame->Label ( -text => 'top' );
my $bottom = $frame->Label ( -text => 'bottom' );
$top->packAdjust;
$bottom->pack;
is ( $top->manager,         'pack', 'packAdjust packs the target widget' );
is ( $top->adjuster->slave, $top,   'packAdjust creates an adjuster for the target' );

$mw->update;

my $tl = $mw->Toplevel;
$tl->geometry ('300x200');
my $slave = $tl->Frame;
my $adj   = $slave->packAdjust ( -delay => 0 )->adjuster;
$tl->update;
is ( $adj->cget ('-delay'), 0, 'delay option is exposed' );
my $start_height = $slave->Height;

my $drag_x = $adj->rootx + 5;
my $drag_y = $adj->rooty + 5;
$adj->_drag_start  ( $drag_x, $drag_y );
$adj->_drag_motion ( $drag_x, $drag_y - 40 );
$adj->_drag_end    ( $drag_x, $drag_y - 40 );
$tl->update;
cmp_ok ( $slave->Height, '<', $start_height, 'drag shrinks the slave height' );
my $shrunk_height = $slave->Height;

my $grow_y = $adj->rooty + 5;
$adj->_drag_start  ( $drag_x, $grow_y );
$adj->_drag_motion ( $drag_x, $grow_y + 20 );
$adj->_drag_end    ( $drag_x, $grow_y + 20 );
$tl->update;
cmp_ok ( $slave->Height, '>', $shrunk_height, 'drag grows the slave height' );

$adj->configure ( -delay => 1 );
my $delay_height = $slave->Height;
my $delay_y      = $adj->rooty + 5;
$adj->_drag_start  ( $drag_x, $delay_y );
$adj->_drag_motion ( $drag_x, $delay_y + 20 );
$tl->update;
is ( $slave->Height, $delay_height, 'delayed drag keeps the slave size during motion' );
ok ( $adj->{_drag_line}, 'delayed drag creates a guide line' );
$adj->_drag_end ( $drag_x, $delay_y + 20 );
$tl->update;
cmp_ok ( $slave->Height, '>', $delay_height, 'delayed drag resizes on release' );
my @line_place = $adj->{_drag_line}->placeInfo;
is ( scalar @line_place, 0, 'guide line is hidden after release' );

is ( $adj->cget ('-restore'), 1, 'restore option defaults to true' );
my $restore_height = $slave->Height;
$adj->_drag_start  ( $drag_x, $adj->rooty + 5 );
$adj->_drag_motion ( $drag_x, $adj->rooty - 30 );
$adj->_drag_end    ( $drag_x, $adj->rooty - 30 );
$tl->update;
cmp_ok ( $slave->Height, '!=', $restore_height, 'drag changes the height before restore' );
$adj->Restore;
$tl->update;
is ( $slave->Height, $restore_height, 'Restore returns the slave to its original size' );

$adj->configure ( -restore => 0 );
my $no_restore_height = $slave->Height;
$adj->_drag_start  ( $drag_x, $adj->rooty + 5 );
$adj->_drag_motion ( $drag_x, $adj->rooty - 25 );
$adj->_drag_end    ( $drag_x, $adj->rooty - 25 );
$tl->update;
my $changed_height = $slave->Height;
$adj->Restore;
$tl->update;
is ( $slave->Height, $changed_height, 'restore option disables the size restoration' );
$adj->configure ( -restore => 1 );

$adj->side ('left');
is ( $adj->side, 'left', 'side setter stores the side' );
is ( $adj->vert, 1,      'left side is vertical' );
is ( $adj->{_sep}->cget ('-cursor'),
    'sb_h_double_arrow', 'vertical adjuster uses a horizontal resize cursor' );

my $grid_master = $mw->Frame;
$grid_master->pack;
my $grid_slave = $grid_master->Label ( -text => 'grid slave' );
$grid_slave->grid       ( -row => 0, -column => 0, -sticky => 'nsew' );
$grid_slave->gridAdjust ( -side => 'top' );
$mw->update;
is ( $grid_slave->manager,           'grid', 'gridAdjust keeps the slave in grid' );
is ( $grid_slave->adjuster->manager, 'grid', 'gridAdjust grids the adjuster' );
my %adjuster_grid = $grid_slave->adjuster->gridInfo;
is ( $adjuster_grid{-row}, 1, 'gridAdjust places the adjuster below the slave' );

my $expand_slave = $frame->Label ( -text => 'expand' );
$expand_slave->pack ( -expand => 1 );
my $expand_adj = $frame->Adjuster ( -widget => $expand_slave );
$expand_adj->slave_expand_off;
my %expand_info = $expand_slave->packInfo;
is ( $expand_info{-expand}, 0, 'slave_expand_off disables pack expansion' );
$expand_adj->packForget (1);

my $after_slave = $frame->Label ( -text => 'after' );
$after_slave->pack;
my $after_adj = $frame->Adjuster;
$after_adj->packAfter ( $after_slave, -side => 'left' );
$mw->update;
is ( $after_adj->cget ('-widget'), $after_slave, 'packAfter stores the slave' );
is ( $after_adj->side,             'left',       'packAfter stores the side' );
is ( $after_slave->manager,        'pack',       'packAfter packs the slave' );
$after_adj->packForget (1);
is ( $after_adj->manager,   '', 'packForget removes the adjuster' );
is ( $after_slave->manager, '', 'packForget removes the slave' );

my $delta_tl = $mw->Toplevel;
$delta_tl->geometry ('300x220');
my $delta_slave = $delta_tl->Frame         ( -width => 120, -height => 80 );
my $delta_adj   = $delta_slave->packAdjust ( -delay => 0 )->adjuster;
$delta_tl->update;
is ( $delta_adj->SizeChange, $delta_adj, 'Adjuster SizeChange returns the adjuster' );
$delta_adj->Mapped;
ok ( $delta_adj->{_resize_ready}, 'Adjuster Mapped prepares the resize target' );
my $delta_start_height = $delta_slave->Height;
my $delta_root_x       = $delta_adj->rootx + 5;
my $delta_root_y       = $delta_adj->rooty + 5;
$delta_adj->_drag_start  ( $delta_root_x, $delta_root_y );
$delta_adj->delta_height (-30);
$delta_tl->update;
cmp_ok ( $delta_slave->Height, '<', $delta_start_height,
    'Adjuster delta_height resizes the slave' );
my $delta_small_height = $delta_slave->Height;
$delta_adj->delta_height (20);
$delta_tl->update;
cmp_ok ( $delta_slave->Height, '>', $delta_small_height, 'Adjuster delta_height grows the slave' );
$delta_adj->_drag_end        ( $delta_root_x, $delta_root_y );
$delta_adj->configure        ( -delay => 1 );
$delta_adj->_drag_start      ( $delta_root_x, $delta_adj->rooty + 5 );
$delta_adj->delta_height_bar (-20);
ok ( $delta_adj->{_drag_line}, 'Adjuster delta_height_bar uses the guide line' );
$delta_adj->_drag_end ( $delta_root_x, $delta_adj->rooty + 5 );
$delta_adj->configure ( -delay => 0 );

my $wide_tl = $mw->Toplevel;
$wide_tl->geometry ('300x220');
my $wide_slave = $wide_tl->Frame ( -width => 120, -height => 80 );
$wide_slave->pack ( -side => 'left', -expand => 1, -fill => 'both' );
my $wide_adj = $wide_tl->Adjuster ( -widget => $wide_slave, -side => 'left', -delay => 0 );
$wide_adj->pack ( -side => 'right', -fill => 'y' );
$wide_tl->update;
my $wide_start  = $wide_slave->Width;
my $wide_root_x = $wide_adj->rootx + 5;
my $wide_root_y = $wide_adj->rooty + 5;
$wide_adj->_drag_start ( $wide_root_x, $wide_root_y );
$wide_adj->delta_width (-30);
$wide_tl->update;
cmp_ok ( $wide_slave->Width, '<', $wide_start,
    'Adjuster delta_width shrinks the horizontal slave' );
my $wide_small = $wide_slave->Width;
$wide_adj->delta_width (20);
$wide_tl->update;
cmp_ok ( $wide_slave->Width, '>', $wide_small, 'Adjuster delta_width grows the horizontal slave' );
$wide_adj->_drag_end       ( $wide_root_x, $wide_root_y );
$wide_adj->configure       ( -delay => 1 );
$wide_adj->_drag_start     ( $wide_root_x, $wide_root_y );
$wide_adj->delta_width_bar (20);
ok ( $wide_adj->{_drag_line}, 'Adjuster delta_width_bar uses the guide line' );
$wide_adj->_drag_end ( $wide_root_x, $wide_root_y );

$mw->destroy;
done_testing ();
