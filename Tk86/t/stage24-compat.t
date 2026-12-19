use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub bind_script {
    my ( $tag, $sequence ) = @_;
    my $script = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    return defined($script) ? $script : '';
}

sub item_click {
    my ( $list, $index ) = @_;
    my $canvas = $list->Subwidget ('canvas');
    my @box    = Tk86::splitList ( $canvas->bbox ( $list->{_items}[$index]{rect_id} ) );
    return ( $box[0] + 2 - $canvas->canvasx (0), $box[1] + 2 - $canvas->canvasy (0), );
}

# 1. IconList default options and configure row behavior.
{
    my $list = $mw->IconList;
    is ( $list->cget ('-browsecmd'),        undef,     'IconList browsecmd default' );
    is ( $list->cget ('-command'),          undef,     'IconList command default' );
    is ( $list->cget ('-font'),             undef,     'IconList font default' );
    is ( $list->cget ('-foreground'),       undef,     'IconList foreground default' );
    is ( $list->cget ('-multiple'),         0,         'IconList multiple default' );
    is ( $list->cget ('-selectmode'),       'browse',  'IconList selectmode default' );
    is ( $list->cget ('-selectbackground'), '#a0a0ff', 'IconList selectbackground default' );
    is ( $list->cget ('-itemwidth'),        undef,     'IconList itemwidth default' );
    is ( $list->cget ('-itemheight'),       undef,     'IconList itemheight default' );
    is ( $list->cget ('-autocenter'),       0,         'IconList autocenter default' );
    is ( $list->cget ('-anchor'),           'w',       'IconList anchor default' );

    my $multiple_row = $list->configure ('-multiple');
    is ( ref($multiple_row), 'ARRAY',     'IconList single configure returns an arrayref' );
    is ( $multiple_row->[0], '-multiple', 'IconList configure row option name' );
    is ( $multiple_row->[4], 0,           'IconList configure row default value' );

    $list->configure (
        -multiple         => 1,
        -selectmode       => 'extended',
        -selectbackground => '#123456',
        -autocenter       => 1,
        -anchor           => 'e',
        -itemwidth        => 80,
        -itemheight       => 30,
        -font             => 'TkFixedFont',
        -fg               => '#334455',
    );
    is ( $list->cget ('-multiple'),         1,             'IconList multiple configures' );
    is ( $list->cget ('-selectmode'),       'extended',    'IconList selectmode configures' );
    is ( $list->cget ('-selectbackground'), '#123456',     'IconList selectbackground configures' );
    is ( $list->cget ('-autocenter'),       1,             'IconList autocenter configures' );
    is ( $list->cget ('-anchor'),           'e',           'IconList anchor configures' );
    is ( $list->cget ('-itemwidth'),        80,            'IconList itemwidth configures' );
    is ( $list->cget ('-itemheight'),       30,            'IconList itemheight configures' );
    is ( $list->cget ('-font'),             'TkFixedFont', 'IconList font configures' );
    is ( $list->cget ('-foreground'),       '#334455',     'IconList -fg configures foreground' );
    my $row = $list->configure ('-selectbackground');
    is ( $row->[4], '#123456', 'IconList configure row reflects changed value' );

    $list->Add       ( undef, 'one', 'two' );
    $list->Selection ( 'set', 0 );
    my $canvas      = $list->Subwidget ('canvas');
    my ($selection) = Tk86::splitList ( $canvas->find ( 'withtag', 'selection' ) );
    is ( $canvas->itemcget ( $selection, '-fill' ),
        '#123456', 'IconList selection drawing uses configured selectbackground' );
    $list->destroy;
}

# 2. IconList canvas bind tags and Tk 8.4 binding inventory.
{
    my $list = $mw->IconList;
    $list->pack;
    $list->Add ( undef, 'alpha', 'beta', 'gamma' );
    $mw->update;
    my $canvas = $list->Subwidget ('canvas');
    my @tags   = $canvas->bindtags;
    is ( scalar(@tags), 3,                      'IconList canvas has three bind tags' );
    is ( $tags[0],      $canvas->PathName,      'IconList canvas path is the first bind tag' );
    is ( $tags[1], $canvas->toplevel->PathName, 'IconList canvas toplevel is the second bind tag' );
    is ( $tags[2], 'all',                       'IconList canvas all tag is last' );
    ok (
        !( grep { $_ eq 'Tk86::Canvas' || $_ eq 'Canvas' } @tags ),
        'IconList canvas removes standard Canvas class bind tags'
    );

    for my $sequence (
        qw(<Configure> <Button-1> <B1-Motion> <Control-B1-Motion>
        <Shift-B1-Motion> <ButtonRelease-1> <Control-Button-1>
        <Shift-Button-1> <Double-ButtonRelease-1>
        <Control-Double-ButtonRelease-1> <Shift-Double-ButtonRelease-1>
        <B1-Leave> <B1-Enter> <Up> <Down> <Left> <Right> <Return>
        <KeyPress> <Control-KeyPress> <Alt-KeyPress> <Meta-KeyPress>)
        )
    {
        ok ( length( bind_script ( $canvas->PathName, $sequence ) ),
            "IconList canvas binds $sequence" );
    }
    is (
        bind_script ( $canvas->PathName, '<2>' ),
        '%W scan mark %x %y',
        'IconList Button-2 starts canvas scan'
    );
    is (
        bind_script ( $canvas->PathName, '<B2-Motion>' ),
        '%W scan dragto %x %y',
        'IconList B2-Motion drags canvas scan'
    );
    is (
        bind_script ( $canvas->PathName, '<Home>' ),
        '%W xview moveto 0',
        'IconList Home scrolls to the left edge'
    );
    is (
        bind_script ( $canvas->PathName, '<End>' ),
        '%W xview moveto 1',
        'IconList End scrolls to the right edge'
    );
    $list->destroy;
}

# 3. IconList mouse, keyboard, and cancellation event behavior.
{
    my $list = $mw->IconList ( -width => 300, -height => 120 );
    $list->pack;
    $list->Add ( undef, 'alpha', 'beta', 'gamma', 'delta' );
    $mw->update;
    my $canvas = $list->Subwidget ('canvas');
    Tk86::invoke ( 'focus', '-force', $canvas->PathName );
    $mw->update;
    my ( $x0, $y0 ) = item_click ( $list, 0 );
    my ( $x2, $y2 ) = item_click ( $list, 2 );

    $canvas->eventGenerate ( '<ButtonPress-1>', -x => $x0, -y => $y0, -when => 'now' );
    $mw->update;
    is_deeply ( [ $list->Curselection ], [0], 'IconList ButtonPress-1 selects the clicked item' );
    is        ( $list->{_dragging}, 1, 'IconList ButtonPress-1 starts dragging' );
    $canvas->eventGenerate ( '<B1-Motion>', -x => $x2, -y => $y2, -state => 256, -when => 'now' );
    $mw->update;
    is_deeply ( [ $list->Curselection ], [2], 'IconList B1-Motion updates the dragged selection' );
    $canvas->eventGenerate (
        '<ButtonRelease-1>',
        -x     => $x2,
        -y     => $y2,
        -state => 256,
        -when  => 'now'
    );
    $mw->update;
    is ( $list->{_dragging}, 0, 'IconList ButtonRelease-1 ends dragging' );

    $list->configure ( -multiple => 1 );
    $list->Selection ('clear');
    $list->Selection ( 'set', 0 );
    $list->{_anchor} = 0;
    $canvas->eventGenerate ( '<Shift-Button-1>', -x => $x2, -y => $y2, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $list->Curselection ],
        [ 0, 1, 2 ],
        'IconList Shift-Button-1 extends the selection'
    );
    $canvas->eventGenerate (
        '<Control-Button-1>',
        -x     => $x2,
        -y     => $y2,
        -state => 4,
        -when  => 'now'
    );
    $mw->update;
    is_deeply (
        [ $list->Curselection ],
        [ 0, 1 ],
        'IconList Control-Button-1 toggles an included item off'
    );

    my $command_value;
    $list->configure       ( -command => sub { $command_value = $_[1] } );
    $list->Selection       ('clear');
    $list->Selection       ( 'set', 1 );
    $canvas->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is ( $command_value, 'beta', 'IconList Return invokes command for the selected item' );

    $list->Selection ('clear');
    $list->Reset;
    $canvas->eventGenerate ( '<KeyPress>', -keysym => 'd', -when => 'now' );
    $mw->update;
    is_deeply ( [ $list->Curselection ], [3],
        'IconList KeyPress selects the matching prefix item' );
    is ( $list->{_accel}, 'd', 'IconList KeyPress records the prefix accelerator' );

    $list->Selection ('clear');
    $list->Selection ( 'set', 0 );
    $list->{_anchor} = 0;
    $canvas->eventGenerate ( '<Down>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $list->Curselection ], [1], 'IconList Down moves the selection' );
    $canvas->eventGenerate ( '<Up>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $list->Curselection ], [0], 'IconList Up moves the selection' );

    $list->Btn1   ( $x0, $y0 );
    $list->Leave1 ( $canvas->Width + 20, $y0 );
    ok ( $list->{_drag_after}, 'IconList Leave1 schedules AutoScan outside the canvas' );
    $list->CancelRepeat;
    ok ( !$list->{_drag_after}, 'IconList CancelRepeat cancels AutoScan' );
    $list->BtnRelease;
    $list->destroy;
}

# 4. IconList constructor options and geometry.
{
    my $list = $mw->IconList (
        -multiple         => 1,
        -selectmode       => 'multiple',
        -selectbackground => '#abcdef',
        -autocenter       => 1,
        -anchor           => 'e',
        -itemwidth        => 90,
        -itemheight       => 32,
        -font             => 'TkFixedFont',
        -foreground       => '#112233',
    );
    is ( $list->cget ('-multiple'),         1,          'IconList constructor multiple' );
    is ( $list->cget ('-selectmode'),       'multiple', 'IconList constructor selectmode' );
    is ( $list->cget ('-selectbackground'), '#abcdef',  'IconList constructor selectbackground' );
    is ( $list->cget ('-autocenter'),       1,          'IconList constructor autocenter' );
    is ( $list->cget ('-anchor'),           'e',        'IconList constructor anchor' );
    is ( $list->cget ('-itemwidth'),        90,         'IconList constructor itemwidth' );
    is ( $list->cget ('-itemheight'),       32,         'IconList constructor itemheight' );
    is ( $list->cget ('-font'),             'TkFixedFont', 'IconList constructor font' );
    is ( $list->cget ('-foreground'),       '#112233',     'IconList constructor foreground' );
    $list->Add ( undef, 'one' );
    $list->Arrange;
    my $canvas = $list->Subwidget ('canvas');
    my @box    = Tk86::splitList ( $canvas->bbox ( $list->{_items}[0]{rect_id} ) );
    is ( $box[2] - $box[0], 90, 'IconList constructor itemwidth sizes the cell' );
    is ( $box[3] - $box[1], 32, 'IconList constructor itemheight sizes the cell' );
    $list->destroy;
}

$mw->destroy;
done_testing ();
