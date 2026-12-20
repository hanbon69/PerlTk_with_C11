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

my @menu_meta = (
    [ '-borderwidth',        'borderWidth',        'BorderWidth',        2,         2 ],
    [ '-selectcolor',        'selectColor',        'Background',         '#b03060', '#b03060' ],
    [ '-foreground',         'foreground',         undef,                undef,     '#000000' ],
    [ '-activebackground',   'activeBackground',   'Foreground',         '#ececec', '#ececec' ],
    [ '-activeforeground',   'activeForeground',   'Background',         '#000000', '#000000' ],
    [ '-background',         'background',         'Background',         '#d9d9d9', '#d9d9d9' ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', '#a3a3a3', '#a3a3a3' ],
    [ '-relief',             'relief',             'Relief',             'raised',  'raised' ],
    [ '-takefocus',          'takeFocus',          'TakeFocus',          0,         0 ],
    [ '-tearoff',            'tearOff',            'TearOff',            1,         1 ],
    [ '-type',               'type',               'Type',               'normal',  'normal' ],
    [ '-cursor',             'cursor',             'Cursor',             'arrow',   'arrow' ],
);

# 1. Menu Tk 8.4 defaults and option metadata.
{
    my $menu = $mw->Menu;
    isa_ok ( $menu, 'Tk86::Menu' );
    is     ( $menu->cget ('-borderwidth'),        2,         'Menu borderwidth default' );
    is     ( $menu->cget ('-bd'),                 2,         'Menu bd default' );
    is     ( $menu->cget ('-selectcolor'),        '#b03060', 'Menu selectcolor default' );
    is     ( $menu->cget ('-foreground'),         '#000000', 'Menu foreground default' );
    is     ( $menu->cget ('-activebackground'),   '#ececec', 'Menu activebackground default' );
    is     ( $menu->cget ('-activeforeground'),   '#000000', 'Menu activeforeground default' );
    is     ( $menu->cget ('-background'),         '#d9d9d9', 'Menu background default' );
    is     ( $menu->cget ('-disabledforeground'), '#a3a3a3', 'Menu disabledforeground default' );
    is     ( $menu->cget ('-relief'),             'raised',  'Menu relief default' );
    is     ( $menu->cget ('-takefocus'),          0,         'Menu takefocus default' );
    is     ( $menu->cget ('-tearoff'),            1,         'Menu tearoff default' );
    is     ( $menu->cget ('-type'),               'normal',  'Menu type default' );
    is     ( $menu->cget ('-cursor'),             'arrow',   'Menu cursor default' );

    for my $spec (@menu_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $menu->configure ($option);
        is ( $row->[0], $option,  "Menu $option row option" );
        is ( $row->[1], $db,      "Menu $option database name" );
        is ( $row->[2], $class,   "Menu $option class name" );
        is ( $row->[3], $default, "Menu $option row default" );
        is ( $row->[4], $current, "Menu $option row current" );
    }

    my $bd_row = $menu->configure ('-bd');
    is ( $bd_row->[0], '-borderwidth', 'Menu bd query resolves canonical option' );
    is ( $bd_row->[1], 'borderWidth',  'Menu bd query database name' );
    is ( $bd_row->[2], 'BorderWidth',  'Menu bd query class name' );
    is ( $bd_row->[3], 2,              'Menu bd query row default' );
    is ( $bd_row->[4], 2,              'Menu bd query row current' );

    my $font_row = $menu->configure ('-font');
    is ( $font_row->[0],        '-font',      'Menu font row option' );
    is ( $font_row->[1],        'font',       'Menu font row database' );
    is ( $font_row->[2],        'Font',       'Menu font row class' );
    is ( $font_row->[3],        'TkMenuFont', 'Menu font row default' );
    is ( ref( $font_row->[4] ), 'Tk86::Font', 'Menu font row current object' );

    my $rows = $menu->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menu configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menu configure option names are unique' );

    my $map = row_map ($menu);
    for my $spec (@menu_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "Menu configure exposes $option" );
        is ( row_count ( $menu, $option ), 1, "Menu configure lists $option once" );
    }
    for my $option (
        qw(-font -bd -title -postcommand -tearoffcommand
        -popover -popanchor -overanchor)
        )
    {
        ok ( exists $map->{$option}, "Menu configure exposes $option" );
        is ( row_count ( $menu, $option ), 1, "Menu configure lists $option once" );
    }
    is ( $map->{'-borderwidth'}->[1], 'borderWidth', 'Menu configure list borderwidth database' );
    is ( $map->{'-selectcolor'}->[2], 'Background',  'Menu configure list selectcolor class' );
    is ( $map->{'-foreground'}->[2],  undef,         'Menu configure list foreground class' );
    is ( $map->{'-bd'}->[3],          2,             'Menu configure list bd alias default' );
    is ( $map->{'-bd'}->[4],          2,             'Menu configure list bd alias current' );
    is ( $map->{'-title'}->[0],       '-title',      'Menu configure list title option' );
    is ( $map->{'-postcommand'}->[2], 'Command',     'Menu configure list postcommand class' );
    $menu->destroy;
}

# 2. Menu constructor overrides and configure metadata updates.
{
    my $post    = sub { return };
    my $tearoff = sub { return };
    my $menu    = $mw->Menu (
        -borderwidth        => 4,
        -selectcolor        => '#101010',
        -foreground         => '#202020',
        -activebackground   => '#303030',
        -activeforeground   => '#404040',
        -background         => '#505050',
        -disabledforeground => '#606060',
        -relief             => 'flat',
        -takefocus          => 1,
        -tearoff            => 0,
        -type               => 'menubar',
        -cursor             => 'hand2',
        -title              => 'TestMenu',
        -postcommand        => $post,
        -tearoffcommand     => $tearoff,
    );
    is ( $menu->cget ('-borderwidth'),        4,          'Menu constructor borderwidth' );
    is ( $menu->cget ('-selectcolor'),        '#101010',  'Menu constructor selectcolor' );
    is ( $menu->cget ('-foreground'),         '#202020',  'Menu constructor foreground' );
    is ( $menu->cget ('-activebackground'),   '#303030',  'Menu constructor activebackground' );
    is ( $menu->cget ('-activeforeground'),   '#404040',  'Menu constructor activeforeground' );
    is ( $menu->cget ('-background'),         '#505050',  'Menu constructor background' );
    is ( $menu->cget ('-disabledforeground'), '#606060',  'Menu constructor disabledforeground' );
    is ( $menu->cget ('-relief'),             'flat',     'Menu constructor relief' );
    is ( $menu->cget ('-takefocus'),          1,          'Menu constructor takefocus' );
    is ( $menu->cget ('-tearoff'),            0,          'Menu constructor tearoff' );
    is ( $menu->cget ('-type'),               'menubar',  'Menu constructor type' );
    is ( $menu->cget ('-cursor'),             'hand2',    'Menu constructor cursor' );
    is ( $menu->cget ('-title'),              'TestMenu', 'Menu constructor title' );
    is ( ref( $menu->cget ('-postcommand') ),
        'Tk86::Callback', 'Menu constructor postcommand callback' );
    is ( ref( $menu->cget ('-tearoffcommand') ),
        'Tk86::Callback', 'Menu constructor tearoffcommand callback' );

    my %expected = (
        '-borderwidth'        => 4,
        '-selectcolor'        => '#101010',
        '-foreground'         => '#202020',
        '-activebackground'   => '#303030',
        '-activeforeground'   => '#404040',
        '-background'         => '#505050',
        '-disabledforeground' => '#606060',
        '-relief'             => 'flat',
        '-takefocus'          => 1,
        '-tearoff'            => 0,
        '-type'               => 'menubar',
        '-cursor'             => 'hand2',
    );

    for my $spec (@menu_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $menu->configure ($option);
        is ( $row->[0], $option,            "Menu constructor row $option option" );
        is ( $row->[1], $db,                "Menu constructor row $option database" );
        is ( $row->[2], $class,             "Menu constructor row $option class" );
        is ( $row->[3], $default,           "Menu constructor row $option default" );
        is ( $row->[4], $expected{$option}, "Menu constructor row $option current" );
    }
    is ( $menu->configure ('-bd')->[0],    '-borderwidth', 'Menu constructor bd query option' );
    is ( $menu->configure ('-bd')->[3],    2,              'Menu constructor bd query default' );
    is ( $menu->configure ('-bd')->[4],    4,              'Menu constructor bd query current' );
    is ( $menu->configure ('-title')->[4], 'TestMenu',     'Menu constructor title row current' );
    is ( ref( $menu->configure ('-postcommand')->[4] ),
        'Tk86::Callback', 'Menu constructor postcommand row current' );
    is ( ref( $menu->configure ('-tearoffcommand')->[4] ),
        'Tk86::Callback', 'Menu constructor tearoffcommand row current' );

    my $rows = $menu->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menu constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menu constructor option names are unique' );
    my $map = row_map ($menu);
    is ( $map->{'-borderwidth'}->[4], 4,         'Menu constructor list borderwidth current' );
    is ( $map->{'-selectcolor'}->[4], '#101010', 'Menu constructor list selectcolor current' );
    is ( $map->{'-bd'}->[3],          2,         'Menu constructor list bd alias default' );
    is ( $map->{'-bd'}->[4],          4,         'Menu constructor list bd alias current' );
    is ( $map->{'-foreground'}->[4],  '#202020', 'Menu constructor list foreground current' );

    my $post2    = sub { return };
    my $tearoff2 = sub { return };
    $menu->configure (
        -borderwidth        => 3,
        -selectcolor        => '#111111',
        -foreground         => '#222222',
        -activebackground   => '#333333',
        -activeforeground   => '#444444',
        -background         => '#555555',
        -disabledforeground => '#666666',
        -relief             => 'ridge',
        -takefocus          => 0,
        -tearoff            => 1,
        -cursor             => 'watch',
        -title              => 'Renamed',
        -postcommand        => $post2,
        -tearoffcommand     => $tearoff2,
    );
    is ( $menu->cget ('-borderwidth'),        3,         'Menu configure borderwidth' );
    is ( $menu->cget ('-selectcolor'),        '#111111', 'Menu configure selectcolor' );
    is ( $menu->cget ('-foreground'),         '#222222', 'Menu configure foreground' );
    is ( $menu->cget ('-activebackground'),   '#333333', 'Menu configure activebackground' );
    is ( $menu->cget ('-activeforeground'),   '#444444', 'Menu configure activeforeground' );
    is ( $menu->cget ('-background'),         '#555555', 'Menu configure background' );
    is ( $menu->cget ('-disabledforeground'), '#666666', 'Menu configure disabledforeground' );
    is ( $menu->cget ('-relief'),             'ridge',   'Menu configure relief' );
    is ( $menu->cget ('-takefocus'),          0,         'Menu configure takefocus' );
    is ( $menu->cget ('-tearoff'),            1,         'Menu configure tearoff' );
    is ( $menu->cget ('-cursor'),             'watch',   'Menu configure cursor' );
    is ( $menu->cget ('-title'),              'Renamed', 'Menu configure title' );
    is ( ref( $menu->cget ('-postcommand') ),
        'Tk86::Callback', 'Menu configure postcommand callback' );
    is ( ref( $menu->cget ('-tearoffcommand') ),
        'Tk86::Callback', 'Menu configure tearoffcommand callback' );

    my %configured = (
        '-borderwidth'        => 3,
        '-selectcolor'        => '#111111',
        '-foreground'         => '#222222',
        '-activebackground'   => '#333333',
        '-activeforeground'   => '#444444',
        '-background'         => '#555555',
        '-disabledforeground' => '#666666',
        '-relief'             => 'ridge',
        '-takefocus'          => 0,
        '-tearoff'            => 1,
        '-type'               => 'menubar',
        '-cursor'             => 'watch',
    );

    for my $spec (@menu_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $menu->configure ($option);
        is ( $row->[0], $option,              "Menu configured row $option option" );
        is ( $row->[1], $db,                  "Menu configured row $option database" );
        is ( $row->[2], $class,               "Menu configured row $option class" );
        is ( $row->[3], $default,             "Menu configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "Menu configured row $option current" );
    }
    is ( $menu->configure ('-bd')->[0],    '-borderwidth', 'Menu configured bd query option' );
    is ( $menu->configure ('-bd')->[3],    2,              'Menu configured bd query default' );
    is ( $menu->configure ('-bd')->[4],    3,              'Menu configured bd query current' );
    is ( $menu->configure ('-title')->[4], 'Renamed',      'Menu configured title row current' );

    $rows = $menu->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menu configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menu configured option names are unique' );
    $map = row_map ($menu);
    is ( $map->{'-borderwidth'}->[4], 3,         'Menu configured list borderwidth current' );
    is ( $map->{'-selectcolor'}->[4], '#111111', 'Menu configured list selectcolor current' );
    is ( $map->{'-bd'}->[3],          2,         'Menu configured list bd alias default' );
    is ( $map->{'-bd'}->[4],          3,         'Menu configured list bd alias current' );
    is ( $map->{'-foreground'}->[4],  '#222222', 'Menu configured list foreground current' );
    $menu->destroy;

    my $bd_menu = $mw->Menu ( -bd => 0 );
    is ( $bd_menu->cget ('-borderwidth'),  0, 'Menu constructor only bd keeps alias value' );
    is ( $bd_menu->cget ('-bd'),           0, 'Menu constructor only bd keeps bd value' );
    is ( $bd_menu->configure ('-bd')->[3], 2, 'Menu bd-only constructor row default stays 2' );
    is ( $bd_menu->configure ('-bd')->[4], 0, 'Menu bd-only constructor row current' );
    $bd_menu->destroy;
}

$mw->destroy;
done_testing ();
