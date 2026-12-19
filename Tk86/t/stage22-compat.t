use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86 ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub bind_script {
    my ( $tag, $sequence ) = @_;
    my $script = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    return defined($script) ? $script : '';
}

sub focus_widget {
    my ($widget) = @_;
    Tk86::invoke ( 'focus', '-force', $widget->PathName );
    $mw->update;
    return;
}

# 1. TixGrid public mouse/keyboard binding inventory.
{
    my $grid = $mw->TixGrid ( -width => 260, -height => 120 );
    $grid->pack;
    $grid->set ( $_, 0,  -text => "c$_" ) for 0 .. 2;
    $grid->set ( 0,  $_, -text => "r$_" ) for 1 .. 2;
    $mw->update;
    my $canvas = $grid->Subwidget ('canvas');
    for my $sequence (
        qw(<ButtonPress-1> <Shift-ButtonPress-1> <Control-ButtonPress-1>
        <ButtonRelease-1> <B1-Motion> <Control-B1-Motion> <B1-Leave>
        <B1-Enter> <Control-B1-Leave> <Control-B1-Enter> <Double-Button-1>
        <Left> <Right> <Up> <Down> <Shift-Left> <Shift-Right> <Shift-Up>
        <Shift-Down> <Control-Home> <Control-End> <space> <Return>)
        )
    {
        ok ( length( bind_script ( $canvas->PathName, $sequence ) ),
            "TixGrid canvas binds $sequence" );
    }
    ok (
        length( bind_script ( 'Tk86::Canvas', '<Next>' ) ),
        'TixGrid canvas inherits Canvas Next scrolling'
    );
    ok (
        length( bind_script ( 'Tk86::Canvas', '<Prior>' ) ),
        'TixGrid canvas inherits Canvas Prior scrolling'
    );
    ok (
        length( bind_script ( 'Tk86::Canvas', '<4>' ) ),
        'TixGrid canvas inherits Canvas Button-4 scrolling'
    );
    ok (
        length( bind_script ( 'Tk86::Canvas', '<5>' ) ),
        'TixGrid canvas inherits Canvas Button-5 scrolling'
    );
    $grid->destroy;
}

# 2. TixGrid mouse event dispatch and state transitions.
{
    my $grid = $mw->TixGrid ( -width => 260, -height => 120 );
    $grid->pack;
    $grid->set ( $_, 0,  -text => "c$_" ) for 0 .. 2;
    $grid->set ( 0,  $_, -text => "r$_" ) for 1 .. 2;
    $mw->update;
    my $canvas = $grid->Subwidget ('canvas');
    focus_widget ($canvas);

    my ( $browse_x, $browse_y, @drag, @drop );
    $grid->configure (
        -browsecmd => sub { $browse_x = $_[1]; $browse_y = $_[2] },
        -dragcmd   => sub { @drag     = @_[ 1 .. 4 ] },
        -dropcmd   => sub { @drop     = @_[ 1 .. 4 ] },
    );
    my ( $x0, $y0, $x1, $y1, $x2, $y2 ) = ( 10, 10, 90, 30, 170, 50 );

    $canvas->eventGenerate ( '<ButtonPress-1>', -x => $x0, -y => $y0, -when => 'now' );
    $mw->update;
    is        ( $grid->GetState, 2, 'TixGrid ButtonPress-1 enters state 2' );
    is_deeply ( [ $grid->anchor ], [ 0, 0 ], 'TixGrid ButtonPress-1 sets the anchor' );
    ok        ( $grid->selection ( 'includes', 0, 0 ), 'TixGrid ButtonPress-1 selects the cell' );
    is_deeply ( [ $browse_x, $browse_y ], [ 0, 0 ], 'TixGrid ButtonPress-1 invokes browsecmd' );

    $canvas->eventGenerate ( '<B1-Motion>', -x => $x1, -y => $y1, -state => 256, -when => 'now' );
    $mw->update;
    is        ( $grid->GetState, 4, 'TixGrid B1-Motion enters state 4' );
    is_deeply ( [ $grid->dropsite ('get') ], [ 1, 1 ], 'TixGrid B1-Motion updates the drop site' );
    is_deeply ( \@drag, [ 0, 0, 1, 1 ], 'TixGrid B1-Motion invokes dragcmd' );

    $canvas->eventGenerate (
        '<ButtonRelease-1>',
        -x     => $x1,
        -y     => $y1,
        -state => 256,
        -when  => 'now'
    );
    $mw->update;
    is        ( $grid->GetState, 0, 'TixGrid ButtonRelease-1 returns to state 0' );
    is_deeply ( \@drop, [ 0, 0, 1, 1 ], 'TixGrid ButtonRelease-1 invokes dropcmd' );

    $grid->configure       ( -selectmode => 'extended' );
    $grid->anchor          ( 'set', 0, 0 );
    $grid->selection       ('clear');
    $grid->selection       ( 'set', 0, 0 );
    $canvas->eventGenerate ( '<Shift-ButtonPress-1>', -x => $x1, -y => $y1, -when => 'now' );
    $mw->update;
    is ( $grid->GetState, 2, 'TixGrid Shift-ButtonPress-1 enters state 2' );
    ok ( $grid->selection ( 'includes', 1, 1 ),
        'TixGrid Shift-ButtonPress-1 extends the selection' );
    is_deeply ( [ $grid->anchor ], [ 0, 0 ], 'TixGrid Shift-ButtonPress-1 keeps the anchor' );
    $canvas->eventGenerate ( '<ButtonRelease-1>', -x => $x1, -y => $y1, -when => 'now' );
    $mw->update;
    is ( $grid->GetState, 0, 'TixGrid Shift click release returns to state 0' );

    my $control_grid = $mw->TixGrid ( -width => 260, -height => 120 );
    $control_grid->pack;
    $control_grid->set ( $_, 0,  -text => "c$_" ) for 0 .. 2;
    $control_grid->set ( 0,  $_, -text => "r$_" ) for 1 .. 2;
    $mw->update;
    my $control_canvas = $control_grid->Subwidget ('canvas');
    focus_widget ($control_canvas);
    $control_grid->configure ( -selectmode => 'extended' );
    $control_grid->anchor    ( 'set', 0, 0 );
    $control_grid->selection ('clear');
    $control_grid->selection ( 'set', 0, 0 );
    $control_canvas->eventGenerate (
        '<Control-ButtonPress-1>',
        -x     => $x1,
        -y     => $y1,
        -state => 4,
        -when  => 'now'
    );
    $mw->update;
    is ( $control_grid->GetState, 2, 'TixGrid Control-ButtonPress-1 enters state 2' );
    ok (
        $control_grid->selection ( 'includes', 1, 1 ),
        'TixGrid Control-ButtonPress-1 adds a cell'
    );
    is_deeply (
        [ $control_grid->anchor ],
        [ 1, 1 ],
        'TixGrid Control-ButtonPress-1 sets the clicked anchor'
    );
    $control_canvas->eventGenerate ( '<ButtonRelease-1>', -x => $x1, -y => $y1, -when => 'now' );
    $mw->update;
    $control_grid->Control_Button_1 ( $x1, $y1 );
    $mw->update;
    ok (
        !$control_grid->selection ( 'includes', 1, 1 ),
        'TixGrid Control_Button_1 toggles an included cell off'
    );
    $control_canvas->eventGenerate ( '<ButtonRelease-1>', -x => $x1, -y => $y1, -when => 'now' );
    $mw->update;

    $control_canvas->eventGenerate (
        '<Control-B1-Motion>',
        -x     => $x2,
        -y     => $y2,
        -state => 260,
        -when  => 'now'
    );
    $mw->update;
    is ( $control_grid->GetState, 4, 'TixGrid Control-B1-Motion enters state 4' );
    $control_canvas->eventGenerate ( '<ButtonRelease-1>', -x => $x2, -y => $y2, -when => 'now' );
    $mw->update;
    is ( $control_grid->GetState, 0, 'TixGrid release after Control motion returns to state 0' );
    $control_grid->destroy;

    $grid->configure       ( -state => 'disabled' );
    $grid->anchor          ( 'set', 0, 0 );
    $grid->selection       ('clear');
    $grid->selection       ( 'set', 0, 0 );
    $canvas->eventGenerate ( '<ButtonPress-1>', -x => $x1, -y => $y1, -when => 'now' );
    $mw->update;
    ok ( $grid->selection ( 'includes',  0, 0 ), 'disabled TixGrid keeps the existing selection' );
    ok ( !$grid->selection ( 'includes', 1, 1 ),
        'disabled TixGrid ignores ButtonPress-1 selection' );
    is ( $grid->GetState, 0, 'disabled TixGrid ignores ButtonPress-1 state changes' );
    $grid->configure ( -state => 'normal' );
    $grid->destroy;
}

# 3. TixGrid AutoScan bindings on leave/enter events.
{
    my $grid = $mw->TixGrid ( -width => 120, -height => 40 );
    $grid->pack;
    $grid->set ( 0, $_, -text => "row$_" ) for 0 .. 19;
    $mw->update;
    my $canvas = $grid->Subwidget ('canvas');
    focus_widget ($canvas);
    my $height = $canvas->Height;

    $canvas->eventGenerate (
        '<B1-Leave>',
        -x     => -10,
        -y     => $height + 10,
        -state => 256,
        -when  => 'now'
    );
    $mw->update;
    ok ( $grid->{_tixgrid_scan}, 'TixGrid B1-Leave starts AutoScan' );
    $canvas->eventGenerate ( '<B1-Enter>', -x => 10, -y => 10, -state => 256, -when => 'now' );
    $mw->update;
    ok ( !$grid->{_tixgrid_scan}, 'TixGrid B1-Enter cancels AutoScan' );

    $canvas->eventGenerate (
        '<Control-B1-Leave>',
        -x     => -10,
        -y     => $height + 10,
        -state => 260,
        -when  => 'now'
    );
    $mw->update;
    ok ( $grid->{_tixgrid_scan}, 'TixGrid Control-B1-Leave starts AutoScan' );
    $canvas->eventGenerate (
        '<Control-B1-Enter>',
        -x     => 10,
        -y     => 10,
        -state => 260,
        -when  => 'now'
    );
    $mw->update;
    ok ( !$grid->{_tixgrid_scan}, 'TixGrid Control-B1-Enter cancels AutoScan' );
    $grid->destroy;
}

# 4. TixGrid keyboard, scrolling, and activation bindings.
{
    my $grid = $mw->TixGrid ( -width => 260, -height => 120 );
    $grid->pack;
    $grid->set ( $_, 0,  -text => "c$_" ) for 0 .. 2;
    $grid->set ( 0,  $_, -text => "r$_" ) for 1 .. 2;
    $mw->update;
    my $canvas = $grid->Subwidget ('canvas');
    focus_widget ($canvas);
    my ( $browse_x, $browse_y, $command_x, $command_y );
    $grid->configure (
        -browsecmd => sub { $browse_x  = $_[1]; $browse_y  = $_[2] },
        -command   => sub { $command_x = $_[1]; $command_y = $_[2] },
    );
    $grid->configure ( -selectmode => 'extended' );
    $grid->anchor    ( 'set', 0, 0 );
    $grid->selection ('clear');
    $grid->selection ( 'set', 0, 0 );

    $canvas->eventGenerate ( '<Right>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $grid->anchor ], [ 1, 0 ], 'TixGrid Right moves the active cell' );
    $canvas->eventGenerate ( '<Down>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $grid->anchor ], [ 1, 1 ], 'TixGrid Down moves the active cell' );
    $canvas->eventGenerate ( '<Left>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $grid->anchor ], [ 0, 1 ], 'TixGrid Left moves the active cell' );
    $canvas->eventGenerate ( '<Up>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $grid->anchor ], [ 0, 0 ], 'TixGrid Up moves the active cell' );

    $grid->selection       ('clear');
    $canvas->eventGenerate ( '<Shift-Right>', -when => 'now' );
    $mw->update;
    ok ( $grid->selection ( 'includes', 1, 0 ),
        'TixGrid Shift-Right extends the active selection' );
    $canvas->eventGenerate ( '<Shift-Down>', -when => 'now' );
    $mw->update;
    ok ( $grid->selection ( 'includes', 1, 1 ), 'TixGrid Shift-Down extends the active selection' );

    $canvas->eventGenerate ( '<Control-End>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $grid->anchor ], [ 2, 2 ], 'TixGrid Control-End moves to the last cell' );
    $canvas->eventGenerate ( '<Control-Home>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $grid->anchor ], [ 0, 0 ], 'TixGrid Control-Home moves to the first cell' );

    $grid->anchor          ( 'set', 1, 1 );
    $grid->selection       ('clear');
    $canvas->eventGenerate ( '<space>', -when => 'now' );
    $mw->update;
    ok ( $grid->selection ( 'includes', 1, 1 ), 'TixGrid space selects the active cell' );
    is_deeply (
        [ $browse_x, $browse_y ],
        [ 1,         1 ],
        'TixGrid space invokes browsecmd for the active cell'
    );
    $canvas->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is_deeply (
        [ $command_x, $command_y ],
        [ 1,          1 ],
        'TixGrid Return invokes command for the active cell'
    );
    $grid->destroy;

    my $tall = $mw->TixGrid ( -width => 120, -height => 40 );
    $tall->pack;
    $tall->set ( 0, $_, -text => "row$_" ) for 0 .. 19;
    $mw->update;
    my $tall_canvas = $tall->Subwidget ('canvas');
    focus_widget ($tall_canvas);
    $tall->yview ( 'moveto', 0 );
    $mw->update;
    $tall_canvas->eventGenerate ( '<Next>', -when => 'now' );
    $mw->update;
    my @next = Tk86::splitList ( $tall->yview );
    cmp_ok ( $next[0], '>', 0, 'TixGrid Next scrolls a page down' );
    $tall_canvas->eventGenerate ( '<Prior>', -when => 'now' );
    $mw->update;
    my @prior = Tk86::splitList ( $tall->yview );
    cmp_ok ( $prior[0], '<', $next[0], 'TixGrid Prior scrolls a page up' );
    $tall_canvas->eventGenerate ( '<5>', -when => 'now' );
    $mw->update;
    my @wheel5 = Tk86::splitList ( $tall->yview );
    cmp_ok ( $wheel5[0], '>', $prior[0], 'TixGrid Button-5 scrolls down' );
    $tall_canvas->eventGenerate ( '<4>', -when => 'now' );
    $mw->update;
    my @wheel4 = Tk86::splitList ( $tall->yview );
    cmp_ok ( $wheel4[0], '<', $wheel5[0], 'TixGrid Button-4 scrolls up' );
    $tall->destroy;
}

$mw->destroy;
done_testing ();
