use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86            ();
use Tk86::Clipboard ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub font_family {
    my ( $widget, $font ) = @_;
    return $widget->fontActual ( $font, '-family' );
}

sub menu_labels {
    my ($menu) = @_;
    my $last = $menu->index ('end');
    return [ map { $menu->entrycget ( $_, '-label' ) } 0 .. $last ];
}

# 1. Tk 8.4 Optionmenu defaults and -font composite propagation to its menu.
{
    my $default = $mw->Optionmenu ( -options => [ 'One', 'Two' ] );
    isa_ok ( $default->menu, 'Tk86::Menu', 'Optionmenu creates a child menu' );
    is     ( $default->cget ('-relief'),             'raised', 'Optionmenu default relief' );
    is     ( $default->cget ('-highlightthickness'), 1, 'Optionmenu default highlightthickness' );
    is     ( $default->cget ('-takefocus'),          1, 'Optionmenu default takefocus' );
    is     ( $default->cget ('-bd'),                 2, 'Optionmenu default bd' );
    is     ( $default->cget ('-borderwidth'),        2, 'Optionmenu default borderwidth' );
    is     ( $default->menu->cget ('-font')->Name,
        'TkMenuFont', 'Optionmenu default menu font remains TkMenuFont' );
    my $default_menu_family = font_family ( $default, $default->menu->cget ('-font') );
    $default->destroy;

    my $om = $mw->Optionmenu (
        -options            => [ 'One', 'Two' ],
        -relief             => 'sunken',
        -bd                 => 0,
        -highlightthickness => 3,
        -takefocus          => 0,
        -font               => '-family Courier',
    );
    is ( $om->cget ('-relief'),      'sunken', 'Optionmenu constructor relief override' );
    is ( $om->cget ('-bd'),          0,        'Optionmenu constructor bd override' );
    is ( $om->cget ('-borderwidth'), 0,        'Optionmenu constructor borderwidth alias' );
    is ( $om->cget ('-highlightthickness'),
        3, 'Optionmenu constructor highlightthickness override' );
    is ( $om->cget ('-takefocus'), 0, 'Optionmenu constructor takefocus override' );

    my $menu        = $om->menu;
    my $om_family   = font_family ( $om, $om->cget ('-font') );
    my $menu_family = font_family ( $om, $menu->cget ('-font') );
    is ( $menu_family, $om_family, 'Optionmenu constructor -font reaches child menu' );
    isnt ( $menu_family, $default_menu_family,
        'Optionmenu constructor -font replaces the default menu font' );

    $om->configure ( -font => '-family Helvetica' );
    $om_family   = font_family ( $om, $om->cget ('-font') );
    $menu_family = font_family ( $om, $menu->cget ('-font') );
    is ( $menu_family, $om_family, 'Optionmenu configure -font reaches child menu' );
    isnt (
        $menu_family,
        font_family ( $om, '-family Courier' ),
        'Optionmenu configure -font updates the child menu font'
    );

    $om->configure ( -font => 'TkFixedFont' );
    is ( $om->cget ('-font')->Name,       'TkFixedFont', 'Optionmenu named font cget' );
    is ( $om->menu->cget ('-font')->Name, 'TkFixedFont', 'Optionmenu named font reaches menu' );

    $om->configure (
        -font       => '-family Courier',
        -background => '#101010',
        -foreground => '#202020'
    );
    is ( $om->menu->cget ('-background'),
        '#101010', 'Optionmenu configure still propagates background' );
    is ( $om->menu->cget ('-foreground'),
        '#202020', 'Optionmenu configure still propagates foreground' );
    is ( $om->menu->entrycget ( 0, '-label' ),
        'One', 'Optionmenu entries survive font/color updates' );
    $om->destroy;

    my $om_bd = $mw->Optionmenu ( -options => ['One'], -bd => 0 );
    is ( $om_bd->cget ('-borderwidth'), 0, 'Optionmenu constructor only -bd keeps alias value' );
    $om_bd->destroy;
    my $om_bw = $mw->Optionmenu ( -options => ['One'], -borderwidth => 0 );
    is ( $om_bw->cget ('-bd'), 0, 'Optionmenu constructor only -borderwidth keeps alias value' );
    $om_bw->destroy;
}

# 2. Menu entry -menu values/wrappers are exposed as Tk86::Menu objects.
{
    my $menu    = $mw->Menu   ( -tearoff => 0 );
    my $submenu = $menu->Menu ( -tearoff => 0 );
    $submenu->command ( -label => 'Child', -command => sub { return } );
    $menu->cascade    ( -label => 'Parent', -menu => $submenu );

    my $entry_menu = $menu->entrycget ( 0, '-menu' );
    isa_ok ( $entry_menu, 'Tk86::Menu', 'Menu entrycget -menu returns a Menu object' );
    ok     ( $entry_menu == $submenu, 'Menu entrycget -menu preserves child identity' );

    my $query = $menu->entryconfigure ( 0, '-menu' );
    isa_ok ( $query->[4], 'Tk86::Menu',
        'Menu entryconfigure single -menu row contains a Menu object' );
    ok ( $query->[4] == $submenu, 'Menu entryconfigure -menu query preserves child identity' );

    my @rows = $menu->entryconfigure (0);
    my ($menu_row) = grep { ref($_) eq 'ARRAY' && $_->[0] eq '-menu' } @rows;
    ok ( defined $menu_row, 'Menu entryconfigure rows include -menu' );
    isa_ok ( $menu_row->[4], 'Tk86::Menu',
        'Menu entryconfigure full -menu row contains a Menu object' );
    ok ( $menu_row->[4] == $submenu,
        'Menu entryconfigure full -menu row preserves child identity' );
    $menu->destroy;
}

# 3. ROText menu parity: Edit remains Copy-only and Search drops Replace.
{
    my $text        = $mw->Text ( -width => 20, -height => 3 );
    my $text_menu   = $text->menu;
    my $text_search = $text_menu->entrycget ( $text_menu->index ('Search'), '-menu' );
    isa_ok ( $text_search, 'Tk86::Menu', 'Text Search menu is a Menu object' );
    is_deeply (
        menu_labels ($text_search),
        [ 'Find', 'Find Next', 'Find Previous', 'Replace' ],
        'Text Search menu retains Replace'
    );
    is ( scalar @{ $text->SearchMenuItems }, 4, 'Text SearchMenuItems retains Replace' );
    $text->destroy;

    my $ro        = $mw->ROText ( -width => 20, -height => 3 );
    my $ro_menu   = $ro->menu;
    my $ro_search = $ro_menu->entrycget ( $ro_menu->index ('Search'), '-menu' );
    isa_ok ( $ro_search, 'Tk86::Menu', 'ROText Search menu is a Menu object' );
    is_deeply (
        menu_labels ($ro_search),
        [ 'Find', 'Find Next', 'Find Previous' ],
        'ROText Search menu drops Replace'
    );
    is ( scalar @{ $ro->SearchMenuItems },
        4, 'ROText inherited SearchMenuItems still exposes four definitions' );

    my $ro_edit        = $ro_menu->entrycget ( $ro_menu->index ('Edit'), '-menu' );
    my @ro_edit_labels = map {
        eval { $ro_edit->entrycget ( $_, '-label' ) }
            // ''
    } 0 .. $ro_edit->index ('end');
    ok ( ( grep { $_ eq 'Copy' } @ro_edit_labels ), 'ROText Edit menu has Copy' );
    ok ( !( grep { $_ eq 'Cut' || $_ eq 'Paste' } @ro_edit_labels ),
        'ROText Edit menu omits Cut and Paste' );

    my $again = $ro->menu;
    ok ( $again == $ro_menu, 'ROText menu access returns the same cached menu' );
    is_deeply (
        menu_labels ( $ro_search->isa ('Tk86::Menu') ? $ro_search : $ro->GetMenu ),
        [ 'Find', 'Find Next', 'Find Previous' ],
        'ROText menu remains pruned after repeated access'
    );
    $ro->destroy;
}

# 4. ROText class bindings, clipboard Copy, navigation, scroll remap and edit blocking.
{
    my $ro = $mw->ROText ( -width => 20, -height => 3 );
    $ro->pack;
    $mw->update;
    $ro->insert  ( '1.0', "abcdef\nghijkl\n" );
    $ro->markSet ( 'insert', '1.2' );
    Tk86::invoke ( 'focus', '-force', $ro->PathName );
    $mw->update;

    my $next_binding  = Tk86::invoke ( 'bind', 'Tk86::ROText', '<Next>' );
    my $prior_binding = Tk86::invoke ( 'bind', 'Tk86::ROText', '<Prior>' );
    ok ( length($next_binding),  'ROText ClassInit binds Next' );
    ok ( length($prior_binding), 'ROText ClassInit binds Prior' );
    is ( Tk86::invoke ( 'bind', 'Tk86::ROText', '<space>' ),
        $next_binding, 'ROText ClassInit remaps space to Next' );
    is ( Tk86::invoke ( 'bind', 'Tk86::ROText', '<BackSpace>' ),
        $prior_binding, 'ROText ClassInit remaps BackSpace to Prior' );
    is (
        Tk86::invoke ( 'bind', 'Tk86::ROText', '<<Cut>>' ),
        'break',
        'ROText blocks Cut virtual event'
    );
    is (
        Tk86::invoke ( 'bind', 'Tk86::ROText', '<<Paste>>' ),
        'break',
        'ROText blocks Paste virtual event'
    );
    ok ( length( Tk86::invoke ( 'bind', 'Tk86::ROText', '<<Copy>>' ) ),
        'ROText ClassInit binds Copy virtual event' );
    is (
        Tk86::invoke ( 'bind', $ro->PathName, '<BackSpace>' ),
        'break',
        'ROText keeps per-widget BackSpace guard'
    );

    is ( $ro->Index ('insert'), '1.2', 'ROText insert starts at expected index' );
    $ro->eventGenerate ( '<Right>', -when => 'now' );
    is ( $ro->Index ('insert'), '1.3', 'ROText arrow navigation still works' );
    $ro->eventGenerate ( '<Down>', -when => 'now' );
    is ( $ro->Index ('insert'), '2.3', 'ROText Down navigation still works' );
    $ro->eventGenerate ( '<Home>', -when => 'now' );
    is ( $ro->Index ('insert'), '2.0', 'ROText Home navigation still works' );
    $ro->eventGenerate ( '<End>', -when => 'now' );
    is ( $ro->Index ('insert'), '2.6', 'ROText End navigation still works' );

    my $before_text = $ro->Get ( '1.0', 'end-1c' );
    $ro->eventGenerate ( '<KeyPress>', -keysym => 'x', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text, 'ROText blocks printable KeyPress' );
    $ro->eventGenerate ( '<KeyPress-a>', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text, 'ROText blocks KeyPress char' );
    $ro->eventGenerate ( '<Return>', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text, 'ROText blocks Return insertion' );
    $ro->eventGenerate ( '<Delete>', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text, 'ROText blocks Delete' );

    $ro->clipboardSet  ( '--', 'clipboard-paste' );
    $ro->eventGenerate ( '<<Paste>>', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text, 'ROText blocks Paste virtual event' );
    $ro->tagAdd        ( 'sel', '1.0', '1.5' );
    $ro->eventGenerate ( '<<Cut>>', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text,      'ROText blocks Cut virtual event' );
    is ( $ro->clipboardGet,            'clipboard-paste', 'ROText Cut leaves clipboard unchanged' );
    $ro->eventGenerate ( '<<Copy>>', -when => 'now' );
    is ( $ro->clipboardGet, 'abcde', 'ROText Copy virtual event copies selection' );
    $ro->eventGenerate ( '<<Clear>>', -when => 'now' );
    is ( $ro->Get ( '1.0', 'end-1c' ), $before_text, 'ROText blocks Clear virtual event' );
    is_deeply (
        [ Tk86::splitList ( $ro->tagRanges ('sel') ) ],
        [ '1.0', '1.5' ],
        'ROText Clear leaves selection untouched'
    );
    $ro->destroy;

    my $long = $mw->ROText ( -width => 20, -height => 3 );
    $long->pack;
    $mw->update;
    $long->insert  ( '1.0', join "\n", map { sprintf 'line%03d', $_ } 0 .. 39 );
    $long->markSet ( 'insert', '1.0' );
    Tk86::invoke ( 'focus', '-force', $long->PathName );
    $mw->update;
    my ($top0) = Tk86::splitList ( $long->yview );
    $long->eventGenerate ( '<Next>', -when => 'now' );
    my ($top_next) = Tk86::splitList ( $long->yview );
    cmp_ok ( $top_next, '>', $top0, 'ROText Next scrolls down a page' );
    isnt   ( $long->Index ('insert'), '1.0', 'ROText Next moves the insert cursor' );

    my $insert_after_next = $long->Index ('insert');
    $long->eventGenerate ( '<space>', -when => 'now' );
    my ($top_space) = Tk86::splitList ( $long->yview );
    cmp_ok ( $top_space, '>', $top_next, 'ROText space scrolls like Next' );
    isnt ( $long->Index ('insert'),
        $insert_after_next, 'ROText space moves the insert cursor like Next' );
    is (
        $long->Get ( '1.0', 'end-1c' ),
        join( "\n", map { sprintf 'line%03d', $_ } 0 .. 39 ),
        'ROText space does not edit the text'
    );

    $long->eventGenerate ( '<Prior>', -when => 'now' );
    my ($top_prior) = Tk86::splitList ( $long->yview );
    cmp_ok ( $top_prior, '<', $top_space, 'ROText Prior scrolls up a page' );
    $long->eventGenerate ( '<BackSpace>', -when => 'now' );
    my ($top_bs) = Tk86::splitList ( $long->yview );
    cmp_ok ( $top_bs, '<', $top_prior, 'ROText BackSpace scrolls like Prior' );
    is (
        $long->Get ( '1.0', 'end-1c' ),
        join( "\n", map { sprintf 'line%03d', $_ } 0 .. 39 ),
        'ROText BackSpace does not edit the text'
    );
    $long->destroy;

    my $color_ro =
        $mw->ROText ( -width => 10, -height => 2, -background => 'red', -foreground => 'green' );
    is ( $color_ro->cget ('-background'), 'red',   'ROText constructor background' );
    is ( $color_ro->cget ('-foreground'), 'green', 'ROText constructor foreground' );
    $color_ro->configure ( -background => 'blue', -foreground => 'yellow' );
    is ( $color_ro->cget ('-background'), 'blue',   'ROText runtime background' );
    is ( $color_ro->cget ('-foreground'), 'yellow', 'ROText runtime foreground' );
    $color_ro->destroy;
}

# 5. Clipboard operations API supports old widget and Tk 8.4 class forms.
{
    my $entry = $mw->Entry;
    $entry->pack;
    $mw->update;
    $entry->insert         ( 0, 'selected' );
    $entry->selectionRange ( 0, 3 );
    $entry->bind           ( '<<Copy>>', 'break' );
    is ( Tk86::Clipboard::clipboardOperations ( $entry, 'Copy' ),
        $entry, 'clipboardOperations widget form returns the target widget' );
    $mw->update;
    $entry->destroy;

    is (
        Tk86::Clipboard->clipboardOperations ( $mw, 'Copy' ),
        'Tk86::Clipboard',
        'clipboardOperations class form returns the class'
    );
    ok (
        length( Tk86::invoke ( 'bind', 'Tk86::Clipboard', '<<Copy>>' ) ),
        'clipboardOperations class form binds the class tag'
    );
}

$mw->destroy;
done_testing ();
