use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

sub row_count {
    my ( $widget, $option ) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return scalar grep { ref($_) eq 'ARRAY' && ( $_->[0] // '' ) eq $option } @{$rows};
}

# 1. ColorDialog Tk 8.4 defaults and option metadata.
{
    my $dialog = $mw->ColorDialog;
    isa_ok ( $dialog, 'Tk86::ColorDialog' );
    is     ( $dialog->cget ('-color'),        '#d9d9d9',     'ColorDialog color default' );
    is     ( $dialog->cget ('-initialcolor'), '#d9d9d9',     'ColorDialog initialcolor default' );
    is     ( $dialog->cget ('-color_space'),  'hsb',         'ColorDialog color_space default' );
    is     ( $dialog->cget ('-title'),        'ColorDialog', 'ColorDialog title default' );
    is     ( $dialog->title,                  'ColorDialog', 'ColorDialog wm title default' );

    my $color_row = $dialog->configure ('-color');
    is ( $color_row->[0], '-color',     'ColorDialog color row option' );
    is ( $color_row->[1], 'background', 'ColorDialog color database name' );
    is ( $color_row->[2], 'Background', 'ColorDialog color class name' );
    is ( $color_row->[3], '#d9d9d9',    'ColorDialog color row default' );
    is ( $color_row->[4], '#d9d9d9',    'ColorDialog color row current' );

    my $initial_row = $dialog->configure ('-initialcolor');
    is ( $initial_row->[0], '-initialcolor', 'ColorDialog initialcolor row option' );
    is ( $initial_row->[1], 'background',    'ColorDialog initialcolor database name' );
    is ( $initial_row->[2], 'Background',    'ColorDialog initialcolor class name' );
    is ( $initial_row->[3], '#d9d9d9',       'ColorDialog initialcolor row default' );
    is ( $initial_row->[4], '#d9d9d9',       'ColorDialog initialcolor row current' );

    my $space_row = $dialog->configure ('-color_space');
    is ( $space_row->[0], '-color_space', 'ColorDialog color_space row option' );
    is ( $space_row->[1], 'color_space',  'ColorDialog color_space database name' );
    is ( $space_row->[2], 'ColorSpace',   'ColorDialog color_space class name' );
    is ( $space_row->[3], 'hsb',          'ColorDialog color_space row default' );
    is ( $space_row->[4], 'hsb',          'ColorDialog color_space row current' );

    my $title_row = $dialog->configure ('-title');
    is ( $title_row->[0], '-title',      'ColorDialog title row option' );
    is ( $title_row->[1], undef,         'ColorDialog title database name' );
    is ( $title_row->[2], undef,         'ColorDialog title class name' );
    is ( $title_row->[3], 'ColorDialog', 'ColorDialog title row default' );
    is ( $title_row->[4], 'ColorDialog', 'ColorDialog title row current' );

    my $foreground_row = $dialog->configure ('-foreground');
    is ( $foreground_row->[0], '-foreground', 'ColorDialog foreground row option' );
    is ( $foreground_row->[1], 'foreground',  'ColorDialog foreground database name' );
    is ( $foreground_row->[2], 'Foreground',  'ColorDialog foreground class name' );
    is ( $foreground_row->[3], '#000000',     'ColorDialog foreground row default' );
    is ( $foreground_row->[4], '#000000',     'ColorDialog foreground row current' );

    my $map = row_map ($dialog);
    for my $option (qw(-color -initialcolor -color_space -title -foreground -fg)) {
        ok ( exists $map->{$option}, "ColorDialog configure exposes $option" );
        is ( row_count ( $dialog, $option ), 1, "ColorDialog configure lists $option once" );
    }
    is ( $map->{'-color'}->[4],        '#d9d9d9', 'ColorDialog configure list color value' );
    is ( $map->{'-initialcolor'}->[4], '#d9d9d9', 'ColorDialog configure list initialcolor value' );
    is ( $map->{'-color_space'}->[4],  'hsb',     'ColorDialog configure list color_space value' );
    is ( $map->{'-title'}->[3],        'ColorDialog', 'ColorDialog configure list title default' );
    $dialog->destroy;

    my $custom = $mw->ColorDialog (
        -color       => 'red',
        -color_space => 'rgb',
        -title       => 'Choose Color',
        -background  => '#101010',
        -foreground  => '#202020',
    );
    is ( $custom->cget ('-color'),        'red', 'ColorDialog constructor color' );
    is ( $custom->cget ('-initialcolor'), 'red', 'ColorDialog constructor initialcolor alias' );
    is ( $custom->cget ('-color_space'),  'rgb', 'ColorDialog constructor color_space' );
    is ( $custom->cget ('-title'),        'Choose Color', 'ColorDialog constructor title' );
    is ( $custom->cget ('-background'),   '#101010',      'ColorDialog constructor background' );
    is ( $custom->cget ('-foreground'),   '#202020',      'ColorDialog constructor foreground' );
    my $select = $custom->{_select};
    isa_ok ( $select, 'Tk86::ColorSelect' );
    is     ( $select->cget ('-color'), 'red', 'ColorDialog constructor color reaches ColorSelect' );
    is     ( $select->cget ('-color_space'),
        'rgb', 'ColorDialog constructor space reaches ColorSelect' );
    is ( $select->cget ('-background'), '#101010',  'ColorDialog background reaches ColorSelect' );
    is ( $select->cget ('-foreground'), '#202020',  'ColorDialog foreground reaches ColorSelect' );
    is ( $custom->configure ('-color')->[4], 'red', 'ColorDialog row reflects constructor color' );
    is ( $custom->configure ('-color_space')->[4],
        'rgb', 'ColorDialog row reflects constructor space' );

    $custom->configure ( -initialcolor => 'blue', -color_space => 'cmy' );
    is ( $custom->cget ('-color'),        'blue', 'ColorDialog initialcolor configures color' );
    is ( $custom->cget ('-initialcolor'), 'blue', 'ColorDialog initialcolor cget updates' );
    is ( $custom->cget ('-color_space'),  'cmy',  'ColorDialog color_space configures' );
    is ( $custom->color_space,     'cmy',  'ColorDialog color_space accessor follows configure' );
    is ( $custom->color,           'blue', 'ColorDialog color accessor follows configure' );
    is ( $select->cget ('-color'), 'blue', 'ColorDialog initialcolor reaches ColorSelect' );
    is ( $select->cget ('-color_space'), 'cmy', 'ColorDialog configure space reaches ColorSelect' );
    is ( $custom->configure ('-color')->[4], 'blue', 'ColorDialog row reflects configured color' );
    is ( $custom->configure ('-initialcolor')->[4],
        'blue', 'ColorDialog row reflects configured initialcolor' );
    is ( $custom->configure ('-color_space')->[4],
        'cmy', 'ColorDialog row reflects configured space' );

    $custom->configure ( -color => 'green' );
    is ( $custom->cget ('-color'),        'green', 'ColorDialog color reconfigures' );
    is ( $custom->cget ('-initialcolor'), 'green', 'ColorDialog initialcolor follows color' );
    is ( $custom->configure ('-color')->[4],
        'green', 'ColorDialog row reflects reconfigured color' );
    is ( $custom->configure ('-color')->[3], '#d9d9d9', 'ColorDialog color row keeps default' );

    $custom->configure ( -title => 'Renamed' );
    is ( $custom->title,                     'Renamed', 'ColorDialog title reconfigures' );
    is ( $custom->configure ('-title')->[4], 'Renamed', 'ColorDialog title row reflects renamed' );
    is ( $custom->configure ('-title')->[3], 'ColorDialog', 'ColorDialog title row keeps default' );

    $custom->configure ( -foreground => '#445566' );
    is ( $custom->cget ('-foreground'), '#445566', 'ColorDialog foreground reconfigures' );
    is ( $select->cget ('-foreground'),
        '#445566', 'ColorDialog configure foreground reaches ColorSelect' );
    is ( $custom->configure ('-foreground')->[4],
        '#445566', 'ColorDialog foreground row reflects current' );
    $custom->destroy;
}

# 2. FloatEntry Tk 8.4 defaults and option metadata.
{
    my $entry = $mw->FloatEntry;
    isa_ok ( $entry, 'Tk86::FloatEntry' );
    is     ( $entry->cget ('-value'),              '',    'FloatEntry value default' );
    is     ( $entry->value,                        '',    'FloatEntry value accessor default' );
    is     ( $entry->cget ('-command'),            undef, 'FloatEntry command default' );
    is     ( $entry->cget ('-highlightthickness'), 0,     'FloatEntry highlightthickness default' );

    my $value_row = $entry->configure ('-value');
    is ( $value_row->[0], '-value', 'FloatEntry value row option' );
    is ( $value_row->[1], 'value',  'FloatEntry value database name' );
    is ( $value_row->[2], 'Value',  'FloatEntry value class name' );
    is ( $value_row->[3], undef,    'FloatEntry value row default' );
    is ( $value_row->[4], '',       'FloatEntry value row current' );

    my $command_row = $entry->configure ('-command');
    is ( $command_row->[0], '-command', 'FloatEntry command row option' );
    is ( $command_row->[1], 'command',  'FloatEntry command database name' );
    is ( $command_row->[2], 'Command',  'FloatEntry command class name' );
    is ( $command_row->[3], undef,      'FloatEntry command row default' );
    is ( $command_row->[4], undef,      'FloatEntry command row current' );

    my $highlight_row = $entry->configure ('-highlightthickness');
    is ( $highlight_row->[0], '-highlightthickness', 'FloatEntry highlightthickness row option' );
    is ( $highlight_row->[1], 'highlightThickness', 'FloatEntry highlightthickness database name' );
    is ( $highlight_row->[2], 'HighlightThickness', 'FloatEntry highlightthickness class name' );
    is ( $highlight_row->[3], 0,                    'FloatEntry highlightthickness row default' );
    is ( $highlight_row->[4], 0,                    'FloatEntry highlightthickness row current' );

    my $map = row_map ($entry);
    for my $option (qw(-value -command -highlightthickness)) {
        ok ( exists $map->{$option}, "FloatEntry configure exposes $option" );
        is ( row_count ( $entry, $option ), 1, "FloatEntry configure lists $option once" );
    }
    is ( $map->{'-value'}->[3],              undef, 'FloatEntry configure list value default' );
    is ( $map->{'-command'}->[3],            undef, 'FloatEntry configure list command default' );
    is ( $map->{'-highlightthickness'}->[3], 0,     'FloatEntry configure list highlight default' );
    $entry->destroy;

    my $seen;
    my $callback = sub { $seen = $_[1]; return };
    my $custom   = $mw->FloatEntry (
        -value              => 'initial',
        -command            => $callback,
        -highlightthickness => 2,
    );
    is ( $custom->cget ('-value'),   'initial',    'FloatEntry constructor value' );
    is ( $custom->get,               'initial',    'FloatEntry constructor value reaches entry' );
    is ( $custom->cget ('-command'), $callback,    'FloatEntry constructor command' );
    is ( $custom->cget ('-highlightthickness'), 2, 'FloatEntry constructor highlightthickness' );
    is ( $custom->configure ('-value')->[4],
        'initial', 'FloatEntry row reflects constructor value' );
    is ( $custom->configure ('-command')->[4],
        $callback, 'FloatEntry row reflects constructor command' );
    is ( $custom->configure ('-highlightthickness')->[3],
        0, 'FloatEntry highlight row keeps default' );
    is ( $custom->configure ('-highlightthickness')->[4],
        2, 'FloatEntry highlight row reflects configured' );
    $custom->invoke;
    is ( $seen, 'initial', 'FloatEntry constructor command receives value' );

    my $second;
    my $callback2 = sub { $second = $_[1]; return };
    $custom->configure (
        -value              => 'changed',
        -command            => $callback2,
        -highlightthickness => 3,
    );
    is ( $custom->cget ('-value'),   'changed',    'FloatEntry configure value' );
    is ( $custom->get,               'changed',    'FloatEntry configure value reaches entry' );
    is ( $custom->cget ('-command'), $callback2,   'FloatEntry configure command' );
    is ( $custom->cget ('-highlightthickness'), 3, 'FloatEntry configure highlightthickness' );
    is ( $custom->configure ('-value')->[4],
        'changed', 'FloatEntry value row reflects configured' );
    is ( $custom->configure ('-value')->[3], undef, 'FloatEntry value row keeps default' );
    is ( $custom->configure ('-command')->[4],
        $callback2, 'FloatEntry command row reflects configured' );
    is ( $custom->configure ('-highlightthickness')->[3],
        0, 'FloatEntry highlight row keeps default after configure' );
    is ( $custom->configure ('-highlightthickness')->[4],
        3, 'FloatEntry highlight row reflects reconfigured' );
    $custom->invoke;
    is ( $second, 'changed', 'FloatEntry reconfigured command receives value' );

    $custom->configure ( -highlightthickness => 1 );
    is ( $custom->cget ('-highlightthickness'), 1, 'FloatEntry highlightthickness reconfigures' );
    is ( $custom->configure ('-highlightthickness')->[3],
        0, 'FloatEntry highlight row default stays 0' );
    is ( $custom->configure ('-highlightthickness')->[4],
        1, 'FloatEntry highlight row current updates' );
    $custom->destroy;
}

# 3. LabEntry Tk 8.4 defaults and option metadata.
{
    my $entry = $mw->LabEntry ( -label => 'Name', -width => 20 );
    isa_ok ( $entry, 'Tk86::LabEntry' );
    is     ( $entry->cget ('-label'),         'Name', 'LabEntry label option' );
    is     ( $entry->cget ('-labelVariable'), undef,  'LabEntry unset labelVariable is undef' );
    my $pack = $entry->cget ('-labelPack');
    is ( ref($pack), 'ARRAY', 'LabEntry labelPack reports packing list' );
    ok ( ( grep { $_ eq '-side' } @{$pack} ), 'LabEntry labelPack includes side option' );
    ok ( ( grep { $_ eq 'top' } @{$pack} ),   'LabEntry labelPack includes top side' );

    my $label_row = $entry->configure ('-label');
    is ( $label_row->[0], '-label', 'LabEntry label row option' );
    is ( $label_row->[1], undef,    'LabEntry label database name' );
    is ( $label_row->[2], undef,    'LabEntry label class name' );
    is ( $label_row->[3], undef,    'LabEntry label row default' );
    is ( $label_row->[4], 'Name',   'LabEntry label row current' );

    my $pack_row = $entry->configure ('-labelPack');
    is ( $pack_row->[0],        '-labelPack', 'LabEntry labelPack row option' );
    is ( $pack_row->[1],        undef,        'LabEntry labelPack database name' );
    is ( $pack_row->[2],        undef,        'LabEntry labelPack class name' );
    is ( $pack_row->[3],        undef,        'LabEntry labelPack row default' );
    is ( ref( $pack_row->[4] ), 'ARRAY',      'LabEntry labelPack row current list' );

    my $variable_row = $entry->configure ('-labelVariable');
    is ( $variable_row->[0], '-labelVariable', 'LabEntry labelVariable row option' );
    is ( $variable_row->[1], undef,            'LabEntry labelVariable database name' );
    is ( $variable_row->[2], undef,            'LabEntry labelVariable class name' );
    is ( $variable_row->[3], undef,            'LabEntry labelVariable row default' );
    is ( $variable_row->[4], undef,            'LabEntry labelVariable row current' );

    my $foreground_row = $entry->configure ('-foreground');
    is ( $foreground_row->[0], '-foreground', 'LabEntry foreground row option' );
    is ( $foreground_row->[1], 'foreground',  'LabEntry foreground database name' );
    is ( $foreground_row->[2], 'Foreground',  'LabEntry foreground class name' );
    is ( $foreground_row->[3], '#000000',     'LabEntry foreground row default' );
    is ( $foreground_row->[4], '#000000',     'LabEntry foreground row current' );

    my $fg_row = $entry->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'LabEntry fg row option' );
    is ( $fg_row->[1], 'foreground', 'LabEntry fg database name' );
    is ( $fg_row->[2], 'Foreground', 'LabEntry fg class name' );
    is ( $fg_row->[3], '#000000',    'LabEntry fg row default' );
    is ( $fg_row->[4], '#000000',    'LabEntry fg row current' );

    my $scrollbar_row = $entry->configure ('-scrollbars');
    is ( $scrollbar_row->[0], '-scrollbars', 'LabEntry scrollbars row option' );
    is ( $scrollbar_row->[1], 'scrollbars',  'LabEntry scrollbars database name' );
    is ( $scrollbar_row->[2], 'Scrollbars',  'LabEntry scrollbars class name' );
    is ( $scrollbar_row->[3], undef,         'LabEntry scrollbars row default' );
    is ( $scrollbar_row->[4], undef,         'LabEntry scrollbars row current' );

    my $font_row = $entry->configure ('-labelFont');
    is ( $font_row->[1],        'font',       'LabEntry labelFont database name' );
    is ( $font_row->[2],        'Font',       'LabEntry labelFont class name' );
    is ( ref( $font_row->[4] ), 'Tk86::Font', 'LabEntry labelFont row current font object' );

    my $anchor_row = $entry->configure ('-labelAnchor');
    is ( $anchor_row->[1], 'anchor', 'LabEntry labelAnchor database name' );
    is ( $anchor_row->[2], 'Anchor', 'LabEntry labelAnchor class name' );
    is ( $anchor_row->[3], 'center', 'LabEntry labelAnchor row default' );
    is ( $anchor_row->[4], 'center', 'LabEntry labelAnchor row current' );

    my $map = row_map ($entry);
    for my $option (
        qw(-label -labelPack -labelVariable -foreground -fg -scrollbars
        -labelFont -labelAnchor)
        )
    {
        ok ( exists $map->{$option}, "LabEntry configure exposes $option" );
        is ( row_count ( $entry, $option ), 1, "LabEntry configure lists $option once" );
    }
    is ( $map->{'-label'}->[3],         undef,     'LabEntry configure list label default' );
    is ( $map->{'-label'}->[4],         'Name',    'LabEntry configure list label value' );
    is ( $map->{'-labelVariable'}->[3], undef,     'LabEntry configure list variable default' );
    is ( $map->{'-foreground'}->[3],    '#000000', 'LabEntry configure list foreground default' );
    is ( $map->{'-scrollbars'}->[2],    'Scrollbars', 'LabEntry configure list scrollbars class' );

    $entry->configure (
        -label       => 'Full Name',
        -labelAnchor => 'e',
        -labelPack   => [ -side => 'left' ]
    );
    is ( $entry->cget ('-label'),           'Full Name', 'LabEntry label reconfigures' );
    is ( $entry->configure ('-label')->[4], 'Full Name', 'LabEntry label row current updates' );
    is ( $entry->cget ('-labelAnchor'),     'e',         'LabEntry labelAnchor reconfigures' );
    is ( $entry->configure ('-labelAnchor')->[4], 'e', 'LabEntry labelAnchor row current updates' );
    is ( $entry->configure ('-labelAnchor')->[3],
        'center', 'LabEntry labelAnchor row default stays' );
    my $left_pack = $entry->configure ('-labelPack')->[4];
    is ( ref($left_pack), 'ARRAY', 'LabEntry labelPack row current stays list' );
    ok ( ( grep { $_ eq 'left' } @{$left_pack} ), 'LabEntry labelPack reconfigure reaches label' );

    $entry->configure ( -foreground => '#123456' );
    is ( $entry->cget ('-foreground'), '#123456', 'LabEntry foreground reconfigures' );
    is ( $entry->configure ('-foreground')->[3],
        '#000000', 'LabEntry foreground row default stays' );
    is ( $entry->configure ('-foreground')->[4],
        '#123456', 'LabEntry foreground row current updates' );
    is ( $entry->Subwidget ('label')->cget ('-foreground'),
        '#123456', 'LabEntry foreground reaches label' );
    $entry->destroy;

    my $text     = 'Hello';
    my $variable = $mw->LabEntry ( -labelVariable => \$text, -labelAnchor => 'w' );
    is ( $variable->cget ('-labelVariable'), \$text, 'LabEntry labelVariable retains reference' );
    is ( $variable->cget ('-label'), 'Hello',        'LabEntry labelVariable supplies label text' );
    is ( $variable->configure ('-labelVariable')->[1],
        undef, 'LabEntry labelVariable row database stays undef' );
    is ( $variable->configure ('-labelVariable')->[4],
        \$text, 'LabEntry labelVariable row current reference' );
    my $replacement = 'Changed';
    $variable->configure ( -labelVariable => \$replacement );
    is ( $variable->cget ('-labelVariable'), \$replacement, 'LabEntry labelVariable reconfigures' );
    is ( $variable->cget ('-label'),
        'Changed', 'LabEntry replacement variable supplies label text' );
    is ( $variable->configure ('-labelVariable')->[4],
        \$replacement, 'LabEntry labelVariable row follows replacement' );
    $variable->destroy;

    my $scrolled = $mw->LabEntry ( -label => 'Scroll', -scrollbars => 's' );
    is ( $scrolled->cget ('-scrollbars'), 's', 'LabEntry constructor scrollbars' );
    is ( $scrolled->configure ('-scrollbars')->[4],
        's', 'LabEntry scrollbars row reflects placement' );
    is ( $scrolled->configure ('-scrollbars')->[3],
        's', 'LabEntry scrollbars row default reflects placement' );
    $scrolled->destroy;
}

# 4. LabFrame Tk 8.4 defaults and option metadata.
{
    my $frame = $mw->LabFrame ( -label => 'Group' );
    isa_ok ( $frame, 'Tk86::LabFrame' );
    is ( $frame->cget ('-label'),         'Group',     'LabFrame label option' );
    is ( $frame->cget ('-labelVariable'), undef,       'LabFrame unset labelVariable is undef' );
    is ( $frame->cget ('-labelside'),     'acrosstop', 'LabFrame labelside default' );
    is ( $frame->labelside,               'acrosstop', 'LabFrame labelside accessor default' );
    is ( $frame->cget ('-foreground'),    '#000000',   'LabFrame foreground default' );
    is ( $frame->cget ('-borderwidth'),   2,           'LabFrame borderwidth default' );
    is ( $frame->cget ('-relief'),        'groove',    'LabFrame relief default' );
    is ( $frame->cget ('-background'),    '#d9d9d9',   'LabFrame background default' );

    my $label_row = $frame->configure ('-label');
    is ( $label_row->[0], '-label', 'LabFrame label row option' );
    is ( $label_row->[1], 'label',  'LabFrame label database name' );
    is ( $label_row->[2], 'Label',  'LabFrame label class name' );
    is ( $label_row->[3], undef,    'LabFrame label row default' );
    is ( $label_row->[4], 'Group',  'LabFrame label row current' );

    my $variable_row = $frame->configure ('-labelVariable');
    is ( $variable_row->[0], '-labelVariable', 'LabFrame labelVariable row option' );
    is ( $variable_row->[1], undef,            'LabFrame labelVariable database name' );
    is ( $variable_row->[2], undef,            'LabFrame labelVariable class name' );
    is ( $variable_row->[3], undef,            'LabFrame labelVariable row default' );
    is ( $variable_row->[4], undef,            'LabFrame labelVariable row current' );

    my $side_row = $frame->configure ('-labelside');
    is ( $side_row->[0], '-labelside', 'LabFrame labelside row option' );
    is ( $side_row->[1], 'labelSide',  'LabFrame labelside database name' );
    is ( $side_row->[2], 'LabelSide',  'LabFrame labelside class name' );
    is ( $side_row->[3], 'acrosstop',  'LabFrame labelside row default' );
    is ( $side_row->[4], 'acrosstop',  'LabFrame labelside row current' );

    my $font_row = $frame->configure ('-font');
    is ( $font_row->[1],        'font',       'LabFrame font database name' );
    is ( $font_row->[2],        'Font',       'LabFrame font class name' );
    is ( $font_row->[3],        undef,        'LabFrame font row default' );
    is ( ref( $font_row->[4] ), 'Tk86::Font', 'LabFrame font row current font object' );

    my $foreground_row = $frame->configure ('-foreground');
    is ( $foreground_row->[1], 'foreground', 'LabFrame foreground database name' );
    is ( $foreground_row->[2], 'Foreground', 'LabFrame foreground class name' );
    is ( $foreground_row->[3], '#000000',    'LabFrame foreground row default' );
    is ( $foreground_row->[4], '#000000',    'LabFrame foreground row current' );

    my $border_row = $frame->configure ('-borderwidth');
    is ( $border_row->[0], '-borderwidth', 'LabFrame borderwidth row option' );
    is ( $border_row->[1], 'borderWidth',  'LabFrame borderwidth database name' );
    is ( $border_row->[2], 'Border',       'LabFrame borderwidth class name' );
    is ( $border_row->[3], 2,              'LabFrame borderwidth row default' );
    is ( $border_row->[4], 2,              'LabFrame borderwidth row current' );

    my $relief_row = $frame->configure ('-relief');
    is ( $relief_row->[0], '-relief', 'LabFrame relief row option' );
    is ( $relief_row->[1], 'relief',  'LabFrame relief database name' );
    is ( $relief_row->[2], 'Relief',  'LabFrame relief class name' );
    is ( $relief_row->[3], 'groove',  'LabFrame relief row default' );
    is ( $relief_row->[4], 'groove',  'LabFrame relief row current' );

    my $background_row = $frame->configure ('-background');
    is ( $background_row->[0], '-background', 'LabFrame background row option' );
    is ( $background_row->[1], 'background',  'LabFrame background database name' );
    is ( $background_row->[2], 'Background',  'LabFrame background class name' );
    is ( $background_row->[3], undef,         'LabFrame background row default' );
    is ( $background_row->[4], '#d9d9d9',     'LabFrame background row current' );

    my $map = row_map ($frame);
    for my $option (
        qw(-label -labelVariable -labelside -font -foreground -borderwidth
        -relief -background)
        )
    {
        ok ( exists $map->{$option}, "LabFrame configure exposes $option" );
        is ( row_count ( $frame, $option ), 1, "LabFrame configure lists $option once" );
    }
    is ( $map->{'-label'}->[3],       undef,       'LabFrame configure list label default' );
    is ( $map->{'-labelside'}->[3],   'acrosstop', 'LabFrame configure list labelside default' );
    is ( $map->{'-labelside'}->[4],   'acrosstop', 'LabFrame configure list labelside value' );
    is ( $map->{'-borderwidth'}->[3], 2,           'LabFrame configure list borderwidth default' );
    is ( $map->{'-relief'}->[3],      'groove',    'LabFrame configure list relief default' );
    is ( $map->{'-background'}->[3],  undef,       'LabFrame configure list background default' );

    $frame->configure (
        -label       => 'Changed',
        -labelside   => 'top',
        -font        => '-family Courier',
        -foreground  => 'red',
        -borderwidth => 4,
        -relief      => 'flat',
        -background  => '#123456',
    );
    is ( $frame->cget ('-label'),           'Changed', 'LabFrame label reconfigures' );
    is ( $frame->configure ('-label')->[4], 'Changed', 'LabFrame label row current updates' );
    is ( $frame->cget ('-labelside'),       'top',     'LabFrame labelside reconfigures' );
    is ( $frame->labelside, 'top', 'LabFrame labelside accessor follows configure' );
    is ( $frame->configure ('-labelside')->[3],
        'acrosstop', 'LabFrame labelside row default stays' );
    is ( $frame->configure ('-labelside')->[4], 'top', 'LabFrame labelside row current updates' );
    is ( $frame->cget ('-foreground'),          'red', 'LabFrame foreground reconfigures' );
    is ( $frame->configure ('-foreground')->[3],
        '#000000', 'LabFrame foreground row default stays' );
    is ( $frame->configure ('-foreground')->[4], 'red', 'LabFrame foreground row current updates' );
    is ( $frame->cget ('-borderwidth'),          4,     'LabFrame borderwidth reconfigures' );
    is ( $frame->configure ('-borderwidth')->[3], 2, 'LabFrame borderwidth row default stays' );
    is ( $frame->configure ('-borderwidth')->[4], 4, 'LabFrame borderwidth row current updates' );
    is ( $frame->cget ('-relief'),               'flat',    'LabFrame relief reconfigures' );
    is ( $frame->configure ('-relief')->[3],     'groove',  'LabFrame relief row default stays' );
    is ( $frame->configure ('-relief')->[4],     'flat',    'LabFrame relief row current updates' );
    is ( $frame->cget ('-background'),           '#123456', 'LabFrame background reconfigures' );
    is ( $frame->configure ('-background')->[3], undef, 'LabFrame background row default stays' );
    is ( $frame->configure ('-background')->[4],
        '#123456', 'LabFrame background row current updates' );
    is (
        $frame->cget ('-font'),
        $frame->Subwidget ('label')->cget ('-font'),
        'LabFrame font option reaches label'
    );
    is ( $frame->Subwidget ('border')->cget ('-borderwidth'),
        4, 'LabFrame borderwidth reaches border child' );
    is ( $frame->Subwidget ('border')->cget ('-relief'),
        'flat', 'LabFrame relief reaches border child' );
    is ( $frame->Subwidget ('label')->cget ('-foreground'),
        'red', 'LabFrame foreground reaches label child' );
    is ( $frame->Subwidget ('label')->cget ('-background'),
        '#123456', 'LabFrame background reaches label child' );
    is ( $frame->Subwidget ('frame')->cget ('-background'),
        '#123456', 'LabFrame background reaches frame child' );
    is ( $frame->Subwidget ('pad')->cget ('-background'),
        '#123456', 'LabFrame background reaches pad child' );
    is ( $frame->Subwidget ('border')->cget ('-background'),
        '#123456', 'LabFrame background reaches border child' );
    $frame->destroy;

    my $text = 'Initial';
    my $var  = $mw->LabFrame (
        -labelVariable => \$text,
        -labelside     => 'left',
        -borderwidth   => 3,
        -relief        => 'ridge',
        -background    => '#101010',
        -foreground    => '#202020',
    );
    is ( $var->cget ('-labelVariable'),
        \$text, 'LabFrame constructor labelVariable retains reference' );
    is ( $var->cget ('-label'),     'Initial', 'LabFrame constructor labelVariable supplies text' );
    is ( $var->cget ('-labelside'), 'left',    'LabFrame constructor labelside' );
    is ( $var->cget ('-borderwidth'), 3,         'LabFrame constructor borderwidth' );
    is ( $var->cget ('-relief'),      'ridge',   'LabFrame constructor relief' );
    is ( $var->cget ('-background'),  '#101010', 'LabFrame constructor background' );
    is ( $var->cget ('-foreground'),  '#202020', 'LabFrame constructor foreground' );
    is ( $var->configure ('-labelVariable')->[4],
        \$text, 'LabFrame labelVariable row reflects constructor reference' );
    is ( $var->configure ('-labelside')->[4],
        'left', 'LabFrame labelside row reflects constructor' );
    is ( $var->configure ('-borderwidth')->[3],
        2, 'LabFrame constructor borderwidth row keeps default' );
    is ( $var->configure ('-borderwidth')->[4], 3, 'LabFrame constructor borderwidth row current' );
    is ( $var->Subwidget ('label')->cget ('-textvariable'),
        \$text, 'LabFrame labelVariable reaches label child' );
    is ( $var->Subwidget ('frame')->cget ('-background'),
        '#101010', 'LabFrame constructor background reaches frame child' );
    $var->destroy;
}

# 5. LabRadiobutton Tk 8.4 defaults and option metadata.
{
    my $radio = $mw->LabRadiobutton ( -radiobuttons => [ 'A', 'B', 'C' ] );
    isa_ok    ( $radio, 'Tk86::LabRadiobutton' );
    is_deeply ( $radio->cget ('-radiobuttons'), [ 'A', 'B', 'C' ], 'LabRadiobutton labels option' );
    my $variable = $radio->cget ('-variable');
    is ( ref($variable),          'SCALAR', 'LabRadiobutton default variable is scalar reference' );
    is ( $$variable,              'C',      'LabRadiobutton default variable selects last label' );
    is ( $radio->cget ('-value'), 'C',      'LabRadiobutton value default' );

    my $labels_row = $radio->configure ('-radiobuttons');
    is ( $labels_row->[0], '-radiobuttons', 'LabRadiobutton radiobuttons row option' );
    is ( $labels_row->[1], undef,           'LabRadiobutton radiobuttons database name' );
    is ( $labels_row->[2], undef,           'LabRadiobutton radiobuttons class name' );
    is ( $labels_row->[3], undef,           'LabRadiobutton radiobuttons row default' );
    is_deeply ( $labels_row->[4], [ 'A', 'B', 'C' ], 'LabRadiobutton radiobuttons row current' );

    my $variable_row = $radio->configure ('-variable');
    is ( $variable_row->[0], '-variable', 'LabRadiobutton variable row option' );
    is ( $variable_row->[1], undef,       'LabRadiobutton variable database name' );
    is ( $variable_row->[2], undef,       'LabRadiobutton variable class name' );
    is ( ref( $variable_row->[3] ),
        'SCALAR', 'LabRadiobutton variable row default is scalar reference' );
    is ( ${ $variable_row->[3] }, 'C', 'LabRadiobutton variable row default selects last label' );
    is ( ref( $variable_row->[4] ),
        'SCALAR', 'LabRadiobutton variable row current is scalar reference' );
    is ( ${ $variable_row->[4] }, 'C', 'LabRadiobutton variable row current selects last label' );

    my $value_row = $radio->configure ('-value');
    is ( $value_row->[0], '-value', 'LabRadiobutton value row option' );
    is ( $value_row->[1], undef,    'LabRadiobutton value database name' );
    is ( $value_row->[2], undef,    'LabRadiobutton value class name' );
    is ( $value_row->[3], 'C',      'LabRadiobutton value row default' );
    is ( $value_row->[4], 'C',      'LabRadiobutton value row current' );

    my $map = row_map ($radio);
    for my $option (qw(-radiobuttons -variable -value)) {
        ok ( exists $map->{$option}, "LabRadiobutton configure exposes $option" );
        is ( row_count ( $radio, $option ), 1, "LabRadiobutton configure lists $option once" );
    }
    is ( $map->{'-value'}->[3], 'C', 'LabRadiobutton configure list value default' );
    is ( $map->{'-value'}->[4], 'C', 'LabRadiobutton configure list value current' );
    is_deeply (
        $map->{'-radiobuttons'}->[4],
        [ 'A', 'B', 'C' ],
        'LabRadiobutton configure list labels current'
    );

    $radio->Subwidget ('A')->invoke;
    is ( $$variable,              'A', 'LabRadiobutton default variable tracks selection' );
    is ( $radio->cget ('-value'), 'A', 'LabRadiobutton value tracks default variable' );
    is ( $radio->configure ('-value')->[4],
        'A', 'LabRadiobutton value row tracks default variable' );
    is ( $radio->configure ('-value')->[3],
        'C', 'LabRadiobutton value row default stays last label' );

    $radio->configure ( -value => 'manual' );
    is ( $radio->cget ('-value'), 'manual', 'LabRadiobutton value configures default variable' );
    is ( $$variable, 'manual', 'LabRadiobutton default variable follows configured value' );
    is ( $radio->configure ('-value')->[4],
        'manual', 'LabRadiobutton value row reflects configured value' );

    my $replacement = 'B';
    $radio->configure ( -variable => \$replacement );
    is ( $radio->cget ('-variable'), \$replacement, 'LabRadiobutton variable reconfigures' );
    is ( $radio->configure ('-variable')->[4],
        \$replacement, 'LabRadiobutton variable row reflects replacement' );
    is ( ${ $radio->configure ('-variable')->[3] },
        'manual', 'LabRadiobutton variable row default keeps internal slot' );
    $radio->Subwidget ('C')->invoke;
    is ( $replacement,            'C', 'LabRadiobutton replacement variable tracks selection' );
    is ( $radio->cget ('-value'), 'manual', 'LabRadiobutton configured value stays passive' );
    $radio->configure ( -radiobuttons => ['ignored'] );
    is_deeply (
        $radio->cget ('-radiobuttons'),
        [ 'A', 'B', 'C' ],
        'LabRadiobutton radiobuttons stay fixed at creation'
    );
    $radio->destroy;

    my $selected = 'A';
    my $explicit = $mw->LabRadiobutton (
        -radiobuttons => [ 'A', 'B' ],
        -variable     => \$selected,
        -value        => 'A',
    );
    is ( $explicit->cget ('-variable'),
        \$selected, 'LabRadiobutton constructor variable reference' );
    is ( $explicit->cget ('-value'), 'A', 'LabRadiobutton constructor value' );
    my $explicit_value_row = $explicit->configure ('-value');
    is ( $explicit_value_row->[3],
        'B', 'LabRadiobutton explicit value row default stays last label' );
    is ( $explicit_value_row->[4], 'A', 'LabRadiobutton explicit value row current' );
    my $explicit_var_row = $explicit->configure ('-variable');
    is ( ${ $explicit_var_row->[3] },
        'A', 'LabRadiobutton explicit variable row default tracks value' );
    is ( $explicit_var_row->[4], \$selected, 'LabRadiobutton explicit variable row current' );
    is ( ref( $explicit_var_row->[3] ),
        'SCALAR', 'LabRadiobutton explicit variable row default is scalar reference' );
    is_deeply (
        $explicit->configure ('-radiobuttons')->[4],
        [ 'A', 'B' ],
        'LabRadiobutton explicit labels row current'
    );

    $explicit->configure ( -value => 'manual' );
    is ( $explicit->cget ('-value'), 'manual', 'LabRadiobutton explicit value configures' );
    is ( $selected,                  'A', 'LabRadiobutton explicit variable stays independent' );
    is ( $explicit->configure ('-value')->[3],
        'B', 'LabRadiobutton explicit value row default stays' );
    is ( $explicit->configure ('-value')->[4],
        'manual', 'LabRadiobutton explicit value row current updates' );
    is ( ${ $explicit->configure ('-variable')->[3] },
        'manual', 'LabRadiobutton explicit variable default slot follows value' );
    is ( $explicit->configure ('-variable')->[4],
        \$selected, 'LabRadiobutton explicit variable current stays user reference' );
    $explicit->Subwidget ('B')->invoke;
    is ( $selected, 'B', 'LabRadiobutton explicit variable tracks selection' );
    is ( $explicit->cget ('-value'),
        'manual', 'LabRadiobutton explicit value stays passive after invoke' );
    $explicit->destroy;
}

$mw->update;
$mw->destroy;
done_testing ();
