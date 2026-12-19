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

# 1. ColorSelect Tk 8.4 defaults and option metadata.
{
    my $select = $mw->ColorSelect;
    is ( $select->cget ('-color'),          '#d9d9d9', 'ColorSelect color default' );
    is ( $select->cget ('-initialcolor'),   '#d9d9d9', 'ColorSelect initialcolor default' );
    is ( $select->cget ('-color_space'),    'hsb',     'ColorSelect color_space default' );
    is ( $select->cget ('-selectmode'),     undef,     'ColorSelect selectmode default' );
    is ( $select->cget ('-background'),     '#d9d9d9', 'ColorSelect background default' );
    is ( $select->cget ('-foreground'),     '#000000', 'ColorSelect foreground default' );
    is ( ref( $select->cget ('-palette') ), 'ARRAY', 'ColorSelect palette default is an arrayref' );
    ok ( scalar( @{ $select->cget ('-palette') } ) > 0,
        'ColorSelect palette default is populated' );

    my $color_row = $select->configure ('-color');
    is ( $color_row->[0], '-color',     'ColorSelect color row option' );
    is ( $color_row->[1], 'background', 'ColorSelect color database name' );
    is ( $color_row->[2], 'Background', 'ColorSelect color class name' );
    is ( $color_row->[3], '#d9d9d9',    'ColorSelect color row default' );
    is ( $color_row->[4], '#d9d9d9',    'ColorSelect color row current' );

    my $initial_row = $select->configure ('-initialcolor');
    is ( $initial_row->[0], '-initialcolor', 'ColorSelect initialcolor row option' );
    is ( $initial_row->[1], 'background',    'ColorSelect initialcolor database name' );
    is ( $initial_row->[2], 'Background',    'ColorSelect initialcolor class name' );
    is ( $initial_row->[3], '#d9d9d9',       'ColorSelect initialcolor row default' );
    is ( $initial_row->[4], '#d9d9d9',       'ColorSelect initialcolor row current' );

    my $space_row = $select->configure ('-color_space');
    is ( $space_row->[1], 'color_space', 'ColorSelect color_space database name' );
    is ( $space_row->[2], 'ColorSpace',  'ColorSelect color_space class name' );
    is ( $space_row->[3], 'hsb',         'ColorSelect color_space row default' );
    is ( $space_row->[4], 'hsb',         'ColorSelect color_space row current' );

    my $palette_row = $select->configure ('-palette');
    is ( $palette_row->[1],        'palette', 'ColorSelect palette database name' );
    is ( $palette_row->[2],        'Palette', 'ColorSelect palette class name' );
    is ( $palette_row->[3],        undef,     'ColorSelect palette row default' );
    is ( ref( $palette_row->[4] ), 'ARRAY',   'ColorSelect palette row current is arrayref' );

    my $selectmode_row = $select->configure ('-selectmode');
    is ( $selectmode_row->[1], 'selectmode', 'ColorSelect selectmode database name' );
    is ( $selectmode_row->[2], 'Selectmode', 'ColorSelect selectmode class name' );
    is ( $selectmode_row->[3], undef,        'ColorSelect selectmode row default' );
    is ( $selectmode_row->[4], undef,        'ColorSelect selectmode row current' );

    my $map = row_map ($select);
    for my $option (
        qw(-color -initialcolor -color_space -palette -selectmode -background -fg -foreground))
    {
        ok ( exists $map->{$option}, "ColorSelect configure exposes $option" );
    }
    is ( $map->{'-color'}->[4],        '#d9d9d9', 'ColorSelect configure list color value' );
    is ( $map->{'-initialcolor'}->[4], '#d9d9d9', 'ColorSelect configure list initialcolor value' );
    is ( $map->{'-color_space'}->[4],  'hsb',     'ColorSelect configure list color_space value' );
    $select->destroy;
}

# 2. ColorSelect constructor options and configure propagation.
{
    my $select = $mw->ColorSelect (
        -color       => 'red',
        -color_space => 'rgb',
        -palette     => [ 'red', 'green', 'blue' ],
    );
    is ( $select->cget ('-color'), 'red', 'ColorSelect constructor color' );
    is ( $select->cget ('-initialcolor'),
        'red', 'ColorSelect constructor initialcolor aliases color' );
    is ( $select->cget ('-color_space'), 'rgb', 'ColorSelect constructor color_space' );
    is ( $select->color,                 'red', 'ColorSelect constructor color accessor' );
    is ( $select->color_space,           'rgb', 'ColorSelect constructor color_space accessor' );
    is_deeply (
        [ $select->palette ],
        [ 'red', 'green', 'blue' ],
        'ColorSelect constructor palette'
    );
    is ( $select->configure ('-color')->[4], 'red', 'ColorSelect configure row reflects color' );
    is ( $select->configure ('-color_space')->[4],
        'rgb', 'ColorSelect configure row reflects color_space' );

    $select->configure ( -initialcolor => 'blue', -color_space => 'cmy' );
    is ( $select->cget ('-color'),        'blue', 'ColorSelect initialcolor configures color' );
    is ( $select->cget ('-initialcolor'), 'blue', 'ColorSelect initialcolor cget updates' );
    is ( $select->cget ('-color_space'),  'cmy',  'ColorSelect color_space configures' );
    is ( $select->color,                  'blue', 'ColorSelect color accessor follows configure' );
    is ( $select->color_space, 'cmy', 'ColorSelect color_space accessor follows configure' );

    $select->configure ( -color => 'green', -palette => [ 'green', 'blue' ] );
    is        ( $select->cget ('-color'), 'green', 'ColorSelect color reconfigures' );
    is_deeply ( [ $select->palette ], [ 'green', 'blue' ], 'ColorSelect palette reconfigures' );
    is        ( $select->configure ('-palette')->[4]->[0],
        'green', 'ColorSelect configure row reflects palette' );

    $select->configure ( -selectmode => 'multiple' );
    is ( $select->cget ('-selectmode'),
        'multiple', 'ColorSelect configure exposes selectmode value' );
    is ( $select->configure ('-selectmode')->[4],
        'multiple', 'ColorSelect configure row reflects selectmode' );
    $select->destroy;
}

# 3. ColorEditor Tk 8.4 defaults, widget descendants, and metadata.
{
    my $parent  = $mw->Toplevel;
    my $sibling = $parent->Label ( -text => 'sibling' );
    my $editor  = $parent->ColorEditor;
    is ( $editor->cget ('-color'),          '#d9d9d9',      'ColorEditor color default' );
    is ( $editor->cget ('-initialcolor'),   '#d9d9d9',      'ColorEditor initialcolor default' );
    is ( $editor->cget ('-color_space'),    'hsb',          'ColorEditor color_space default' );
    is ( $editor->cget ('-highlight'),      'background',   'ColorEditor highlight default' );
    is ( $editor->cget ('-command'),        undef,          'ColorEditor command default' );
    is ( $editor->cget ('-title'),          'Color Editor', 'ColorEditor title default' );
    is ( $editor->cget ('-display_status'), 0,              'ColorEditor display_status default' );
    is ( $editor->cget ('-cursor'),         'left_ptr',     'ColorEditor cursor default' );
    is ( ref( $editor->cget ('-widgets') ), 'ARRAY', 'ColorEditor widgets default is arrayref' );
    ok (
        ( grep { $_ == $sibling } @{ $editor->cget ('-widgets') } ),
        'ColorEditor widgets default includes parent descendants'
    );

    my $color_row = $editor->configure ('-color');
    is ( $color_row->[1], 'background', 'ColorEditor color database name' );
    is ( $color_row->[2], 'Background', 'ColorEditor color class name' );
    is ( $color_row->[3], '#d9d9d9',    'ColorEditor color row default' );
    is ( $color_row->[4], '#d9d9d9',    'ColorEditor color row current' );

    my $initial_row = $editor->configure ('-initialcolor');
    is ( $initial_row->[1], 'background', 'ColorEditor initialcolor database name' );
    is ( $initial_row->[2], 'Background', 'ColorEditor initialcolor class name' );
    is ( $initial_row->[3], '#d9d9d9',    'ColorEditor initialcolor row default' );

    my $space_row = $editor->configure ('-color_space');
    is ( $space_row->[1], 'color_space', 'ColorEditor color_space database name' );
    is ( $space_row->[2], 'ColorSpace',  'ColorEditor color_space class name' );
    is ( $space_row->[3], 'hsb',         'ColorEditor color_space row default' );
    is ( $space_row->[4], 'hsb',         'ColorEditor color_space row current' );

    my $highlight_row = $editor->configure ('-highlight');
    is ( $highlight_row->[1], 'highlight',  'ColorEditor highlight database name' );
    is ( $highlight_row->[2], 'Highlight',  'ColorEditor highlight class name' );
    is ( $highlight_row->[3], 'background', 'ColorEditor highlight row default' );
    is ( $highlight_row->[4], 'background', 'ColorEditor highlight row current' );

    my $widgets_row = $editor->configure ('-widgets');
    is ( $widgets_row->[1],        'widgets', 'ColorEditor widgets database name' );
    is ( $widgets_row->[2],        'Widgets', 'ColorEditor widgets class name' );
    is ( $widgets_row->[3],        undef,     'ColorEditor widgets row default' );
    is ( ref( $widgets_row->[4] ), 'ARRAY',   'ColorEditor widgets row current is arrayref' );

    my $command_row = $editor->configure ('-command');
    is ( $command_row->[1], 'command', 'ColorEditor command database name' );
    is ( $command_row->[2], 'Command', 'ColorEditor command class name' );
    is ( $command_row->[3], undef,     'ColorEditor command row default' );
    is ( $command_row->[4], undef,     'ColorEditor command row current' );

    my $title_row = $editor->configure ('-title');
    is ( $title_row->[1], 'title',        'ColorEditor title database name' );
    is ( $title_row->[2], 'Title',        'ColorEditor title class name' );
    is ( $title_row->[3], 'Color Editor', 'ColorEditor title row default' );
    is ( $title_row->[4], 'Color Editor', 'ColorEditor title row current' );

    my $status_row = $editor->configure ('-display_status');
    is ( $status_row->[1], 'displayStatus', 'ColorEditor display_status database name' );
    is ( $status_row->[2], 'DisplayStatus', 'ColorEditor display_status class name' );
    is ( $status_row->[3], 0,               'ColorEditor display_status row default' );
    is ( $status_row->[4], 0,               'ColorEditor display_status row current' );

    my $cursor_row = $editor->configure ('-cursor');
    is ( $cursor_row->[1], 'cursor',   'ColorEditor cursor database name' );
    is ( $cursor_row->[2], 'Cursor',   'ColorEditor cursor class name' );
    is ( $cursor_row->[3], 'left_ptr', 'ColorEditor cursor row default' );
    is ( $cursor_row->[4], 'left_ptr', 'ColorEditor cursor row current' );

    my $map = row_map ($editor);
    for my $option (
        qw(-color -initialcolor -color_space -highlight -widgets -command
        -title -display_status -cursor -background -fg -foreground)
        )
    {
        ok ( exists $map->{$option}, "ColorEditor configure exposes $option" );
    }
    is ( $map->{'-highlight'}->[4], 'background',   'ColorEditor configure list highlight value' );
    is ( $map->{'-title'}->[4],     'Color Editor', 'ColorEditor configure list title value' );
    $editor->destroy;
    $sibling->destroy;
    $parent->destroy;
}

# 4. ColorEditor constructor options and configure propagation.
{
    my $target  = $mw->Label ( -text => 'target',  -background => 'white' );
    my $target2 = $mw->Label ( -text => 'target2', -background => 'white' );
    my $applied = 0;
    my $editor  = $mw->ColorEditor (
        -color          => 'red',
        -color_space    => 'rgb',
        -highlight      => 'foreground',
        -widgets        => [$target],
        -command        => sub { $applied++ },
        -title          => 'Picker',
        -display_status => 1,
        -cursor         => 'hand2',
    );
    is ( $editor->cget ('-color'),        'red',        'ColorEditor constructor color' );
    is ( $editor->cget ('-initialcolor'), 'red',        'ColorEditor constructor initialcolor' );
    is ( $editor->cget ('-color_space'),  'rgb',        'ColorEditor constructor color_space' );
    is ( $editor->cget ('-highlight'),    'foreground', 'ColorEditor constructor highlight' );
    is ( $editor->cget ('-title'),        'Picker',     'ColorEditor constructor title' );
    is ( $editor->title,                  'Picker',     'ColorEditor constructor title accessor' );
    is ( $editor->cget ('-display_status'), 1,          'ColorEditor constructor display_status' );
    is ( $editor->cget ('-cursor'),         'hand2',    'ColorEditor constructor cursor' );
    is_deeply ( $editor->cget ('-widgets'), [$target], 'ColorEditor constructor widgets' );
    is        ( ref( $editor->cget ('-command') ), 'CODE', 'ColorEditor constructor command' );
    like (
        Tk86::invoke ( 'wm', 'title', $editor->PathName ),
        qr/Picker - foreground/,
        'ColorEditor constructor title includes highlight'
    );
    is ( $editor->configure ('-highlight')->[4],
        'foreground', 'ColorEditor configure row reflects highlight' );
    is ( $editor->configure ('-cursor')->[4], 'hand2',
        'ColorEditor configure row reflects cursor' );

    $editor->configure (
        -color          => 'blue',
        -initialcolor   => 'green',
        -color_space    => 'cmy',
        -highlight      => 'background',
        -widgets        => [$target2],
        -command        => sub { $applied += 2 },
        -title          => 'Renamed',
        -display_status => 0,
        -cursor         => 'watch',
    );
    is ( $editor->cget ('-color'),          'green', 'ColorEditor initialcolor configures color' );
    is ( $editor->cget ('-initialcolor'),   'green', 'ColorEditor initialcolor cget updates' );
    is ( $editor->cget ('-color_space'),    'cmy',   'ColorEditor color_space configures' );
    is ( $editor->cget ('-highlight'),      'background', 'ColorEditor highlight configures' );
    is ( $editor->cget ('-title'),          'Renamed',    'ColorEditor title configures' );
    is ( $editor->title,                    'Renamed',    'ColorEditor title accessor configures' );
    is ( $editor->cget ('-display_status'), 0,            'ColorEditor display_status configures' );
    is ( $editor->cget ('-cursor'),         'watch',      'ColorEditor cursor configures' );
    is_deeply ( $editor->cget ('-widgets'), [$target2], 'ColorEditor widgets configures' );
    is        ( ref( $editor->cget ('-command') ), 'CODE', 'ColorEditor command configures' );
    like (
        Tk86::invoke ( 'wm', 'title', $editor->PathName ),
        qr/Renamed - background/,
        'ColorEditor configure title includes updated highlight'
    );
    is ( $editor->configure ('-color')->[4], 'green', 'ColorEditor configure row reflects color' );
    is ( $editor->configure ('-title')->[4], 'Renamed',
        'ColorEditor configure row reflects title' );
    is ( $editor->configure ('-cursor')->[4],
        'watch', 'ColorEditor configure row reflects updated cursor' );

    $editor->Apply;
    is ( $target2->cget ('-background'), 'green', 'ColorEditor configured widgets apply color' );
    is ( $applied,                       2,       'ColorEditor configured command runs on Apply' );
    $editor->destroy;
    $target->destroy;
    $target2->destroy;
}

$mw->destroy;
done_testing ();
