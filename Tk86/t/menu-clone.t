use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk86::MainWindow->new;
my $menu    = $mw->Menu;
my $submenu = $mw->Menu;
my $image   = $mw->Photo ( -width => 10, -height => 10 );
my $check   = 0;
my $radio   = 'a';
my $hits    = 0;

$menu->command (
    -label    => 'Command',
    -image    => $image,
    -compound => 'left',
    -command  => sub { $hits++ },
);
$menu->checkbutton (
    -label    => 'Check',
    -variable => \$check,
    -onvalue  => 1,
    -offvalue => 0,
);
$menu->radiobutton (
    -label    => 'Radio',
    -variable => \$radio,
    -value    => 'b',
);
$menu->cascade (
    -label => 'Cascade',
    -menu  => $submenu,
);
$menu->separator;

my $clone = $menu->clone;
is ( $clone->entrycget ( 0, '-label' ),    'Command',    'clone copies label' );
is ( $clone->entrycget ( 0, '-image' ),    $image->Name, 'clone copies image' );
is ( $clone->entrycget ( 0, '-compound' ), 'left',       'clone copies compound' );
is ( $clone->entrycget ( 1, '-label' ),    'Check',      'clone copies checkbutton' );
is (
    refaddr ( $clone->entrycget ( 1, '-variable' ) ),
    refaddr ( \$check ),
    'clone shares the checkbutton variable'
);
is (
    refaddr ( $clone->entrycget ( 2, '-variable' ) ),
    refaddr ( \$radio ),
    'clone shares the radiobutton variable'
);
is ( $clone->entrycget ( 3, '-menu' ), $submenu->PathName, 'clone copies the submenu path' );

$clone->invoke (0);
is ( $hits, 1, 'clone command shares the original callback' );

$clone->invoke (1);
is ( $check, 1, 'clone checkbutton writes the shared variable' );
$clone->invoke (2);
is ( $radio, 'b', 'clone radiobutton writes the shared variable' );

my $other_check = '';
$menu->entryconfigure ( 2, -variable => \$other_check );
is (
    refaddr ( $menu->entrycget ( 2, '-variable' ) ),
    refaddr ( \$other_check ),
    'entryconfigure switches the variable'
);
is (
    refaddr ( $clone->entrycget ( 1, '-variable' ) ),
    refaddr ( \$check ),
    'clone keeps its previous variable'
);

is ( $menu->insert ( 1, 'command', -label => 'Inserted' ), undef, 'insert returns undef' );
is ( $menu->entrycget ( 2, '-label' ), 'Command',                 'insert shifts menu entries' );
is (
    refaddr ( $menu->entrycget ( 3, '-variable' ) ),
    refaddr ( \$other_check ),
    'insert shifts variable metadata'
);

{
    my $wrapped_hits = 0;
    my $wrapped      = $menu->Command (
        -label   => 'Wrapped',
        -command => sub { $wrapped_hits++ },
    );
    isa_ok ( $wrapped, 'Tk86::Menu::Button', 'Command returns an item wrapper' );
    is     ( $wrapped->type, 'command', 'wrapper type' );
    $wrapped->invoke;
    is ( $wrapped_hits, 1, 'wrapper invoke calls the entry' );
    $wrapped->configure ( -label => 'Wrapped2', -state => 'disabled' );
    is ( $wrapped->cget ('-label'),       'Wrapped2', 'wrapper configure/cget' );
    is ( $menu->type ( $wrapped->index ), 'command',  'Menu type reports the item type' );

    my $check_wrapper = $menu->Checkbutton (
        -label    => 'WrappedCheck',
        -variable => \$check,
        -onvalue  => 1,
        -offvalue => 0,
    );
    isa_ok ( $check_wrapper, 'Tk86::Menu::Checkbutton', 'Checkbutton wrapper' );
    is     ( $check_wrapper->type, 'checkbutton', 'Checkbutton wrapper type' );
    $check = 0;
    $check_wrapper->invoke;
    is ( $check, 1, 'Checkbutton wrapper invoke writes the variable' );

    my $cascade = $menu->Cascade ( -label => 'WrappedCascade' );
    isa_ok ( $cascade,       'Tk86::Menu::Cascade', 'Cascade wrapper' );
    isa_ok ( $cascade->menu, 'Tk86::Menu',          'Cascade wrapper menu' );
    ok     ( $cascade->can ('pack'), 'Cascade wrapper exposes pack compatibility' );
    is     ( $cascade->pack, undef, 'Cascade pack is a harmless compatibility no-op' );
    isa_ok ( $cascade->command ( -label => 'SubCommand' ),
        'Tk86::Menu::Button', 'Cascade command convenience' );
    isa_ok ( $cascade->checkbutton ( -label => 'SubCheck' ),
        'Tk86::Menu::Checkbutton', 'Cascade checkbutton convenience' );
    isa_ok ( $cascade->radiobutton ( -label => 'SubRadio' ),
        'Tk86::Menu::Radiobutton', 'Cascade radiobutton convenience' );
    isa_ok ( $cascade->cascade ( -label => 'SubCascade' ),
        'Tk86::Menu::Cascade', 'Cascade cascade convenience' );
    $cascade->separator;
    is ( $cascade->menu->index ('end'),
        5, 'Cascade separator and convenience methods populate the submenu' );

    my $end_index = $menu->index ('end');
    $wrapped->delete;
    is ( $menu->index ('end'), $end_index - 1, 'wrapper delete removes the entry' );
}

ok ( $menu->can ('post'),     'Menu post is available' );
ok ( $menu->can ('unpost'),   'Menu unpost is available' );
ok ( $menu->can ('activate'), 'Menu activate is available' );

my $dup_source = $mw->Menu ( -tearoff => 0, -title => 'Source' );
my $dup_hits   = 0;
my $dup_check  = 'yes';
$dup_source->command (
    -label   => 'Run',
    -command => sub { $dup_hits++ },
);
$dup_source->checkbutton (
    -label    => 'Check',
    -variable => \$dup_check,
    -onvalue  => 'yes',
    -offvalue => 'no',
);
$dup_source->cascade (
    -label     => 'More',
    -tearoff   => 0,
    -menuitems => [ [ 'command', 'Child', -command => sub { $dup_hits += 10 } ], ],
);
my $dup_path = '.duplicated';
my $dup_menu = Tk86::Menu::tkMenuDup ( $dup_source, $dup_path, 'normal' );
is ( $dup_path,           $dup_menu,                'tkMenuDup updates the path argument' );
is ( $dup_menu->PathName, '.duplicated',            'tkMenuDup creates the requested menu path' );
is ( $dup_menu->entrycget ( 0, '-label' ), 'Run',   'tkMenuDup copies command labels' );
is ( $dup_menu->entrycget ( 1, '-label' ), 'Check', 'tkMenuDup copies checkbutton labels' );
is (
    refaddr ( $dup_menu->entrycget ( 1, '-variable' ) ),
    refaddr ( \$dup_check ),
    'tkMenuDup shares checkbutton variables'
);
$dup_menu->invoke (0);
is ( $dup_hits, 1, 'tkMenuDup shares command callbacks' );
my $dup_cascade = $dup_menu->_entry_menu (2);
isa_ok ( $dup_cascade, 'Tk86::Menu', 'tkMenuDup duplicates cascade submenus' );
isnt (
    $dup_cascade,
    $dup_source->_entry_menu (2),
    'tkMenuDup creates an independent cascade submenu'
);
is ( $dup_cascade->entrycget ( 0, '-label' ), 'Child', 'tkMenuDup copies cascade child entries' );
$dup_cascade->invoke (0);
is ( $dup_hits, 11, 'tkMenuDup cascade keeps the shared callback' );

$mw->destroy;
ok ( !defined( tied($check) ), 'menu destroy releases the original variable' );
done_testing;
