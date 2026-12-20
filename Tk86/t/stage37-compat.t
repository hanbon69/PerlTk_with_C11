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

my @notebook_rows = (
    [ '-ipadx',              'ipadX',              'Pad',                0,         0 ],
    [ '-ipady',              'ipadY',              'Pad',                0,         0 ],
    [ '-takefocus',          'takeFocus',          'TakeFocus',          0,         1 ],
    [ '-dynamicgeometry',    'dynamicGeometry',    'DynamicGeometry',    0,         0 ],
    [ '-backpagecolor',      'backPageColor',      'BackPageColor',      '#d9d9d9', '#d9d9d9' ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', '#a3a3a3', '#a3a3a3' ],
    [ '-focuscolor',         'focusColor',         'FocusColor',         'Black',   'Black' ],
    [ '-font',               'font',               'Font',       'TkDefaultFont', 'TkDefaultFont' ],
    [ '-inactivebackground', 'inactiveBackground', 'Background', '#c3c3c3',       '#c3c3c3' ],
    [ '-slave',              'slave',              'Slave',      1,               1 ],
    [ '-tabpadx',            'tabPadX',            'Pad',        6,               6 ],
    [ '-tabpady',            'tabPadY',            'Pad',        5,               5 ],
    [ '-borderwidth',        'borderWidth',        'BorderWidth', 2,              2 ],
    [ '-relief',             'relief',             'Relief',      'sunken',       'raised' ],
    [ '-foreground',         'foreground',         'Foreground',  '#000000',      '#000000' ],
);

my @nbframe_rows = (
    [ '-font',               'font',          'Font',          'TkDefaultFont', 'TkDefaultFont' ],
    [ '-gap',                'gap',           'Gap',           1,               1 ],
    [ '-underline',          'underline',     'Underline',     undef,           undef ],
    [ '-dynamiclayout',      'dynamiclayout', 'Dynamiclayout', 0,               0 ],
    [ '-tabscroll',          'tabscroll',     'Tabscroll',     0,               0 ],
    [ '-takefocus',          'takeFocus',     'TakeFocus',     1,               1 ],
    [ '-backpagecolor',      'backPageColor', 'BackPageColor', '#d9d9d9',       '#d9d9d9' ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', '#a3a3a3', '#a3a3a3' ],
    [ '-focuscolor',         'focusColor',         'FocusColor',         'Black',   'Black' ],
    [ '-foreground',         'foreground',         'Foreground',         'Black',   'Black' ],
    [ '-inactivebackground', 'inactiveBackground', 'Background',         '#c3c3c3', '#c3c3c3' ],
    [ '-slave',              'slave',              'Slave',              1,         1 ],
    [ '-tabpadx',            'tabPadX',            'Pad',                6,         6 ],
    [ '-tabpady',            'tabPadY',            'Pad',                5,         5 ],
    [ '-borderwidth',        'borderWidth',        'BorderWidth',        2,         2 ],
    [ '-relief',             'relief',             'Relief',             'sunken',  'sunken' ],
    [ '-background',         'background',         'Background',         '#d9d9d9', '#d9d9d9' ],
);

# 1. NoteBook Tk 8.4 defaults and option metadata.
{
    my $nb = $mw->NoteBook;
    isa_ok ( $nb, 'Tk86::NoteBook' );
    is     ( $nb->cget ('-backpagecolor'),      '#d9d9d9', 'NoteBook backpagecolor default' );
    is     ( $nb->cget ('-disabledforeground'), '#a3a3a3', 'NoteBook disabledforeground default' );
    is     ( $nb->cget ('-focuscolor'),         'Black',   'NoteBook focuscolor default' );
    is     ( $nb->cget ('-font'),               'TkDefaultFont', 'NoteBook font default' );
    is     ( $nb->cget ('-inactivebackground'), '#c3c3c3', 'NoteBook inactivebackground default' );
    is     ( $nb->cget ('-ipadx'),              0,         'NoteBook ipadx default' );
    is     ( $nb->cget ('-ipady'),              0,         'NoteBook ipady default' );
    is     ( $nb->cget ('-slave'),              1,         'NoteBook slave default' );
    is     ( $nb->cget ('-tabpadx'),            6,         'NoteBook tabpadx default' );
    is     ( $nb->cget ('-tabpady'),            5,         'NoteBook tabpady default' );
    is     ( $nb->cget ('-takefocus'),          1,         'NoteBook takefocus default' );
    is     ( $nb->cget ('-dynamicgeometry'),    0,         'NoteBook dynamicgeometry default' );
    is     ( $nb->cget ('-borderwidth'),        2,         'NoteBook borderwidth default' );
    is     ( $nb->cget ('-relief'),             'raised',  'NoteBook relief default' );
    is     ( $nb->cget ('-foreground'),         '#000000', 'NoteBook foreground default' );

    for my $spec (@notebook_rows) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $nb->configure ($option);
        is ( $row->[0], $option,  "NoteBook $option row option" );
        is ( $row->[1], $db,      "NoteBook $option database name" );
        is ( $row->[2], $class,   "NoteBook $option class name" );
        is ( $row->[3], $default, "NoteBook $option row default" );
        is ( $row->[4], $current, "NoteBook $option row current" );
    }

    my $map = row_map ($nb);
    for my $spec (@notebook_rows) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "NoteBook configure exposes $option" );
        is ( row_count ( $nb, $option ), 1, "NoteBook configure lists $option once" );
    }
    is ( $map->{'-ipadx'}->[1],      'ipadX',   'NoteBook configure list ipadx database' );
    is ( $map->{'-tabpadx'}->[2],    'Pad',     'NoteBook configure list tabpadx class' );
    is ( $map->{'-relief'}->[3],     'sunken',  'NoteBook configure list relief default' );
    is ( $map->{'-relief'}->[4],     'raised',  'NoteBook configure list relief current' );
    is ( $map->{'-foreground'}->[4], '#000000', 'NoteBook configure list foreground current' );
    $nb->destroy;
}

# 2. NoteBook constructor and configure metadata updates.
{
    my $nb = $mw->NoteBook (
        -backpagecolor      => '#f0f0f0',
        -disabledforeground => '#999999',
        -focuscolor         => 'navy',
        -font               => 'TkFixedFont',
        -inactivebackground => '#d0d0d0',
        -ipadx              => 1,
        -ipady              => 2,
        -slave              => 0,
        -tabpadx            => 4,
        -tabpady            => 3,
        -dynamicgeometry    => 1,
        -takefocus          => 0,
        -borderwidth        => 1,
        -relief             => 'groove',
        -foreground         => 'blue',
    );
    is ( $nb->cget ('-backpagecolor'),      '#f0f0f0', 'NoteBook constructor backpagecolor' );
    is ( $nb->cget ('-disabledforeground'), '#999999', 'NoteBook constructor disabledforeground' );
    is ( $nb->cget ('-focuscolor'),         'navy',    'NoteBook constructor focuscolor' );
    is ( $nb->cget ('-font'),               'TkFixedFont', 'NoteBook constructor font' );
    is ( $nb->cget ('-inactivebackground'), '#d0d0d0', 'NoteBook constructor inactivebackground' );
    is ( $nb->cget ('-ipadx'),              1,         'NoteBook constructor ipadx' );
    is ( $nb->cget ('-ipady'),              2,         'NoteBook constructor ipady' );
    is ( $nb->cget ('-slave'),              0,         'NoteBook constructor slave' );
    is ( $nb->cget ('-tabpadx'),            4,         'NoteBook constructor tabpadx' );
    is ( $nb->cget ('-tabpady'),            3,         'NoteBook constructor tabpady' );
    is ( $nb->cget ('-dynamicgeometry'),    1,         'NoteBook constructor dynamicgeometry' );
    is ( $nb->cget ('-takefocus'),          0,         'NoteBook constructor takefocus' );
    is ( $nb->cget ('-borderwidth'),        1,         'NoteBook constructor borderwidth' );
    is ( $nb->cget ('-relief'),             'groove',  'NoteBook constructor relief' );
    is ( $nb->cget ('-foreground'),         'blue',    'NoteBook constructor foreground' );

    my %expected = (
        '-backpagecolor'      => '#f0f0f0',
        '-disabledforeground' => '#999999',
        '-focuscolor'         => 'navy',
        '-font'               => 'TkFixedFont',
        '-inactivebackground' => '#d0d0d0',
        '-ipadx'              => 1,
        '-ipady'              => 2,
        '-slave'              => 0,
        '-tabpadx'            => 4,
        '-tabpady'            => 3,
        '-dynamicgeometry'    => 1,
        '-takefocus'          => 0,
        '-borderwidth'        => 1,
        '-relief'             => 'groove',
        '-foreground'         => 'blue',
    );

    for my $spec (@notebook_rows) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $nb->configure ($option);
        is ( $row->[1], $db,                "NoteBook constructor row $option database" );
        is ( $row->[2], $class,             "NoteBook constructor row $option class" );
        is ( $row->[3], $default,           "NoteBook constructor row $option default" );
        is ( $row->[4], $expected{$option}, "NoteBook constructor row $option current" );
    }

    $nb->configure (
        -backpagecolor      => '#abcdef',
        -disabledforeground => 'gray',
        -focuscolor         => 'red',
        -font               => 'TkDefaultFont',
        -inactivebackground => '#eeeeee',
        -ipadx              => 3,
        -ipady              => 4,
        -slave              => 1,
        -tabpadx            => 7,
        -tabpady            => 8,
        -dynamicgeometry    => 0,
        -takefocus          => 1,
        -borderwidth        => 4,
        -relief             => 'flat',
        -foreground         => 'green',
    );
    my %configured = (
        '-backpagecolor'      => '#abcdef',
        '-disabledforeground' => 'gray',
        '-focuscolor'         => 'red',
        '-font'               => 'TkDefaultFont',
        '-inactivebackground' => '#eeeeee',
        '-ipadx'              => 3,
        '-ipady'              => 4,
        '-slave'              => 1,
        '-tabpadx'            => 7,
        '-tabpady'            => 8,
        '-dynamicgeometry'    => 0,
        '-takefocus'          => 1,
        '-borderwidth'        => 4,
        '-relief'             => 'flat',
        '-foreground'         => 'green',
    );
    for my $spec (@notebook_rows) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $nb->configure ($option);
        is ( $row->[0], $option,              "NoteBook configured row $option option" );
        is ( $row->[1], $db,                  "NoteBook configured row $option database" );
        is ( $row->[2], $class,               "NoteBook configured row $option class" );
        is ( $row->[3], $default,             "NoteBook configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "NoteBook configured row $option current" );
    }
    is ( $nb->cget ('-ipadx'), 3, 'NoteBook ipadx configures' );
    $nb->destroy;
}

# 3. NBFrame Tk 8.4 defaults and option metadata.
{
    my $nb = $mw->NBFrame;
    isa_ok ( $nb, 'Tk86::NBFrame' );
    is ( $nb->cget ('-backpagecolor'),      '#d9d9d9',       'NBFrame backpagecolor default' );
    is ( $nb->cget ('-disabledforeground'), '#a3a3a3',       'NBFrame disabledforeground default' );
    is ( $nb->cget ('-focuscolor'),         'Black',         'NBFrame focuscolor default' );
    is ( $nb->cget ('-font'),               'TkDefaultFont', 'NBFrame font default' );
    is ( $nb->cget ('-foreground'),         'Black',         'NBFrame foreground default' );
    is ( $nb->cget ('-inactivebackground'), '#c3c3c3',       'NBFrame inactivebackground default' );
    is ( $nb->cget ('-slave'),              1,               'NBFrame slave default' );
    is ( $nb->cget ('-tabpadx'),            6,               'NBFrame tabpadx default' );
    is ( $nb->cget ('-tabpady'),            5,               'NBFrame tabpady default' );
    is ( $nb->cget ('-takefocus'),          1,               'NBFrame takefocus default' );
    is ( $nb->cget ('-borderwidth'),        2,               'NBFrame borderwidth default' );
    is ( $nb->cget ('-relief'),             'sunken',        'NBFrame relief default' );
    is ( $nb->cget ('-background'),         '#d9d9d9',       'NBFrame background default' );
    is ( $nb->cget ('-gap'),                1,               'NBFrame gap default' );
    is ( $nb->cget ('-underline'),          undef,           'NBFrame underline default' );
    is ( $nb->cget ('-dynamiclayout'),      0,               'NBFrame dynamiclayout default' );
    is ( $nb->cget ('-tabscroll'),          0,               'NBFrame tabscroll default' );

    for my $spec (@nbframe_rows) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $nb->configure ($option);
        is ( $row->[0], $option,  "NBFrame $option row option" );
        is ( $row->[1], $db,      "NBFrame $option database name" );
        is ( $row->[2], $class,   "NBFrame $option class name" );
        is ( $row->[3], $default, "NBFrame $option row default" );
        is ( $row->[4], $current, "NBFrame $option row current" );
    }

    my $map = row_map ($nb);
    for my $spec (@nbframe_rows) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "NBFrame configure exposes $option" );
        is ( row_count ( $nb, $option ), 1, "NBFrame configure lists $option once" );
    }
    is ( $map->{'-takefocus'}->[1],   'takeFocus', 'NBFrame configure list takefocus database' );
    is ( $map->{'-tabpadx'}->[2],     'Pad',       'NBFrame configure list tabpadx class' );
    is ( $map->{'-borderwidth'}->[3], 2,           'NBFrame configure list borderwidth default' );
    is ( $map->{'-relief'}->[3],      'sunken',    'NBFrame configure list relief default' );
    is ( $map->{'-foreground'}->[4],  'Black',     'NBFrame configure list foreground current' );
    $nb->destroy;
}

# 4. NBFrame constructor and configure metadata updates.
{
    my $nb = $mw->NBFrame (
        -font               => 'TkFixedFont',
        -gap                => 2,
        -underline          => 1,
        -dynamiclayout      => 1,
        -tabscroll          => 1,
        -takefocus          => 0,
        -backpagecolor      => '#f0f0f0',
        -disabledforeground => '#999999',
        -focuscolor         => 'navy',
        -foreground         => 'blue',
        -inactivebackground => '#d0d0d0',
        -slave              => 0,
        -tabpadx            => 4,
        -tabpady            => 3,
        -borderwidth        => 3,
        -relief             => 'groove',
        -background         => '#fafafa',
    );
    is ( $nb->cget ('-font'),               'TkFixedFont', 'NBFrame constructor font' );
    is ( $nb->cget ('-gap'),                2,             'NBFrame constructor gap' );
    is ( $nb->cget ('-underline'),          1,             'NBFrame constructor underline' );
    is ( $nb->cget ('-dynamiclayout'),      1,             'NBFrame constructor dynamiclayout' );
    is ( $nb->cget ('-tabscroll'),          1,             'NBFrame constructor tabscroll' );
    is ( $nb->cget ('-takefocus'),          0,             'NBFrame constructor takefocus' );
    is ( $nb->cget ('-backpagecolor'),      '#f0f0f0',     'NBFrame constructor backpagecolor' );
    is ( $nb->cget ('-disabledforeground'), '#999999', 'NBFrame constructor disabledforeground' );
    is ( $nb->cget ('-focuscolor'),         'navy',    'NBFrame constructor focuscolor' );
    is ( $nb->cget ('-foreground'),         'blue',    'NBFrame constructor foreground' );
    is ( $nb->cget ('-inactivebackground'), '#d0d0d0', 'NBFrame constructor inactivebackground' );
    is ( $nb->cget ('-slave'),              0,         'NBFrame constructor slave' );
    is ( $nb->cget ('-tabpadx'),            4,         'NBFrame constructor tabpadx' );
    is ( $nb->cget ('-tabpady'),            3,         'NBFrame constructor tabpady' );
    is ( $nb->cget ('-borderwidth'),        3,         'NBFrame constructor borderwidth' );
    is ( $nb->cget ('-relief'),             'groove',  'NBFrame constructor relief' );
    is ( $nb->cget ('-background'),         '#fafafa', 'NBFrame constructor background' );

    my %expected = (
        '-font'               => 'TkFixedFont',
        '-gap'                => 2,
        '-underline'          => 1,
        '-dynamiclayout'      => 1,
        '-tabscroll'          => 1,
        '-takefocus'          => 0,
        '-backpagecolor'      => '#f0f0f0',
        '-disabledforeground' => '#999999',
        '-focuscolor'         => 'navy',
        '-foreground'         => 'blue',
        '-inactivebackground' => '#d0d0d0',
        '-slave'              => 0,
        '-tabpadx'            => 4,
        '-tabpady'            => 3,
        '-borderwidth'        => 3,
        '-relief'             => 'groove',
        '-background'         => '#fafafa',
    );

    for my $spec (@nbframe_rows) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $nb->configure ($option);
        is ( $row->[0], $option,            "NBFrame constructor row $option option" );
        is ( $row->[1], $db,                "NBFrame constructor row $option database" );
        is ( $row->[2], $class,             "NBFrame constructor row $option class" );
        is ( $row->[3], $default,           "NBFrame constructor row $option default" );
        is ( $row->[4], $expected{$option}, "NBFrame constructor row $option current" );
    }

    $nb->configure (
        -font               => 'TkDefaultFont',
        -gap                => 3,
        -underline          => 2,
        -dynamiclayout      => 0,
        -tabscroll          => 0,
        -takefocus          => 1,
        -backpagecolor      => '#e0e0e0',
        -disabledforeground => 'gray',
        -focuscolor         => 'red',
        -foreground         => 'green',
        -inactivebackground => '#eeeeee',
        -slave              => 1,
        -tabpadx            => 8,
        -tabpady            => 6,
        -borderwidth        => 5,
        -relief             => 'ridge',
        -background         => '#fcfcfc',
    );
    my %configured = (
        '-font'               => 'TkDefaultFont',
        '-gap'                => 3,
        '-underline'          => 2,
        '-dynamiclayout'      => 0,
        '-tabscroll'          => 0,
        '-takefocus'          => 1,
        '-backpagecolor'      => '#e0e0e0',
        '-disabledforeground' => 'gray',
        '-focuscolor'         => 'red',
        '-foreground'         => 'green',
        '-inactivebackground' => '#eeeeee',
        '-slave'              => 1,
        '-tabpadx'            => 8,
        '-tabpady'            => 6,
        '-borderwidth'        => 5,
        '-relief'             => 'ridge',
        '-background'         => '#fcfcfc',
    );
    for my $spec (@nbframe_rows) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $nb->configure ($option);
        is ( $row->[0], $option,              "NBFrame configured row $option option" );
        is ( $row->[1], $db,                  "NBFrame configured row $option database" );
        is ( $row->[2], $class,               "NBFrame configured row $option class" );
        is ( $row->[3], $default,             "NBFrame configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "NBFrame configured row $option current" );
    }
    is ( $nb->cget ('-borderwidth'), 5,       'NBFrame borderwidth configures' );
    is ( $nb->cget ('-relief'),      'ridge', 'NBFrame relief configures' );
    $nb->destroy;
}

$mw->destroy;
done_testing ();
