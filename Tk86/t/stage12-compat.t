use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Image;
use Tk86::Photo;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub shape_list {
    my ( $label, $sub, $count ) = @_;
    my $scalar = eval { scalar $sub-> () };
    my $serr   = $@;
    is ( $serr,        '',      "$label scalar call succeeds" );
    is ( ref($scalar), 'ARRAY', "$label scalar is an array ref" );
    if ( ref($scalar) eq 'ARRAY' ) {
        is ( scalar( @{$scalar} ), $count, "$label scalar has $count elements" )
            if defined($count);
    }
    my @list = eval { $sub-> () };
    my $lerr = $@;
    is ( $lerr, '', "$label list call succeeds" );
    if ( ref($scalar) eq 'ARRAY' ) {
        is_deeply ( \@list, $scalar, "$label list matches scalar contents" );
    }
    is ( scalar(@list), $count, "$label list has $count elements" )
        if defined($count);
    return $scalar;
}

sub shape_nonempty {
    my ( $label, $sub ) = @_;
    my $scalar = eval { scalar $sub-> () };
    is ( ref($scalar), 'ARRAY', "$label scalar is an array ref" );
    ok ( ref($scalar) eq 'ARRAY' && @{$scalar} > 0, "$label scalar is non-empty" );
    my @list = eval { $sub-> () };
    is_deeply ( \@list, $scalar, "$label list matches scalar contents" )
        if ref($scalar) eq 'ARRAY';
    ok ( scalar(@list) > 0, "$label list is non-empty" );
    return $scalar;
}

sub shape_empty {
    my ( $label, $sub ) = @_;
    my $scalar = eval { scalar $sub-> () };
    my $serr   = $@;
    is ( $serr, '', "$label scalar call succeeds" );
    ok ( !defined($scalar), "$label scalar is undef when empty" );
    my @list = eval { $sub-> () };
    my $lerr = $@;
    is ( $lerr,         '', "$label list call succeeds" );
    is ( scalar(@list), 0,  "$label list is empty" );
    return;
}

sub shape_row {
    my ( $label, $sub, $option ) = @_;
    my @row = eval { $sub-> () };
    is ( scalar(@row), 5,       "$label list has five fields" );
    is ( $row[0],      $option, "$label list names the option" );
    my $row = eval { scalar $sub-> () };
    is        ( ref($row), 'ARRAY', "$label scalar is an array ref" );
    is_deeply ( $row, \@row, "$label scalar matches list fields" );
    return;
}

# splitList accepts Tcl strings, array refs, multiple values, and undef
{
    is_deeply (
        [ Tk86::splitList ('a {b c}') ],
        [ 'a', 'b c' ],
        'splitList parses a Tcl list string'
    );
    is_deeply (
        [ Tk86::splitList ( [ 'a', 'b c' ] ) ],
        [ 'a', 'b c' ],
        'splitList accepts an array ref'
    );
    is_deeply (
        [ Tk86::splitList ( 'a', 'b c' ) ],
        [ 'a', 'b c' ],
        'splitList accepts an already unpacked list'
    );
    is_deeply ( scalar Tk86::splitList (undef), [],
        'splitList undef scalar is an empty array ref' );
    is_deeply ( [ Tk86::splitList (undef) ], [], 'splitList undef list is empty' );
}

# Widget configure single option rows
{
    my $frame = $mw->Frame;
    shape_row ( 'Widget configure single option', sub { $frame->configure ('-width') }, '-width' );
    my $optionmenu = $mw->Optionmenu ( -options => [ 'One', 'Two' ] );
    shape_row ( 'Optionmenu custom configure single option',
        sub { $optionmenu->configure ('-options') }, '-options' );
    my $labelled = $mw->Frame ( -label => 'Caption' );
    shape_row ( 'Frame custom configure single option',
        sub { $labelled->configure ('-label') }, '-label' );
    my $textlist = $mw->TextList;
    shape_row (
        'TextList custom configure single option',
        sub { $textlist->configure ('-selectmode') },
        '-selectmode'
    );
    my $ttk = $mw->TtkLabel;
    shape_row ( 'Ttk Label configure single option',
        sub { $ttk->configure ('-anchor') }, '-anchor' );
    $frame->destroy;
    $optionmenu->destroy;
    $labelled->destroy;
    $textlist->destroy;
    $ttk->destroy;
}

# Widget children, geometry, winfo, font, and wm list results
{
    my $parent = $mw->Frame;
    my $child  = $parent->Frame;
    $child->pack;
    $parent->update;

    my $children = shape_list ( 'Widget children', sub { $parent->children }, 1 );
    isa_ok ( $children->[0], 'Tk86::Frame', 'Widget children contains widget objects' );
    shape_empty    ( 'Widget children on an empty parent', sub { $child->children } );
    shape_list     ( 'Widget packSlaves', sub { $parent->packSlaves }, 1 );
    shape_empty    ( 'Widget placeSlaves on an unplaced parent', sub { $parent->placeSlaves } );
    shape_nonempty ( 'Widget packInfo', sub { $child->packInfo } );

    my $grid_master = $mw->Frame;
    my $grid_child  = $grid_master->Frame;
    $grid_child->grid ( -row => 0, -column => 0 );
    $grid_master->update;
    shape_list     ( 'Widget gridSize',     sub { $grid_master->gridSize },                2 );
    shape_list     ( 'Widget gridBbox',     sub { $grid_master->gridBbox },                4 );
    shape_list     ( 'Widget gridLocation', sub { $grid_master->gridLocation ( 10, 10 ) }, 2 );
    shape_list     ( 'Widget gridSlaves',   sub { $grid_master->gridSlaves },              1 );
    shape_nonempty ( 'Widget gridInfo', sub { $grid_child->gridInfo } );

    my $winfo_children =
        shape_list ( 'Widget winfo children', sub { $parent->winfo ('children') }, 1 );
    isa_ok ( $winfo_children->[0], 'Tk86::Frame', 'winfo children contains widget objects' );
    shape_list ( 'Widget winfo rgb', sub { $parent->winfo ( 'rgb', 'red' ) }, 3 );
    shape_list ( 'Widget rgb',       sub { $parent->rgb ('red') },            3 );

    shape_nonempty ( 'Widget fontFamilies', sub { $mw->fontFamilies } );
    shape_nonempty ( 'Widget fontNames',    sub { $mw->fontNames } );
    my $font = $mw->Font ( -family => 'Courier', -size => 10 );
    shape_nonempty ( 'Widget fontActual',    sub { $mw->fontActual ($font) } );
    shape_nonempty ( 'Widget fontConfigure', sub { $mw->fontConfigure ($font) } );
    shape_nonempty ( 'Widget fontMetrics',   sub { $mw->fontMetrics ($font) } );
    is ( $mw->fontConfigure ( $font, '-family' ),
        'Courier', 'Widget fontConfigure single option remains scalar' );

    shape_list  ( 'Widget bindtags', sub { $parent->bindtags }, scalar( @{ $parent->bindtags } ) );
    shape_empty ( 'Widget wm grid before grid is set', sub { $mw->wm ('grid') } );
    shape_empty ( 'Widget wm iconposition before position is set',
        sub { $mw->wm ('iconposition') } );

    $font->delete;
    $grid_master->destroy;
    $parent->destroy;
}

# Entry, Listbox, Scale, Scrollbar, Spinbox list results
{
    my $entry = $mw->Entry;
    $entry->insert ( 0, 'abcdef' );
    shape_list ( 'Entry bbox',  sub { $entry->bbox (0) }, 4 );
    shape_list ( 'Entry xview', sub { $entry->xview },    2 );
    is ( $entry->get,              'abcdef', 'Entry get remains a scalar string' );
    is ( $entry->selectionPresent, 0,        'Entry selection present remains scalar' );
    $entry->destroy;

    my $listbox = $mw->Listbox;
    $listbox->insert ( 'end', 'one', 'two' );
    shape_list ( 'Listbox bbox',         sub { $listbox->bbox (0) },         4 );
    shape_list ( 'Listbox xview',        sub { $listbox->xview },            2 );
    shape_list ( 'Listbox yview',        sub { $listbox->yview },            2 );
    shape_list ( 'Listbox get multiple', sub { $listbox->get ( 0, 'end' ) }, 2 );
    is ( $listbox->get (0), 'one', 'Listbox get single index remains scalar' );
    shape_empty ( 'Listbox curselection when empty', sub { $listbox->curselection } );
    $listbox->selectionSet (0);
    shape_list ( 'Listbox curselection when selected', sub { $listbox->curselection }, 1 );
    shape_row (
        'Listbox itemconfigure single option',
        sub { $listbox->itemconfigure ( 0, '-background' ) },
        '-background'
    );
    my $item_rows = eval { scalar $listbox->itemconfigure (0) };
    is ( ref($item_rows), 'ARRAY', 'Listbox itemconfigure all returns an array ref scalar' );
    ok ( ref( $item_rows->[0] ) eq 'ARRAY' && scalar( @{ $item_rows->[0] } ) == 5,
        'Listbox itemconfigure rows contain five fields' );
    my @item_rows = $listbox->itemconfigure (0);
    is_deeply ( \@item_rows, $item_rows, 'Listbox itemconfigure rows match in list context' );
    $listbox->destroy;

    my $scale = $mw->Scale;
    $scale->set (5);
    shape_list ( 'Scale coords', sub { $scale->coords }, 2 );
    is ( $scale->get, 5, 'Scale get remains scalar' );
    $scale->destroy;

    my $scrollbar = $mw->Scrollbar;
    $scrollbar->set ( 0, 0.5 );
    shape_list ( 'Scrollbar get', sub { $scrollbar->get }, 2 );
    ok ( defined $scrollbar->fraction ( 1, 1 ), 'Scrollbar fraction remains scalar' );
    $scrollbar->destroy;

    my $spinbox = $mw->Spinbox;
    $spinbox->insert ( 0, '3' );
    shape_list ( 'Spinbox bbox', sub { $spinbox->bbox (0) }, 4 );
    $spinbox->destroy;
}

# Canvas list results and item configure rows
{
    my $canvas = $mw->Canvas;
    my $id     = $canvas->createRectangle ( 0, 0, 10, 10, -tags => 'stage12tag' );
    shape_list  ( 'Canvas bbox',    sub { $canvas->bbox ('all') },  4 );
    shape_list  ( 'Canvas coords',  sub { $canvas->coords ($id) },  4 );
    shape_list  ( 'Canvas find',    sub { $canvas->find ('all') },  1 );
    shape_list  ( 'Canvas gettags', sub { $canvas->gettags ($id) }, 1 );
    shape_list  ( 'Canvas xview',   sub { $canvas->xview },         2 );
    shape_list  ( 'Canvas yview',   sub { $canvas->yview },         2 );
    shape_empty ( 'Canvas find with no match', sub { $canvas->find ( 'withtag', 'missing' ) } );

    my $rows = eval { scalar $canvas->itemconfigure ($id) };
    is ( ref($rows), 'ARRAY', 'Canvas itemconfigure all returns an array ref scalar' );
    ok ( scalar(@$rows) >= 4, 'Canvas itemconfigure returns option rows' );
    is ( ref( $rows->[0] ),         'ARRAY', 'Canvas itemconfigure row is an array ref' );
    is ( scalar( @{ $rows->[0] } ), 5,       'Canvas itemconfigure row has five fields' );
    my @rows = $canvas->itemconfigure ($id);
    is_deeply ( \@rows, $rows, 'Canvas itemconfigure rows match in list context' );
    shape_row ( 'Canvas itemconfigure single option',
        sub { $canvas->itemconfigure ( $id, '-fill' ) }, '-fill' );

    my $grid = $canvas->createGrid ( 0, 0, 20, 20, -color => 'blue' );
    shape_list ( 'Canvas compat grid bbox',   sub { $canvas->bbox ($grid) },   4 );
    shape_list ( 'Canvas compat grid coords', sub { $canvas->coords ($grid) }, 4 );
    shape_row  ( 'Canvas compat itemconfigure single option',
        sub { $canvas->itemconfigure ( $grid, '-color' ) }, '-color' );
    my $grid_rows = eval { scalar $canvas->itemconfigure ($grid) };
    is ( ref($grid_rows), 'ARRAY', 'Canvas compat itemconfigure all returns array ref scalar' );
    ok (
        scalar(@$grid_rows) >= 1 && ref( $grid_rows->[0] ) eq 'ARRAY',
        'Canvas compat itemconfigure rows are array refs'
    );

    my $empty = $mw->Canvas;
    shape_empty ( 'Canvas bbox on an empty canvas', sub { $empty->bbox ('all') } );
    $empty->destroy;
    $canvas->destroy;
}

# Text list results, empty lists, and tag configure rows
{
    my $text = $mw->Text;
    $text->insert ( '1.0', 'hello world' );
    $text->tagAdd ( 'stage12tag', '1.0', '1.2' );
    shape_list     ( 'Text bbox',      sub { $text->bbox ('1.0') },      4 );
    shape_list     ( 'Text dlineinfo', sub { $text->dlineinfo ('1.0') }, 5 );
    shape_nonempty ( 'Text dump', sub { $text->dump ( '1.0', 'end' ) } );
    shape_list     ( 'Text tagNextrange', sub { $text->tagNextrange ( 'stage12tag', '1.0' ) }, 2 );
    shape_list     ( 'Text tagPrevrange', sub { $text->tagPrevrange ( 'stage12tag', '1.4' ) }, 2 );
    shape_list     ( 'Text tagRanges',    sub { $text->tagRanges ('stage12tag') },             2 );
    shape_nonempty ( 'Text tagNames',  sub { $text->tagNames } );
    shape_nonempty ( 'Text markNames', sub { $text->markNames } );
    shape_list     ( 'Text xview', sub { $text->xview }, 2 );
    shape_list     ( 'Text yview', sub { $text->yview }, 2 );
    shape_empty    ( 'Text imageNames when empty',  sub { $text->imageNames } );
    shape_empty    ( 'Text windowNames when empty', sub { $text->windowNames } );
    shape_empty    ( 'Text peerNames when empty',   sub { $text->peerNames } );

    my $tag_rows = eval { scalar $text->tagConfigure ('stage12tag') };
    is ( ref($tag_rows), 'ARRAY', 'Text tagConfigure all returns an array ref scalar' );
    ok ( ref( $tag_rows->[0] ) eq 'ARRAY' && scalar( @{ $tag_rows->[0] } ) == 5,
        'Text tagConfigure rows contain five fields' );
    shape_row (
        'Text tagConfigure single option',
        sub { $text->tagConfigure ( 'stage12tag', '-background' ) },
        '-background'
    );

    my $photo      = $mw->Photo         ( -width => 2, -height => 2 );
    my $image_name = $text->imageCreate ( '1.0', -image => $photo->Name );
    shape_row ( 'Text imageConfigure single option',
        sub { $text->imageConfigure ( $image_name, '-image' ) }, '-image' );
    my $window = $mw->Button ( -text => 'w' );
    $text->windowCreate ( 'end', -window => $window->PathName );
    my ($window_name) = $text->windowNames;
    shape_row ( 'Text windowConfigure single option',
        sub { $text->windowConfigure ( $window_name, '-window' ) }, '-window' );
    shape_list ( 'Text imageNames when populated',  sub { $text->imageNames },  1 );
    shape_list ( 'Text windowNames when populated', sub { $text->windowNames }, 1 );
    $window->destroy;
    $photo->destroy;
    $text->destroy;
}

# Menu entryconfigure rows
{
    my $menu = $mw->Menu ( -tearoff => 0 );
    $menu->add ( 'command', -label => 'One' );
    my $rows = eval { scalar $menu->entryconfigure (0) };
    is ( ref($rows), 'ARRAY', 'Menu entryconfigure all returns an array ref scalar' );
    ok ( ref( $rows->[0] ) eq 'ARRAY' && scalar( @{ $rows->[0] } ) == 5,
        'Menu entryconfigure rows contain five fields' );
    my @rows = $menu->entryconfigure (0);
    is_deeply ( \@rows, $rows, 'Menu entryconfigure rows match in list context' );
    shape_row ( 'Menu entryconfigure single option',
        sub { $menu->entryconfigure ( 0, '-label' ) }, '-label' );
    is ( $menu->entrycget ( 0, '-label' ), 'One', 'Menu entrycget remains scalar' );
    $menu->destroy;
}

# Panedwindow list results
{
    my $paned = $mw->Panedwindow;
    my $left  = $paned->Frame;
    my $right = $paned->Frame;
    $paned->add ($left);
    $paned->add ($right);
    $paned->pack;
    $mw->update;
    shape_list ( 'Panedwindow panes', sub { $paned->panes }, 2 );
    my $sash = shape_list ( 'Panedwindow sash coord', sub { $paned->sash ( 'coord', 0 ) }, 2 );
    shape_list ( 'Panedwindow proxy coord', sub { $paned->proxy ('coord') }, 2 );
    shape_empty ( 'Panedwindow identify miss', sub { $paned->identify ( 1, 1 ) } );
    shape_list ( 'Panedwindow identify sash',
        sub { $paned->identify ( $sash->[0], $sash->[1] ) }, 2 );
    $paned->destroy;
}

# Photo and Image list results
{
    my $photo = $mw->Photo ( -width => 2, -height => 2 );
    $photo->put ( 'red', -to => 0, 0 );
    shape_list ( 'Photo get', sub { $photo->get ( 0, 0 ) }, 3 );
    shape_row  ( 'Photo configure single option', sub { $photo->configure ('-width') }, '-width' );
    shape_nonempty ( 'Image names', sub { Tk86::Image->names } );
    my @types = Tk86::Image->types;
    ok ( ( grep { $_ eq 'Photo' } @types ), 'Image types list contains Photo' );
    $photo->destroy;
}

# HList, TList, TixGrid, NBFrame, NoteBook list and option row results
{
    my $hlist = $mw->HList;
    $hlist->add ( 'a', -text => 'A' );
    $hlist->add ( 'b', -text => 'B' );
    $hlist->selectionSet ('a');
    shape_list ( 'HList selectionGet',  sub { $hlist->selectionGet },  1 );
    shape_list ( 'HList infoSelection', sub { $hlist->infoSelection }, 1 );
    shape_list ( 'HList infoChildren',  sub { $hlist->infoChildren },  2 );
    shape_row  ( 'HList entryconfigure single option',
        sub { $hlist->entryconfigure ( 'a', '-text' ) }, '-text' );
    my $hlist_rows = eval { scalar $hlist->entryconfigure ('a') };
    is ( ref($hlist_rows), 'ARRAY', 'HList entryconfigure all returns an array ref scalar' );
    ok ( ref( $hlist_rows->[0] ) eq 'ARRAY', 'HList entryconfigure rows are array refs' );
    my @hlist_rows = $hlist->entryconfigure ('a');
    is_deeply ( \@hlist_rows, $hlist_rows, 'HList entryconfigure rows match in list context' );
    $hlist->selectionClear;
    shape_empty ( 'HList selectionGet after clear',  sub { $hlist->selectionGet } );
    shape_empty ( 'HList infoSelection after clear', sub { $hlist->infoSelection } );
    $hlist->destroy;

    my $tlist = $mw->TList;
    $tlist->insert       ( 'end', 'a', 'b' );
    $tlist->selectionSet (0);
    shape_list ( 'TList infoSelection', sub { $tlist->infoSelection }, 1 );
    ok   ( !eval { $tlist->selectionGet; 1 }, 'TList selectionGet is rejected' );
    like ( $@, qr/unknown option "get"/, 'TList selectionGet restriction error' );
    shape_row ( 'TList entryconfigure single option',
        sub { $tlist->entryconfigure ( 0, '-text' ) }, '-text' );
    my $tlist_rows = eval { scalar $tlist->entryconfigure (0) };
    is ( ref($tlist_rows), 'ARRAY', 'TList entryconfigure all returns an array ref scalar' );
    ok ( ref( $tlist_rows->[0] ) eq 'ARRAY', 'TList entryconfigure rows are array refs' );
    $tlist->selectionClear;
    shape_empty ( 'TList infoSelection after clear', sub { $tlist->infoSelection } );
    $tlist->destroy;

    my $grid = $mw->TixGrid ( -selectunit => 'cell' );
    $grid->set          ( 1, 1, -text => 'cell' );
    $grid->anchorSet    ( 1, 1 );
    $grid->selectionSet ( 1, 1 );
    shape_list ( 'TixGrid anchorGet', sub { $grid->anchorGet }, 2 );
    ok   ( !eval { $grid->infoAnchor; 1 }, 'TixGrid infoAnchor is rejected' );
    like ( $@, qr/unknown option "anchor"/, 'TixGrid infoAnchor restriction error' );
    ok   ( !eval { $grid->selection ('get'); 1 }, 'TixGrid selection get is rejected' );
    like ( $@, qr/unknown option "get"/, 'TixGrid selection get restriction error' );
    shape_list ( 'TixGrid xview',    sub { $grid->xview },             2 );
    shape_list ( 'TixGrid yview',    sub { $grid->yview },             2 );
    shape_list ( 'TixGrid infoBbox', sub { $grid->infoBbox ( 1, 1 ) }, 4 );
    shape_row  ( 'TixGrid entryconfigure single option',
        sub { $grid->entryconfigure ( 1, 1, '-text' ) }, '-text' );
    my $grid_rows = eval { scalar $grid->entryconfigure ( 1, 1 ) };
    is ( ref($grid_rows), 'ARRAY', 'TixGrid entryconfigure all returns an array ref scalar' );
    ok ( ref( $grid_rows->[0] ) eq 'ARRAY', 'TixGrid entryconfigure rows are array refs' );
    $grid->destroy;

    my $nb = $mw->NBFrame;
    $nb->add ( 'page1', -label => 'Page' );
    shape_row ( 'NBFrame pageconfigure single option',
        sub { $nb->pageconfigure ( 'page1', '-label' ) }, '-label' );
    my $nb_rows = eval { scalar $nb->pageconfigure ('page1') };
    is ( ref($nb_rows), 'ARRAY', 'NBFrame pageconfigure all returns an array ref scalar' );
    ok ( ref( $nb_rows->[0] ) eq 'ARRAY', 'NBFrame pageconfigure rows are array refs' );
    $nb->destroy;

    my $notebook = $mw->NoteBook;
    $notebook->add ( 'page1', -label => 'Page' );
    is ( $notebook->pageconfigure ( 'page1', '-label' ),
        undef, 'NoteBook pageconfigure single option returns empty query' );
    my $notebook_rows = eval { scalar $notebook->pageconfigure ('page1') };
    is ( $notebook_rows, 0, 'NoteBook pageconfigure without options returns false' );
    is ( $notebook->pagecget ( 'page1', '-label' ),
        'Page', 'NoteBook pagecget queries page options' );
    $notebook->destroy;
}

$mw->destroy;
done_testing ();
