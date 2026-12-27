use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
my $nb = $mw->NoteBook;
isa_ok ( $nb, 'Tk86::NoteBook' );
$nb->pack ( -fill => 'both', -expand => 1 );

my $page1 = $nb->add ( 'page1', -label => 'page(1)' );
isa_ok    ( $page1, 'Tk86::Frame' );
is_deeply ( [ $nb->pages ], ['page1'], 'pages returns page names' );
is        ( $nb->page_widget ('page1'),          $page1,    'page_widget returns the page frame' );
is        ( $nb->pagecget ( 'page1', '-label' ), 'page(1)', 'pagecget returns metadata' );
my $page_query = $nb->pageconfigure ( 'page1', '-label' );
is ( $page_query, undef, 'NoteBook pageconfigure single option returns empty query' );
my $page_rows = $nb->pageconfigure ('page1');
is ( $page_rows, 0, 'NoteBook pageconfigure without options returns false' );
is ( $nb->pagecget ( 'page1', '-underline' ), -1,    'NoteBook underline defaults to -1' );
is ( $page1->manager,                         '',    'first page is not raised on add' );
is ( $nb->raised,                             undef, 'raised is undef before a page is raised' );
$nb->pageconfigure ( 'page1', -underline => 0 );
is ( $nb->FindMenu ('x'), undef,   'FindMenu returns undef for no match' );
is ( $nb->FindMenu ('p'), $nb,     'FindMenu returns the notebook for a match' );
is ( $page1->manager,     'pack',  'FindMenu raises the matching page' );
is ( $nb->raised,         'page1', 'raised reports the active page' );

my $page2 = $nb->add ( 'page2', -label => 'page(2)', -underline => 4 );
$nb->raise ('page2');
is ( $page2->manager, 'pack',  'raise packs the selected page' );
is ( $nb->raised,     'page2', 'raised follows the selected page' );
is ( $page1->manager, '',      'raise hides the previous page' );
$nb->pageconfigure ( 'page2', -label => 'renamed' );
is ( $nb->pagecget ( 'page2', '-label' ), 'renamed', 'pageconfigure updates label' );

$nb->delete ('page2');
is_deeply ( [ $nb->pages ], ['page1'], 'delete removes a page' );

my $create_hits = 0;
my $raise_hits  = 0;
my $page3       = $nb->add (
    'page3',
    -label     => 'Third',
    -underline => 1,
    -state     => 'disabled',
    -createcmd => sub { $create_hits++ },
    -raisecmd  => sub { $raise_hits++ },
);
is ( $nb->{_meta}{page3}{tab}->cget ('-underline'), 1, 'underline reaches the tab button' );
is ( $nb->{_meta}{page3}{tab}->cget ('-state'),     'disabled', 'disabled state reaches the tab' );
$nb->raise ('page3');
is ( $nb->{_active}, 'page1', 'disabled page cannot be raised' );

$nb->pageconfigure (
    'page3',
    -state     => 'normal',
    -underline => 2,
    -createcmd => sub { $create_hits++ },
    -raisecmd  => sub { $raise_hits++ },
);
$nb->raise ('page3');
$nb->raise ('page3');
is ( $create_hits,                                  1, 'createcmd runs only once' );
is ( $raise_hits,                                   2, 'raisecmd runs on each raise' );
is ( $nb->{_meta}{page3}{tab}->cget ('-underline'), 2, 'pageconfigure updates underline' );

my $page4 = $nb->add ( 'page4', -label => 'Fourth' );
$nb->raise ('page3');
$nb->Next;
is ( $nb->{_active}, 'page4', 'Next selects the following page' );
$nb->Next;
is ( $nb->{_active}, 'page1', 'Next wraps to the first page' );
$nb->Prev;
is ( $nb->{_active}, 'page4', 'Prev wraps to the last page' );

is ( $nb->FindPage ('i'), 'page3', 'FindPage matches the underlined character' );
is ( $nb->FindMenu ('i'), $nb,     'FindMenu raises the matching page' );
is ( $nb->{_active},      'page3', 'FindMenu changes the active page' );

ok ( length( Tk86::invoke ( 'bind', $nb->PathName, '<Control-Tab>' ) ), 'Control-Tab is bound' );
$nb->delete ('page3');
is ( $nb->{_active}, 'page1', 'deleting the active page selects the next page' );

$nb->move_page ( 'page1', 1 );
is_deeply ( [ $nb->pages ], [ 'page4', 'page1' ], 'move_page reorders the tab list' );
$nb->Next;
is ( $nb->{_active}, 'page4', 'Next follows the reordered tab list' );
$nb->move_page ( 'page1', 0 );
is_deeply ( [ $nb->pages ], [ 'page1', 'page4' ], 'move_page restores the tab order' );

my $tl = $mw->Toplevel;
$tl->geometry ('220x160');
my $nb2 = $tl->NoteBook;
$nb2->pack ( -fill => 'both', -expand => 1 );
for my $index ( 1 .. 4 ) {
    my $page = $nb2->add ( "p$index", -label => "Very long page label $index" );
    $page->Label ( -text => 'body' )->pack;
}
$tl->update;
my $tab_bar = $nb2->{_tabs};
my $tab_sum = 0;
$tab_sum += $nb2->{_meta}{$_}{tab}->Width for $nb2->pages;
my $tab_gap = 2 + 2 * ( $nb2->cget ('-ipadx') // 1 );
cmp_ok (
    $tab_sum + $tab_gap * 4,
    '<=',
    $tab_bar->Width + 1,
    'tabs shrink to fit the available tab bar width'
);
ok ( $nb2->{_meta}{p1}{tab}->ReqWidth > $nb2->{_meta}{p1}{tab}->Width,
    'tab width is smaller than its natural width' );

my $drag_tab = $nb2->{_meta}{p1}{tab};
my $drop_tab = $nb2->{_meta}{p4}{tab};
$nb2->_tab_drag_start  ( 'p1', $drag_tab->rootx + 1, $drag_tab->rooty + 1 );
$nb2->_tab_drag_motion ( $drop_tab->rootx + $drop_tab->Width - 1, $drop_tab->rooty + 1 );
$nb2->_tab_drag_end    ( $drop_tab->rootx + $drop_tab->Width - 1, $drop_tab->rooty + 1 );
$tl->update;
is_deeply (
    [ $nb2->pages ],
    [ 'p2', 'p3', 'p4', 'p1' ],
    'dragging a tab moves it after the target tab'
);

{
    my $tl = $mw->Toplevel;
    $tl->geometry ('500x400');
    my $nb3 = $tl->NoteBook;
    $nb3->pack;
    my $small = $nb3->add ( 'small', -label => 'S' );
    $small->Label ( -text => 'small' )->pack;
    my $large = $nb3->add ( 'large', -label => 'L' );
    $large->Label ( -text => 'wide ' x 40 )->pack;
    $tl->update;
    $nb3->raise ('small');
    $nb3->_sync_geometry;
    $tl->update;
    is ( $nb3->cget ('-dynamicgeometry'), 0, 'dynamicgeometry defaults to false' );
    my $static_width = $nb3->ReqWidth;
    $nb3->raise ('large');
    $tl->update;
    cmp_ok ( $nb3->ReqWidth, '>=', $static_width,
        'static geometry does not shrink for a different page' );

    $nb3->configure ( -dynamicgeometry => 1 );
    $nb3->raise     ('small');
    $tl->update;
    cmp_ok ( $nb3->ReqWidth, '<', $static_width, 'dynamic geometry shrinks to the active page' );
    my $small_width = $nb3->ReqWidth;
    $nb3->raise ('large');
    $tl->update;
    cmp_ok ( $nb3->ReqWidth, '>', $small_width, 'dynamic geometry grows for a larger page' );
    my $dynamic_large = $nb3->ReqWidth;

    $nb3->configure ( -dynamicgeometry => 0 );
    $nb3->raise     ('small');
    $nb3->_sync_geometry;
    $tl->update;
    cmp_ok ( $nb3->ReqWidth, '>=', $dynamic_large,
        'static geometry reserves the largest page again' );
}

is ( Tk86::NoteBook->ClassInit ($mw), 'Tk86::NoteBook', 'NoteBook ClassInit returns the class' );
ok ( length( Tk86::invoke ( 'bind', 'Tk86::NoteBook', '<ButtonPress-1>' ) ),
    'NoteBook ClassInit binds ButtonPress-1' );
ok (
    length( Tk86::invoke ( 'bind', 'Tk86::NoteBook', '<Left>' ) ),
    'NoteBook ClassInit binds Left focus navigation'
);
ok ( length( Tk86::invoke ( 'bind', 'Tk86::NoteBook', '<Return>' ) ),
    'NoteBook ClassInit binds Return activation' );
is ( $nb->NoteBookFind ('p'), 'page1', 'NoteBookFind finds a page by mnemonic' );

my $nb_info = $mw->NoteBook;
$nb_info->pack;
my $nb_info_alpha = $nb_info->add ( 'alpha', -label => 'Alpha' );
my $nb_info_beta  = $nb_info->add ( 'beta',  -label => 'Beta' );
$mw->update;
my $alpha_tab = $nb_info->{_meta}{alpha}{tab};
my $alpha_x   = $alpha_tab->rootx - $nb_info->rootx + 2;
my $alpha_y   = $alpha_tab->rooty - $nb_info->rooty + 2;
is ( $nb_info->identify ( $alpha_x, $alpha_y ),
    'alpha', 'NoteBook identify finds the tab under local coordinates' );
ok ( !defined $nb_info->identify ( -100, -100 ), 'NoteBook identify returns undef outside tabs' );
$nb_info->MouseDown ( $alpha_x, $alpha_y );
is ( $nb_info->{_down}, 'alpha', 'NoteBook MouseDown records the tab' );
$nb_info->MouseUp ( $alpha_x, $alpha_y );
is ( $nb_info->{_active}, 'alpha', 'NoteBook MouseUp raises the pressed tab' );
ok ( !defined $nb_info->{_down}, 'NoteBook MouseUp clears the pressed tab' );
$nb_info->FocusNext ('next');
is ( $nb_info->{_focus}, 'beta', 'NoteBook FocusNext moves focus forward' );
$nb_info->FocusNext ('prev');
is ( $nb_info->{_focus}, 'alpha', 'NoteBook FocusNext moves focus backward' );
$nb_info->SetFocusByKey;
is ( $nb_info->{_active}, 'alpha', 'NoteBook SetFocusByKey raises the focused tab' );
my $nb_balloon = $mw->Balloon;
$nb_balloon->attach ( $nb_info, -balloonmsg => { alpha => 'alpha hint' } );
is (
    $nb_info->BalloonInfo (
        $nb_balloon,
        $alpha_tab->rootx + 2,
        $alpha_tab->rooty + 2,
        '-balloonmsg',
    ),
    'alpha hint',
    'NoteBook BalloonInfo returns the page hint'
);
ok ( !defined $nb_info->BalloonInfo ( $nb_balloon, -1000, -1000, '-balloonmsg' ),
    'NoteBook BalloonInfo deactivates outside tabs' );

# Geometry manager/Derived compatibility hooks
{
    my @nb_methods = qw(
        ClientGeomProc InitTabSize LostSlave MasterGeomProc QueueResize Resize
        SlaveGeometryRequest TraverseToNoteBook
    );
    is_deeply ( [ grep { !Tk86::NoteBook->can ($_) } @nb_methods ],
        [], 'NoteBook exposes geometry manager hooks' );
    my $geom_nb = $mw->NoteBook;
    $geom_nb->pack ( -fill => 'both', -expand => 1 );
    my $g1 = $geom_nb->add ( 'g1', -label => 'G1', -underline => 0 );
    my $g2 = $geom_nb->add ( 'g2', -label => 'G2', -underline => 0 );
    $mw->update;
    ok (
        length( Tk86::invoke ( 'bind', $g1->PathName, '<Configure>' ) ),
        'NoteBook binds page Configure to ClientGeomProc'
    );
    ok (
        length( Tk86::invoke ( 'bind', $geom_nb->PathName, '<Configure>' ) ),
        'NoteBook binds its Configure event to MasterGeomProc'
    );

    $geom_nb->InitTabSize;
    is     ( $geom_nb->{'pad-x1'}, 2, 'NoteBook InitTabSize sets left padding' );
    is     ( $geom_nb->{'pad-x2'}, 2, 'NoteBook InitTabSize sets right padding' );
    cmp_ok ( $geom_nb->{'pad-y1'}, '>', 0, 'NoteBook InitTabSize sets top padding' );
    ok     ( $geom_nb->{minW} > 0, 'NoteBook InitTabSize sets minimum width' );
    ok     ( $geom_nb->{minH} > 0, 'NoteBook InitTabSize sets minimum height' );

    $geom_nb->{resize} = 0;
    $geom_nb->QueueResize;
    is ( $geom_nb->{resize}, 1, 'NoteBook QueueResize marks a pending resize' );
    ok ( defined $geom_nb->{_resize_id}, 'NoteBook QueueResize schedules an idle callback' );
    $mw->updateIdletasks;
    is ( $geom_nb->{resize}, 0, 'NoteBook Resize clears the pending resize flag' );
    ok ( !defined $geom_nb->{_resize_id}, 'NoteBook idle resize clears its callback id' );

    $geom_nb->MasterGeomProc;
    is ( $geom_nb->{resize}, 1, 'NoteBook MasterGeomProc queues a resize' );
    $mw->updateIdletasks;
    is ( $geom_nb->{resize}, 0, 'NoteBook MasterGeomProc resize completes' );

    $geom_nb->SlaveGeometryRequest ($g1);
    is ( $geom_nb->{resize}, 1, 'NoteBook SlaveGeometryRequest queues a resize' );
    $mw->updateIdletasks;
    is ( $geom_nb->{resize}, 0,        'NoteBook SlaveGeometryRequest resize completes' );
    is ( $geom_nb->Resize,   $geom_nb, 'NoteBook Resize returns the notebook' );

    $geom_nb->LostSlave ($g1);
    is ( $g1->manager, '', 'NoteBook LostSlave unmaps the page' );
    $geom_nb->raise ('g1');

    my @warnings;
    {
        local $SIG{__WARN__} = sub { push @warnings, @_ };
        $geom_nb->ClientGeomProc ( '-lostslave', $g2 );
    }
    like (
        join( '', @warnings ),
        qr/Geometry Management Error/,
        'NoteBook ClientGeomProc reports lost-slave geometry errors'
    );
    $mw->updateIdletasks;

    is ( $geom_nb->TraverseToNoteBook, $geom_nb, 'NoteBook TraverseToNoteBook returns self' );
    is ( $geom_nb->TraverseToNoteBook ('g'),
        $geom_nb, 'NoteBook TraverseToNoteBook delegates character traversal' );
    $geom_nb->destroy;
}

$mw->update;
$mw->destroy;
done_testing ();
