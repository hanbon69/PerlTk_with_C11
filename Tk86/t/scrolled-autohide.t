use v5.44;
use Test::More;
use Time::HiRes qw(sleep);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 scrollbars' );

my $scrolled = $mw->Scrolled ( 'Text', -scrollbars => 'osoe' );
my $xsb      = $scrolled->Subwidget ('xscrollbar');
my $ysb      = $scrolled->Subwidget ('yscrollbar');
my $inner    = $scrolled->Subwidget ('scrolled');
$inner->insert ( 'end', map { "line $_\n" } 1 .. 40 );
$inner->yview  ( 'moveto', 0.5 );
$mw->update;
pass 'Tcl scroll callback does not pass the callback command to the scrollbar';

my $colored = $mw->Scrolled (
    'Text',
    -scrollbars => 'se',
    -background => '#abcdef',
);
my $ccorner = $colored->Subwidget ('corner');
is ( $ccorner->cget ('-background'), '#abcdef', 'corner inherits the scrolled widget background' );
is ( $ccorner->cget ('-relief'),     'raised',  'corner has a raised relief' );
$colored->configure ( -background => '#112233' );
is ( $ccorner->cget ('-background'), '#112233',
    'Scrolled configure updates the corner background' );
$colored->Subwidget ('scrolled')->configure ( -background => '#445566' );
$colored->sync_corner_color;
is ( $ccorner->cget ('-background'),
    '#445566', 'sync_corner_color follows direct widget configuration' );
$colored->destroy;

$scrolled->_scrollbar_set ( 'x', 0, 1 );
is ( $xsb->manager, '', 'optional horizontal scrollbar hides when not needed' );
$scrolled->_scrollbar_set ( 'x', 0, 0.5 );
is ( $xsb->manager, 'pack', 'optional horizontal scrollbar appears when needed' );
$scrolled->_scrollbar_set ( 'x', 0, 1 );
is ( $xsb->manager, '', 'optional horizontal scrollbar hides again' );

$scrolled->_scrollbar_set ( 'y', 0, 0.25 );
is ( $ysb->manager, 'pack', 'optional vertical scrollbar appears when needed' );
$scrolled->_scrollbar_set ( 'y', 0, 1 );
is ( $ysb->manager, '', 'optional vertical scrollbar hides when not needed' );

$scrolled->scrollbars     ('se');
$scrolled->_scrollbar_set ( 'x', 0, 1 );
$scrolled->_scrollbar_set ( 'y', 0, 1 );
is ( $xsb->manager, 'pack', 'non-optional horizontal scrollbar remains visible' );
is ( $ysb->manager, 'pack', 'non-optional vertical scrollbar remains visible' );

$scrolled->scrollbars     ('se');
$scrolled->_scrollbar_set ( 'x', 0, 1 );
$scrolled->_scrollbar_set ( 'y', 0, 1 );
my $corner = $scrolled->Subwidget ('corner');
ok ( $corner, 'Scrolled advertises a corner widget' );
$mw->update;
is     ( $corner->manager, 'place', 'corner fills the gap between both scrollbars' );
cmp_ok ( $corner->Width,  '>', 0, 'corner has a width' );
cmp_ok ( $corner->Height, '>', 0, 'corner has a height' );

$scrolled->scrollbars     ('osoe');
$scrolled->_scrollbar_set ( 'x', 0, 1 );
$scrolled->_scrollbar_set ( 'y', 0, 0.5 );
is ( $corner->manager, '', 'corner hides when only one optional scrollbar is shown' );
$scrolled->_scrollbar_set ( 'x', 0, 0.5 );
is ( $corner->manager, 'place', 'corner appears when both optional scrollbars are shown' );

$scrolled->scrollbars ('');
is ( $xsb->manager,    '', 'disabled horizontal scrollbar is hidden' );
is ( $ysb->manager,    '', 'disabled vertical scrollbar is hidden' );
is ( $corner->manager, '', 'corner is hidden with disabled scrollbars' );

my $delayed = $mw->Scrolled (
    'Text',
    -scrollbars   => 'osoe',
    -autohidetime => 50,
);
my $dxsb = $delayed->Subwidget ('xscrollbar');
is ( $delayed->cget ('-autohidetime'), 50, 'autohidetime option is exposed' );
$delayed->_scrollbar_set ( 'x', 0, 0.5 );
is ( $dxsb->manager, 'pack', 'delayed autohide shows the scrollbar' );
$delayed->_scrollbar_set ( 'x', 0, 1 );
is ( $dxsb->manager, 'pack', 'delayed autohide keeps the scrollbar during the delay' );
sleep 0.08;
$mw->update;
is ( $dxsb->manager, '', 'delayed autohide hides after the timeout' );
$delayed->_scrollbar_set ( 'x', 0, 0.5 );
$delayed->_scrollbar_set ( 'x', 0, 1 );
$delayed->_scrollbar_set ( 'x', 0, 0.5 );
sleep 0.08;
$mw->update;
is ( $dxsb->manager, 'pack', 'showing again cancels the delayed hide' );
$delayed->destroy;
$scrolled->destroy;

my $frame = $mw->Frame;
my $text  = $frame->Text ( -width => 10, -height => 3 );
$frame->AddScrollbars ($text);
my $fx = $frame->Subwidget ('xscrollbar');
my $fy = $frame->Subwidget ('yscrollbar');
ok ( $fx && $fy, 'AddScrollbars creates both bars' );

$frame->scrollbars     ('osow');
$frame->_scrollbar_set ( 'x', 0, 1 );
is ( $fx->manager, '', 'AddScrollbars optional x bar hides' );
$frame->_scrollbar_set ( 'x', 0, 0.5 );
is ( $fx->manager, 'pack', 'AddScrollbars optional x bar appears' );
$frame->_scrollbar_set ( 'y', 0, 1 );
is ( $fy->manager, '', 'AddScrollbars optional y bar hides' );
$frame->_scrollbar_set ( 'y', 0, 0.5 );
is ( $fy->manager, 'pack', 'AddScrollbars optional y bar appears' );

$frame->scrollbars     ('sw');
$frame->_scrollbar_set ( 'x', 0, 1 );
$frame->_scrollbar_set ( 'y', 0, 1 );
is ( $fx->manager, 'pack', 'AddScrollbars non-optional x bar remains' );
is ( $fy->manager, 'pack', 'AddScrollbars non-optional y bar remains' );
my $fcorner = $frame->Subwidget ('corner');
ok ( $fcorner, 'AddScrollbars advertises a corner widget' );
$mw->update;
is ( $fcorner->manager, 'place', 'AddScrollbars corner fills the gap' );
$frame->scrollbars     ('osow');
$frame->_scrollbar_set ( 'x', 0, 1 );
$frame->_scrollbar_set ( 'y', 0, 0.5 );
is ( $fcorner->manager, '', 'AddScrollbars corner hides with one bar' );
$frame->_scrollbar_set ( 'x', 0, 0.5 );
is ( $fcorner->manager, 'place', 'AddScrollbars corner appears with both bars' );

my $config_scrolled = $mw->Scrolled ( 'Text', -scrollbars => 'se' );
my $scrolled_bg     = $config_scrolled->configure ('-background');
is ( ref($scrolled_bg), 'ARRAY',       'Scrolled configure single native option' );
is ( $scrolled_bg->[0], '-background', 'Scrolled option row name' );
$config_scrolled->destroy;

$frame->destroy;
$mw->destroy;
done_testing;
