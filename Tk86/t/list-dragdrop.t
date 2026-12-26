use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub center_of {
    my @bbox = @_;
    return unless @bbox == 4;
    return ( $bbox[0] + 10, $bbox[1] + int( $bbox[3] / 2 ) );
}

my $mw = Tk86::MainWindow->new;

# TList drag and drop
my $tlist = $mw->TList ( -height => 4 );
$tlist->pack   ( -fill => 'both', -expand => 1 );
$tlist->insert ( 'end', 'one', 'two', 'three' );
my $listbox = $tlist->Subwidget ('listbox');
$mw->update;

my @t_drag;
my @t_drop;
my $t_drag_events = 0;
my $t_drop_events = 0;
$tlist->configure (
    -dragcommand => sub { @t_drag = @_ },
    -dropcommand => sub { @t_drop = @_ },
);
$listbox->bind ( '<<TListDrag>>', sub { $t_drag_events++ } );
$listbox->bind ( '<<TListDrop>>', sub { $t_drop_events++ } );
$mw->update;

my ( $t_source_x, $t_source_y ) =
    center_of ( Tk86::splitList ( $listbox->bbox (0) ) );
my ( $t_target_x, $t_target_y ) =
    center_of ( Tk86::splitList ( $listbox->bbox (1) ) );
ok ( defined($t_source_y) && defined($t_target_y), 'TList rows have coordinates' );

$listbox->eventGenerate ( '<ButtonPress-1>', -x => $t_source_x, -y => $t_source_y );
$mw->update;
$listbox->eventGenerate ( '<B1-Motion>', -x => $t_target_x, -y => $t_target_y, -state => 256 );
$mw->update;
$listbox->eventGenerate (
    '<ButtonRelease-1>',
    -x     => $t_target_x,
    -y     => $t_target_y,
    -state => 256
);
$mw->update;

is_deeply ( \@t_drag, [ $tlist, 0, 1 ], 'TList dragcommand receives source and target' );
is_deeply ( \@t_drop, [ $tlist, 0, 1 ], 'TList dropcommand receives source and target' );
is        ( $tlist->_index_of_entry ( $tlist->{_dragsite} ), 0,
    'TList dragsite reports the source index' );
is ( $tlist->_index_of_entry ( $tlist->{_dropsite} ), 1,
    'TList dropsite reports the target index' );
is ( $t_drag_events,                                  1,     'TList drag virtual event fires' );
is ( $t_drop_events,                                  1,     'TList drop virtual event fires' );
is ( $tlist->dragsiteSet (2),                         undef, 'TList dragsiteSet returns undef' );
is ( $tlist->_index_of_entry ( $tlist->{_dragsite} ), 2,     'TList dragsiteSet updates dragsite' );
$tlist->dragsiteClear;
ok ( !$tlist->{_dragsite}, 'TList dragsiteClear clears dragsite' );
is ( $tlist->dropsiteSet (2),                         undef, 'TList dropsiteSet returns undef' );
is ( $tlist->_index_of_entry ( $tlist->{_dropsite} ), 2,     'TList dropsiteSet updates dropsite' );
$tlist->dropsiteClear;
ok ( !$tlist->{_dropsite}, 'TList dropsiteClear clears dropsite' );

# HList drag and drop
my $hlist = $mw->HList ( -width => 220, -height => 100 );
$hlist->pack ( -fill => 'both', -expand => 1 );
$hlist->add  ('first');
$hlist->add  ('second');
$hlist->add  ('third');
my $canvas = $hlist->Subwidget ('canvas');
$mw->update;

my @h_drag;
my @h_drop;
my $h_drag_events = 0;
my $h_drop_events = 0;
$hlist->configure (
    -dragcommand => sub { @h_drag = @_ },
    -dropcommand => sub { @h_drop = @_ },
);
$canvas->bind ( '<<HListDrag>>', sub { $h_drag_events++ } );
$canvas->bind ( '<<HListDrop>>', sub { $h_drop_events++ } );
$mw->update;

my @h_source_bbox = $hlist->info ( 'bbox', 'first' );
my @h_target_bbox = $hlist->info ( 'bbox', 'second' );
my $h_source_y    = $h_source_bbox[1] + int( ( $h_source_bbox[3] - $h_source_bbox[1] ) / 2 );
my $h_target_y    = $h_target_bbox[1] + int( ( $h_target_bbox[3] - $h_target_bbox[1] ) / 2 );
my $h_x           = $h_source_bbox[0] + 10;

$canvas->eventGenerate ( '<ButtonPress-1>', -x => $h_x, -y => $h_source_y );
$mw->update;
$canvas->eventGenerate ( '<B1-Motion>', -x => $h_x, -y => $h_target_y, -state => 256 );
$mw->update;
$canvas->eventGenerate ( '<ButtonRelease-1>', -x => $h_x, -y => $h_target_y, -state => 256 );
$mw->update;

is_deeply ( \@h_drag, [ $hlist, 'first', 'second' ], 'HList dragcommand receives entry names' );
is_deeply ( \@h_drop, [ $hlist, 'first', 'second' ], 'HList dropcommand receives entry names' );
is ( $hlist->info ('dragsite'), 'first',  'HList dragsite reports the source entry' );
is ( $hlist->info ('dropsite'), 'second', 'HList dropsite reports the target entry' );
is ( $h_drag_events,            1,        'HList drag virtual event fires' );
is ( $h_drop_events,            1,        'HList drop virtual event fires' );

$hlist->dragsiteSet ('third');
is ( $hlist->info ('dragsite'), 'third', 'HList dragsiteSet updates dragsite' );
$hlist->dropsiteSet ('third');
is ( $hlist->info ('dropsite'), 'third', 'HList dropsiteSet updates dropsite' );
$hlist->dragsiteClear;
is ( $hlist->info ('dragsite'), undef, 'HList dragsiteClear clears dragsite' );
$hlist->dropsiteClear;
is ( $hlist->info ('dropsite'), undef, 'HList dropsiteClear clears dropsite' );

$mw->destroy;
done_testing ();
