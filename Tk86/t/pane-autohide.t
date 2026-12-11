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

$mw->destroy;
done_testing ();
