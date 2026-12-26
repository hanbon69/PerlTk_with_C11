use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Image;
use Tk86::Photo;
use Tk86::Wm;
use Tk86::Tk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# Optionmenu variable separation and -textvariable cget
{
    my $value = '';
    my $menu  = $mw->Optionmenu (
        -variable => \$value,
        -options  => [ [ 'One', 1 ], [ 'Two', 2 ] ],
    );
    is ( $value, 1, 'Optionmenu -variable selects the first array option value' );
    my $text_ref  = $menu->cget ('-textvariable');
    my $value_ref = $menu->cget ('-variable');
    is ( ref($text_ref),  'SCALAR', 'Optionmenu cget -textvariable returns a scalar ref' );
    is ( ref($value_ref), 'SCALAR', 'Optionmenu cget -variable returns a scalar ref' );
    ok ( $text_ref != $value_ref,
        'Optionmenu array options separate the text variable from the value variable' );
    is ( $$text_ref,  'One', 'Optionmenu text variable holds the label' );
    is ( $$value_ref, 1,     'Optionmenu value variable holds the value' );
    $menu->setOption ( 'Two', 2 );
    is ( $value,     2,     'Optionmenu selection updates the original value variable' );
    is ( $$text_ref, 'Two', 'Optionmenu selection updates the text variable' );
    $menu->destroy;

    my $scalar_value = 'Two';
    my $scalar_menu  = $mw->Optionmenu (
        -variable => \$scalar_value,
        -options  => [ 'One', 'Two' ],
    );
    is ( $scalar_value, 'Two', 'Optionmenu scalar options preserve the initial value' );
    is (
        $scalar_menu->cget ('-textvariable'),
        $scalar_menu->cget ('-variable'),
        'Optionmenu scalar options share one variable reference'
    );
    $scalar_menu->destroy;
}

# Menu stringification and widget -menu object conversion
{
    my $menu = $mw->Menu ( -tearoff => 0 );
    is ( "$menu", $menu->PathName, 'Menu stringifies to its pathname' );
    $menu->add ( 'command', -label => 'One' );
    is ( $menu->index ('end'), 0, 'Menu index method resolves end' );
    $menu->add (
        'cascade',
        -label => 'More',
        -menu  => $mw->Menu ( -tearoff => 0 ),
    );
    my $cascade = $menu->index ('end');
    ok ( eval { $menu->postcascade ($cascade); 1 }, 'Menu postcascade method dispatches' );
    $menu->unpost;

    my $button    = $mw->Menubutton ( -text => 'Menu', -menu => $menu );
    my $cget_menu = $button->cget ('-menu');
    isa_ok ( $cget_menu, 'Tk86::Menu', 'widget cget -menu returns a Menu object' );
    is     ( "$cget_menu", $menu->PathName, 'widget cget -menu stringifies to the menu path' );
    my $menu_row = $button->configure ('-menu');
    isa_ok ( $menu_row->[4], 'Tk86::Menu', 'widget configure -menu row contains a Menu object' );
    $button->destroy;
    $menu->destroy;
}

# Photo/Image configure, inuse, image, transparency and delete
{
    my $photo = $mw->Photo ( -width => 3, -height => 2 );
    is ( $photo->width,           3,       'Image width method' );
    is ( $photo->height,          2,       'Image height method' );
    is ( $photo->type,            'photo', 'Image type method' );
    is ( $photo->inuse,           0,       'Photo starts unused' );
    is ( $photo->image ('inuse'), 0,       'Image image(inuse) reports unused' );

    my @rows = $photo->configure;
    ok ( scalar(@rows) >= 7, 'Photo configure returns option rows' );
    is ( ref( $rows[0] ),         'ARRAY', 'Photo configure row is an array ref' );
    is ( scalar( @{ $rows[0] } ), 5,       'Photo configure row has five fields' );
    my @width_spec = $photo->configure ('-width');
    is ( scalar(@width_spec), 5,        'Photo configure single option list has five fields' );
    is ( $width_spec[0],      '-width', 'Photo configure single option names -width' );
    is ( $width_spec[4],      3,        'Photo configure single option reports width' );
    my $width_ref = $photo->configure ('-width');
    is ( ref($width_ref),         'ARRAY', 'Photo configure single option scalar is an array ref' );
    is ( scalar( @{$width_ref} ), 5,       'Photo configure scalar row has five fields' );
    $photo->configure ( -width => 4, -height => 5 );
    is ( $photo->width,  4, 'Photo configure updates width' );
    is ( $photo->height, 5, 'Photo configure updates height' );

    $photo->transparencySet ( 1, 1, 1 );
    is ( $photo->transparencyGet ( 1, 1 ), 1, 'Photo transparencySet/Get enable a pixel' );
    $photo->transparencySet ( 1, 1, 0 );
    is ( $photo->transparencyGet ( 1, 1 ), 0, 'Photo transparencySet/Get disable a pixel' );

    my $label = $mw->Label ( -image => $photo );
    is ( $photo->inuse,           1, 'Photo inuse becomes true when displayed' );
    is ( $photo->image ('inuse'), 1, 'Image image(inuse) becomes true when displayed' );
    is ( $mw->image ( 'inuse', $photo->Name ), 1, 'Widget image(inuse) reports image usage' );
    $label->destroy;
    is ( $photo->inuse, 0, 'Photo inuse becomes false after display is destroyed' );

    my $name = $photo->Name;
    $photo->delete;
    ok ( !scalar( grep { $_ eq $name } $mw->imageNames ), 'Image delete removes the image' );
}

# Widget exists/image helpers
{
    my $frame = $mw->Frame;
    ok ( $frame->exists, 'Widget exists reports a live widget' );
    ok ( $frame->Exists, 'Widget Exists remains available' );
    $frame->destroy;
    ok ( !$frame->exists,           'Widget exists reports a destroyed widget' );
    ok ( $mw->can ('image'),        'Widget can image' );
    ok ( $mw->can ('fontSubfonts'), 'Widget can fontSubfonts' );
}

# Scrolled lowercase subwidget aliases
{
    my $text_scrolled = $mw->Scrolled ('Text');
    my $text_widget   = $text_scrolled->Subwidget ('text');
    isa_ok ( $text_widget, 'Tk86::Text', 'Scrolled Text exposes Subwidget(text)' );
    is ( $text_scrolled->Subwidget ('scrolled'),
        $text_widget, 'Scrolled scrolled alias still returns the inner widget' );
    $text_scrolled->destroy;

    my $list_scrolled = $mw->Scrolled ('Listbox');
    isa_ok ( $list_scrolled->Subwidget ('listbox'),
        'Tk86::Listbox', 'Scrolled Listbox exposes Subwidget(listbox)' );
    $list_scrolled->destroy;
}

# Wm mixin methods on Wm/MainWindow/Toplevel
{
    my @wm_methods = qw(
        aspect attributes client colormapwindows command deiconify focusmodel frame
        geometry group iconbitmap iconify iconimage iconmask iconname iconphoto
        iconwindow maxsize minsize overrideredirect positionfrom protocol resizable
        sizefrom stackorder state title transient withdraw wrapper
    );
    for my $method (@wm_methods) {
        ok ( Tk86::Wm->can ($method), "Tk86::Wm can $method" );
    }
    ok ( $mw->can ('withdraw'),  'MainWindow exposes withdraw' );
    ok ( $mw->can ('deiconify'), 'MainWindow exposes deiconify' );
    ok ( $mw->can ('protocol'),  'MainWindow exposes protocol' );

    my $top = $mw->Toplevel;
    ok ( $top->can ('withdraw'), 'Toplevel exposes withdraw' );
    is ( $top->state, 'normal', 'Toplevel starts normal' );
    $top->withdraw;
    is ( $top->state, 'withdrawn', 'Toplevel withdraw updates state' );
    $top->deiconify;
    is ( $top->state, 'normal', 'Toplevel deiconify restores state' );
    my $called = 0;
    $top->protocol ( 'WM_DELETE_WINDOW', sub { $called++; return } );
    is ( ref( $top->protocol ('WM_DELETE_WINDOW') ),
        'CODE', 'Toplevel protocol stores and returns the callback' );
    $top->destroy;
    is ( $called, 0, 'destroying a toplevel does not invoke the protocol callback' );
}

# Tk class clipboard and option helpers
{
    Tk86::Tk->clipboardClear;
    Tk86::Tk->clipboardAppend ('stage11');
    is ( Tk86::Tk->clipboardGet, 'stage11', 'Tk clipboard append/get' );
    ok ( eval { Tk86::Tk->clipboardClear; 1 }, 'Tk clipboard clear' );
    ok ( !eval { Tk86::Tk->clipboardGet; 1 }, 'Tk clipboard get fails on an empty clipboard' );

    Tk86::Tk->optionClear;
    Tk86::Tk->optionAdd ( '*stage11Option', 'stage11Value' );
    is ( Tk86::Tk->optionGet ( 'stage11Option', 'Stage11Option' ),
        'stage11Value', 'Tk optionAdd/optionGet' );
    Tk86::Tk->optionClear;
    for my $method (qw(mwmDecorations mwmIsmwmrunning mwmProtocol mwmTransientfor)) {
        ok ( Tk86::Tk->can ($method), "Tk86::Tk can $method" );
    }
    for my $method (
        qw(optionAdd optionClear optionGet optionReadfile clipboardAppend clipboardClear clipboardGet)
        )
    {
        ok ( Tk86::Tk->can ($method), "Tk86::Tk can $method" );
    }
}

# Entry generated aliases
{
    for my $method (
        qw(bbox delete get icursor index insert scan selection validate xview xviewMoveto xviewScroll)
        )
    {
        ok ( $mw->Entry->can ($method), "Entry can $method" );
    }
    my $entry = $mw->Entry;
    $entry->insert ( 0, 'abcdef' );
    is ( $entry->get,           'abcdef', 'Entry insert/get' );
    is ( $entry->index ('end'), 6,        'Entry index end' );
    $entry->icursor (2);
    is ( $entry->index ('insert'), 2, 'Entry icursor updates insert' );
    $entry->delete ( 0, 1 );
    is ( $entry->get, 'bcdef', 'Entry delete' );
    $entry->selectionRange ( 0, 2 );
    ok ( $entry->selectionPresent, 'Entry selectionRange sets selection' );
    $entry->selectionClear;
    ok ( !$entry->selectionPresent, 'Entry selectionClear clears selection' );
    my @bbox = Tk86::splitList ( $entry->bbox (0) );
    is ( scalar(@bbox),    4, 'Entry bbox returns four coordinates' );
    is ( $entry->validate, 1, 'Entry validate succeeds' );
    ok ( eval { $entry->scan ( 'mark', 0 ); $entry->scan ( 'dragto', 1 ); 1 },
        'Entry scan mark/dragto' );
    ok ( eval { $entry->xviewMoveto (0); $entry->xviewScroll ( 1, 'units' ); 1 },
        'Entry xviewMoveto/xviewScroll' );
    $entry->destroy;
}

# Listbox generated aliases
{
    for my $method (
        qw(activate bbox delete index insert itemcget itemconfigure nearest scan scanDragto see selection size xview xviewMoveto xviewScroll yview yviewMoveto yviewScroll)
        )
    {
        ok ( $mw->Listbox->can ($method), "Listbox can $method" );
    }
    my $listbox = $mw->Listbox;
    $listbox->insert ( 'end', 'one', 'two', 'three' );
    is ( $listbox->size,          3,     'Listbox size' );
    is ( $listbox->index ('end'), 3,     'Listbox index end' );
    is ( $listbox->get (0),       'one', 'Listbox get' );
    $listbox->activate (1);
    is ( $listbox->index ('active'), 1, 'Listbox activate' );
    $listbox->selection ( 'set', 0 );
    ok ( $listbox->selection ( 'includes', 0 ), 'Listbox selection includes' );
    $listbox->selectionClear ( 0, 'end' );
    ok ( !$listbox->selection ( 'includes', 0 ), 'Listbox selectionClear range' );
    $listbox->delete (1);
    is ( $listbox->size, 2, 'Listbox delete' );
    ok ( defined $listbox->nearest (10), 'Listbox nearest' );
    ok ( eval { $listbox->see (0); 1 }, 'Listbox see' );
    ok ( eval { $listbox->scanMark ( 0, 0 ); $listbox->scanDragto ( 1, 1 ); 1 },
        'Listbox scan mark/dragto' );
    ok ( eval { $listbox->xviewMoveto (0); $listbox->xviewScroll ( 1, 'units' ); 1 },
        'Listbox xview moveto/scroll' );
    ok ( eval { $listbox->yviewMoveto (0); $listbox->yviewScroll ( 1, 'units' ); 1 },
        'Listbox yview moveto/scroll' );
    $listbox->destroy;
}

# Canvas generated aliases
{
    for my $method (
        qw(canvasx canvasy create index scan scanDragto xviewMoveto xviewScroll yviewMoveto yviewScroll)
        )
    {
        ok ( $mw->Canvas->can ($method), "Canvas can $method" );
    }
    my $canvas = $mw->Canvas;
    my $id     = $canvas->create ( 'text', 5, 5, -text => 'hello', -tags => 'stage11text' );
    ok     ( defined $id, 'Canvas create generic subcommand' );
    is     ( $canvas->index ( 'stage11text', '0' ), 0, 'Canvas index on a text item' );
    cmp_ok ( $canvas->canvasx (5), '==', 5, 'Canvas canvasx' );
    cmp_ok ( $canvas->canvasy (5), '==', 5, 'Canvas canvasy' );
    ok     ( eval { $canvas->scan ( 'mark', 0, 0 ); 1 }, 'Canvas scan mark' );
    ok     ( eval { $canvas->scanDragto ( 1, 1 ); 1 }, 'Canvas scanDragto' );
    ok     ( eval { $canvas->xviewMoveto (0); $canvas->xviewScroll ( 1, 'units' ); 1 },
        'Canvas xview moveto/scroll' );
    ok ( eval { $canvas->yviewMoveto (0); $canvas->yviewScroll ( 1, 'units' ); 1 },
        'Canvas yview moveto/scroll' );
    $canvas->destroy;
}

# Text generated aliases
{
    for my $method (
        qw(delete editModified editRedo editReset editSeparator editUndo imageCget imageConfigure scanDragto scanMark tagNextrange tagPrevrange windowCget windowConfigure xviewMoveto xviewScroll yviewMoveto yviewScroll)
        )
    {
        ok ( $mw->Text->can ($method), "Text can $method" );
    }
    my $text = $mw->Text;
    $text->insert ( '1.0', 'hello world' );
    is ( $text->get ( '1.0', '1.5' ), 'hello', 'Text insert/get' );
    $text->delete ( '1.0', '1.1' );
    is ( $text->get ( '1.0', '1.4' ), 'ello', 'Text delete' );
    $text->tagAdd ( 'stage11tag', '1.0', '1.2' );
    my @next = Tk86::splitList ( $text->tagNextrange ( 'stage11tag', '1.0' ) );
    is_deeply ( \@next, [ '1.0', '1.2' ], 'Text tagNextrange' );
    my @prev = Tk86::splitList ( $text->tagPrevrange ( 'stage11tag', '1.4' ) );
    is_deeply ( \@prev, [ '1.0', '1.2' ], 'Text tagPrevrange' );
    ok        ( eval { $text->editSeparator; 1 }, 'Text editSeparator' );
    $text->insert ( 'end', '!' );
    is ( $text->editModified, 1, 'Text editModified reports edits' );
    ok ( eval { $text->editReset; $text->editUndo; $text->editRedo; 1 },
        'Text edit reset/undo/redo' );
    ok ( eval { $text->scanMark ( 0, 0 ); $text->scanDragto ( 1, 1 ); 1 },
        'Text scan mark/dragto' );
    ok ( eval { $text->xviewMoveto (0); $text->xviewScroll ( 1, 'units' ); 1 },
        'Text xview moveto/scroll' );
    ok ( eval { $text->yviewMoveto (0); $text->yviewScroll ( 1, 'units' ); 1 },
        'Text yview moveto/scroll' );

    my $photo      = $mw->Photo         ( -width => 2, -height => 2 );
    my $image_name = $text->imageCreate ( '1.0', -image => $photo->Name );
    ok ( defined $image_name, 'Text imageCreate' );
    is ( $text->imageCget ( $image_name, '-image' ), $photo->Name, 'Text imageCget' );
    my @image_spec = Tk86::splitList ( $text->imageConfigure ( $image_name, '-image' ) );
    is ( scalar(@image_spec), 5, 'Text imageConfigure single option row' );
    my $window = $mw->Button ( -text => 'w' );
    $text->windowCreate ( 'end', -window => $window->PathName );
    my ($window_name) = $text->windowNames;
    ok ( defined $window_name, 'Text windowCreate/windowNames' );
    is ( $text->windowCget ( $window_name, '-window' ), $window->PathName, 'Text windowCget' );
    my @window_spec = Tk86::splitList ( $text->windowConfigure ( $window_name, '-window' ) );
    is ( scalar(@window_spec), 5, 'Text windowConfigure single option row' );
    $window->destroy;
    $photo->destroy;
    $text->destroy;
}

# Menu, Button, Scale, Scrollbar, Spinbox, Panedwindow generated methods
{
    ok ( $mw->Menu->can ('index'),       'Menu can index' );
    ok ( $mw->Menu->can ('postcascade'), 'Menu can postcascade' );

    my $button = $mw->Button ( -text => 'b' );
    for my $method (qw(deselect flash select toggle)) {
        ok ( $button->can ($method), "Button can $method" );
    }
    my $invoked = 0;
    $button->configure ( -command => sub { $invoked++; return } );
    $button->invoke;
    is ( $invoked, 1, 'Button invoke invokes command' );
    ok ( eval { $button->flash; 1 }, 'Button flash' );
    $button->destroy;

    my $scale = $mw->Scale;
    for my $method (qw(coords get identify set)) {
        ok ( $scale->can ($method), "Scale can $method" );
    }
    $scale->set (5);
    is ( $scale->get, 5, 'Scale set/get' );
    my @coords = Tk86::splitList ( $scale->coords );
    is ( scalar(@coords),           2,     'Scale coords returns two numbers' );
    is ( $scale->identify ( 1, 1 ), undef, 'Scale identify outside returns undef' );
    $scale->destroy;

    my $scrollbar = $mw->Scrollbar;
    for my $method (qw(activate delta fraction identify)) {
        ok ( $scrollbar->can ($method), "Scrollbar can $method" );
    }
    $scrollbar->set ( 0, 0.5 );
    my @range = $scrollbar->get;
    is ( scalar(@range), 2, 'Scrollbar get returns two numbers' );
    ok ( defined $scrollbar->fraction ( 1, 1 ), 'Scrollbar fraction' );
    ok ( defined $scrollbar->delta ( 1, 1 ),    'Scrollbar delta' );
    is ( $scrollbar->identify ( 1, 1 ), undef, 'Scrollbar identify outside returns undef' );
    ok ( eval { $scrollbar->activate ('slider'); 1 }, 'Scrollbar activate' );
    $scrollbar->destroy;

    my $spinbox = $mw->Spinbox ( -from => 0, -to => 10, -increment => 1 );
    for my $method (qw(identify invoke selectionElement set)) {
        ok ( $spinbox->can ($method), "Spinbox can $method" );
    }
    $spinbox->set (3);
    is ( $spinbox->get, 3, 'Spinbox set/get' );
    ok ( eval { $spinbox->invoke ('buttonup'); 1 },       'Spinbox invoke buttonup' );
    ok ( defined $spinbox->identify ( 1, 1 ),             'Spinbox identify' );
    ok ( eval { $spinbox->selectionElement ('none'); 1 }, 'Spinbox selectionElement' );
    $spinbox->destroy;

    my $paned = $mw->Panedwindow;
    for my $method (
        qw(add forget identify panes proxy proxyCoord proxyForget proxyPlace sash sashCoord sashMark sashPlace)
        )
    {
        ok ( $paned->can ($method), "Panedwindow can $method" );
    }
    my $left  = $paned->Frame;
    my $right = $paned->Frame;
    $paned->add ($left);
    $paned->add ($right);
    $paned->pack;
    $mw->update;
    is_deeply (
        [ Tk86::splitList ( $paned->panes ) ],
        [ $left->PathName, $right->PathName ],
        'Panedwindow add/panes'
    );
    my @sash = Tk86::splitList ( $paned->sashCoord (0) );
    is ( scalar(@sash), 2, 'Panedwindow sashCoord returns two coordinates' );
    $paned->proxyPlace ( 10, 10 );
    my @proxy = Tk86::splitList ( $paned->proxyCoord );
    is ( scalar(@proxy), 2, 'Panedwindow proxyPlace/proxyCoord' );
    $paned->proxyForget;
    ok ( !defined $paned->identify ( 1, 1 ), 'Panedwindow identify miss is undef' );
    $paned->forget ($right);
    is_deeply ( [ Tk86::splitList ( $paned->panes ) ], [ $left->PathName ], 'Panedwindow forget' );
    $paned->destroy;
}

# HList generated submethods and aliases
{
    for my $method (
        qw(add addchild anchor anchorClear anchorSet column columnWidth delete deleteAll deleteEntry deleteOffsprings deleteSiblings dragsite dropsite entrycget entryconfigure geometryinfo header headerCget headerConfigure headerCreate headerDelete headerExists headerSize hide indicator indicatorCget indicatorConfigure indicatorCreate indicatorDelete indicatorExists indicatorSize info infoAnchor infoBbox infoChildren infoData infoDragsite infoDropsite infoExists infoHidden infoItem infoNext infoParent infoPrev infoSelection item itemCget itemConfigure itemCreate itemDelete itemExists nearest see select selection selectionClear selectionGet selectionIncludes selectionSet show xview yview)
        )
    {
        ok ( $mw->HList->can ($method), "HList can $method" );
    }
    my $hlist = $mw->HList ( -header => 1 );
    $hlist->headerCreate ( 0, -text => 'Heading' );
    is ( $hlist->headerCget ( 0, '-text' ), 'Heading', 'HList headerCreate/headerCget' );
    ok ( $hlist->headerExists (0), 'HList headerExists' );
    my @header_size = $hlist->headerSize (0);
    is ( scalar(@header_size), 2, 'HList headerSize returns width and height' );
    $hlist->headerConfigure ( 0, -text => 'Updated' );
    is ( $hlist->headerCget ( 0, '-text' ), 'Updated', 'HList headerConfigure' );
    $hlist->headerDelete (0);
    ok ( !$hlist->headerExists (0), 'HList headerDelete' );

    $hlist->add ( 'a', -text => 'A' );
    $hlist->add ( 'b', -text => 'B' );
    $hlist->add ( 'c', -text => 'C' );
    is ( $hlist->itemCreate ( 'a', 0, -text => 'Item' ), undef, 'HList itemCreate returns undef' );
    ok ( $hlist->itemExists ( 'a', 0 ), 'HList itemExists' );
    is ( $hlist->itemCget ( 'a', 0, '-text' ), 'Item', 'HList itemCget' );
    is ( $hlist->itemConfigure ( 'a', 0, -text => 'Changed' ),
        undef, 'HList itemConfigure setter returns undef' );
    is ( $hlist->itemCget ( 'a', 0, '-text' ), 'Changed', 'HList itemConfigure' );
    my $col0_delete = eval { $hlist->itemDelete ( 'a', 0 ); 1 };
    ok   ( !$col0_delete, 'HList itemDelete rejects column 0' );
    like ( $@, qr/Cannot delete item at column 0/, 'HList itemDelete column 0 error' );
    ok   ( $hlist->itemExists ( 'a', 0 ), 'HList itemDelete column 0 keeps item' );

    $hlist->selectionSet ( 'a', 'b' );
    is_deeply ( [ $hlist->selectionGet ], [ 'a', 'b' ], 'HList selectionSet/selectionGet' );
    ok        ( $hlist->selectionIncludes ('a'), 'HList selectionIncludes' );
    $hlist->selectionClear ('a');
    is_deeply ( [ $hlist->selectionGet ], ['b'], 'HList selectionClear one entry' );
    $hlist->selectionClear;
    is_deeply ( [ $hlist->selectionGet ], [], 'HList selectionClear all' );
    $hlist->select ( 'set', 'c' );
    ok ( $hlist->select ( 'includes', 'c' ), 'HList select alias' );
    $hlist->anchorSet ('a');
    is ( $hlist->infoAnchor, 'a', 'HList anchorSet/infoAnchor' );
    $hlist->anchorClear;
    ok ( !defined $hlist->infoAnchor || $hlist->infoAnchor eq '', 'HList anchorClear' );
    $hlist->dragsiteSet ('a');
    is ( $hlist->infoDragsite, 'a', 'HList dragsiteSet/infoDragsite' );
    $hlist->dragsiteClear;
    $hlist->dropsiteSet ('b');
    is ( $hlist->infoDropsite, 'b', 'HList dropsiteSet/infoDropsite' );
    $hlist->dropsiteClear;
    $hlist->columnWidth ( 0, 123 );
    is ( $hlist->columnWidth (0), 123, 'HList columnWidth set/get' );
    ok ( defined $hlist->geometryinfo, 'HList geometryinfo' );

    my $tree = $mw->HList;
    $tree->add              ('root');
    $tree->add              ('root.a');
    $tree->add              ('root.b');
    $tree->add              ('other');
    $tree->deleteOffsprings ('root');
    ok ( $tree->infoExists ('root'),    'HList deleteOffsprings keeps the entry' );
    ok ( !$tree->infoExists ('root.a'), 'HList deleteOffsprings removes children' );
    $tree->add            ('root.c');
    $tree->add            ('other2');
    $tree->deleteSiblings ('other');
    ok ( $tree->infoExists ('other'), 'HList deleteSiblings keeps the entry' );
    ok ( !$tree->infoExists ('root'), 'HList deleteSiblings removes siblings' );
    $tree->deleteEntry ('other');
    ok ( !$tree->infoExists ('other'), 'HList deleteEntry removes the entry' );
    $tree->deleteAll;
    ok ( !$tree->infoExists ('root.c'), 'HList deleteAll clears entries' );
    $tree->destroy;
    $hlist->destroy;
}

# TList generated submethods and aliases
{
    for my $method (
        qw(anchor anchorClear anchorSet delete deleteAll deleteEntry deleteOffsprings deleteSiblings dragsite dragsiteClear dragsiteSet dropsite dropsiteClear dropsiteSet entrycget entryconfigure index info infoAnchor infoDragsite infoDropsite infoSelection insert nearest see selection selectionClear selectionGet selectionIncludes selectionSet xview yview)
        )
    {
        ok ( $mw->TList->can ($method), "TList can $method" );
    }
    my $tlist = $mw->TList;
    $tlist->insert ( 'end', 'a', 'b', 'c' );
    is ( $tlist->index ('end'), 2, 'TList index end' );
    is ( $tlist->index ('b'),   1, 'TList index resolves an entry path' );
    $tlist->selectionSet (0);
    ok        ( $tlist->selectionIncludes (0), 'TList selectionSet/selectionIncludes' );
    is_deeply ( [ $tlist->infoSelection ], [0], 'TList infoSelection' );
    $tlist->selectionSet ( 0, 1 );
    is_deeply ( [ $tlist->infoSelection ], [ 0, 1 ], 'TList selectionSet multiple rows' );
    $tlist->selectionClear (0);
    ok ( !$tlist->selectionIncludes (0), 'TList selectionClear one row' );
    $tlist->selectionClear;
    is_deeply ( [ $tlist->infoSelection ], [], 'TList selectionClear all' );
    $tlist->anchorSet (1);
    is ( $tlist->infoAnchor, 1, 'TList anchorSet/infoAnchor' );
    $tlist->anchorClear;
    $tlist->dragsiteSet (1);
    is ( $tlist->_index_of_entry ( $tlist->{_dragsite} ), 1, 'TList dragsiteSet updates site' );
    $tlist->dragsiteClear;
    $tlist->dropsiteSet (2);
    is ( $tlist->_index_of_entry ( $tlist->{_dropsite} ), 2, 'TList dropsiteSet updates site' );
    $tlist->dropsiteClear;
    is_deeply ( [ $tlist->infoSelection ], [], 'TList infoSelection' );
    $tlist->deleteEntry (1);
    is ( $tlist->size, 2, 'TList deleteEntry' );

    my $siblings = $mw->TList;
    $siblings->insert         ( 'end', 'a', 'b', 'c' );
    $siblings->deleteSiblings (1);
    is ( $siblings->size, 1, 'TList deleteSiblings keeps only the target' );
    $siblings->insert ( 'end', 'd' );
    $siblings->deleteAll;
    is ( $siblings->size, 0, 'TList deleteAll' );
    $siblings->destroy;
    $tlist->destroy;
}

# TixGrid generated submethods
{
    for my $method (
        qw(anchor anchorGet anchorSet bdtype delete deleteColumn deleteRow dragsite dropsite entrycget entryconfigure format formatBorder formatGrid geometryinfo index info infoAnchor infoBbox infoExists move moveColumn moveRow nearest see selection selectionAdjust selectionClear selectionIncludes selectionSet set size sizeColumn sizeRow sort unset xview yview)
        )
    {
        ok ( $mw->TixGrid->can ($method), "TixGrid can $method" );
    }
    my $grid = $mw->TixGrid;
    $grid->set ( 1, 1, -text => 'cell' );
    is ( $grid->infoExists ( 1, 1 ), 1, 'TixGrid set/infoExists' );
    my @bbox = $grid->infoBbox ( 1, 1 );
    is ( scalar(@bbox), 4, 'TixGrid infoBbox returns four numbers' );
    $grid->anchorSet ( 1, 1 );
    is_deeply ( [ $grid->anchorGet ], [ 1, 1 ], 'TixGrid anchorSet/anchorGet' );
    $grid->selectionSet ( 1, 1 );
    ok ( $grid->selectionIncludes ( 1, 1 ), 'TixGrid selectionSet/selectionIncludes' );
    $grid->selectionAdjust ( 0, 0, 1, 1 );
    ok ( $grid->selectionIncludes ( 0, 0 ), 'TixGrid selectionAdjust' );
    $grid->selectionClear;
    ok   ( !$grid->selectionIncludes ( 1, 1 ), 'TixGrid selectionClear' );
    like ( $grid->sizeColumn (0), qr/^-size /, 'TixGrid sizeColumn' );
    like ( $grid->sizeRow (0),    qr/^-size /, 'TixGrid sizeRow' );
    ok   ( eval { $grid->moveColumn ( 0, 1 ); 1 }, 'TixGrid moveColumn' );
    ok   ( eval { $grid->moveRow ( 0, 1 ); 1 }, 'TixGrid moveRow' );
    ok   ( eval { $grid->deleteColumn (1); 1 }, 'TixGrid deleteColumn' );
    ok   ( eval { $grid->deleteRow (1); 1 }, 'TixGrid deleteRow' );
    my @geometry = $grid->geometryinfo;
    is ( scalar(@geometry), 4, 'TixGrid geometryinfo returns four fractions' );
    ok ( defined $grid->nearest ( 10, 10 ), 'TixGrid nearest' );
    $grid->destroy;
}

# Generated method availability on Image, Photo, Widget and Tk
{
    my $photo = $mw->Photo ( -width => 1, -height => 1 );
    for my $method (qw(delete height inuse type width image transparencyGet transparencySet)) {
        ok ( $photo->can ($method), "Image/Photo can $method" );
    }
    $photo->destroy;
    for my $method (qw(exists image fontSubfonts)) {
        ok ( $mw->can ($method), "Widget can $method" );
    }
}

$mw->destroy;
done_testing ();
