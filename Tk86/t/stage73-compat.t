use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86::Menu::Item ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. Lower-case Menu convenience methods return Menu::Item wrappers.
{
    my $menu  = $mw->Menu ( -tearoff => 0 );
    my $check = 0;
    my $radio = 'a';

    my $command = $menu->command (
        -label   => '~Run',
        -command => sub { return 'RAN' },
    );
    isa_ok ( $command, 'Tk86::Menu::Button', 'Menu command wrapper' );
    isa_ok ( $command, 'Tk86::Menu::Item',   'Menu command inherits Item' );
    is     ( $command->kind,                'command', 'Menu command wrapper kind' );
    is     ( $command->parentMenu,          $menu,     'Menu command wrapper parent' );
    is     ( $command->cget ('-label'),     'Run',     'Menu command tilde label' );
    is     ( $command->cget ('-underline'), 0,         'Menu command tilde underline' );
    is ( $command->configure ( -label => 'Execute' ), undef, 'Menu::Item configure returns undef' );
    is ( $command->cget ('-label'), 'Execute',               'Menu::Item configure renames entry' );
    is ( $command->index,           $menu->index ('Execute'), 'Menu::Item tracks label index' );

    my $checkbutton = $menu->checkbutton (
        -label    => 'Check',
        -variable => \$check,
        -onvalue  => 1,
        -offvalue => 0,
    );
    isa_ok ( $checkbutton, 'Tk86::Menu::Checkbutton', 'Menu checkbutton wrapper' );
    is     ( $checkbutton->kind, 'checkbutton', 'Menu checkbutton wrapper kind' );
    $checkbutton->invoke;
    is ( $check, 1, 'Menu checkbutton wrapper invoke writes variable' );

    my $radiobutton = $menu->radiobutton (
        -label    => 'Radio',
        -variable => \$radio,
        -value    => 'b',
    );
    isa_ok ( $radiobutton, 'Tk86::Menu::Radiobutton', 'Menu radiobutton wrapper' );
    is     ( $radiobutton->kind, 'radiobutton', 'Menu radiobutton wrapper kind' );
    $radiobutton->invoke;
    is ( $radio, 'b', 'Menu radiobutton wrapper invoke writes variable' );

    my $separator = $menu->separator ( -label => 'ignored' );
    isa_ok ( $separator, 'Tk86::Menu::Separator', 'Menu separator wrapper with args' );
    is ( $separator->kind,                  undef,       'Menu separator wrapper kind is undef' );
    is ( $menu->type ( $separator->index ), 'separator', 'Menu separator entry type' );

    my $cascade = $menu->cascade (
        -label     => 'Sub',
        -tearoff   => 0,
        -menuitems => [ [ 'command', 'Child', -command => sub { return } ] ],
    );
    isa_ok ( $cascade, 'Tk86::Menu::Cascade', 'Menu cascade wrapper' );
    is     ( $cascade->kind, 'cascade', 'Menu cascade wrapper kind' );
    isa_ok ( $cascade->menu, 'Tk86::Menu', 'Menu cascade submenu' );
    is     ( $cascade->menu->entrycget ( 0, '-label' ),
        'Child', 'Menu cascade wrapper builds submenu items' );
    is ( $cascade->menu->entrycget ( 0, '-label' ),
        'Child', 'Menu cascade submenu entry remains accessible' );
    is ( $menu->entrycget ( $cascade->index, '-menu' ),
        $cascade->menu, 'Menu cascade entry keeps submenu identity' );
    like ( $cascade->menu->PathName,
        qr/\.sub\z/, 'Menu cascade auto-created submenu uses lower-first label name' );
    $menu->destroy;
}

# 2. Menu add/insert/entryconfigure/activate/invoke return contracts.
{
    my $menu = $mw->Menu ( -tearoff => 0 );
    is ( $menu->add ( 'command', -label => 'A', -command => sub { return 'A' } ),
        undef, 'Menu add returns undef' );
    is ( $menu->insert ( 0, 'command', -label => 'Zero', -command => sub { return 'ZERO' } ),
        undef, 'Menu insert returns undef' );
    is ( $menu->entrycget ( 0, '-label' ), 'Zero', 'Menu insert placed entry' );
    is ( $menu->entryconfigure ( 0, -state => 'disabled' ),
        undef, 'Menu entryconfigure setter returns undef' );
    is ( $menu->entrycget ( 0, '-state' ), 'disabled', 'Menu entryconfigure setter updates state' );
    is ( $menu->invoke (0),                undef,      'Menu invoke disabled entry returns undef' );
    is ( $menu->entryconfigure ( 0, -state => 'normal' ),
        undef, 'Menu entryconfigure re-enable returns undef' );
    is ( $menu->invoke (0),       'ZERO', 'Menu invoke command returns callback value' );
    is ( $menu->invoke (1),       'A',    'Menu invoke second command returns callback value' );
    is ( $menu->activate (0),     undef,  'Menu activate returns undef' );
    is ( $menu->index ('active'), 0,      'Menu activate sets active index' );
    $menu->destroy;
}

# 3. Menubutton lower-case convenience methods return Menu::Item wrappers.
{
    my $button  = $mw->Menubutton ( -text => 'File' );
    my $command = $button->command (
        -label   => 'Open',
        -command => sub { return },
    );
    isa_ok ( $command, 'Tk86::Menu::Button', 'Menubutton command wrapper' );
    is     ( $command->parentMenu, $button->menu, 'Menubutton command parent menu' );
    isa_ok ( $button->separator, 'Tk86::Menu::Separator', 'Menubutton separator wrapper' );
    isa_ok ( $button->cascade ( -label => 'More', -tearoff => 0 ),
        'Tk86::Menu::Cascade', 'Menubutton cascade wrapper' );
    isa_ok ( $button->checkbutton ( -label => 'Check' ),
        'Tk86::Menu::Checkbutton', 'Menubutton checkbutton wrapper' );
    isa_ok ( $button->radiobutton ( -label => 'Radio' ),
        'Tk86::Menu::Radiobutton', 'Menubutton radiobutton wrapper' );
    $button->destroy;
}

# 4. Cascade PreInit options and missing-menu recreation.
{
    my $menu      = $mw->Menu ( -tearoff => 0 );
    my $post_hits = 0;
    my $post      = sub { $post_hits++; return 'POSTED' };
    my $posted    = $menu->cascade (
        -label       => 'Posted',
        -tearoff     => 0,
        -postcommand => $post,
        -menuitems   => [ [ 'command', 'Child', -command => sub { return } ] ],
    );
    isa_ok ( $posted, 'Tk86::Menu::Cascade', 'Cascade with postcommand wrapper' );
    my $post_value = $posted->menu->cget ('-postcommand');
    ok ( defined $post_value, 'Cascade forwards postcommand to submenu' );
    my $post_result =
          ref($post_value) eq 'CODE'                    ? $post_value-> ()
        : ref($post_value) && $post_value->can ('Call') ? $post_value->Call
        :                                                 $post_value;
    is ( $post_hits,   1,        'Cascade postcommand callback runs' );
    is ( $post_result, 'POSTED', 'Cascade postcommand callback result' );

    my $menuvar;
    my $with_var = $menu->cascade (
        -label   => 'WithVar',
        -tearoff => 0,
        -menuvar => \$menuvar,
    );
    isa_ok ( $menuvar, 'Tk86::Menu', 'Cascade menuvar receives submenu' );
    ok     ( $menuvar == $with_var->menu, 'Cascade menuvar points to the same submenu' );

    my $named = $menu->cascade (
        -label   => 'Named',
        -tearoff => 0,
        Name     => 'customChild',
    );
    is (
        $named->menu->PathName,
        $menu->PathName . '.customChild',
        'Cascade Name option controls submenu path'
    );

    my $configurable = $menu->cascade ( -label => 'Configurable', -tearoff => 1 );
    $configurable->menu ( -tearoff => 0 );
    is ( $configurable->menu->cget ('-tearoff'),
        0, 'Cascade menu accessor configures existing submenu' );

    my $recreate = $menu->cascade ( -label => 'Recreate', -tearoff => 0 );
    my $old_menu = $recreate->menu;
    $old_menu->destroy;
    my @warnings;
    my $new_menu;
    {
        local $SIG{__WARN__} = sub { push @warnings, @_ };
        $new_menu = $recreate->menu;
    }
    isa_ok ( $new_menu, 'Tk86::Menu', 'Cascade recreates destroyed submenu' );
    ok     ( $new_menu != $old_menu, 'Cascade recreated submenu is a new object' );
    like (
        join( '', @warnings ),
        qr/Had to \(re-\)create menu for Recreate/,
        'Cascade recreation warns like Tk 8.4'
    );
    is ( $recreate->cget ('-menu'), $new_menu,
        'Cascade recreation rewires the entry -menu option' );
    $menu->destroy;
}

# 5. Menu::Item label identity survives insertion and update.
{
    my $menu = $mw->Menu ( -tearoff => 0 );
    my $item = $menu->command (
        -label   => 'Tracked',
        -command => sub { return 'TRACK' },
    );
    $menu->insert ( 0, 'command', -label => 'Head', -command => sub { return } );
    is ( $item->index,           1,         'Menu::Item index follows label after insertion' );
    is ( $item->cget ('-label'), 'Tracked', 'Menu::Item cget follows shifted entry' );
    is ( $item->invoke,          'TRACK',   'Menu::Item invoke reaches shifted entry' );
    $item->configure ( -label => 'Renamed' );
    is ( $item->cget ('-label'), 'Renamed', 'Menu::Item rename remains trackable' );
    is ( $menu->entrycget ( $item->index, '-label' ),
        'Renamed', 'Menu entry lookup reflects Menu::Item rename' );
    $menu->destroy;
}

$mw->destroy;
done_testing ();
