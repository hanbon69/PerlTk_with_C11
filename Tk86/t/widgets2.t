use v5.44;
use Test::More;
use File::Temp qw(tempdir);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

{
    my $pane = $mw->Pane ( -width => 200, -height => 120 );
    isa_ok ( $pane, 'Tk86::Pane' );
    my $inner = $pane->Subwidget ('frame');
    isa_ok ( $inner, 'Tk86::Frame', 'Pane inner frame' );
    my $label = $inner->Label ( -text => 'inside' );
    $label->pack;
    $mw->updateIdletasks;
    is ( $pane->slave, $inner, 'Pane slave' );
    $pane->configure ( -sticky => 'nw' );
    is ( $pane->cget ('-sticky'), 'nw', 'Pane sticky option' );
}

{
    my $frame = $mw->Frame ( -label => 'Group' );
    isa_ok ( $frame, 'Tk86::Frame' );
    my $label = $frame->Subwidget ('label');
    isa_ok ( $label, 'Tk86::Label', 'Frame label subwidget' );
    is     ( $label->cget ('-text'),  'Group', 'Frame -label creates a label' );
    is     ( $frame->cget ('-label'), 'Group', 'Frame cget -label' );
    $frame->configure ( -label => 'Updated' );
    is ( $frame->label, 'Updated', 'Frame configure updates the label' );
    my $row = $frame->configure ('-label');
    is ( $row->[4], 'Updated', 'Frame configure queries -label' );
    my $text = 'Variable';
    $frame->configure ( -labelVariable => \$text );
    ok ( $frame->labelVariable == \$text, 'labelVariable stores the scalar reference' );
    $frame->label ('FromVariable');
    is ( $text, 'FromVariable', 'label writes through the variable' );
    $frame->labelPack ( [ -side => 'top' ] );
    my @pack = $frame->labelPack;
    ok ( scalar(@pack), 'labelPack returns pack information' );
    $frame->labelPack ( [] );
    ok ( !$label->IsMapped, 'empty labelPack unpacks the label' );
    $frame->destroy;
}

{
    my $menubar = $mw->Menubar;
    isa_ok ( $menubar, 'Tk86::Menu' );
    is     ( $menubar->cget ('-type'), 'menubar', 'MainWindow Menubar creates a menubar menu' );
}

{
    my $delegate_frame = $mw->Frame;
    $delegate_frame->pack;
    my $delegate_inner = $delegate_frame->Frame;
    is ( $delegate_frame->Default ( 'inner', $delegate_inner ),
        $delegate_frame, 'Frame Default returns the frame' );
    is ( $delegate_frame->Subwidget ('inner'),
        $delegate_inner, 'Frame Default advertises the default widget' );
    is ( $delegate_inner->manager, 'pack', 'Frame Default packs the default widget' );
    $delegate_frame->bind ( '<Button-1>', sub { return } );
    ok ( length( Tk86::invoke ( 'bind', $delegate_inner->PathName, '<Button-1>' ) ),
        'Frame bind delegates to the default widget' );
    ok ( !length( Tk86::invoke ( 'bind', $delegate_frame->PathName, '<Button-1>' ) ),
        'Frame bind leaves the container unbound when delegated' );
    my $delegate_menu = $delegate_frame->menu;
    isa_ok ( $delegate_menu, 'Tk86::Menu', 'Frame menu delegates to the default widget' );
    $mw->update;
    Tk86::invoke ( 'focus', '-force', $mw->PathName );
    $delegate_frame->focus;
    is ( $delegate_frame->focusCurrent,
        $delegate_inner, 'Frame focus delegates to the default widget' );
    $delegate_frame->destroy;
}

{
    my $helper_frame = $mw->Frame;
    $helper_frame->pack;
    is ( $helper_frame->freeze_on_map, $helper_frame, 'Frame freeze_on_map returns the frame' );
    ok (
        ( grep { $_ eq 'Freeze' } $helper_frame->bindtags ),
        'Frame freeze_on_map adds the Freeze bindtag'
    );
    ok (
        length( Tk86::invoke ( 'bind', 'Freeze', '<Map>' ) ),
        'Frame freeze_on_map binds the Freeze Map class tag'
    );
    is ( $helper_frame->queuePack, $helper_frame, 'Frame queuePack returns the frame' );
    ok ( $helper_frame->{pack_pending}, 'Frame queuePack marks a pending layout' );
    $mw->updateIdletasks;
    ok ( !$helper_frame->{pack_pending}, 'Frame queuePack completes on idle' );
    is ( $helper_frame->packscrollbars, $helper_frame, 'Frame packscrollbars returns the frame' );
    my $helper_sb = $mw->Scrollbar;
    $helper_sb->set ( 0, 1 );
    my $helper_needed = 0;
    is ( $helper_frame->sbset ( $helper_sb, \$helper_needed, 0, 0.5 ),
        $helper_frame, 'Frame sbset returns the frame' );
    is ( $helper_sb->Needed, 1, 'Frame sbset updates the scrollbar' );
    is ( $helper_needed,     1, 'Frame sbset updates the needed cache' );
    ok ( $helper_frame->{pack_pending}, 'Frame sbset queues a layout when needed changes' );
    $mw->updateIdletasks;
    $helper_frame->destroy;
}

{
    my $menu_frame    = $mw->Frame;
    my $frame_menubar = $menu_frame->Menubar;
    isa_ok ( $frame_menubar, 'Tk86::Menu', 'Frame Menubar returns a menu' );
    is     ( $frame_menubar->cget ('-type'), 'menubar', 'Frame Menubar creates a menubar menu' );
    is ( $menu_frame->Subwidget ('menubar'), $frame_menubar, 'Frame Menubar advertises the menu' );
    is ( $menu_frame->Menubar, $frame_menubar, 'Frame Menubar reuses the existing menu' );
}

{
    my $nb = $mw->NBFrame;
    isa_ok ( $nb, 'Tk86::NBFrame' );
    my $one = $nb->add ( 'one', -label => 'One' );
    my $two = $nb->add ( 'two', -label => 'Two' );
    is_deeply ( [ $nb->pages ], [ 'one', 'two' ], 'NBFrame pages' );
    is ( $nb->activate ('two'),             undef, 'NBFrame activate returns undef' );
    is ( $nb->info ('active'),              'two', 'NBFrame activate selects the page' );
    is ( $nb->pagecget ( 'two', '-label' ), 'Two', 'NBFrame pagecget' );
    $nb->pageconfigure ( 'one', -label => 'First' );
    is ( $nb->pagecget ( 'one', '-label' ), 'First', 'NBFrame pageconfigure' );
    $nb->move ( 'two', 'one' );
    is_deeply ( [ $nb->pages ], [ 'two', 'one' ], 'NBFrame move' );
}

{
    my $list = $mw->TextList;
    isa_ok ( $list, 'Tk86::TextList' );
    $list->insert ( 'end', 'alpha', 'beta' );
    is ( $list->size,           2,       'TextList size' );
    is ( ( $list->get (0) )[0], 'alpha', 'TextList get' );
    $list->selection ( 'set', 1 );
    is_deeply ( [ $list->curselection ], [1], 'TextList curselection' );
    $list->delete (0);
    is ( $list->size, 1, 'TextList delete' );
}

{
    my $animation = $mw->Animation;
    isa_ok ( $animation, 'Tk86::Animation' );
    my $one = $mw->Photo;
    my $two = $mw->Photo;
    $animation->add_frame ( $one, $two );
    is ( $animation->frame_count,    2, 'Animation frame count' );
    is ( $animation->set_image (1),  1, 'Animation set image' );
    is ( $animation->next_image,     1, 'Animation next image wraps' );
    is ( $animation->{_frame_index}, 0, 'Animation next image wraps to the first frame' );
    $animation->start_animation (20);
    $animation->pause_animation;
    is ( $animation->period, 20, 'Animation period' );
}

{
    my $balloon = $mw->Balloon ( -initwait => 10 );
    isa_ok ( $balloon, 'Tk86::Balloon' );
    my $label = $mw->Label ( -text => 'target' );
    $label->pack;
    $mw->updateIdletasks;
    $balloon->attach ( $label, -msg => 'hint' );
    $balloon->{_client} = $label;
    $balloon->show;
    is ( $balloon->message, 'hint', 'Balloon message' );
    $balloon->hide;
    is ( $balloon->GetOption ( '-balloonmsg', $label ), 'hint', 'Balloon client option' );
}

{
    my $dir  = tempdir ( CLEANUP => 1 );
    my $list = $mw->Dirlist ( -directory => $dir );
    isa_ok ( $list, 'Tk86::Dirlist' );
    ok     ( $list->infoExists ( $list->fullpath ($dir) ), 'Dirlist root entry' );
}

{
    my $box = $mw->FBox ( -title => 'Choose', -initialdir => '.' );
    isa_ok ( $box, 'Tk86::FBox' );
    isa_ok ( $box, 'Tk86::FileSelect' );
    $box->destroy;
}

{
    require Tk86::AddScrollbars;
    require Tk86::widgets;
    Tk86::widgets->import (qw(Button Label Menu));
    ok ( Tk86::Button->can ('new'), 'widgets loader loaded Button' );
}

{
    my $scale = $mw->Scale (
        -from         => 0,
        -to           => 10,
        -resolution   => 1,
        -bigincrement => 5,
    );
    $scale->pack;
    $mw->update;
    isa_ok ( $scale, 'Tk86::Scale' );
    $scale->set       (0);
    $scale->Increment ( 'down', 'little' );
    is ( $scale->get, 1, 'Scale Increment raises the value by one resolution' );
    $scale->Increment ( 'up', 'little' );
    is ( $scale->get, 0, 'Scale Increment lowers the value toward from' );
    $scale->Increment ( 'down', 'big' );
    is ( $scale->get, 5, 'Scale Increment big uses bigincrement' );
    $scale->ControlPress ( 0, 0 );
    pass ('Scale ControlPress ignores non-trough coordinates');
    $scale->Activate ( 0, 0 );
    is ( $scale->cget ('-state'), 'normal', 'Scale Activate outside the slider stays normal' );
    $scale->EndDrag;
    pass ('Scale EndDrag completes');
    $scale->Enter ( 0, 0 );
    $scale->Leave;
    is ( $scale->cget ('-state'), 'normal', 'Scale Leave restores normal state' );
    $scale->ButtonDown ( 0, 0 );
    $scale->ButtonUp   ( 0, 0 );
    pass ('Scale ButtonDown and ButtonUp complete');
    $scale->{_dragging} = 1;
    $scale->{_delta_x}  = 0;
    $scale->{_delta_y}  = 0;
    $scale->Drag ( 0, 0 );
    pass ('Scale Drag completes while dragging');
    $scale->destroy;
}

{
    my $list = $mw->Listbox ( -height => 5 );
    $list->insert ( 'end', map { "item$_" } 1 .. 50 );
    $list->pack;
    my $scrollbar = $mw->Scrollbar ( -orient => 'vertical', -command => [ 'yview', $list ] );
    $list->configure ( -yscrollcommand => [ 'set', $scrollbar ] );
    $scrollbar->pack;
    $mw->update;
    my @scroll_start = Tk86::splitList ( $list->yview );
    $scrollbar->ScrlByUnits ( 'v', 5 );
    $mw->update;
    my @scroll_units = Tk86::splitList ( $list->yview );
    cmp_ok ( $scroll_units[0], '>', $scroll_start[0], 'Scrollbar ScrlByUnits scrolls the client' );
    $scrollbar->ScrlByPages ( 'v', 1 );
    $mw->update;
    my @scroll_pages = Tk86::splitList ( $list->yview );
    cmp_ok ( $scroll_pages[0], '>', $scroll_units[0], 'Scrollbar ScrlByPages scrolls by pages' );
    $scrollbar->ScrlToPos (0);
    $mw->update;
    my @scroll_top = Tk86::splitList ( $list->yview );
    cmp_ok ( $scroll_top[0], '==', 0, 'Scrollbar ScrlToPos returns to the start' );
    $scrollbar->ScrlByUnits ( 'h', 1 );
    is_deeply ( [ Tk86::splitList ( $list->yview ) ],
        [@scroll_top], 'Scrollbar ScrlByUnits ignores another orientation' );
    $scrollbar->ScrlTopBottom ( 0, 0 );
    pass ('Scrollbar ScrlTopBottom completes');
    my @select_view_before = Tk86::splitList ( $list->yview );
    $scrollbar->Select ( 'arrow2', 'noRepeat' );
    $mw->update;
    my @select_view_after = Tk86::splitList ( $list->yview );
    cmp_ok ( $select_view_after[0], '>', $select_view_before[0],
        'Scrollbar Select arrow2 scrolls the client' );
    $scrollbar->StartDrag ( 10, 10 );
    ok ( defined $scrollbar->{_init_pos}, 'Scrollbar StartDrag records the start position' );
    $scrollbar->Drag    ( 20, 20 );
    $scrollbar->EndDrag ( 20, 20 );
    pass ('Scrollbar Drag and EndDrag complete');
    $scrollbar->Enter  ( 5, 5 );
    $scrollbar->Motion ( 5, 5 );
    $scrollbar->Leave;
    pass ('Scrollbar Enter, Motion, and Leave complete');
    $scrollbar->ButtonDown ( 5, 5, 1 );
    $scrollbar->ButtonUp   ( 5, 5 );
    pass ('Scrollbar ButtonDown and ButtonUp complete');
    $scrollbar->destroy;
    $list->destroy;
}

ok (
    ( grep { $_ == $mw } Tk86::MainWindow->Existing ),
    'MainWindow Existing lists the live main window'
);

{
    my @create_options = Tk86::Frame->CreateOptions;
    ok ( ( grep { $_ eq '-colormap' } @create_options ), 'Frame CreateOptions includes -colormap' );
    my %args    = ( -colormap => 'newclass', -width => 12 );
    my @created = Tk86::Frame->CreateArgs ( $mw, \%args );
    ok ( ( grep { $_ eq '-colormap' } @created ), 'Frame CreateArgs extracts creation options' );
    ok ( !exists $args{-colormap},                'Frame CreateArgs removes extracted options' );
    require Tk86::Pixmap;
    require Tk86::Bitmap;
    is ( Tk86::Photo->Tk_image,  'photo',  'Photo Tk_image reports photo' );
    is ( Tk86::Pixmap->Tk_image, 'pixmap', 'Pixmap Tk_image reports pixmap' );
    is ( Tk86::Bitmap->Tk_image, 'bitmap', 'Bitmap Tk_image reports bitmap' );
}

{
    my $busy_root  = $mw->Frame;
    my $busy_child = $busy_root->Label ( -text => 'child' );
    my $restore    = [];
    Tk86::Widget::BusyRecurse ( $restore, $busy_root, 'watch', 1, 1 );
    is ( scalar( @{$restore} ), 2, 'BusyRecurse records restore callbacks for the tree' );
    ok (
        ( grep { $_ eq 'Busy' } $busy_root->bindtags ),
        'BusyRecurse adds the Busy bindtag to the parent'
    );
    ok (
        ( grep { $_ eq 'Busy' } $busy_child->bindtags ),
        'BusyRecurse adds the Busy bindtag to descendants'
    );
    while ( @{$restore} ) {
        my $callback = pop @{$restore};
        $callback-> ();
    }
    ok (
        !( grep { $_ eq 'Busy' } $busy_root->bindtags ),
        'BusyRecurse restore callbacks remove the Busy bindtag'
    );
}

{
    my $top = $mw->Toplevel ( -title => 'Menu Toplevel' );
    my $bar = $top->Menu    ( -type => 'menubar', -tearoff => 0 );
    $bar->Command   ( -label => 'File' );
    $top->configure ( -menu => $bar );
    is ( $top->menu, $bar, 'Toplevel menu returns the configured menubar' );
    $top->menu ( -relief => 'raised' );
    is ( $bar->cget ('-relief'), 'raised', 'Toplevel menu configures the menubar' );
    my $auto_top = $mw->Toplevel;
    my $auto_bar = $auto_top->menu;
    isa_ok ( $auto_bar, 'Tk86::Menu', 'Toplevel menu creates a menu on demand' );
    is ( $auto_top->cget ('-menu'), $auto_bar->PathName,
        'Toplevel menu attaches the created menu' );
    $auto_top->destroy;
    $top->destroy;
}

{
    my $icon_top = $mw->Toplevel;
    $icon_top->withdraw;
    my $icon_window = $icon_top->Icon ( -text => 'Tk86 Icon', -background => 'red' );
    isa_ok ( $icon_window, 'Tk86::Toplevel', 'Toplevel Icon creates an icon window' );
    my $resolved = $icon_top->Widget ( $icon_top->iconwindow );
    is ( $resolved, $icon_window, 'Toplevel Icon sets the iconwindow' );
    my $icon_label = ( $icon_window->children )[0];
    is ( $icon_label->cget ('-text'), 'Tk86 Icon', 'Toplevel Icon configures the label text' );
    is ( $icon_label->cget ('-background'), 'red',
        'Toplevel Icon configures the label background' );
    $icon_window->destroy;
    $icon_top->destroy;
}

{
    my @top_options = Tk86::Toplevel->CreateOptions;
    ok ( ( grep { $_ eq '-screen' } @top_options ), 'Toplevel CreateOptions includes -screen' );
    ok ( ( grep { $_ eq '-use' } @top_options ),    'Toplevel CreateOptions includes -use' );
    my %top_args    = ( -screen => '', -title => 'x' );
    my @top_created = Tk86::Toplevel->CreateArgs ( $mw, \%top_args );
    ok (
        ( grep { $_ eq '-screen' } @top_created ),
        'Toplevel CreateArgs extracts creation options'
    );
    ok ( !exists $top_args{-screen}, 'Toplevel CreateArgs removes extracted options' );
}

{
    my $fg_toplevel = $mw->Toplevel;
    is ( $fg_toplevel->FG_Create, $fg_toplevel, 'Toplevel FG_Create returns the toplevel' );
    ok ( $fg_toplevel->{_fg}, 'Toplevel FG_Create initializes the focus group' );
    my $fg_child = $fg_toplevel->Frame;
    my ( $fg_in, $fg_out ) = ( 0, 0 );
    is ( $fg_toplevel->FG_BindIn ( $fg_child, sub { $fg_in++ } ),
        $fg_toplevel, 'Toplevel FG_BindIn returns the toplevel' );
    is ( $fg_toplevel->FG_BindOut ( $fg_child, sub { $fg_out++ } ),
        $fg_toplevel, 'Toplevel FG_BindOut returns the toplevel' );
    $fg_toplevel->FG_In ( $fg_child, 'NotifyAncestor' );
    is ( $fg_in,                 1,         'Toplevel FG_In invokes the FocusIn callback' );
    is ( $fg_toplevel->{_focus}, $fg_child, 'Toplevel FG_In records the focused widget' );
    $fg_toplevel->FG_In ( $fg_child, 'NotifyAncestor' );
    is ( $fg_in, 1, 'Toplevel FG_In ignores duplicate focus' );
    $fg_toplevel->FG_Out ( $fg_child, 'NotifyVirtual' );
    is ( $fg_out, 0, 'Toplevel FG_Out ignores mouse-out detail' );
    $fg_toplevel->FG_Out ( $fg_child, 'NotifyNonlinear' );
    is ( $fg_out, 1, 'Toplevel FG_Out invokes the FocusOut callback' );
    ok ( !exists $fg_toplevel->{_focus}, 'Toplevel FG_Out clears the focused widget' );
    $fg_toplevel->FG_Destroy ($fg_child);
    ok ( !exists $fg_toplevel->{_FocusIn}{$fg_child},
        'Toplevel FG_Destroy removes one widget FocusIn binding' );
    ok ( !exists $fg_toplevel->{_FocusOut}{$fg_child},
        'Toplevel FG_Destroy removes one widget FocusOut binding' );
    $fg_toplevel->FG_Destroy;
    ok ( !exists $fg_toplevel->{_fg}, 'Toplevel FG_Destroy tears down the focus group' );
    my $fg_bad = eval {
        $fg_toplevel->FG_BindIn ( $fg_child, sub { } );
        1;
    };
    ok ( !$fg_bad, 'Toplevel FG_BindIn requires an existing focus group' );
    $fg_toplevel->destroy;
}

$mw->destroy;
done_testing ();
