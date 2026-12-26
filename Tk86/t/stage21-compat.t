use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86        ();
use Tk86::HList ();
use Tk86::TList ();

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

sub listbox_row_y {
    my ( $listbox, $row ) = @_;
    my @bbox = Tk86::splitList ( $listbox->bbox ($row) );
    if ( @bbox >= 4 && $bbox[3] > 0 ) {
        return int( $bbox[1] + $bbox[3] / 2 );
    }
    for my $y ( 0 .. 2000 ) {
        my $nearest = eval { $listbox->nearest ($y) };
        return $y if defined($nearest) && $nearest == $row;
    }
    return 10 + $row * 20;
}

# 1. HList keyboard, wheel, mouse, and selection/anchor bindings.
{
    my $hlist = $mw->HList ( -width => 140, -height => 40 );
    $hlist->pack;
    $hlist->add ( "item$_", -text => "item$_" ) for 0 .. 19;
    $mw->update;
    my $canvas = $hlist->Subwidget ('canvas');
    focus_widget ($canvas);

    for my $sequence (
        qw(<Home> <End> <MouseWheel> <space> <Return>
        <Shift-ButtonPress-1> <Control-ButtonPress-1>
        <Control-Double-ButtonPress-1> <Control-ButtonRelease-1>
        <Double-ButtonRelease-1> <Control-B1-Motion> <B1-Leave> <B1-Enter>)
        )
    {
        ok ( length( bind_script ( $canvas->PathName, $sequence ) ),
            "HList canvas binds $sequence" );
    }

    $hlist->yview ( 'moveto', 1 );
    $mw->update;
    $canvas->eventGenerate ( '<Home>', -when => 'now' );
    $mw->update;
    my @home = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $home[0], '<=', 0.01, 'HList Home scrolls to the top' );

    $canvas->eventGenerate ( '<End>', -when => 'now' );
    $mw->update;
    my @end = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $end[1], '>=', 0.99, 'HList End scrolls to the bottom' );

    $hlist->yview ( 'moveto', 0 );
    $mw->update;
    $canvas->eventGenerate ( '<Next>', -when => 'now' );
    $mw->update;
    my @next = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $next[0], '>', 0, 'HList Next scrolls a page down' );
    $canvas->eventGenerate ( '<Prior>', -when => 'now' );
    $mw->update;
    my @prior = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $prior[0], '<', $next[0], 'HList Prior scrolls a page up' );

    $hlist->yview ( 'moveto', 0 );
    $mw->update;
    $canvas->eventGenerate ( '<5>', -when => 'now' );
    $mw->update;
    my @wheel5 = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $wheel5[0], '>', 0, 'HList Button-5 scrolls down' );
    $canvas->eventGenerate ( '<4>', -when => 'now' );
    $mw->update;
    my @wheel4 = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $wheel4[0], '<', $wheel5[0], 'HList Button-4 scrolls up' );

    $hlist->yview ( 'moveto', 0 );
    $mw->update;
    $canvas->eventGenerate ( '<MouseWheel>', -delta => -120, -when => 'now' );
    $mw->update;
    my @mousewheel = Tk86::splitList ( $hlist->yview );
    cmp_ok ( $mousewheel[0], '>', 0, 'HList MouseWheel scrolls the list' );
    $hlist->destroy;
}

# 2. HList KeyboardBrowse/KeyboardActivate bindings and selection semantics.
{
    my $hlist = $mw->HList ( -width => 140, -height => 80 );
    $hlist->pack;
    $hlist->add ( 'first',  -text => 'first' );
    $hlist->add ( 'second', -text => 'second' );
    $hlist->add ( 'third',  -text => 'third' );
    $hlist->indicator ( 'create', 'first', -text => '+' );
    my @indicator_events;
    my ( $browse, $browse_calls, $command ) = ( undef, 0, undef );
    $hlist->configure (
        -indicatorcmd => sub { push @indicator_events, [ @_[ 1, 2 ] ] },
        -browsecmd    => sub { $browse  = $_[1]; $browse_calls++ },
        -command      => sub { $command = $_[1] },
    );
    $mw->update;
    my $canvas = $hlist->Subwidget ('canvas');
    focus_widget ($canvas);

    $hlist->anchor    ( 'set', 'first' );
    $hlist->selection ( 'set', 'third' );
    is ( $hlist->info ('anchor'), 'first', 'HList selection set does not replace the anchor' );
    is_deeply ( [ $hlist->info ('selection') ],
        ['third'], 'HList selection set keeps the selected entry' );

    $canvas->eventGenerate ( '<space>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $hlist->info ('selection') ], ['first'], 'HList space selects the anchor entry' );
    is        ( $browse, 'first', 'HList space invokes browsecmd for the anchor' );
    is_deeply (
        \@indicator_events,
        [ [ 'first', '<Activate>' ] ],
        'HList space activates the anchor indicator'
    );

    my $browse_before_return = $browse_calls;
    $hlist->anchor         ( 'set', 'second' );
    $hlist->selection      ( 'set', 'first' );
    $canvas->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $hlist->info ('selection') ],
        ['second'], 'HList Return selects the anchor entry' );
    is ( $command,      'second',              'HList Return invokes the command for the anchor' );
    is ( $browse_calls, $browse_before_return, 'HList Return does not invoke browsecmd' );

    $hlist->configure      ( -selectmode => 'extended' );
    $hlist->anchor         ( 'set', 'first' );
    $hlist->selection      ('clear');
    $hlist->selection      ( 'set', 'first' );
    $canvas->eventGenerate ( '<Shift-ButtonPress-1>', -x => 10, -y => 30, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $hlist->info ('selection') ],
        [ 'first', 'second' ],
        'HList Shift-ButtonPress-1 extends the selection'
    );
    is ( $hlist->info ('anchor'), 'first', 'HList Shift click keeps the existing anchor' );

    $canvas->eventGenerate ( '<Control-ButtonPress-1>', -x => 10, -y => 50, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $hlist->info ('selection') ],
        [ 'first', 'second', 'third' ],
        'HList Control-ButtonPress-1 adds an entry'
    );
    is ( $hlist->info ('anchor'), 'first', 'HList Control click keeps the existing anchor' );
    $canvas->eventGenerate ( '<Control-ButtonRelease-1>', -x => 10, -y => 50, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $hlist->info ('selection') ],
        [ 'first', 'second', 'third' ],
        'HList Control-ButtonRelease-1 keeps the selection'
    );

    my $unset = $mw->HList ( -width => 140, -height => 80, -selectmode => 'extended' );
    $unset->pack;
    $unset->add ( 'a', -text => 'a' );
    $unset->add ( 'b', -text => 'b' );
    $mw->update;
    my $unset_canvas = $unset->Subwidget ('canvas');
    focus_widget ($unset_canvas);
    $unset_canvas->eventGenerate ( '<Shift-ButtonPress-1>', -x => 10, -y => 30, -when => 'now' );
    $mw->update;
    is_deeply ( [ $unset->info ('selection') ],
        ['b'], 'HList Shift click without an anchor selects the clicked entry' );
    is ( $unset->info ('anchor'),
        'b', 'HList Shift click without an anchor sets the clicked entry as anchor' );

    $unset->destroy;
    $hlist->destroy;
}

# 3. TList listbox bindings, selection/anchor separation, and keyboard/mouse dispatch.
{
    my $tlist = $mw->TList ( -width => 24, -height => 5 );
    $tlist->pack   ( -fill => 'both', -expand => 1 );
    $tlist->insert ( 'end', 'one', 'two', 'three' );
    $mw->update;
    my $listbox = $tlist->Subwidget ('listbox');
    my @tags    = $listbox->bindtags;
    ok (
        ( grep { $_ eq 'Tk86::TList::Listbox' } @tags ),
        'TList inner listbox carries the TList::Listbox bind tag'
    );
    ok (
        (
            grep { $_ eq '::tk86TListAction' }
                Tk86::splitList ( Tk86::invoke ( 'info', 'commands', '::tk86TListAction' ) )
        ),
        'TList installs the ::tk86TListAction string dispatcher'
    );
    like (
        bind_script ( 'Tk86::TList::Listbox', '<Shift-ButtonPress-1>' ),
        qr/::tk86TListAction Shift %W %x %y; break/,
        'TList Shift-ButtonPress-1 uses the string dispatcher before the native class'
    );
    like (
        bind_script ( 'Tk86::TList::Listbox', '<Control-ButtonPress-1>' ),
        qr/::tk86TListAction Ctrl %W %x %y; break/,
        'TList Control-ButtonPress-1 uses the string dispatcher before the native class'
    );
    like (
        bind_script ( 'Tk86::TList::Listbox', '<Control-Double-ButtonPress-1>' ),
        qr/::tk86TListAction Ctrl %W %x %y; break/,
        'TList Control-Double-ButtonPress-1 uses the string dispatcher'
    );

    for my $sequence (
        qw(<space> <Left> <Right> <Return> <Control-ButtonRelease-1>
        <Control-B1-Motion> <B1-Enter>)
        )
    {
        ok ( length( bind_script ( $listbox->PathName, $sequence ) ),
            "TList inner listbox binds $sequence" );
    }

    my ( $browse, $command ) = ( undef, undef );
    $tlist->configure (
        -browsecmd => sub { $browse  = $_[1] },
        -command   => sub { $command = $_[1] },
    );
    $tlist->anchor    ( 'set', 0 );
    $tlist->selection ( 'set', 1 );
    is        ( $tlist->info ('anchor'), 0, 'TList selection set does not replace the anchor' );
    is_deeply ( [ $tlist->info ('selection') ], [1], 'TList selection set keeps the selected row' );

    $tlist->anchor    ( 'set', 2 );
    $tlist->selection ('clear');
    $tlist->selection ( 'set', 0 );
    is ( $tlist->KeyboardBrowse, $tlist, 'TList KeyboardBrowse returns the widget' );
    is_deeply ( [ $tlist->info ('selection') ], [2],
        'TList KeyboardBrowse selects the anchor row' );
    is ( $browse, 2, 'TList KeyboardBrowse invokes browsecmd for the anchor' );

    $tlist->anchor    ( 'set', 1 );
    $tlist->selection ('clear');
    $tlist->selection ( 'set', 0 );
    is ( $tlist->KeyboardActivate, $tlist, 'TList KeyboardActivate returns the widget' );
    is_deeply ( [ $tlist->info ('selection') ],
        [1], 'TList KeyboardActivate selects the anchor row' );
    is ( $command, 1, 'TList KeyboardActivate invokes the command for the anchor' );

    $tlist->anchor    ( 'set', 2 );
    $tlist->selection ('clear');
    $tlist->selection ( 'set', 0 );
    $tlist->configure ( -state => 'disabled' );
    ( $browse, $command ) = ( undef, undef );
    $tlist->KeyboardBrowse;
    $tlist->KeyboardActivate;
    is_deeply ( [ $tlist->info ('selection') ],
        [0], 'disabled TList keyboard actions do not replace the selection' );
    ok ( !defined $browse && !defined $command,
        'disabled TList keyboard actions do not invoke callbacks' );
    $tlist->configure ( -state => 'normal' );

    focus_widget ($listbox);
    $tlist->anchor          ( 'set', 1 );
    $tlist->selection       ('clear');
    $tlist->selection       ( 'set', 0 );
    $listbox->eventGenerate ( '<space>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $tlist->info ('selection') ], [1], 'TList space binding selects the anchor row' );
    is        ( $browse, 1, 'TList space binding invokes browsecmd for the anchor' );

    $tlist->anchor          ( 'set', 2 );
    $tlist->selection       ('clear');
    $tlist->selection       ( 'set', 0 );
    $listbox->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $tlist->info ('selection') ], [2],
        'TList Return binding selects the anchor row' );
    is ( $command, 2, 'TList Return binding invokes the command for the anchor' );

    $tlist->configure ( -selectmode => 'extended' );
    $tlist->anchor    ( 'set', 0 );
    $tlist->selection ('clear');
    $tlist->selection ( 'set', 0 );
    my $y1 = listbox_row_y ( $listbox, 1 );
    my $y2 = listbox_row_y ( $listbox, 2 );
    $listbox->eventGenerate ( '<Shift-Button-1>', -x => 5, -y => $y1, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $tlist->info ('selection') ],
        [ 0, 1 ],
        'TList Shift-Button-1 extends the selection'
    );
    is ( $tlist->info ('anchor'), 0, 'TList Shift click keeps the anchor' );
    $listbox->eventGenerate ( '<Control-Button-1>', -x => 5, -y => $y2, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $tlist->info ('selection') ],
        [ 0, 1, 2 ],
        'TList Control-Button-1 adds an entry without native double-toggle'
    );
    is ( $tlist->info ('anchor'), 0, 'TList Control click keeps the anchor' );
    $listbox->eventGenerate ( '<Control-Button-1>', -x => 5, -y => $y2, -when => 'now' );
    $mw->update;
    is_deeply (
        [ $tlist->info ('selection') ],
        [ 0, 1 ],
        'TList Control-Button-1 toggles an included entry off'
    );
    is ( $tlist->info ('anchor'), 0, 'TList Control toggle keeps the anchor' );

    $tlist->destroy;
}

# 4. TList image mode uses HList keyboard bindings through the TList callbacks.
{
    my $tlist = $mw->TList (
        -itemtype => 'imagetext',
        -width    => 200,
        -height   => 80,
    );
    $tlist->pack;
    $tlist->insert ( 'end', [ 'a', 'Alpha' ], [ 'b', 'Beta' ], [ 'c', 'Gamma' ] );
    $mw->update;
    my ( $browse, $command ) = ( undef, undef );
    $tlist->configure (
        -browsecmd => sub { $browse  = $_[1] },
        -command   => sub { $command = $_[1] },
    );
    my $hlist  = $tlist->Subwidget ('hlist');
    my $canvas = $hlist->Subwidget ('canvas');
    ok (
        length( bind_script ( $canvas->PathName, '<MouseWheel>' ) ),
        'image TList HList canvas inherits the MouseWheel binding'
    );

    $tlist->anchor    ( 'set', 1 );
    $tlist->selection ( 'set', 0 );
    is ( $hlist->info ('anchor'), 'row1', 'image TList selection set keeps the HList anchor' );
    is_deeply ( [ $hlist->info ('selection') ],
        ['row0'], 'image TList selection set keeps the HList selection' );
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<space>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $tlist->info ('selection') ], [1], 'image TList space selects the anchor entry' );
    is        ( $browse, 1, 'image TList space invokes TList browsecmd' );

    $tlist->anchor         ( 'set', 2 );
    $tlist->selection      ( 'set', 0 );
    $canvas->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is_deeply ( [ $tlist->info ('selection') ], [2],
        'image TList Return selects the anchor entry' );
    is ( $command, 2, 'image TList Return invokes TList command' );

    $tlist->destroy;
}

$mw->destroy;
done_testing ();
