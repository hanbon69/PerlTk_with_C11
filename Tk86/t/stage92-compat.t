use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Menubutton ();
use Tk86::Optionmenu ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. Menubutton configure/provider/container return contracts.
{
    my $button = $mw->Menubutton (
        -text      => 'Menu',
        -underline => 0,
        -menuitems => [ [ 'command', 'First', -command => sub { } ] ],
    );
    $button->pack;
    $mw->update;
    isa_ok ( $button, 'Tk86::Menubutton', 'Menubutton class' );
    is     ( $button->cget ('-text'), 'Menu', 'Menubutton text cget' );
    ok     ( !eval { $button->cget ('-nosuch'); 1 }, 'Menubutton cget unknown option errors' );
    is     ( ref( $button->configure ( -text => 'Changed' ) ),
        '', 'Menubutton configure setter returns empty scalar' );
    my @configure_result = $button->configure ( -text => 'Menu' );
    is ( scalar(@configure_result), 0,      'Menubutton configure setter returns empty list' );
    is ( $button->cget ('-text'),   'Menu', 'Menubutton configure updates text' );
    my $row = $button->configure ('-text');
    is ( $row->[0], '-text', 'Menubutton single configure row option' );
    is ( $row->[4], 'Menu',  'Menubutton single configure row current' );

    isa_ok ( $button->menu, 'Tk86::Menu', 'Menubutton menu returns Menu' );
    isa_ok ( $button->separator, 'Tk86::Menu::Separator',
        'Menubutton separator returns Menu::Separator' );
    isa_ok ( $button->command ( -label => 'Second', -command => sub { } ),
        'Tk86::Menu::Button', 'Menubutton command returns Menu::Button' );
    isa_ok ( $button->cascade ( -label => 'Sub' ),
        'Tk86::Menu::Cascade', 'Menubutton cascade returns Menu::Cascade' );
    isa_ok ( $button->checkbutton ( -label => 'Check' ),
        'Tk86::Menu::Checkbutton', 'Menubutton checkbutton returns Menu::Checkbutton' );
    isa_ok ( $button->radiobutton ( -label => 'Radio' ),
        'Tk86::Menu::Radiobutton', 'Menubutton radiobutton returns Menu::Radiobutton' );
    my $last = $button->menu->index ('last');
    is ( $button->entrycget ( $last, '-label' ), 'Radio',
        'Menubutton entrycget queries menu item' );
    $button->entryconfigure ( $last, -state => 'disabled' );
    is ( $button->entrycget ( $last, '-state' ),
        'disabled', 'Menubutton entryconfigure updates menu item' );

    is ( $button->AddItems ( [ 'command', 'Added', -command => sub { } ] ),
        0, 'Menubutton AddItems returns zero' );
    is ( $button->menu->index ('last'), $last + 1, 'Menubutton AddItems appends item' );

    is ( $button->Enter,           '',       'Menubutton Enter returns empty string' );
    is ( $button->cget ('-state'), 'active', 'Menubutton Enter activates widget' );
    is ( $button->Leave,           '',       'Menubutton Leave returns empty string' );
    is ( $button->cget ('-state'), 'normal', 'Menubutton Leave restores state' );
    is ( $button->FindMenu ('m'),  $button,  'Menubutton FindMenu matches mnemonic' );
    is ( $button->FindMenu ('x'),  undef,    'Menubutton FindMenu rejects mismatch' );
    $button->destroy;
}

# 2. Optionmenu configure/cget and option list return contracts.
{
    my $value      = 0;
    my $hits       = 0;
    my $optionmenu = $mw->Optionmenu (
        -variable => \$value,
        -command  => sub { $hits++ },
        -options  => [ [ 'One', 1 ], [ 'Two', 2 ] ],
    );
    isa_ok ( $optionmenu, 'Tk86::Optionmenu', 'Optionmenu class' );
    is     ( $optionmenu->cget ('-nosuch'), undef, 'Optionmenu cget unknown option returns undef' );
    is_deeply (
        $optionmenu->cget ('-options'),
        [ [ 'One', 1 ], [ 'Two', 2 ] ],
        'Optionmenu options cget'
    );
    is (
        $optionmenu->cget ('-command'),
        $optionmenu->cget ('-command'),
        'Optionmenu command cget callable'
    );

    is ( ref( $optionmenu->configure ( -relief => 'sunken' ) ),
        'ARRAY', 'Optionmenu configure setter returns arrayref in scalar context' );
    my @configure_result = $optionmenu->configure ( -relief => 'raised' );
    is ( scalar(@configure_result),     0, 'Optionmenu configure setter returns empty list' );
    is ( $optionmenu->cget ('-relief'), 'raised', 'Optionmenu configure updates relief' );
    my $relief_row = $optionmenu->configure ('-relief');
    is ( $relief_row->[0], '-relief', 'Optionmenu single configure row option' );
    is ( $relief_row->[4], 'raised',  'Optionmenu single configure row current' );

    is ( ref( $optionmenu->options ), 'ARRAY', 'Optionmenu options getter returns arrayref' );
    my $new_options = [ [ 'Three', 3 ], [ 'Four', 4 ] ];
    is_deeply ( $optionmenu->options ($new_options),
        $new_options, 'Optionmenu options setter returns current option list' );
    is_deeply ( $optionmenu->options, $new_options, 'Optionmenu options replaced' );
    is        ( $value, 3, 'Optionmenu replacement selects first value' );

    my $add_result = $optionmenu->addOptions ( [ 'Five', 5 ] );
    is ( ref($add_result), 'ARRAY', 'Optionmenu addOptions returns arrayref in scalar context' );
    my @add_list = $optionmenu->addOptions ( [ 'Six', 6 ] );
    is ( scalar(@add_list),                   0, 'Optionmenu addOptions returns empty list' );
    is ( scalar( @{ $optionmenu->options } ), 4, 'Optionmenu addOptions extends options' );

    $hits = 0;
    is     ( $optionmenu->setOption ( 'Four', 4 ), undef, 'Optionmenu setOption returns undef' );
    is     ( $value, 4, 'Optionmenu setOption updates value variable' );
    is     ( $hits,  1, 'Optionmenu setOption invokes command once' );
    isa_ok ( $optionmenu->menu, 'Tk86::Menu', 'Optionmenu menu returns Menu' );
    $optionmenu->destroy;
}

$mw->destroy;
done_testing ();
