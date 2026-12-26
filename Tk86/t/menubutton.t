use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw     = Tk86::MainWindow->new;
my $button = $mw->Menubutton (
    -text      => 'Menu',
    -underline => 0,
    -menuitems => [ [ 'Command', 'First', -command => sub { } ], ],
);
$button->pack;
$mw->update;

$button->Enter;
is ( $button->cget ('-state'), 'active', 'Enter activates the menubutton' );
$button->Leave;
is ( $button->cget ('-state'), 'normal', 'Leave restores the menubutton state' );
$button->eventGenerate ('<Enter>');
is ( $button->cget ('-state'), 'active', 'Enter event activates the menubutton' );
$button->eventGenerate ('<Leave>');
is ( $button->cget ('-state'), 'normal', 'Leave event restores the menubutton state' );
ok ( length( Tk86::invoke ( 'bind', $button->PathName, '<B1-Motion>' ) ),
    'B1-Motion is bound on the menubutton' );

is ( $button->FindMenu ('m'), $button, 'FindMenu matches the underline character' );
ok ( !defined $button->FindMenu ('x'), 'FindMenu rejects other characters' );

$button->command ( -label => 'Second', -command => sub { } );
my $last = $button->menu->index ('last');
is ( $button->entrycget ( $last, '-label' ), 'Second', 'command appends a menu item' );
$button->entryconfigure ( $last, -state => 'disabled' );
is ( $button->entrycget ( $last, '-state' ), 'disabled', 'entryconfigure delegates to the menu' );

$button->Post;
$mw->update;
ok ( $button->menu->IsMapped, 'Post maps the associated menu' );
$button->Unpost;
$mw->update;
ok ( !$button->menu->IsMapped, 'Unpost hides the associated menu' );

$button->ButtonDown;
$mw->update;
ok ( $button->menu->IsMapped, 'ButtonDown posts the menu' );
$button->ButtonUp;
$mw->update;
ok ( !$button->menu->IsMapped, 'ButtonUp unposts the menu' );

my $containing =
    eval { Tk86::invoke ( 'winfo', 'containing', $button->rootx + 2, $button->rooty + 2 ); };
SKIP: {
    skip 'window manager did not expose menubutton coordinates', 1
        unless defined($containing) && $containing eq $button->PathName;
    $button->Motion ( 'up', $button->rootx + 2, $button->rooty + 2 );
    is ( $button->cget ('-state'), 'active', 'Motion enters the containing menubutton' );
    $button->Leave;
}

$button->PostFirst;
$mw->update;
is ( $button->menu->index ('active'), 1, 'PostFirst activates the first non-tearoff entry' );
$button->Unpost;

my $first  = $mw->Menubutton ( -text => 'First',  -menuitems => [] );
my $second = $mw->Menubutton ( -text => 'Second', -menuitems => [] );
$first->pack;
$second->pack;
$mw->update;
$Tk86::Menubutton::IN_MENUBUTTON = $first;
$first->destroy;
ok ( !defined($Tk86::Menubutton::IN_MENUBUTTON) || $Tk86::Menubutton::IN_MENUBUTTON != $first,
    'destroy clears the tracked menubutton global' );
my $motion_ok = eval {
    $second->Motion ( 'up', $second->rootx + 2, $second->rooty + 2 );
    1;
};
ok ( $motion_ok, 'Motion survives a destroyed tracked menubutton' );

my $nav = $mw->Menu ( -tearoff => 0 );
$nav->add ( 'command', -label => 'Alpha', -command => sub { } );
$nav->add ( 'command', -label => 'Beta',  -command => sub { } );
$nav->add ( 'command', -label => 'Gamma', -command => sub { } );
$nav->entryconfigure ( 1, -state => 'disabled' );
is ( $nav->FindName ('Beta'),  1, 'FindName returns the matching label index' );
is ( $nav->FindName ('Gamma'), 2, 'FindName scans every label' );
ok ( !defined( $nav->FindName ('Nope') ), 'FindName rejects an unknown label' );
ok ( $nav->typeIS ( 0,  'command' ),   'typeIS matches the entry type' );
ok ( !$nav->typeIS ( 0, 'separator' ), 'typeIS rejects a different type' );
$nav->FirstEntry;
is ( $nav->index ('active'), 0, 'FirstEntry activates the first enabled entry' );
$nav->NextEntry (1);
is ( $nav->index ('active'), 2, 'NextEntry skips disabled entries' );
$nav->NextEntry (-1);
is ( $nav->index ('active'), 0, 'NextEntry wraps backwards' );

my $menu_frame  = $mw->Frame;
my $menu_button = $menu_frame->Menubutton (
    -text      => 'File',
    -underline => 0,
    -menuitems => [],
);
$menu_frame->pack;
$mw->update;
is ( $menu_frame->FindMenu ('f'), $menu_button, 'Frame FindMenu finds a nested menubutton' );
is ( $mw->FindMenu ('f'),         $menu_button, 'MainWindow FindMenu searches nested children' );
ok ( !defined( $menu_frame->FindMenu ('z') ), 'Frame FindMenu rejects an unknown key' );

my $menu_hit = '';
my $menubar  = $mw->Menu ( -type => 'menubar', -tearoff => 0 );
$menubar->add (
    'command',
    -label     => 'File',
    -underline => 0,
    -command   => sub { $menu_hit = 'file' }
);
$menubar->add (
    'command',
    -label     => 'Edit',
    -underline => 0,
    -command   => sub { $menu_hit = 'edit' }
);
is ( $menubar->FindMenu ('e'), $menubar, 'Menu FindMenu returns the menubar' );
is ( $menu_hit,                'edit',   'Menu FindMenu invokes the matching entry' );
$menu_hit = '';
$menubar->FindMenu ('z');
is ( $menu_hit, '', 'Menu FindMenu ignores unmatched keys' );
my $plain_menu = $mw->Menu ( -tearoff => 0 );
ok ( !defined( $plain_menu->FindMenu ('f') ), 'Menu FindMenu rejects non-menubar menus' );

my $nested_menu   = $mw->Menu ( -tearoff => 0 );
my $outer_cascade = $nested_menu->cascade (
    -label     => 'Outer',
    -tearoff   => 0,
    -menuitems => [ [ 'command', 'Inner', -command => sub { } ] ],
);
isa_ok ( $outer_cascade, 'Tk86::Menu::Cascade', 'Menu cascade returns a Cascade wrapper' );
my $inner_menu = $outer_cascade->menu;
is (
    Tk86::invoke ( $inner_menu, 'entrycget', 0, '-label' ),
    'Inner',
    'Menu cascade -menuitems builds the submenu entries'
);

my $balloon_menu = $mw->Menu ( -tearoff => 0 );
$balloon_menu->command ( -label => 'First',  -command => sub { } );
$balloon_menu->command ( -label => 'Second', -command => sub { } );
my $menu_balloon = $mw->Balloon;
$menu_balloon->attach   ( $balloon_menu, -balloonmsg => [ 'zero hint', 'one hint' ] );
$balloon_menu->activate (1);
is ( $balloon_menu->BalloonInfo ( $menu_balloon, 0, 0, '-balloonmsg' ),
    'one hint', 'Menu BalloonInfo returns the active entry hint' );
$balloon_menu->activate ('none');
$menu_balloon->attach   ( $balloon_menu, -balloonmsg => 'plain hint' );
is ( $balloon_menu->BalloonInfo ( $menu_balloon, 0, 0, '-balloonmsg' ),
    'plain hint', 'Menu BalloonInfo returns a scalar hint' );

my $amp_menu = $mw->Menu ( -tearoff => 0 );
$amp_menu->AmpArgs ( 0, 'command', -label => 'A&mp', -command => sub { } );
is ( $amp_menu->entrycget ( 0, '-label' ), 'Amp', 'Menu AmpArgs strips the mnemonic' );
is ( $amp_menu->entrycget ( 0, '-underline' ), 1, 'Menu AmpArgs sets the underline' );
ok ( !defined( $amp_menu->MasterMenu ), 'Menu MasterMenu is empty for a normal menu' );

my $nav_menu      = $mw->Menu ( -tearoff => 0 );
my $invoked_label = '';
$nav_menu->command (
    -label   => 'One',
    -command => sub { $invoked_label = 'one' }
);
$nav_menu->command (
    -label   => 'Two',
    -command => sub { $invoked_label = 'two' }
);
$nav_menu->activate (0);
$nav_menu->DownArrow;
is ( $nav_menu->index ('active'), 1, 'Menu DownArrow moves to the next entry' );
$nav_menu->UpArrow;
is ( $nav_menu->index ('active'), 0, 'Menu UpArrow moves to the previous entry' );
$nav_menu->post ( 100, 100 );
$mw->update;
$nav_menu->ButtonDown;
pass ('Menu ButtonDown completes on a posted menu');
$nav_menu->Enter ( 10, 25, 0 );
is ( $nav_menu->index ('active'), 1, 'Menu Enter activates the entry under the pointer' );
$nav_menu->Leave ( 0, 0, 0 );
is ( $nav_menu->index ('active'), 'none', 'Menu Leave deactivates the active entry' );
$nav_menu->Motion ( 10, 25, 0 );
is ( $nav_menu->index ('active'), 1, 'Menu Motion activates the entry under the pointer' );
$nav_menu->Invoke (0);
is ( $invoked_label, 'two', 'Menu Invoke runs the active entry command' );
$nav_menu->post ( 100, 100 );
$mw->update;
$nav_menu->activate (0);
$nav_menu->Escape;
ok ( !$nav_menu->viewable, 'Menu Escape unposts a normal menu' );
is ( $nav_menu->RestoreOldGrab, $nav_menu, 'Menu RestoreOldGrab completes' );

my $bar = $mw->Menu ( -type => 'menubar', -tearoff => 0 );
$bar->command ( -label => 'File', -command => sub { } );
my $submenu = $bar->Menu ( -tearoff => 0 );
$submenu->command ( -label => 'Open', -command => sub { } );
$bar->cascade     ( -label => 'Edit', -menu => $submenu );
$bar->activate    (0);
$bar->RightArrow;
is ( $bar->index ('active'),     1, 'Menu RightArrow advances on a menubar' );
is ( $submenu->index ('active'), 0, 'Menu RightArrow posts the cascade child' );
$submenu->LeftArrow;
is ( $submenu->index ('active'), 'none', 'Menu LeftArrow leaves the submenu' );
is ( $bar->index ('active'),     0,      'Menu LeftArrow returns to the menubar previous entry' );

{
    my %create_args = (
        -type     => 'menubar',
        -screen   => '',
        -visual   => '',
        -colormap => '',
        -tearoff  => 0,
    );
    my @menu_create = Tk86::Menu->CreateArgs ( $mw, \%create_args );
    is_deeply (
        \@menu_create,
        [ -type => 'menubar', -screen => '', -visual => '', -colormap => '' ],
        'Menu CreateArgs extracts creation options'
    );
    ok (
        !exists $create_args{-type}
            && !exists $create_args{-screen}
            && !exists $create_args{-visual}
            && !exists $create_args{-colormap},
        'Menu CreateArgs removes extracted options'
    );
    ok ( exists $create_args{-tearoff}, 'Menu CreateArgs keeps runtime options' );
}

{
    my $init_menu = $mw->Menu ( -tearoff => 0 );
    my %init_args = (
        -title     => 'Initialized',
        -menuitems => [ [ 'command', 'Init', -command => sub { } ] ],
    );
    is ( $init_menu->InitObject ( \%init_args ), $init_menu, 'Menu InitObject returns the menu' );
    is ( $init_menu->cget ('-title'), 'Initialized',         'Menu InitObject configures options' );
    is ( $init_menu->entrycget ( 0, '-label' ), 'Init',      'Menu InitObject adds menuitems' );
    ok (
        !exists $init_args{-menuitems} && !exists $init_args{-title},
        'Menu InitObject consumes initialization options'
    );
}

{
    my $button_menu = $mw->Menu ( -type => 'menubar', -tearoff => 0 );
    my $button_item = $button_menu->command (
        -button  => [ 'Fi~le', -tearoff => 0 ],
        -label   => 'Open',
        -command => sub { },
    );
    isa_ok ( $button_item, 'Tk86::Menu::Button',
        'Menu command -button returns the submenu command item' );
    my $button_cascade = $button_menu->Menubutton ( -text => 'File' );
    is ( $button_cascade->cget ('-label'),
        'File', 'Menu command -button creates a cascade button' );
    is ( $button_cascade->menu->entrycget ( 0, '-label' ),
        'Open', 'Menu command -button adds the command to the submenu' );
}

{
    my $mb_menu  = $mw->Menu ( -type => 'menubar', -tearoff => 0 );
    my $mb_entry = $mb_menu->Menubutton (
        -text      => 'Fi~le',
        -tearoff   => 0,
        -menuitems => [ [ 'command', 'Open', -command => sub { } ] ],
    );
    isa_ok ( $mb_entry, 'Tk86::Menu::Cascade', 'Menu Menubutton returns a cascade entry' );
    is     ( $mb_entry->cget ('-label'),     'File', 'Menu Menubutton strips the mnemonic' );
    is     ( $mb_entry->cget ('-underline'), 2,      'Menu Menubutton sets the underline' );
    my $mb_submenu = $mb_entry->menu;
    isa_ok ( $mb_submenu, 'Tk86::Menu', 'Menu Menubutton resolves the submenu' );
    is ( $mb_submenu->entrycget ( 0, '-label' ),
        'Open', 'Menu Menubutton adds menuitems to the submenu' );
    is ( $mb_menu->Menubutton ( -text => 'File' ),
        $mb_entry, 'Menu Menubutton reuses an existing cascade entry' );
}

$mw->destroy;
done_testing ();
