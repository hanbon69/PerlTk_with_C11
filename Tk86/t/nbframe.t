use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
my $nb = $mw->NBFrame ( -dynamiclayout => 1, -gap => 2 );
isa_ok ( $nb, 'Tk86::NBFrame' );
$nb->pack      ( -fill => 'both', -expand => 1 );
$nb->configure ( -width => 220, -height => 120 );

for my $index ( 1 .. 4 ) {
    my $page = $nb->add ( "p$index", -label => "Very long NBFrame label $index" );
    $page->Label ( -text => 'body' )->pack;
}
$mw->update;
my @pages = $nb->pages;
is_deeply ( [@pages], [ 'p1', 'p2', 'p3', 'p4' ], 'pages keeps tab order' );
my @page_rows = $nb->pageconfigure ('p1');
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-label' } @page_rows ),
    'NBFrame pageconfigure returns page option rows' );
my $page_label_row = $nb->pageconfigure ( 'p1', '-label' );
like (
    $page_label_row->[4],
    qr/Very long NBFrame label 1/,
    'NBFrame pageconfigure queries one page option'
);
my $tabs = $nb->{_tabs};
my $sum  = 0;
$sum += $nb->{_pages}{$_}{tab}->Width for @pages;
cmp_ok ( $sum + 4 * 2 * 2, '<=', $tabs->Width + 1, 'dynamic layout fits tabs into the tab bar' );
ok (
    $nb->{_pages}{p1}{tab}->ReqWidth > $nb->{_pages}{p1}{tab}->Width,
    'dynamic layout shrinks a tab below its natural width'
);
is ( $nb->{_pages}{p1}{tab}->manager, 'place', 'dynamic layout uses place' );

$nb->move ( 'p1', 'p3' );
is_deeply ( [ $nb->pages ], [ 'p2', 'p1', 'p3', 'p4' ], 'move reorders NBFrame tabs' );
$nb->move ( 'p1', undef );
is_deeply ( [ $nb->pages ], [ 'p1', 'p2', 'p3', 'p4' ],
    'move without before inserts at the front' );

$nb->configure ( -dynamiclayout => 0 );
is ( $nb->{_pages}{p1}{tab}->manager, 'pack', 'disabling dynamic layout returns to pack' );
my @geometry = $nb->geometryinfo;
is ( scalar(@geometry), 2,                            'geometryinfo returns width and height' );
is ( $geometry[1], $tabs->Height || $tabs->ReqHeight, 'geometryinfo reports the tab bar height' );
my $geometry_scalar = $nb->geometryinfo;
is ( ref($geometry_scalar), 'ARRAY',      'geometryinfo returns an arrayref in scalar context' );
is ( $geometry_scalar->[1], $geometry[1], 'geometryinfo scalar height matches list result' );

my $hit = $nb->identify ( $nb->{_pages}{p2}{tab}->x + 1, $nb->{_pages}{p2}{tab}->y + 1 );
is ( $hit, 'p2', 'identify finds the tab under the pointer' );

my $page = $nb->add ( 'p5', -label => 'Fifth' );
isa_ok ( $page, 'Tk86::Frame', 'add returns a page frame' );
$nb->delete ('p5');
is_deeply ( [ $nb->pages ], [ 'p1', 'p2', 'p3', 'p4' ], 'delete removes the tab' );

$mw->destroy;
done_testing ();
