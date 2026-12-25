use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86::Ttk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage67 ttk' );

sub layout_children ($row) {
    my ($index) = grep { $row->[$_] eq '-children' } 0 .. $#$row;
    return unless defined $index;
    return $row->[ $index + 1 ];
}

sub callback_count {
    my @commands = Tk86::splitList ( Tk86::invoke ( 'info', 'commands', '::perlCallback*' ) );
    return scalar @commands;
}

# 1. Theme and style database command contracts.
{
    my @themes = Tk86::Ttk->themes;
    ok ( ( grep { $_ eq 'default' } @themes ), 'ttk themes lists default' );
    ok ( ( grep { $_ eq 'clam' } @themes ),    'ttk themes lists clam' );
    my $themes_ref = Tk86::Ttk->themes;
    is ( ref($themes_ref), 'ARRAY', 'ttk themes scalar context returns arrayref' );
    my @clam_pattern = Tk86::Ttk->themes ('cl*');
    ok ( ( grep { $_ eq 'clam' } @clam_pattern ),     'ttk themes pattern includes clam' );
    ok ( !( grep { $_ eq 'default' } @clam_pattern ), 'ttk themes pattern filters default' );

    my @theme_names = Tk86::Ttk->themeNames;
    ok ( ( grep { $_ eq 'default' } @theme_names ), 'ttk themeNames lists default' );
    my $theme_names_ref = Tk86::Ttk->themeNames;
    is ( ref($theme_names_ref), 'ARRAY', 'ttk themeNames scalar context returns arrayref' );

    my $theme_created = Tk86::Ttk->themeCreate ( 'Tk86Stage67Theme', 'default' );
    is ( $theme_created, 'Tk86Stage67Theme', 'ttk themeCreate positional parent returns name' );
    ok (
        ( grep { $_ eq 'Tk86Stage67Theme' } Tk86::Ttk->themeNames ),
        'ttk themeCreate positional parent registers theme'
    );

    Tk86::eval ('unset -nocomplain ::tk86_stage67_theme');
    my $settings_result =
        Tk86::Ttk->themeSettings ( 'Tk86Stage67Theme', 'set ::tk86_stage67_theme 42' );
    is ( $settings_result, 42, 'ttk themeSettings evaluates script and returns result' );
    is ( Tk86::eval ('set ::tk86_stage67_theme'),
        42, 'ttk themeSettings script is evaluated in Tcl' );

    my ( $cb_class, $cb_name );
    my $cb_result = Tk86::Ttk->themeSettings (
        'Tk86Stage67Theme',
        sub {
            ( $cb_class, $cb_name ) = @_;
            return 'stage67-callback';
        }
    );
    is ( $cb_result, 'stage67-callback', 'ttk themeSettings callback returns result' );
    is ( $cb_class,  'Tk86::Ttk',        'ttk themeSettings callback receives class' );
    is ( $cb_name,   'Tk86Stage67Theme', 'ttk themeSettings callback receives theme' );

    Tk86::eval ('unset -nocomplain ::tk86_stage67_created');
    my $settings_created = Tk86::Ttk->themeCreate (
        'Tk86Stage67Settings',
        '-parent'   => 'default',
        '-settings' => 'set ::tk86_stage67_created 77',
    );
    is ( $settings_created, 'Tk86Stage67Settings', 'ttk themeCreate options return theme name' );
    ok ( ( grep { $_ eq 'Tk86Stage67Settings' } Tk86::Ttk->themeNames ),
        'ttk themeCreate options register theme' );
    is ( Tk86::eval ('set ::tk86_stage67_created'), 77, 'ttk themeCreate -settings script runs' );

    my $duplicate_ok = eval {
        Tk86::Ttk->themeCreate ( 'Tk86Stage67Settings', 'default' );
        1;
    };
    ok   ( !$duplicate_ok, 'ttk themeCreate rejects duplicate theme' );
    like ( $@, qr/already exists/i, 'ttk themeCreate duplicate error' );

    my $bad_parent_ok = eval {
        Tk86::Ttk->themeCreate ( 'Tk86Stage67BadParent', '-parent', 'NoSuchStage67Theme' );
        1;
    };
    ok   ( !$bad_parent_ok, 'ttk themeCreate rejects unknown parent' );
    like ( $@, qr/theme/i, 'ttk themeCreate unknown parent error' );

    my $odd_ok = eval {
        Tk86::Ttk->themeCreate ( 'Tk86Stage67Odd', '-parent' );
        1;
    };
    ok   ( !$odd_ok, 'ttk themeCreate rejects odd option arguments' );
    like ( $@, qr/odd number/i, 'ttk themeCreate odd argument error' );

    my $original_theme = Tk86::Ttk->theme;
    ok ( defined($original_theme), 'ttk current theme query' );
    Tk86::Ttk->setTheme ('clam');
    is ( Tk86::Ttk->theme, 'clam', 'ttk setTheme switches current theme' );
    Tk86::Ttk->theme ($original_theme);
    is ( Tk86::Ttk->theme, $original_theme, 'ttk theme setter restores current theme' );

    my $invalid_theme_ok = eval {
        Tk86::Ttk->setTheme ('NoSuchStage67Theme');
        1;
    };
    ok   ( !$invalid_theme_ok, 'ttk setTheme rejects unknown theme' );
    like ( $@, qr/theme/i, 'ttk setTheme unknown theme error' );

    my @elements = Tk86::Ttk->elementNames;
    ok ( scalar(@elements), 'ttk elementNames returns elements' );
    my $elements_ref = Tk86::Ttk->elementNames;
    is ( ref($elements_ref), 'ARRAY', 'ttk elementNames scalar context returns arrayref' );
    my @element_options = Tk86::Ttk->elementOptions ('Button.border');
    ok (
        ( grep { $_ eq '-background' } @element_options ),
        'ttk elementOptions returns element options'
    );
    is_deeply ( [ Tk86::Ttk->elementConfigure ('Button.border') ],
        [@element_options], 'ttk elementConfigure aliases elementOptions' );
    my $element_arg_ok = eval {
        Tk86::Ttk->elementConfigure ( 'Button.border', '-background' );
        1;
    };
    ok ( !$element_arg_ok, 'ttk elementConfigure rejects query arguments' );

    my @global_layout = Tk86::Ttk->layout ('TButton');
    is ( $global_layout[0], 'Button.border', 'ttk layout list query' );
    my $global_layout_ref = Tk86::Ttk->layout ('TButton');
    is ( ref($global_layout_ref), 'ARRAY',         'ttk layout scalar context returns arrayref' );
    is ( $global_layout_ref->[0], 'Button.border', 'ttk layout scalar arrayref first item' );

    require Tk86::Ttk::Style;
    my $direct = Tk86::Ttk::Style->new ('Tk86Stage67Direct.TButton');
    isa_ok ( $direct, 'Tk86::Ttk::Style', 'Ttk::Style direct constructor loads ttk' );
    is     ( $direct->Name, 'Tk86Stage67Direct.TButton', 'Ttk::Style Name accessor' );
}

# 2. Style configure, map, lookup, and layout tree contracts.
{
    my $style = Tk86::Ttk->style ('Tk86Stage67.TButton');
    isa_ok ( $style, 'Tk86::Ttk::Style', 'ttk style object' );
    is     ( $style->Name, 'Tk86Stage67.TButton', 'ttk style object Name' );

    my @empty_rows = $style->configure;
    is ( scalar(@empty_rows), 0, 'ttk style empty configure list' );
    my $empty_rows_ref = $style->configure;
    is_deeply ( $empty_rows_ref, [], 'ttk style empty configure scalar arrayref' );

    my $set_result = $style->configure ( -padding => '1 2', -foreground => 'red' );
    is ( $set_result, $style, 'ttk style configure setter returns style object' );

    my @foreground = $style->configure ('-foreground');
    is_deeply ( [@foreground], ['red'], 'ttk style configure single option list context' );
    my $foreground_ref = $style->configure ('-foreground');
    is_deeply ( $foreground_ref, ['red'], 'ttk style configure single option scalar arrayref' );

    my @padding = $style->configure ('-padding');
    is_deeply ( [@padding], [ '1', '2' ], 'ttk style configure list value list context' );
    my $padding_ref = $style->configure ('-padding');
    is_deeply ( $padding_ref, [ '1', '2' ], 'ttk style configure list value scalar arrayref' );

    my @configure_all = $style->configure;
    my %configure_all = @configure_all;
    is ( $configure_all{'-foreground'}, 'red', 'ttk style configure full query foreground' );
    is ( $configure_all{'-padding'},    '1 2', 'ttk style configure full query padding' );

    my $configure_odd_ok = eval {
        $style->configure ( -padding => '1', -foreground );
        1;
    };
    ok   ( !$configure_odd_ok, 'ttk style configure rejects odd arguments' );
    like ( $@, qr/odd number/i, 'ttk style configure odd argument error' );

    is ( $style->lookup ('-padding'), '1 2', 'ttk style lookup returns value' );
    is ( $style->lookup ( '-padding', ['disabled'] ),
        '1 2', 'ttk style lookup accepts arrayref state' );
    is ( $style->lookup ( '-missing-option', ['disabled'], 'fallback-value' ),
        'fallback-value', 'ttk style lookup uses fallback default' );
    is ( $style->lookup ( '-missing-option', undef, 'fallback-without-state' ),
        'fallback-without-state', 'ttk style lookup default with omitted state' );

    my $map_result = $style->map ( -background => [ 'disabled', '#654321', 'active', '#abcdef' ], );
    is ( $map_result, $style, 'ttk style map setter returns style object' );
    is ( $style->lookup ( '-background', ['disabled'] ),
        '#654321', 'ttk style map disabled state lookup' );
    is ( $style->lookup ( '-background', ['active'] ),
        '#abcdef', 'ttk style map active state lookup' );
    my @map_query = $style->map ('-background');
    is_deeply (
        [@map_query],
        [ 'disabled', '#654321', 'active', '#abcdef' ],
        'ttk style map single option list context'
    );
    my $map_query_ref = $style->map ('-background');
    is_deeply (
        $map_query_ref,
        [ 'disabled', '#654321', 'active', '#abcdef' ],
        'ttk style map single option scalar arrayref'
    );
    my @map_all = $style->map;
    ok ( ( grep { $_ eq '-background' } @map_all ), 'ttk style map full query contains option' );
    my $map_odd_ok = eval {
        $style->map ( -background => [ 'disabled', 'red' ], -foreground );
        1;
    };
    ok   ( !$map_odd_ok, 'ttk style map rejects odd arguments' );
    like ( $@, qr/odd number/i, 'ttk style map odd argument error' );

    my $layout_style = Tk86::Ttk->style ('Tk86Stage67Layout.TButton');
    $layout_style->layout ( [ 'Button.label', -sticky => 'nswe' ] );
    my @layout_rows = $layout_style->layoutTree;
    is ( scalar(@layout_rows), 1, 'ttk layoutTree one element' );
    is_deeply (
        $layout_rows[0],
        [ 'Button.label', '-sticky', 'nswe' ],
        'ttk layoutTree single element row'
    );
    my $layout_rows_ref = $layout_style->layoutTree;
    is_deeply (
        $layout_rows_ref,
        [ [ 'Button.label', '-sticky', 'nswe' ] ],
        'ttk layoutTree scalar arrayref'
    );
    my @layout_query = $layout_style->layout;
    is_deeply (
        [@layout_query],
        [ 'Button.label', '-sticky', 'nswe' ],
        'ttk style layout query list context'
    );

    my $nested_style = Tk86::Ttk->style ('Tk86Stage67Nested.TButton');
    $nested_style->layout (
        [ 'Outer', -sticky => 'nswe', -children => [ 'Inner', -side => 'top' ] ] );
    my $nested_tree = $nested_style->layoutTree;
    is ( scalar( @{$nested_tree} ), 1, 'ttk layoutTree nested outer row' );
    my $outer = $nested_tree->[0];
    is ( $outer->[0], 'Outer', 'ttk layoutTree nested outer element' );
    my $inner_rows = layout_children ($outer);
    is ( ref($inner_rows),    'ARRAY', 'ttk layoutTree parses -children recursively' );
    is ( $inner_rows->[0][0], 'Inner', 'ttk layoutTree nested inner element' );
    my ($side_index) = grep { $inner_rows->[0][$_] eq '-side' } 0 .. $#{ $inner_rows->[0] };
    ok ( defined($side_index), 'ttk layoutTree nested inner option' );
    is ( $inner_rows->[0][ $side_index + 1 ], 'top', 'ttk layoutTree nested inner option value' );

    my $multi_style = Tk86::Ttk->style ('Tk86Stage67Multi.TButton');
    $multi_style->layout ( [ 'First', -sticky => 'nswe', 'Second', -side => 'top' ] );
    my $multi_tree = $multi_style->layoutTree;
    is ( scalar( @{$multi_tree} ), 2,        'ttk layoutTree parses multiple elements' );
    is ( $multi_tree->[0][0],      'First',  'ttk layoutTree first element' );
    is ( $multi_tree->[1][0],      'Second', 'ttk layoutTree second element' );

    my $builtin_tree = Tk86::Ttk->style ('TButton')->layoutTree;
    is ( scalar( @{$builtin_tree} ), 1,               'ttk builtin TButton layout root row' );
    is ( $builtin_tree->[0][0],      'Button.border', 'ttk builtin TButton border element' );
    my $focus_rows = layout_children ( $builtin_tree->[0] );
    is ( ref($focus_rows),    'ARRAY',        'ttk builtin TButton children parsed' );
    is ( $focus_rows->[0][0], 'Button.focus', 'ttk builtin TButton focus child' );
    my $padding_rows = layout_children ( $focus_rows->[0] );
    is ( ref($padding_rows),    'ARRAY',          'ttk builtin TButton nested children parsed' );
    is ( $padding_rows->[0][0], 'Button.padding', 'ttk builtin TButton padding child' );
    my $label_rows = layout_children ( $padding_rows->[0] );
    is ( ref($label_rows),    'ARRAY',        'ttk builtin TButton leaf children parsed' );
    is ( $label_rows->[0][0], 'Button.label', 'ttk builtin TButton label child' );
}

# 3. Ttk widget common state and identify contracts.
{
    my $button = $mw->TtkButton ( -text => 'state' )->pack;
    $mw->update;
    my $initial_state = $button->state;
    is        ( ref($initial_state), 'ARRAY', 'ttk state query scalar returns arrayref' );
    is_deeply ( $initial_state, [], 'ttk state query initial empty' );

    my @change = $button->state ( ['disabled'] );
    is_deeply ( [@change], ['!disabled'], 'ttk state setter returns change list' );
    my @states = $button->state;
    is_deeply ( [@states], ['disabled'], 'ttk state query list context' );
    my $state_ref = $button->state;
    is_deeply ( $state_ref, ['disabled'], 'ttk state query scalar arrayref after set' );

    is ( $button->instate ('disabled'),     1, 'ttk instate scalar statespec' );
    is ( $button->instate ( ['disabled'] ), 1, 'ttk instate arrayref statespec' );
    is ( $button->instate ('!disabled'),    0, 'ttk instate negated statespec' );

    Tk86::eval ('unset -nocomplain ::tk86_stage67_instate');
    is ( $button->instate ( 'disabled', 'set ::tk86_stage67_instate 7' ),
        7, 'ttk instate script runs and returns script result' );
    is ( Tk86::eval ('set ::tk86_stage67_instate'), 7, 'ttk instate script mutates Tcl state' );
    is ( $button->instate ( '!disabled', 'set ::tk86_stage67_instate 8' ),
        '', 'ttk instate script does not run when state mismatches' );
    is ( Tk86::eval ('set ::tk86_stage67_instate'),
        7, 'ttk instate script mismatch preserves state' );

    my $callback_calls  = 0;
    my $callback_result = $button->instate ( 'disabled', sub { $callback_calls++; return 'cb' } );
    is ( $callback_result, 'cb', 'ttk instate Perl callback result' );
    is ( $callback_calls,  1,    'ttk instate Perl callback called once' );
    my $before_callbacks = callback_count ();
    my $callback_again   = $button->instate ( 'disabled', sub { return 'cb2' } );
    is ( $callback_again, 'cb2', 'ttk instate Perl callback second result' );
    is ( callback_count (),
        $before_callbacks, 'ttk instate Perl callback token released after evaluation' );

    my @clear_change = $button->state ( ['!disabled'] );
    is_deeply ( [@clear_change], ['disabled'], 'ttk state clear change list' );
    my @cleared = $button->state;
    is_deeply ( [@cleared], [], 'ttk state cleared query' );

    my $element = $button->identify ( 'element', 2, 2 );
    ok ( defined($element), 'ttk identify element returns value' );
}

# 4. Treeview children setter and list-returning queries.
{
    my $tree   = $mw->TtkTreeview ( -columns => [ 'a', 'b' ], -show => 'tree headings' )->pack;
    my $root   = $tree->insert    ( '',      'end', -text => 'root', -values => [ '1', '2' ] );
    my $parent = $tree->insert    ( $root,   'end', -text => 'parent' );
    my $child1 = $tree->insert    ( $parent, 'end', -text => 'child1' );
    my $child2 = $tree->insert    ( $parent, 'end', -text => 'child2' );
    $mw->update;

    my @children = $tree->children ($parent);
    is_deeply ( [@children], [ $child1, $child2 ], 'ttk Treeview children list context' );
    my $children_ref = $tree->children ($parent);
    is_deeply ( $children_ref, [ $child1, $child2 ], 'ttk Treeview children scalar arrayref' );
    my @roots = $tree->children ('');
    is_deeply ( [@roots], [$root], 'ttk Treeview root children query' );

    my $children_setter = $tree->children ( $parent, [$child2] );
    is ( $children_setter, $tree, 'ttk Treeview children setter returns widget' );
    is_deeply ( [ $tree->children ($parent) ],
        [$child2], 'ttk Treeview children setter reorders children' );
    $tree->children ( $parent, $child1, $child2 );
    is_deeply (
        [ $tree->children ($parent) ],
        [ $child1, $child2 ],
        'ttk Treeview children setter accepts multiple items'
    );

    $tree->set ( $child1, 'a', 'ten' );
    my $set_all = $tree->set ($child1);
    is ( ref($set_all), 'ARRAY', 'ttk Treeview set query scalar arrayref' );
    my %set_values = @{$set_all};
    is ( $set_values{a}, 'ten', 'ttk Treeview set query column a' );
    is ( $set_values{b}, '',    'ttk Treeview set query empty column b' );
    my @set_list = $tree->set ($child1);
    is_deeply ( [@set_list], [ 'a', 'ten', 'b', '' ], 'ttk Treeview set query list context' );

    $tree->tagAdd ( 'plain',  $child2 );
    $tree->tagAdd ( 'marked', $child1 );
    $tree->tagConfigure ( 'marked', -foreground => 'red', -background => 'blue' );
    my $configure = $tree->tag ( 'configure', 'marked' );
    is ( ref($configure), 'ARRAY', 'ttk Treeview tag configure scalar arrayref' );
    my %tag_options = @{$configure};
    is ( $tag_options{'-foreground'}, 'red',  'ttk Treeview tag configure foreground' );
    is ( $tag_options{'-background'}, 'blue', 'ttk Treeview tag configure background' );
    is ( $tree->tag ( 'configure', 'marked', '-foreground' ),
        'red', 'ttk Treeview tag configure single option' );
    my @has = $tree->tag ( 'has', 'marked' );
    is_deeply ( [@has], [$child1], 'ttk Treeview tag has item list context' );
    my $has_ref = $tree->tag ( 'has', 'marked' );
    is_deeply ( $has_ref, [$child1], 'ttk Treeview tag has item scalar arrayref' );
    is ( $tree->tag ( 'has', 'marked', $child1 ), 1, 'ttk Treeview tag has item true' );
    is ( $tree->tag ( 'has', 'marked', $child2 ), 0, 'ttk Treeview tag has item false' );

    $tree->tag ( 'add', 'multi', $child1, $child2 );
    is_deeply (
        [ $tree->tag ( 'has', 'multi' ) ],
        [ $child1, $child2 ],
        'ttk Treeview tag add accepts multiple item arguments'
    );
    $tree->tag ( 'remove', 'multi', $child1, $child2 );
    is ( scalar( @{ [ $tree->tag ( 'has', 'multi' ) ] } ),
        0, 'ttk Treeview tag remove accepts multiple item arguments' );

    $tree->selection ( 'set', [$child1] );
    is_deeply ( [ $tree->selection ], [$child1], 'ttk Treeview selection query' );
    my $selection_ref = $tree->selection;
    is_deeply ( $selection_ref, [$child1], 'ttk Treeview selection scalar arrayref' );
    $tree->selection ( 'set', $child1, $child2 );
    is_deeply (
        [ $tree->selection ],
        [ $child1, $child2 ],
        'ttk Treeview selection set accepts multiple item arguments'
    );

    my @xview = $tree->xview;
    is ( scalar(@xview), 2, 'ttk Treeview xview list context' );
    my $xview_ref = $tree->xview;
    is ( ref($xview_ref),         'ARRAY', 'ttk Treeview xview scalar arrayref' );
    is ( scalar( @{$xview_ref} ), 2,       'ttk Treeview xview two fractions' );
    my @yview = $tree->yview;
    is ( scalar(@yview), 2, 'ttk Treeview yview list context' );
    my $yview_ref = $tree->yview;
    is ( ref($yview_ref),         'ARRAY', 'ttk Treeview yview scalar arrayref' );
    is ( scalar( @{$yview_ref} ), 2,       'ttk Treeview yview two fractions' );
}

# 5. Entry, Combobox, and Spinbox entry command contracts.
{
    my $entry = $mw->TtkEntry->pack;
    $entry->insert ( 'end', 'abcdef' );
    is ( $entry->get,                         'abcdef', 'ttk Entry get' );
    is ( $entry->index ('end'),               6,        'ttk Entry index' );
    is ( $entry->icursor (2),                 '',       'ttk Entry icursor returns empty' );
    is ( $entry->selection ( 'range', 0, 3 ), '',       'ttk Entry selection range returns empty' );
    is ( $entry->selection ('present'),       1,        'ttk Entry selection present' );
    $entry->selection ('clear');
    is ( $entry->selection ('present'), 0, 'ttk Entry selection clear' );
    $mw->update;
    my @bbox = $entry->bbox (0);
    is ( scalar(@bbox), 4, 'ttk Entry bbox list context' );
    my $bbox_ref = $entry->bbox (0);
    is ( ref($bbox_ref),         'ARRAY', 'ttk Entry bbox scalar arrayref' );
    is ( scalar( @{$bbox_ref} ), 4,       'ttk Entry bbox four numbers' );
    my @entry_xview = $entry->xview;
    is ( scalar(@entry_xview), 2, 'ttk Entry xview list context' );
    my $entry_xview_ref = $entry->xview;
    is ( ref($entry_xview_ref),         'ARRAY', 'ttk Entry xview scalar arrayref' );
    is ( $entry->xview ( 'moveto', 0 ), '',      'ttk Entry xview command returns empty' );
    is ( $entry->validate,              1,       'ttk Entry validate returns boolean' );
    $entry->delete ( 0, 2 );
    is ( $entry->get, 'cdef', 'ttk Entry delete range' );

    my $combo  = $mw->TtkCombobox ( -values => [ 'alpha beta', 'gamma' ] )->pack;
    my @values = $combo->values;
    is_deeply ( [@values], [ 'alpha beta', 'gamma' ], 'ttk Combobox values list context' );
    my $values_ref = $combo->values;
    is_deeply ( $values_ref, [ 'alpha beta', 'gamma' ], 'ttk Combobox values scalar arrayref' );
    $combo->set ('hello');
    is ( $combo->get, 'hello', 'ttk Combobox set/get' );
    $combo->insert ( 'end', '!' );
    is ( $combo->get, 'hello!', 'ttk Combobox entry insert command' );
    $combo->delete ( 0, 1 );
    is ( $combo->get, 'ello!', 'ttk Combobox entry delete command' );
    $combo->selection ( 'range', 0, 2 );
    is ( $combo->selection ('present'), 1, 'ttk Combobox entry selection command' );
    my @combo_bbox = $combo->bbox (0);
    is ( scalar(@combo_bbox), 4, 'ttk Combobox entry bbox command' );
    $combo->values ( [] );
    is_deeply ( [ $combo->values ], [], 'ttk Combobox empty values' );

    my $spin = $mw->TtkSpinbox ( -from => 0, -to => 10 )->pack;
    $spin->set (4);
    is ( $spin->get,           '4', 'ttk Spinbox set/get' );
    is ( $spin->index ('end'), 1,   'ttk Spinbox entry index command' );
    $spin->insert ( 'end', '2' );
    is ( $spin->get, '42', 'ttk Spinbox entry insert command' );
    $spin->delete (1);
    is ( $spin->get, '4', 'ttk Spinbox entry delete command' );
    my @spin_bbox = $spin->bbox (0);
    is ( scalar(@spin_bbox), 4, 'ttk Spinbox entry bbox command' );
}

# 6. Scale, Notebook, Panedwindow, and Progressbar contracts.
{
    my $scale = $mw->TtkScale ( -from => 0, -to => 10, -orient => 'horizontal' )->pack;
    $mw->update;
    $scale->set (5);
    cmp_ok ( $scale->get, '==', 5, 'ttk Scale get without coordinates' );
    my @coords = $scale->coords (5);
    is ( scalar(@coords), 2, 'ttk Scale coords returns two values' );
    my $coords_ref = $scale->coords (5);
    is ( ref($coords_ref), 'ARRAY', 'ttk Scale coords scalar arrayref' );
    my $scaled_value = $scale->get (@coords);
    cmp_ok ( abs( $scaled_value - 5 ), '<=', 0.5, 'ttk Scale get with coordinates returns value' );

    my $notebook = $mw->TtkNotebook->pack;
    my $page1    = $mw->TtkFrame ();
    my $page2    = $mw->TtkFrame ();
    $notebook->add    ( $page1, -text => 'One' );
    $notebook->insert ( 'end', $page2, -text => 'Two' );
    is_deeply (
        [ $notebook->tabs ],
        [ $page1->PathName, $page2->PathName ],
        'ttk Notebook tabs list context'
    );
    my $tabs_ref = $notebook->tabs;
    is_deeply (
        $tabs_ref,
        [ $page1->PathName, $page2->PathName ],
        'ttk Notebook tabs scalar arrayref'
    );
    is ( $notebook->index ('end'),   2,                'ttk Notebook index end' );
    is ( $notebook->select ($page1), $page1->PathName, 'ttk Notebook select setter' );
    is ( $notebook->select,          $page1->PathName, 'ttk Notebook select query' );
    $notebook->disable ($page2);
    is ( $notebook->tab ( $page2, '-state' ), 'disabled', 'ttk Notebook disable tab' );
    $notebook->enable ($page2);
    is ( $notebook->tab ( $page2, '-state' ), 'normal', 'ttk Notebook enable tab' );
    $notebook->hide ($page2);
    is ( $notebook->tab ( $page2, '-state' ), 'hidden', 'ttk Notebook hide tab' );
    $notebook->show ($page2);
    is ( $notebook->tab ( $page2, '-state' ), 'normal', 'ttk Notebook show tab' );
    $notebook->tab ( $page1, -text => 'First' );
    is ( $notebook->tab ( $page1, '-text' ), 'First', 'ttk Notebook tab option setter' );
    my $tab_ref = $notebook->tab ($page2);
    is ( ref($tab_ref), 'ARRAY', 'ttk Notebook tab query scalar arrayref' );
    my %tab_values = @{$tab_ref};
    is ( $tab_values{'-text'}, 'Two', 'ttk Notebook tab query text' );
    $notebook->forget ($page2);
    is ( scalar( @{ [ $notebook->tabs ] } ), 1, 'ttk Notebook forget tab' );

    my $paned = $mw->TtkPanedwindow ( -orient => 'horizontal' )->pack;
    my $pane1 = $mw->TtkFrame ( -width => 40, -height => 20 );
    my $pane2 = $mw->TtkFrame ( -width => 40, -height => 20 );
    $paned->add    ( $pane1, -weight => 1 );
    $paned->insert ( 'end', $pane2, -weight => 2 );
    $mw->update;
    is_deeply (
        [ $paned->panes ],
        [ $pane1->PathName, $pane2->PathName ],
        'ttk Panedwindow panes list context'
    );
    my $panes_ref = $paned->panes;
    is_deeply (
        $panes_ref,
        [ $pane1->PathName, $pane2->PathName ],
        'ttk Panedwindow panes scalar arrayref'
    );
    my $pane_ref = $paned->pane ($pane1);
    is ( ref($pane_ref), 'ARRAY', 'ttk Panedwindow pane query scalar arrayref' );
    my %pane_values = @{$pane_ref};
    is ( $pane_values{'-weight'}, '1', 'ttk Panedwindow pane query weight' );
    $paned->pane ( $pane1, -weight => 3 );
    is ( $paned->pane ( $pane1, '-weight' ), '3', 'ttk Panedwindow pane setter' );
    my $sash_before = $paned->sashpos (0);
    like ( $sash_before, qr/\A-?\d+\z/, 'ttk Panedwindow sashpos query numeric' );
    my $sash_set = $paned->sashpos ( 0, 60 );
    like ( $sash_set, qr/\A-?\d+\z/, 'ttk Panedwindow sashpos setter numeric' );
    is   ( $paned->sashpos (0), $sash_set, 'ttk Panedwindow sashpos setter round-trip' );

    my $progress = $mw->TtkProgressbar ( -maximum => 10, -value => 2 )->pack;
    is ( $progress->value,     '2', 'ttk Progressbar value getter' );
    is ( $progress->value (4), '4', 'ttk Progressbar value setter' );
    $progress->step (3);
    cmp_ok ( $progress->value, '==', 7, 'ttk Progressbar step increments value' );
    $progress->stop;
}

$mw->destroy;
done_testing ();
