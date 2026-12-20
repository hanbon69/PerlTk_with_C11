use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('800x600');
$mw->update;

my $nb = $mw->NBFrame ( -tabscroll => 1, -borderwidth => 0, -relief => 'flat' );
$nb->configure ( -width => 140 );
$nb->pack;
$nb->packPropagate (0);
for my $index ( 1 .. 6 ) {
    $nb->add ( "p$index", -label => "Long tab label $index" );
}
$mw->update;

my $left  = $nb->{_leftscroll};
my $right = $nb->{_rightscroll};
is ( $nb->cget ('-tabscroll'), 1,          'tabscroll option is exposed' );
is ( $left->manager,           'place',    'left scroll button appears on overflow' );
is ( $right->manager,          'place',    'right scroll button appears on overflow' );
is ( $nb->{_taboffset},        0,          'initial tab offset is zero' );
is ( $left->cget ('-state'),   'disabled', 'left button is disabled at the start' );
is ( $right->cget ('-state'),  'normal',   'right button is enabled on overflow' );

my $first_x = $nb->{_pages}{p1}{tab}->x;
$nb->_scroll_tabs (1);
$mw->update;
cmp_ok ( $nb->{_taboffset},         '>', 0,        'right scroll advances the offset' );
cmp_ok ( $nb->{_pages}{p1}{tab}->x, '<', $first_x, 'right scroll moves tabs left' );

$nb->_scroll_tabs (1) for 1 .. 20;
$mw->update;
my $max = $nb->{_taboffset};
cmp_ok ( $max, '>', 0, 'scrolling reaches a positive maximum' );
is     ( $right->cget ('-state'), 'disabled', 'right button is disabled at the end' );
is     ( $left->cget ('-state'),  'normal',   'left button is enabled at the end' );

$nb->_scroll_tabs (-1);
$mw->update;
cmp_ok ( $nb->{_taboffset}, '<', $max, 'left scroll rewinds the offset' );

$nb->configure ( -tabscroll => 0 );
$mw->update;
is ( $left->manager,                  '',     'left button hides when tabscroll is disabled' );
is ( $right->manager,                 '',     'right button hides when tabscroll is disabled' );
is ( $nb->{_pages}{p1}{tab}->manager, 'pack', 'disabling tabscroll returns to pack layout' );

my $wide = $mw->NBFrame ( -tabscroll => 1 );
$wide->configure ( -width => 600 );
$wide->pack;
$wide->packPropagate (0);
$wide->add ( 'a', -label => 'A' );
$wide->add ( 'b', -label => 'B' );
$mw->update;
is ( $wide->{_leftscroll}->manager,  '', 'left button hides when tabs fit' );
is ( $wide->{_rightscroll}->manager, '', 'right button hides when tabs fit' );

$mw->destroy;
done_testing ();
