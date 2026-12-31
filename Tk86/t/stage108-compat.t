use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Ttk;
use Tk86::Ttk::Style;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage108' );

# 1. Theme and button-family public return contracts.
{
    is ( Tk86::Ttk->theme,                'default', 'Ttk theme getter returns current theme' );
    is ( Tk86::Ttk->setTheme ('default'), '',        'Ttk setTheme returns empty string' );
    is ( Tk86::Ttk->theme ('default'),    '',        'Ttk theme setter returns empty string' );
    my $names = Tk86::Ttk->themeNames;
    is ( ref($names), 'ARRAY', 'Ttk themeNames scalar returns arrayref' );
    ok ( ( grep { $_ eq 'default' } @{$names} ), 'Ttk themeNames includes default' );

    my $button_hits = 0;
    my $button = $mw->TtkButton ( -text => 'stage108', -command => sub { $button_hits++ } )->pack;
    $mw->update;
    is ( $button->invoke, 0, 'TtkButton invoke returns command result' );
    is ( $button_hits,    1, 'TtkButton invoke runs command' );
    my $element = $button->identify ( 'element', 2, 2 );
    like ( $element, qr/^(?:padding|focus|label)/, 'TtkButton identify returns element name' );
    my $state = $button->state;
    is ( ref($state), 'ARRAY', 'TtkButton state scalar returns arrayref' );
    my @change = $button->state ( ['disabled'] );
    is_deeply ( \@change, ['!disabled'], 'TtkButton state setter returns change list' );
    is        ( $button->instate ('disabled'), 1, 'TtkButton instate true for disabled' );

    my $checked = 0;
    my $check   = $mw->TtkCheckbutton (
        -variable => \$checked,
        -onvalue  => 1,
        -offvalue => 0,
    )->pack;
    is ( $check->invoke, '', 'TtkCheckbutton invoke returns empty result' );
    is ( $checked,       1,  'TtkCheckbutton invoke updates variable' );

    my $radio_value = 0;
    my $radio       = $mw->TtkRadiobutton (
        -variable => \$radio_value,
        -value    => 1,
    )->pack;
    is ( $radio->invoke, '', 'TtkRadiobutton invoke returns empty result' );
    is ( $radio_value,   1,  'TtkRadiobutton invoke updates variable' );
}

# 2. TtkLabel option normalization and configure return contracts.
{
    my $label = $mw->TtkLabel ( -text => 'stage108 label' )->pack;
    is ( $label->cget ('-anchor'),  'w',    'TtkLabel cget anchor default normalized' );
    is ( $label->cget ('-justify'), 'left', 'TtkLabel cget justify default normalized' );
    my $single = scalar $label->configure ('-anchor');
    is ( ref($single), 'ARRAY',   'TtkLabel configure single option scalar arrayref' );
    is ( $single->[0], '-anchor', 'TtkLabel configure row option' );
    is ( $single->[4], 'w',       'TtkLabel configure row normalized current value' );
    my $rows = scalar $label->configure;
    is ( ref($rows), 'ARRAY', 'TtkLabel configure all scalar arrayref' );
    ok ( ref( $rows->[0] ) eq 'ARRAY', 'TtkLabel configure all rows are arrayrefs' );
    my $row = Tk86::list_result ($single);
    is ( $label->configure ( -text => 'new label' ),
        $label, 'TtkLabel configure setter returns widget' );
    is ( $label->cget ('-text'), 'new label', 'TtkLabel configure updates text' );
    is ( ref($row),              'ARRAY',     'TtkLabel list_result row remains readable' );
}

# 3. Entry, Combobox, Spinbox, Scale, and Progressbar return contracts.
{
    my $entry = $mw->TtkEntry->pack;
    is ( $entry->insert ( 'end', 'hello' ), '',      'TtkEntry insert returns empty string' );
    is ( $entry->get,                       'hello', 'TtkEntry get returns inserted text' );
    is ( $entry->index ('end'),             5,       'TtkEntry index returns end index' );
    is ( $entry->icursor (2),               '', 'TtkEntry icursor setter returns empty string' );
    is ( $entry->selection ( 'range', 0, 2 ), '',
        'TtkEntry selection setter returns empty string' );
    is ( $entry->selection ('present'), 1,      'TtkEntry selection present' );
    is ( $entry->validate,              1,      'TtkEntry validate returns 1' );
    is ( $entry->delete ( 0, 1 ),       '',     'TtkEntry delete returns empty string' );
    is ( $entry->get,                   'ello', 'TtkEntry delete updates text' );
    my $xview = $entry->xview;
    is ( ref($xview),                   'ARRAY', 'TtkEntry xview query scalar arrayref' );
    is ( $entry->xview ( 'moveto', 0 ), '',      'TtkEntry xview command returns empty string' );
    my @bbox = $entry->bbox (0);
    is ( scalar(@bbox), 4, 'TtkEntry bbox list returns four values' );

    my $combo  = $mw->TtkCombobox ( -values => [ 'a', 'b' ] )->pack;
    my $values = $combo->values;
    is        ( ref($values), 'ARRAY', 'TtkCombobox values query scalar arrayref' );
    is_deeply ( $values, [ 'a', 'b' ], 'TtkCombobox values query contents' );
    my $set_values = $combo->values ( [ 'x', 'y' ] );
    is_deeply ( $set_values, [ 'x', 'y' ], 'TtkCombobox values setter returns current values' );
    is ( $combo->current,     -1,  'TtkCombobox current initial index' );
    is ( $combo->current (1),  1,  'TtkCombobox current setter returns current index' );
    is ( $combo->current,      1,  'TtkCombobox current query after setter' );
    is ( $combo->set ('z'),   '',  'TtkCombobox set returns empty string' );
    is ( $combo->get,         'z', 'TtkCombobox get returns set value' );
    is (
        $combo->popdownWindow,
        $combo->PathName . '.popdown',
        'TtkCombobox popdownWindow returns popdown path'
    );

    my $spin = $mw->TtkSpinbox ( -from => 0, -to => 10 )->pack;
    is ( $spin->set (4),               '',   'TtkSpinbox set returns empty string' );
    is ( $spin->get,                   '4',  'TtkSpinbox get returns value' );
    is ( $spin->insert ( 'end', '2' ), '',   'TtkSpinbox insert returns empty string' );
    is ( $spin->get,                   '42', 'TtkSpinbox insert appends' );
    is ( $spin->delete (1),            '',   'TtkSpinbox delete returns empty string' );
    is ( $spin->get,                   '4',  'TtkSpinbox delete updates value' );
    is ( $spin->index ('end'),         1,    'TtkSpinbox entry index' );

    my $scale = $mw->TtkScale ( -from => 0, -to => 10 )->pack;
    $mw->update;
    is     ( $scale->set (5), '', 'TtkScale set returns empty string' );
    cmp_ok ( $scale->get, '==', 5, 'TtkScale get returns set value' );
    my $coords = $scale->coords (5);
    is ( ref($coords),         'ARRAY', 'TtkScale coords scalar arrayref' );
    is ( scalar( @{$coords} ), 2,       'TtkScale coords has two positions' );
    my @coords = $scale->coords (5);
    is     ( scalar(@coords), 2, 'TtkScale coords list has two positions' );
    cmp_ok ( abs( $scale->get (@coords) - 5 ), '<=', 0.5, 'TtkScale get coordinates value' );

    my $progress = $mw->TtkProgressbar ( -maximum => 10, -value => 2 )->pack;
    is     ( $progress->value,     '2', 'TtkProgressbar value getter' );
    is     ( $progress->value (4), '4', 'TtkProgressbar value setter returns current value' );
    is     ( $progress->step (3),  '',  'TtkProgressbar step returns empty string' );
    cmp_ok ( $progress->value, '==', 7, 'TtkProgressbar step increments value' );
    ok     ( defined( $progress->start ), 'TtkProgressbar start returns defined result' );
    is     ( $progress->stop, '', 'TtkProgressbar stop returns empty string' );
}

# 4. Notebook and Panedwindow collection/option return contracts.
{
    my $notebook = $mw->TtkNotebook->pack;
    my $page1    = $mw->TtkFrame;
    my $page2    = $mw->TtkFrame;
    is (
        refaddr ( $notebook->add ( $page1, -text => 'One' ) ),
        refaddr ($page1),
        'TtkNotebook add returns window'
    );
    is (
        refaddr ( $notebook->insert ( 'end', $page2, -text => 'Two' ) ),
        refaddr ($page2),
        'TtkNotebook insert returns window'
    );
    my $tabs = $notebook->tabs;
    is        ( ref($tabs), 'ARRAY', 'TtkNotebook tabs scalar arrayref' );
    is_deeply ( $tabs, [ $page1->PathName, $page2->PathName ], 'TtkNotebook tabs list' );
    is        ( $notebook->select ($page1),
        $page1->PathName, 'TtkNotebook select setter returns selected tab' );
    is ( $notebook->select, $page1->PathName, 'TtkNotebook select query returns selected tab' );
    my $tab_rows = $notebook->tab ($page1);
    is ( ref($tab_rows), 'ARRAY', 'TtkNotebook tab query scalar arrayref' );
    is ( $notebook->tab ( $page1, '-text' ), 'One', 'TtkNotebook tab option query' );
    is ( $notebook->tab ( $page1, -text => 'First' ),
        $notebook, 'TtkNotebook tab setter returns widget' );
    is ( $notebook->index ('end'),    2,         'TtkNotebook index end' );
    is ( $notebook->disable ($page2), $notebook, 'TtkNotebook disable returns widget' );
    is ( $notebook->enable ($page2),  $notebook, 'TtkNotebook enable returns widget' );
    is ( $notebook->hide ($page2),    '',        'TtkNotebook hide returns empty string' );
    is ( $notebook->show ($page2),    $notebook, 'TtkNotebook show returns widget' );
    is ( $notebook->forget ($page2),  '',        'TtkNotebook forget returns empty string' );
    is_deeply ( [ $notebook->tabs ], [ $page1->PathName ], 'TtkNotebook forget removes tab' );

    my $paned = $mw->TtkPanedwindow ( -orient => 'horizontal' )->pack;
    my $pane1 = $mw->TtkFrame ( -width => 40, -height => 20 );
    my $pane2 = $mw->TtkFrame ( -width => 40, -height => 20 );
    is (
        refaddr ( $paned->add ( $pane1, -weight => 1 ) ),
        refaddr ($pane1),
        'TtkPanedwindow add returns pane'
    );
    is (
        refaddr ( $paned->insert ( 'end', $pane2, -weight => 2 ) ),
        refaddr ($pane2),
        'TtkPanedwindow insert returns pane'
    );
    $mw->update;
    my $panes = $paned->panes;
    is        ( ref($panes), 'ARRAY', 'TtkPanedwindow panes scalar arrayref' );
    is_deeply ( $panes, [ $pane1->PathName, $pane2->PathName ], 'TtkPanedwindow panes list' );
    my $pane_rows = $paned->pane ($pane1);
    is ( ref($pane_rows), 'ARRAY', 'TtkPanedwindow pane query scalar arrayref' );
    is ( $paned->pane ( $pane1, '-weight' ), 1, 'TtkPanedwindow pane option query' );
    is ( $paned->pane ( $pane1, -weight => 3 ),
        $paned, 'TtkPanedwindow pane setter returns widget' );
    is   ( $paned->pane ( $pane1, '-weight' ), 3, 'TtkPanedwindow pane setter updates option' );
    like ( $paned->sashpos (0), qr/\A-?\d+\z/, 'TtkPanedwindow sashpos query numeric' );
    my $sash = $paned->sashpos ( 0, 60 );
    like ( $sash, qr/\A-?\d+\z/, 'TtkPanedwindow sashpos setter returns numeric' );
    is   ( $paned->sashpos (0),     $sash, 'TtkPanedwindow sashpos round-trip' );
    is   ( $paned->forget ($pane2), '',    'TtkPanedwindow forget returns empty string' );
}

# 5. Treeview item, column, heading, focus, tag, and range contracts.
{
    my $tree   = $mw->TtkTreeview ( -columns => [ 'a', 'b' ], -show => 'tree headings' )->pack;
    my $root   = $tree->insert    ( '',      'end', -text => 'root', -values => [ '1', '2' ] );
    my $parent = $tree->insert    ( $root,   'end', -text => 'parent' );
    my $child1 = $tree->insert    ( $parent, 'end', -text => 'child1' );
    my $child2 = $tree->insert    ( $parent, 'end', -text => 'child2' );
    $mw->update;

    my $children = $tree->children ($parent);
    is        ( ref($children), 'ARRAY', 'TtkTreeview children scalar arrayref' );
    is_deeply ( $children, [ $child1, $child2 ], 'TtkTreeview children list' );
    is        ( $tree->children ( $parent, [ $child2, $child1 ] ),
        $tree, 'TtkTreeview children setter returns widget' );
    is_deeply (
        [ $tree->children ($parent) ],
        [ $child2, $child1 ],
        'TtkTreeview children setter reorders'
    );
    $tree->children ( $parent, $child1, $child2 );

    my $item = $tree->item ($root);
    is ( ref($item), 'ARRAY', 'TtkTreeview item query scalar arrayref' );
    is ( $tree->item ( $root, '-text' ),         'root', 'TtkTreeview item option query' );
    is ( $tree->item ( $root, -text => 'ROOT' ), $tree,  'TtkTreeview item setter returns widget' );
    is ( $tree->item ( $root, '-text' ),         'ROOT', 'TtkTreeview item setter updates text' );
    my $column = $tree->column ('a');
    is ( ref($column), 'ARRAY', 'TtkTreeview column query scalar arrayref' );
    is ( $tree->column ( 'a', '-width' ),      200,   'TtkTreeview column option query' );
    is ( $tree->column ( 'a', -width => 100 ), $tree, 'TtkTreeview column setter returns widget' );
    is ( $tree->column ( 'a', '-width' ),      100,   'TtkTreeview column setter updates width' );
    my $heading = $tree->heading ('a');
    is ( ref($heading), 'ARRAY', 'TtkTreeview heading query scalar arrayref' );
    is ( $tree->heading ( 'a', -text => 'Col A' ),
        $tree, 'TtkTreeview heading setter returns widget' );
    is ( $tree->heading ( 'a', '-text' ), 'Col A', 'TtkTreeview heading setter updates text' );

    $tree->set ( $child1, 'a', 'ten' );
    is ( $tree->get ( $child1, 'a' ),           'ten',    'TtkTreeview get reads set value' );
    is ( $tree->set ( $child1, 'a', 'eleven' ), '',       'TtkTreeview set returns empty string' );
    is ( $tree->get ( $child1, 'a' ),           'eleven', 'TtkTreeview set updates column value' );
    my $bbox = $tree->bbox ($child1);
    is ( ref($bbox),                            'ARRAY', 'TtkTreeview bbox scalar arrayref' );
    is ( $tree->move ( $child2, $root, 'end' ), '',      'TtkTreeview move returns empty string' );
    is ( $tree->parent ($child1),               $parent, 'TtkTreeview parent returns parent id' );
    is ( $tree->next ($child1),                 '',      'TtkTreeview next at end returns empty' );
    is ( $tree->prev ($child2),     $parent, 'TtkTreeview prev returns previous sibling' );
    is ( $tree->focus,              '',      'TtkTreeview focus initial empty' );
    is ( $tree->focus ($child1),    '',      'TtkTreeview focus setter returns empty string' );
    is ( $tree->focus,              $child1, 'TtkTreeview focus query returns focused item' );
    is ( $tree->see ($child1),      '',      'TtkTreeview see returns empty string' );
    is ( $tree->exists ($child1),   1,       'TtkTreeview exists returns true' );
    is ( $tree->exists ('missing'), 0,       'TtkTreeview exists returns false' );
    is ( $tree->index ($child1),    0,       'TtkTreeview index returns numeric index' );

    is ( $tree->selection ( 'set', $child1 ),
        '', 'TtkTreeview selection setter returns empty string' );
    my $selection = $tree->selection;
    is        ( ref($selection), 'ARRAY', 'TtkTreeview selection scalar arrayref' );
    is_deeply ( $selection, [$child1], 'TtkTreeview selection list' );
    is ( $tree->tag ( 'add', 'tag1', $child1 ), '', 'TtkTreeview tag add returns empty string' );
    is ( $tree->tag ( 'has', 'tag1', $child1 ), 1, 'TtkTreeview tag has true' );
    is ( $tree->tag ( 'has', 'tag1', $child2 ), 0, 'TtkTreeview tag has false' );
    is ( $tree->tag ( 'configure', 'tag1', -foreground => 'red' ),
        '', 'TtkTreeview tag configure setter returns empty string' );
    is ( $tree->tag ( 'configure', 'tag1', '-foreground' ),
        'red', 'TtkTreeview tag configure option query' );
    my $xview = $tree->xview;
    is ( ref($xview), 'ARRAY', 'TtkTreeview xview scalar arrayref' );
    my $yview = $tree->yview;
    is ( ref($yview), 'ARRAY', 'TtkTreeview yview scalar arrayref' );
}

# 6. Ttk::Style public return/query contracts.
{
    my $style = Tk86::Ttk->style ('Stage108.TButton');
    isa_ok ( $style, 'Tk86::Ttk::Style', 'Ttk style factory' );
    is     ( $style->Name, 'Stage108.TButton', 'Ttk Style Name' );
    is     ( $style->configure ( -foreground => 'red' ),
        $style, 'Ttk Style configure setter returns style' );
    my $configure = $style->configure;
    is ( ref($configure), 'ARRAY', 'Ttk Style configure query scalar arrayref' );
    my $configure_single = $style->configure ('-foreground');
    is ( ref($configure_single), 'ARRAY', 'Ttk Style configure single option arrayref' );
    is ( $style->map ( -foreground => [ disabled => 'gray' ] ),
        $style, 'Ttk Style map setter returns style' );
    is ( $style->lookup ( '-foreground', 'disabled' ),
        'gray', 'Ttk Style lookup mapped state value' );
    is ( $style->lookup ( '-missing', undef, 'fallback' ),
        'fallback', 'Ttk Style lookup default value' );
    my $layout = $style->layout;
    is ( ref($layout), 'ARRAY', 'Ttk Style layout scalar arrayref' );
    my $layout_spec = Tk86::list ( @{$layout} );
    is ( $style->layout ($layout_spec), $style, 'Ttk Style layout setter returns style' );
    my $tree = $style->layoutTree;
    is ( ref($tree), 'ARRAY', 'Ttk Style layoutTree scalar arrayref' );
}

$mw->destroy;
done_testing ();
