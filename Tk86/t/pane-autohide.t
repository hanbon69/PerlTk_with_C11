use v5.44;
use Test::More;
use Time::HiRes qw(sleep);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

{
    my $pane = $mw->Pane ( -scrollbars => 'se' );
    my $xsb  = $pane->Subwidget ('xscrollbar');
    my $ysb  = $pane->Subwidget ('yscrollbar');
    is ( $xsb->manager,               'pack', 'Pane packs the horizontal scrollbar by default' );
    is ( $ysb->manager,               'pack', 'Pane packs the vertical scrollbar by default' );
    is ( $pane->cget ('-scrollbars'), 'se',   'Pane scrollbars option' );
    $pane->destroy;
}

{
    my $pane = $mw->Pane ( -scrollbars => 'osoe' );
    my $xsb  = $pane->Subwidget ('xscrollbar');
    my $ysb  = $pane->Subwidget ('yscrollbar');
    is ( $xsb->manager, 'pack', 'autohide shows the horizontal scrollbar initially' );
    is ( $ysb->manager, 'pack', 'autohide shows the vertical scrollbar initially' );

    $pane->_scrollbar_set ( 'x', 0, 1 );
    is ( $xsb->manager, '',     'autohide hides the horizontal scrollbar when fully visible' );
    is ( $ysb->manager, 'pack', 'horizontal hide leaves the vertical scrollbar alone' );

    $pane->_scrollbar_set ( 'x', 0, 0.5 );
    is ( $xsb->manager, 'pack', 'autohide restores the horizontal scrollbar when needed' );

    $pane->_scrollbar_set ( 'y', 0, 1 );
    is ( $ysb->manager, '', 'autohide hides the vertical scrollbar when fully visible' );

    $pane->configure ( -scrollbars => 'se' );
    is ( $pane->_autohide, 0,      'disabling the o flag turns autohide off' );
    is ( $xsb->manager,    'pack', 'disabling autohide repacks the horizontal scrollbar' );
    is ( $ysb->manager,    'pack', 'disabling autohide repacks the vertical scrollbar' );
    $pane->destroy;
}

{
    my $pane = $mw->Pane ( -scrollbars => 'osoe', -autohidetime => 50 );
    my $xsb  = $pane->Subwidget ('xscrollbar');
    is ( $pane->cget ('-autohidetime'), 50, 'Pane autohidetime option is exposed' );
    $pane->_scrollbar_set ( 'x', 0, 1 );
    is ( $xsb->manager, 'pack', 'delayed autohide keeps the scrollbar during the delay' );
    sleep 0.08;
    $mw->update;
    is ( $xsb->manager, '', 'delayed autohide hides after the timeout' );
    $pane->_scrollbar_set ( 'x', 0, 0.5 );
    $pane->_scrollbar_set ( 'x', 0, 1 );
    $pane->_scrollbar_set ( 'x', 0, 0.5 );
    sleep 0.08;
    $mw->update;
    is ( $xsb->manager, 'pack', 'showing again cancels the delayed hide' );
    $pane->destroy;
}

{
    my $pane = $mw->Pane ( -scrollbars => 'oe' );
    my $xsb  = $pane->Subwidget ('xscrollbar');
    my $ysb  = $pane->Subwidget ('yscrollbar');
    is ( $xsb->manager, '',     'Pane does not pack a disabled horizontal scrollbar' );
    is ( $ysb->manager, 'pack', 'Pane keeps the enabled vertical scrollbar' );
    $pane->destroy;
}

# Geometry manager compatibility hooks
{
    my $pane  = $mw->Pane ( -scrollbars => 'se' );
    my $inner = $pane->slave;
    isa_ok ( $inner, 'Tk86::Frame', 'Pane slave returns the inner frame' );
    $pane->pack;
    $pane->{_canvas}->configure ( -width => 120, -height => 80 );
    $pane->Manage ($inner);
    is ( $pane->{Slave}, $inner, 'Pane Manage records the slave' );
    ok ( $pane->{LayoutPending} & 2, 'Pane Manage queues a layout' );
    $mw->updateIdletasks;
    is ( $pane->{LayoutPending}, 0, 'Pane idle layout clears pending state' );

    $pane->QueueLayout (1);
    ok ( $pane->{LayoutPending} & 1, 'Pane QueueLayout records the reason' );
    $mw->updateIdletasks;
    is ( $pane->{LayoutPending}, 0, 'Pane QueueLayout runs Layout on idle' );

    $pane->SlaveGeometryRequest ($inner);
    ok ( $pane->{LayoutPending} & 1, 'Pane SlaveGeometryRequest queues a layout' );
    $mw->updateIdletasks;
    $pane->Layout;
    is ( $pane->{LayoutPending}, 0, 'Pane Layout clears pending state' );

    my @scroll_args;
    my $W = 100;
    my $X = Tk86::Pane::AdjustXY ( 200, \$W, 10, 'w', sub { push @scroll_args, @_ }, 1 );
    is        ( $X, 0, 'Pane AdjustXY aligns west sticky content' );
    is_deeply ( \@scroll_args, [ 0, 1 ], 'Pane AdjustXY notifies the scroll callback' );
    my $centered_W = 100;
    is ( Tk86::Pane::AdjustXY ( 150, \$centered_W, 20, '', undef, 1 ),
        25, 'Pane AdjustXY centers content when no sticky side is set' );
    is ( $centered_W, 100, 'Pane AdjustXY keeps the width when centered' );
    my $grow_W = 100;
    is ( Tk86::Pane::AdjustXY ( 150, \$grow_W, 20, 'nsew', undef, 1 ),
        0, 'Pane AdjustXY expands both-sticky content' );
    is ( $grow_W, 150, 'Pane AdjustXY grows the tracked width for both-sticky content' );

    $inner->Label ( -text => 'wide ' x 30 )->pack ( -anchor => 'w' );
    for my $index ( 1 .. 30 ) {
        $inner->Label ( -text => "row $index" )->pack ( -anchor => 'w' );
    }
    $mw->update;
    $pane->Layout;
    $pane->xyview ( 1, $pane, 'moveto', 0.5 );
    my @xview = Tk86::splitList ( $pane->xview );
    cmp_ok ( $xview[0], '>', 0, 'Pane xyview horizontal moveto scrolls the canvas' );
    $pane->xyview ( 0, $pane, 'moveto', 0.5 );
    my @yview = Tk86::splitList ( $pane->yview );
    cmp_ok ( $yview[0], '>', 0, 'Pane xyview vertical moveto scrolls the canvas' );

    $pane->LostSlave ($inner);
    ok ( !defined $pane->{Slave}, 'Pane LostSlave clears the slave record' );
    $pane->destroy;
}

$mw->destroy;
done_testing ();
