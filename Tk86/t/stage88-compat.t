use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::ColorSelect ();
use Tk86::ColorEditor ();
use Tk86::ColorDialog ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('640x480+10+10');

# 1. ColorSelect configure/cget and conversion/query contracts.
{
    my $select = $mw->ColorSelect ( -color => '#112233' );
    $select->pack;
    isa_ok ( $select, 'Tk86::ColorSelect', 'ColorSelect class' );
    is ( $select->cget ('-color'),  '#112233', 'ColorSelect color cget' );
    is ( $select->cget ('-nosuch'), undef,     'ColorSelect cget unknown option returns undef' );

    is ( ref( $select->configure ( -color => '#445566' ) ),
        'ARRAY', 'ColorSelect configure setter returns arrayref in scalar context' );
    my @configure_result = $select->configure ( -color => '#223344' );
    is ( scalar(@configure_result), 0,         'ColorSelect configure setter returns empty list' );
    is ( $select->cget ('-color'),  '#223344', 'ColorSelect configure updates color' );
    my $color_row = $select->configure ('-color');
    is ( $color_row->[0], '-color',  'ColorSelect color query row option' );
    is ( $color_row->[4], '#223344', 'ColorSelect color query row current' );

    is ( $select->Hex ( 65535, 0, 0 ), '#ffff00000000', 'ColorSelect Hex formats 16-bit RGB' );
    is ( $select->Hex ('red'),         '#ffff00000000', 'ColorSelect Hex resolves named color' );
    is_deeply ( [ $select->rgb ('red') ], [ 65535, 0, 0 ], 'ColorSelect rgb resolves red' );
    is ( $select->color ('cancel'),    undef,     'ColorSelect color cancel returns undef' );
    is ( $select->color,               undef,     'ColorSelect color cancel clears selection' );
    is ( $select->color ('#abcdef'),   '#abcdef', 'ColorSelect color setter returns input color' );
    is ( $select->color,               '#abcdef', 'ColorSelect color getter follows setter' );
    is ( $select->color_space ('rgb'), 'rgb', 'ColorSelect color_space setter returns new space' );
    is ( $select->color_space,         'rgb', 'ColorSelect color_space getter follows setter' );
    is ( $select->color_space ('bogus'),
        'hsb', 'ColorSelect invalid color_space falls back to hsb' );
    is ( $select->set_scales,    undef, 'ColorSelect set_scales returns undef' );
    is ( $select->scale_changed, '', 'ColorSelect scale_changed without arguments returns empty' );
    is ( $select->scale_changed ( 0, 500 ),
        '', 'ColorSelect scale_changed with arguments returns empty' );
    $select->destroy;
}

# 2. ColorDialog configure/cget and Accept/Cancel return contracts.
{
    my $dialog = $mw->ColorDialog ( -initialcolor => 'red' );
    isa_ok ( $dialog, 'Tk86::ColorDialog', 'ColorDialog class' );
    is     ( $dialog->cget ('-color'),  'red', 'ColorDialog initial color cget' );
    is     ( $dialog->cget ('-nosuch'), undef, 'ColorDialog cget unknown option returns undef' );
    is     ( ref( $dialog->configure ( -color => 'blue' ) ),
        'ARRAY', 'ColorDialog configure setter returns arrayref in scalar context' );
    my @configure_result = $dialog->configure ( -color => 'red' );
    is ( scalar(@configure_result),    0,       'ColorDialog configure setter returns empty list' );
    is ( $dialog->cget ('-color'),     'red',   'ColorDialog configure updates color' );
    is ( $dialog->color,               'red',   'ColorDialog color accessor follows configure' );
    is ( $dialog->color ('blue'),      'blue',  'ColorDialog color setter returns color' );
    is ( $dialog->cget ('-color'),     'blue',  'ColorDialog cget color follows accessor' );
    is ( $dialog->color_space ('rgb'), 'rgb',   'ColorDialog color_space setter returns space' );
    is ( $dialog->cget ('-color_space'), 'rgb', 'ColorDialog cget color_space follows accessor' );
    is ( $dialog->Accept,                1,     'ColorDialog Accept returns true' );
    is ( ref( $dialog->configure ( -color => 'green' ) ),
        'ARRAY', 'ColorDialog reconfigure after Accept returns arrayref' );
    is ( $dialog->Cancel, 1, 'ColorDialog Cancel returns true' );
    $dialog->destroy;
}

# 3. ColorEditor configure/cget and menu/widget helper returns.
{
    my $target = $mw->Label ( -text => 'target', -background => 'white' );
    my $editor = $mw->ColorEditor (
        -widgets     => [$target],
        -color       => 'red',
        -highlight   => 'background',
        -color_space => 'rgb',
    );
    isa_ok ( $editor, 'Tk86::ColorEditor', 'ColorEditor class' );
    isa_ok (
        $editor->Subwidget ('colorselect'),
        'Tk86::ColorSelect',
        'ColorEditor embeds ColorSelect'
    );
    is ( $editor->cget ('-color'),       'red',        'ColorEditor color cget' );
    is ( $editor->cget ('-highlight'),   'background', 'ColorEditor highlight cget' );
    is ( $editor->cget ('-color_space'), 'rgb',        'ColorEditor color_space cget' );
    is ( $editor->cget ('-nosuch'),      undef, 'ColorEditor cget unknown option returns undef' );

    is ( ref( $editor->configure ( -highlight => 'foreground' ) ),
        'ARRAY', 'ColorEditor configure setter returns arrayref in scalar context' );
    my @configure_result = $editor->configure ( -highlight => 'background' );
    is ( scalar(@configure_result), 0, 'ColorEditor configure setter returns empty list' );
    is ( $editor->highlight,        'background', 'ColorEditor configure updates highlight' );
    is ( $editor->highlight ('foreground'),
        'foreground', 'ColorEditor highlight setter returns new highlight' );
    is ( $editor->cget ('-highlight'), 'foreground', 'ColorEditor cget follows highlight' );
    is ( $editor->set_title,           '',           'ColorEditor set_title returns empty string' );
    is ( $editor->title ('Picker'),    'Picker',     'ColorEditor title setter returns new title' );
    is ( $editor->title,               'Picker',     'ColorEditor title getter follows setter' );

    is ( $editor->add_menu_item ('customColor'),
        'customColor', 'ColorEditor add_menu_item returns item' );
    ok (
        ( grep { $_ eq 'customColor' } $editor->highlight_list ),
        'ColorEditor add_menu_item appends to highlight list'
    );
    is ( $editor->delete_menu_item ('customColor'),
        undef, 'ColorEditor delete_menu_item returns undef' );
    ok (
        !( grep { $_ eq 'customColor' } $editor->highlight_list ),
        'ColorEditor delete_menu_item removes from highlight list'
    );

    is ( ref( $editor->delete_widgets ( [$target] ) ),
        'ARRAY', 'ColorEditor delete_widgets returns arrayref in scalar context' );
    my @remove_result = $editor->delete_widgets ( [$target] );
    is        ( scalar(@remove_result), 0, 'ColorEditor delete_widgets returns empty list' );
    is_deeply ( $editor->cget ('-widgets'), [], 'ColorEditor delete_widgets updates widget list' );
    my $replacement_widgets = [$target];
    is ( $editor->widgets ($replacement_widgets),
        $replacement_widgets, 'ColorEditor widgets setter returns stored arrayref' );
    is ( $editor->set_colors ( 'background', 'blue' ),
        undef, 'ColorEditor set_colors returns undef' );
    is ( $target->cget ('-background'), 'blue',  'ColorEditor set_colors updates target' );
    is ( $editor->color ('green'),      'green', 'ColorEditor color setter returns color' );
    is ( $editor->color,                'green', 'ColorEditor color getter follows setter' );
    ok ( scalar( $editor->palette ), 'ColorEditor palette delegates to ColorSelect' );
    $editor->destroy;
    $target->destroy;
}

$mw->destroy;
done_testing ();
