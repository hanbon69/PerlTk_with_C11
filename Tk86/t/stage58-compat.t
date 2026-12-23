use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86           ();
use Tk86::Frame    ();
use Tk86::Menu     ();
use Tk86::Menubar  ();
use Tk86::Toplevel ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. MainWindow Menubar Tk 8.4 contract.
{
    my $menu = $mw->Menubar;
    isa_ok ( $menu, 'Tk86::Menu' );
    is     ( $menu->class,               'Menu',    'MainWindow Menubar winfo class' );
    is     ( $menu->winfo ('class'),     'Menu',    'MainWindow Menubar Menu class' );
    is     ( $menu->PathName,            '.menu',   'MainWindow Menubar path' );
    is     ( $menu->cget ('-type'),      'menubar', 'MainWindow Menubar type' );
    is     ( $menu->cget ('-tearoff'),   1,         'MainWindow Menubar default tearoff' );
    is     ( $mw->cget ('-menu'),        $menu,     'MainWindow -menu option tracks menubar' );
    is     ( $mw->Subwidget ('menubar'), $menu,     'MainWindow advertises menubar' );
    is     ( $mw->Menubar,               $menu,     'MainWindow Menubar reuses existing menu' );
    is     ( $mw->Menubar ( -tearoff => 0 ),
        $menu, 'MainWindow Menubar configure reuses existing menu' );
    is ( $menu->cget ('-tearoff'), 0, 'MainWindow Menubar configure updates tearoff' );
    my $row = $mw->configure ('-menu');
    is ( $row->[0], '-menu', 'MainWindow configure -menu query option' );
    is ( $row->[4], $menu,   'MainWindow configure -menu query current' );
}

# 2. Toplevel Menubar Tk 8.4 contract.
{
    my $top  = $mw->Toplevel;
    my $menu = $top->Menubar;
    isa_ok ( $menu, 'Tk86::Menu' );
    is ( $menu->class,             'Menu',                   'Toplevel Menubar winfo class' );
    is ( $menu->PathName,          $top->PathName . '.menu', 'Toplevel Menubar path' );
    is ( $menu->cget ('-type'),    'menubar',                'Toplevel Menubar type' );
    is ( $menu->cget ('-tearoff'), 1,                        'Toplevel Menubar default tearoff' );
    is ( $top->cget ('-menu'),        $menu, 'Toplevel -menu option tracks menubar' );
    is ( $top->Subwidget ('menubar'), $menu, 'Toplevel advertises menubar' );
    is ( $top->Menubar,               $menu, 'Toplevel Menubar reuses existing menu' );
    is ( $top->Menubar ( -tearoff => 0 ), $menu,
        'Toplevel Menubar configure reuses existing menu' );
    is ( $menu->cget ('-tearoff'), 0, 'Toplevel Menubar configure updates tearoff' );
    my $row = $top->configure ('-menu');
    is ( $row->[0], '-menu', 'Toplevel configure -menu query option' );
    is ( $row->[4], $menu,   'Toplevel configure -menu query current' );

    my $reuse_top = $mw->Toplevel;
    my $existing  = $reuse_top->Menu ( -tearoff => 1 );
    $reuse_top->configure ( -menu => $existing );
    is ( $reuse_top->Menubar, $existing, 'Toplevel Menubar reuses preconfigured -menu' );
    is ( $reuse_top->Menubar ( -tearoff => 0 ),
        $existing, 'Toplevel Menubar configures preconfigured menu' );
    is ( $existing->cget ('-tearoff'), 0, 'Toplevel preconfigured menu tearoff update' );
    $reuse_top->destroy;
    $top->destroy;
}

# 3. Frame Menubar extension remains a menubar menu.
{
    my $frame = $mw->Frame;
    my $menu  = $frame->Menubar;
    isa_ok ( $menu, 'Tk86::Menu' );
    is ( $menu->cget ('-type'), 'menubar',                  'Frame Menubar creates menubar type' );
    is ( $menu->PathName,       $frame->PathName . '.menu', 'Frame Menubar path' );
    is ( $frame->Subwidget ('menubar'),     $menu, 'Frame advertises menubar' );
    is ( $frame->Menubar,                   $menu, 'Frame Menubar reuses menu' );
    is ( $frame->Menubar ( -tearoff => 0 ), $menu, 'Frame Menubar configures existing menu' );
    is ( $menu->cget ('-tearoff'),          0,     'Frame Menubar tearoff update' );
    $frame->destroy;
}

# 4. Direct Menubar class compatibility and menu entries.
{
    my $legacy = Tk86::Menubar->new ($mw);
    isa_ok ( $legacy, 'Tk86::Menubar' );
    $legacy->destroy;
    my $menu = $mw->Menubar;
    $menu->add ( 'command', -label => 'Open', -command => sub { return } );
    is ( $menu->entrycget ( 0, '-label' ), 'Open', 'MainWindow menubar accepts entries' );
    is ( $menu->entrycget ( 0, '-label' ), 'Open', 'MainWindow menubar entry retained' );
}

$mw->destroy;
done_testing ();
