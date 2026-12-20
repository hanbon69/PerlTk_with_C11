use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86 ();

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

my @tixgrid_meta = (
    [ '-background',          'background',          'Background',          '#d9d9d9', '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',         2,         2 ],
    [ '-browsecmd',           'browseCmd',           'BrowseCmd',           '',        undef ],
    [ '-command',             'command',             'Command',             '',        undef ],
    [ '-cursor',              'cursor',              'Cursor',              '',        undef ],
    [ '-editdonecmd',         'editDoneCmd',         'EditDoneCmd',         '',        undef ],
    [ '-editnotifycmd',       'editNotifyCmd',       'EditNotifyCmd',       '',        undef ],
    [ '-floatingcols',        'floatingCols',        'FloatingCols',        0,         0 ],
    [ '-floatingrows',        'floatingRows',        'FloatingRows',        0,         0 ],
    [ '-foreground',          'foreground',          'Foreground',          'Black',   'Black' ],
    [ '-formatcmd',           'formatCmd',           'FormatCmd',           '',        undef ],
    [ '-height',              'height',              'Height',              10,        10 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  2,         2 ],
    [ '-itemtype',            'itemType',            'ItemType',            'text',    'text' ],
    [ '-leftmargin',          'leftMargin',          'LeftMargin',          1,         1 ],
    [ '-padx',                'padX',                'Pad',                 2,         2 ],
    [ '-pady',                'padY',                'Pad',                 2,         2 ],
    [ '-relief',              'relief',              'Relief',              'sunken',  'sunken' ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#ececec', '#ececec' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-selectmode',          'selectMode',          'SelectMode',          'single',  'single' ],
    [ '-selectunit',          'selectUnit',          'SelectUnit',          'row',     'row' ],
    [ '-sizecmd',             'sizeCmd',             'SizeCmd',             '',        undef ],
    [ '-state',               undef,                 undef,                 'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           1,         1 ],
    [ '-topmargin',           'topMargin',           'TopMargin',           1,         1 ],
    [ '-width',               'width',               'Width',               4,         4 ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',        undef ],
    [ '-yscrollcommand',      'yScrollCommand',      'ScrollCommand',       '',        undef ],
);

my @tixgrid_extension_meta = (
    [ '-gridded',      'gridded',      'Gridded',      1,       1 ],
    [ '-bordercolor',  'bordercolor',  'Bordercolor',  'black', 'black' ],
    [ '-dragcmd',      'dragCmd',      'DragCmd',      undef,   undef ],
    [ '-dragcommand',  'dragCommand',  'DragCommand',  undef,   undef ],
    [ '-dropcmd',      'dropCmd',      'DropCmd',      undef,   undef ],
    [ '-dropcommand',  'dropCommand',  'DropCommand',  undef,   undef ],
    [ '-editstartcmd', 'editStartCmd', 'EditStartCmd', undef,   undef ],
    [ '-editclass',    'editClass',    'EditClass',    'Entry', 'Entry' ],
    [ '-xdndcommand',  'xdndCommand',  'XdndCommand',  undef,   undef ],
    [ '-xdndexport',   'xdndExport',   'XdndExport',   0,       0 ],
);

# 1. TixGrid Tk 8.4 defaults and option metadata.
{
    my $grid = $mw->TixGrid;
    isa_ok ( $grid, 'Tk86::TixGrid' );
    is ( $grid->cget ('-selectunit'),        'row',        'TixGrid selectunit default' );
    is ( $grid->cget ('-selectmode'),        'single',     'TixGrid selectmode default' );
    is ( $grid->cget ('-selectbackground'),  '#ececec',    'TixGrid selectbackground default' );
    is ( $grid->cget ('-selectforeground'),  'Black',      'TixGrid selectforeground default' );
    is ( $grid->cget ('-selectborderwidth'), 1,            'TixGrid selectborderwidth default' );
    is ( $grid->cget ('-state'),             'normal',     'TixGrid state default' );
    is ( ref( $grid->cget ('-font') ),       'Tk86::Font', 'TixGrid font default object' );
    is ( $grid->cget ('-font')->Name,     'Helvetica -12 bold', 'TixGrid font default name' );
    is ( $grid->cget ('-foreground'),     'Black',              'TixGrid foreground default' );
    is ( $grid->cget ('-background'),     '#d9d9d9',            'TixGrid background default' );
    is ( $grid->cget ('-height'),         10,                   'TixGrid height default' );
    is ( $grid->cget ('-width'),          4,                    'TixGrid width default' );
    is ( $grid->cget ('-leftmargin'),     1,                    'TixGrid leftmargin default' );
    is ( $grid->cget ('-topmargin'),      1,                    'TixGrid topmargin default' );
    is ( $grid->cget ('-browsecmd'),      undef,                'TixGrid browsecmd default' );
    is ( $grid->cget ('-command'),        undef,                'TixGrid command default' );
    is ( $grid->cget ('-formatcmd'),      undef,                'TixGrid formatcmd default' );
    is ( $grid->cget ('-sizecmd'),        undef,                'TixGrid sizecmd default' );
    is ( $grid->cget ('-editnotifycmd'),  undef,                'TixGrid editnotifycmd default' );
    is ( $grid->cget ('-editdonecmd'),    undef,                'TixGrid editdonecmd default' );
    is ( $grid->cget ('-xscrollcommand'), undef,                'TixGrid xscrollcommand default' );
    is ( $grid->cget ('-yscrollcommand'), undef,                'TixGrid yscrollcommand default' );
    is ( $grid->cget ('-itemtype'),       'text',               'TixGrid itemtype default' );
    is ( $grid->cget ('-floatingcols'),   0,                    'TixGrid floatingcols default' );
    is ( $grid->cget ('-floatingrows'),   0,                    'TixGrid floatingrows default' );
    is ( $grid->cget ('-borderwidth'),    2,                    'TixGrid borderwidth default' );
    is ( $grid->cget ('-bd'),             2,                    'TixGrid bd default' );
    is ( $grid->cget ('-bg'),             '#d9d9d9',            'TixGrid bg default' );
    is ( $grid->cget ('-fg'),             'Black',              'TixGrid fg default' );
    is ( $grid->cget ('-cursor'),         undef,                'TixGrid cursor default' );
    is ( $grid->cget ('-relief'),         'sunken',             'TixGrid relief default' );
    is ( $grid->cget ('-padx'),           2,                    'TixGrid padx default' );
    is ( $grid->cget ('-pady'),           2,                    'TixGrid pady default' );
    is ( $grid->cget ('-highlightthickness'),  2,         'TixGrid highlightthickness default' );
    is ( $grid->cget ('-highlightbackground'), '#d9d9d9', 'TixGrid highlightbackground default' );
    is ( $grid->cget ('-highlightcolor'),      'Black',   'TixGrid highlightcolor default' );
    is ( $grid->cget ('-takefocus'),           1,         'TixGrid takefocus default' );
    is ( $grid->cget ('-gridded'),             1,         'TixGrid gridded default' );
    is ( $grid->cget ('-bordercolor'),         'black',   'TixGrid bordercolor default' );
    is ( $grid->cget ('-editclass'),           'Entry',   'TixGrid editclass default' );
    is ( $grid->cget ('-editstartcmd'),        undef,     'TixGrid editstartcmd default' );
    is ( $grid->cget ('-xdndcommand'),         undef,     'TixGrid xdndcommand default' );
    is ( $grid->cget ('-xdndexport'),          0,         'TixGrid xdndexport default' );
    is ( $grid->cget ('-format'),              undef,     'TixGrid format abbreviation query' );

    for my $spec (@tixgrid_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $grid->configure ($option);
        is ( $row->[0], $option,  "TixGrid $option row option" );
        is ( $row->[1], $db,      "TixGrid $option database name" );
        is ( $row->[2], $class,   "TixGrid $option class name" );
        is ( $row->[3], $default, "TixGrid $option row default" );
        is ( $row->[4], $current, "TixGrid $option row current" );
    }

    for my $spec (@tixgrid_extension_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $grid->configure ($option);
        is ( $row->[0], $option,  "TixGrid extension $option row option" );
        is ( $row->[1], $db,      "TixGrid extension $option database name" );
        is ( $row->[2], $class,   "TixGrid extension $option class name" );
        is ( $row->[3], $default, "TixGrid extension $option row default" );
        is ( $row->[4], $current, "TixGrid extension $option row current" );
    }

    my $font_row = $grid->configure ('-font');
    is ( $font_row->[0],        '-font',              'TixGrid font row option' );
    is ( $font_row->[1],        'font',               'TixGrid font row database' );
    is ( $font_row->[2],        'Font',               'TixGrid font row class' );
    is ( $font_row->[3],        'Helvetica -12 bold', 'TixGrid font row default' );
    is ( ref( $font_row->[4] ), 'Tk86::Font',         'TixGrid font row current object' );

    my $bd_row = $grid->configure ('-bd');
    is ( $bd_row->[0], '-borderwidth', 'TixGrid bd query resolves canonical option' );
    is ( $bd_row->[1], 'borderWidth',  'TixGrid bd query database name' );
    is ( $bd_row->[2], 'BorderWidth',  'TixGrid bd query class name' );
    is ( $bd_row->[3], 2,              'TixGrid bd query row default' );
    is ( $bd_row->[4], 2,              'TixGrid bd query row current' );

    my $bg_row = $grid->configure ('-bg');
    is ( $bg_row->[0], '-background', 'TixGrid bg query resolves canonical option' );
    is ( $bg_row->[1], 'background',  'TixGrid bg query database name' );
    is ( $bg_row->[2], 'Background',  'TixGrid bg query class name' );
    is ( $bg_row->[3], '#d9d9d9',     'TixGrid bg query row default' );
    is ( $bg_row->[4], '#d9d9d9',     'TixGrid bg query row current' );

    my $fg_row = $grid->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'TixGrid fg row option' );
    is ( $fg_row->[1], 'foreground', 'TixGrid fg row database' );
    is ( $fg_row->[2], 'Foreground', 'TixGrid fg row class' );
    is ( $fg_row->[3], 'Black',      'TixGrid fg row default' );
    is ( $fg_row->[4], 'Black',      'TixGrid fg row current' );

    my $format_row = $grid->configure ('-format');
    is ( $format_row->[0], '-formatcmd', 'TixGrid format query resolves -formatcmd' );
    is ( $format_row->[3], '',           'TixGrid format query default' );
    is ( $format_row->[4], undef,        'TixGrid format query current' );

    my $rows = $grid->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TixGrid configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TixGrid configure option names are unique' );

    my $map = row_map ($grid);
    for my $spec ( @tixgrid_meta, @tixgrid_extension_meta ) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "TixGrid configure exposes $option" );
        is ( row_count ( $grid, $option ), 1, "TixGrid configure lists $option once" );
    }
    for my $option (qw(-font -bd -bg -fg -formatcmd -xscrollcommand -yscrollcommand)) {
        ok ( exists $map->{$option}, "TixGrid configure exposes $option" );
        is ( row_count ( $grid, $option ), 1, "TixGrid configure lists $option once" );
    }
    is ( $map->{'-bd'}->[1],         'borderWidth', 'TixGrid configure list bd database' );
    is ( $map->{'-bd'}->[2],         'BorderWidth', 'TixGrid configure list bd class' );
    is ( $map->{'-bd'}->[3],         2,             'TixGrid configure list bd default' );
    is ( $map->{'-bg'}->[1],         'background',  'TixGrid configure list bg database' );
    is ( $map->{'-bg'}->[2],         'Background',  'TixGrid configure list bg class' );
    is ( $map->{'-fg'}->[2],         'Foreground',  'TixGrid configure list fg class' );
    is ( $map->{'-fg'}->[3],         'Black',       'TixGrid configure list fg default' );
    is ( $map->{'-state'}->[1],      undef,         'TixGrid configure list state database' );
    is ( $map->{'-selectunit'}->[3], 'row',         'TixGrid configure list selectunit default' );
    is ( $map->{'-xscrollcommand'}->[1],
        'xScrollCommand', 'TixGrid configure list xscrollcommand database' );
    is ( $map->{'-yscrollcommand'}->[2],
        'ScrollCommand', 'TixGrid configure list yscrollcommand class' );
    ok ( !exists $map->{'-format'}, 'TixGrid configure list omits format abbreviation row' );
    $grid->destroy;
}

# 2. TixGrid constructor overrides and metadata updates.
{
    my $browse  = sub { return };
    my $command = sub { return };
    my $format  = sub { return };
    my $size    = sub { return };
    my $notify  = sub { return 1 };
    my $done    = sub { return };
    my $start   = sub { return };
    my $xscroll = sub { return };
    my $yscroll = sub { return };
    my $drag    = sub { return };
    my $drag2   = sub { return };
    my $drop    = sub { return };
    my $drop2   = sub { return };
    my $xdnd    = sub { return };

    my $grid = $mw->TixGrid (
        -selectunit          => 'column',
        -selectmode          => 'extended',
        -selectbackground    => '#101010',
        -selectforeground    => '#202020',
        -selectborderwidth   => 2,
        -state               => 'disabled',
        -font                => 'Courier 12',
        -foreground          => '#303030',
        -background          => '#404040',
        -height              => 5,
        -width               => 30,
        -leftmargin          => 2,
        -topmargin           => 3,
        -browsecmd           => $browse,
        -command             => $command,
        -formatcmd           => $format,
        -sizecmd             => $size,
        -editnotifycmd       => $notify,
        -editdonecmd         => $done,
        -editstartcmd        => $start,
        -itemtype            => 'imagetext',
        -floatingcols        => 2,
        -floatingrows        => 1,
        -borderwidth         => 4,
        -relief              => 'ridge',
        -padx                => 5,
        -pady                => 6,
        -highlightthickness  => 3,
        -highlightbackground => '#505050',
        -highlightcolor      => '#606060',
        -takefocus           => 0,
        -cursor              => 'hand2',
        -xscrollcommand      => $xscroll,
        -yscrollcommand      => $yscroll,
        -gridded             => 0,
        -bordercolor         => '#707070',
        -dragcmd             => $drag,
        -dragcommand         => $drag2,
        -dropcmd             => $drop,
        -dropcommand         => $drop2,
        -editclass           => 'FloatEntry',
        -xdndcommand         => $xdnd,
        -xdndexport          => 1,
    );
    is ( $grid->cget ('-selectunit'),         'column',   'TixGrid constructor selectunit' );
    is ( $grid->cget ('-selectmode'),         'extended', 'TixGrid constructor selectmode' );
    is ( $grid->cget ('-selectbackground'),   '#101010',  'TixGrid constructor selectbackground' );
    is ( $grid->cget ('-selectforeground'),   '#202020',  'TixGrid constructor selectforeground' );
    is ( $grid->cget ('-selectborderwidth'),  2,          'TixGrid constructor selectborderwidth' );
    is ( $grid->cget ('-state'),              'disabled', 'TixGrid constructor state' );
    is ( ref( $grid->cget ('-font') ),        'Tk86::Font', 'TixGrid constructor font object' );
    is ( $grid->cget ('-font')->Name,         'Courier 12', 'TixGrid constructor font name' );
    is ( $grid->cget ('-foreground'),         '#303030',    'TixGrid constructor foreground' );
    is ( $grid->cget ('-background'),         '#404040',    'TixGrid constructor background' );
    is ( $grid->cget ('-height'),             5,            'TixGrid constructor height' );
    is ( $grid->cget ('-width'),              30,           'TixGrid constructor width' );
    is ( $grid->cget ('-leftmargin'),         2,            'TixGrid constructor leftmargin' );
    is ( $grid->cget ('-topmargin'),          3,            'TixGrid constructor topmargin' );
    is ( $grid->cget ('-browsecmd'),          $browse,      'TixGrid constructor browsecmd' );
    is ( $grid->cget ('-command'),            $command,     'TixGrid constructor command' );
    is ( $grid->cget ('-formatcmd'),          $format,      'TixGrid constructor formatcmd' );
    is ( $grid->cget ('-sizecmd'),            $size,        'TixGrid constructor sizecmd' );
    is ( $grid->cget ('-editnotifycmd'),      $notify,      'TixGrid constructor editnotifycmd' );
    is ( $grid->cget ('-editdonecmd'),        $done,        'TixGrid constructor editdonecmd' );
    is ( $grid->cget ('-editstartcmd'),       $start,       'TixGrid constructor editstartcmd' );
    is ( $grid->cget ('-itemtype'),           'imagetext',  'TixGrid constructor itemtype' );
    is ( $grid->cget ('-floatingcols'),       2,            'TixGrid constructor floatingcols' );
    is ( $grid->cget ('-floatingrows'),       1,            'TixGrid constructor floatingrows' );
    is ( $grid->cget ('-borderwidth'),        4,            'TixGrid constructor borderwidth' );
    is ( $grid->cget ('-relief'),             'ridge',      'TixGrid constructor relief' );
    is ( $grid->cget ('-padx'),               5,            'TixGrid constructor padx' );
    is ( $grid->cget ('-pady'),               6,            'TixGrid constructor pady' );
    is ( $grid->cget ('-highlightthickness'), 3, 'TixGrid constructor highlightthickness' );
    is ( $grid->cget ('-highlightbackground'),
        '#505050', 'TixGrid constructor highlightbackground' );
    is ( $grid->cget ('-highlightcolor'), '#606060',    'TixGrid constructor highlightcolor' );
    is ( $grid->cget ('-takefocus'),      0,            'TixGrid constructor takefocus' );
    is ( $grid->cget ('-cursor'),         'hand2',      'TixGrid constructor cursor' );
    is ( $grid->cget ('-xscrollcommand'), $xscroll,     'TixGrid constructor xscrollcommand' );
    is ( $grid->cget ('-yscrollcommand'), $yscroll,     'TixGrid constructor yscrollcommand' );
    is ( $grid->cget ('-gridded'),        0,            'TixGrid constructor gridded' );
    is ( $grid->cget ('-bordercolor'),    '#707070',    'TixGrid constructor bordercolor' );
    is ( $grid->cget ('-dragcmd'),        $drag,        'TixGrid constructor dragcmd' );
    is ( $grid->cget ('-dragcommand'),    $drag2,       'TixGrid constructor dragcommand' );
    is ( $grid->cget ('-dropcmd'),        $drop,        'TixGrid constructor dropcmd' );
    is ( $grid->cget ('-dropcommand'),    $drop2,       'TixGrid constructor dropcommand' );
    is ( $grid->cget ('-editclass'),      'FloatEntry', 'TixGrid constructor editclass' );
    is ( $grid->cget ('-xdndcommand'),    $xdnd,        'TixGrid constructor xdndcommand' );
    is ( $grid->cget ('-xdndexport'),     1,            'TixGrid constructor xdndexport' );

    my %expected = (
        '-selectunit'          => 'column',
        '-selectmode'          => 'extended',
        '-selectbackground'    => '#101010',
        '-selectforeground'    => '#202020',
        '-selectborderwidth'   => 2,
        '-state'               => 'disabled',
        '-foreground'          => '#303030',
        '-background'          => '#404040',
        '-height'              => 5,
        '-width'               => 30,
        '-leftmargin'          => 2,
        '-topmargin'           => 3,
        '-browsecmd'           => $browse,
        '-command'             => $command,
        '-formatcmd'           => $format,
        '-sizecmd'             => $size,
        '-editnotifycmd'       => $notify,
        '-editdonecmd'         => $done,
        '-itemtype'            => 'imagetext',
        '-floatingcols'        => 2,
        '-floatingrows'        => 1,
        '-borderwidth'         => 4,
        '-relief'              => 'ridge',
        '-padx'                => 5,
        '-pady'                => 6,
        '-highlightthickness'  => 3,
        '-highlightbackground' => '#505050',
        '-highlightcolor'      => '#606060',
        '-takefocus'           => 0,
        '-cursor'              => 'hand2',
        '-xscrollcommand'      => $xscroll,
        '-yscrollcommand'      => $yscroll,
    );

    for my $spec (@tixgrid_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $grid->configure ($option);
        is ( $row->[0], $option,            "TixGrid constructor row $option option" );
        is ( $row->[1], $db,                "TixGrid constructor row $option database" );
        is ( $row->[2], $class,             "TixGrid constructor row $option class" );
        is ( $row->[3], $default,           "TixGrid constructor row $option default stays" );
        is ( $row->[4], $expected{$option}, "TixGrid constructor row $option current" );
    }
    is ( $grid->configure ('-font')->[4]->Name,
        'Courier 12', 'TixGrid constructor font row current object' );
    is ( $grid->configure ('-editstartcmd')->[4],
        $start, 'TixGrid constructor editstartcmd row current' );
    is ( $grid->configure ('-editclass')->[4],
        'FloatEntry', 'TixGrid constructor editclass row current' );
    is ( $grid->configure ('-gridded')->[4], 0, 'TixGrid constructor gridded row current' );
    is ( $grid->configure ('-bordercolor')->[4],
        '#707070', 'TixGrid constructor bordercolor row current' );
    is ( $grid->configure ('-dragcmd')->[4], $drag, 'TixGrid constructor dragcmd row current' );
    is ( $grid->configure ('-dropcommand')->[4],
        $drop2, 'TixGrid constructor dropcommand row current' );
    is ( $grid->configure ('-xdndcommand')->[4],
        $xdnd, 'TixGrid constructor xdndcommand row current' );
    is ( $grid->configure ('-xdndexport')->[4], 1, 'TixGrid constructor xdndexport row current' );
    is ( $grid->configure ('-bd')->[0], '-borderwidth', 'TixGrid constructor bd canonical query' );
    is ( $grid->configure ('-bd')->[4], 4, 'TixGrid constructor bd canonical current' );

    my $rows = $grid->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TixGrid constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TixGrid constructor option names are unique' );

    my $map = row_map ($grid);
    is ( $map->{'-selectunit'}->[4], 'column',  'TixGrid constructor list selectunit current' );
    is ( $map->{'-foreground'}->[4], '#303030', 'TixGrid constructor list foreground current' );
    is ( $map->{'-background'}->[4], '#404040', 'TixGrid constructor list background current' );
    is ( $map->{'-width'}->[4],      30,        'TixGrid constructor list width current' );
    is ( $map->{'-bd'}->[3],         2,         'TixGrid constructor list bd default stays' );
    is ( $map->{'-bd'}->[4],         4,         'TixGrid constructor list bd current' );
    is ( $map->{'-bg'}->[4],         '#404040', 'TixGrid constructor list bg current' );
    is ( $map->{'-fg'}->[4],         '#303030', 'TixGrid constructor list fg current' );

    my $browse2  = sub { return };
    my $command2 = sub { return };
    my $format2  = sub { return };
    my $size2    = sub { return };
    my $notify2  = sub { return 1 };
    my $done2    = sub { return };
    my $start2   = sub { return };
    my $xscroll2 = sub { return };
    my $yscroll2 = sub { return };
    my $drag3    = sub { return };
    my $drop3    = sub { return };
    my $xdnd2    = sub { return };

    $grid->configure (
        -selectunit          => 'row',
        -selectmode          => 'multiple',
        -selectbackground    => '#111111',
        -selectforeground    => '#222222',
        -selectborderwidth   => 3,
        -state               => 'normal',
        -font                => 'Helvetica 14',
        -foreground          => '#333333',
        -background          => '#444444',
        -height              => 7,
        -width               => 28,
        -leftmargin          => 1,
        -topmargin           => 2,
        -browsecmd           => $browse2,
        -command             => $command2,
        -formatcmd           => $format2,
        -sizecmd             => $size2,
        -editnotifycmd       => $notify2,
        -editdonecmd         => $done2,
        -editstartcmd        => $start2,
        -itemtype            => 'text',
        -floatingcols        => 1,
        -floatingrows        => 2,
        -borderwidth         => 3,
        -relief              => 'groove',
        -padx                => 4,
        -pady                => 5,
        -highlightthickness  => 1,
        -highlightbackground => '#555555',
        -highlightcolor      => '#666666',
        -takefocus           => 1,
        -cursor              => 'watch',
        -xscrollcommand      => $xscroll2,
        -yscrollcommand      => $yscroll2,
        -gridded             => 1,
        -bordercolor         => '#777777',
        -dragcmd             => $drag3,
        -dropcmd             => $drop3,
        -editclass           => 'Entry',
        -xdndcommand         => $xdnd2,
        -xdndexport          => 0,
    );
    is ( $grid->cget ('-selectunit'),          'row',      'TixGrid configure selectunit' );
    is ( $grid->cget ('-selectmode'),          'multiple', 'TixGrid configure selectmode' );
    is ( $grid->cget ('-selectbackground'),    '#111111',  'TixGrid configure selectbackground' );
    is ( $grid->cget ('-selectforeground'),    '#222222',  'TixGrid configure selectforeground' );
    is ( $grid->cget ('-selectborderwidth'),   3,          'TixGrid configure selectborderwidth' );
    is ( $grid->cget ('-state'),               'normal',   'TixGrid configure state' );
    is ( $grid->cget ('-font')->Name,          'Helvetica 14', 'TixGrid configure font name' );
    is ( $grid->cget ('-foreground'),          '#333333',      'TixGrid configure foreground' );
    is ( $grid->cget ('-background'),          '#444444',      'TixGrid configure background' );
    is ( $grid->cget ('-height'),              7,              'TixGrid configure height' );
    is ( $grid->cget ('-width'),               28,             'TixGrid configure width' );
    is ( $grid->cget ('-leftmargin'),          1,              'TixGrid configure leftmargin' );
    is ( $grid->cget ('-topmargin'),           2,              'TixGrid configure topmargin' );
    is ( $grid->cget ('-browsecmd'),           $browse2,       'TixGrid configure browsecmd' );
    is ( $grid->cget ('-command'),             $command2,      'TixGrid configure command' );
    is ( $grid->cget ('-formatcmd'),           $format2,       'TixGrid configure formatcmd' );
    is ( $grid->cget ('-sizecmd'),             $size2,         'TixGrid configure sizecmd' );
    is ( $grid->cget ('-editnotifycmd'),       $notify2,       'TixGrid configure editnotifycmd' );
    is ( $grid->cget ('-editdonecmd'),         $done2,         'TixGrid configure editdonecmd' );
    is ( $grid->cget ('-editstartcmd'),        $start2,        'TixGrid configure editstartcmd' );
    is ( $grid->cget ('-itemtype'),            'text',         'TixGrid configure itemtype' );
    is ( $grid->cget ('-floatingcols'),        1,              'TixGrid configure floatingcols' );
    is ( $grid->cget ('-floatingrows'),        2,              'TixGrid configure floatingrows' );
    is ( $grid->cget ('-borderwidth'),         3,              'TixGrid configure borderwidth' );
    is ( $grid->cget ('-relief'),              'groove',       'TixGrid configure relief' );
    is ( $grid->cget ('-padx'),                4,              'TixGrid configure padx' );
    is ( $grid->cget ('-pady'),                5,              'TixGrid configure pady' );
    is ( $grid->cget ('-highlightthickness'),  1,         'TixGrid configure highlightthickness' );
    is ( $grid->cget ('-highlightbackground'), '#555555', 'TixGrid configure highlightbackground' );
    is ( $grid->cget ('-highlightcolor'),      '#666666', 'TixGrid configure highlightcolor' );
    is ( $grid->cget ('-takefocus'),           1,         'TixGrid configure takefocus' );
    is ( $grid->cget ('-cursor'),              'watch',   'TixGrid configure cursor' );
    is ( $grid->cget ('-xscrollcommand'),      $xscroll2, 'TixGrid configure xscrollcommand' );
    is ( $grid->cget ('-yscrollcommand'),      $yscroll2, 'TixGrid configure yscrollcommand' );
    is ( $grid->cget ('-gridded'),             1,         'TixGrid configure gridded' );
    is ( $grid->cget ('-bordercolor'),         '#777777', 'TixGrid configure bordercolor' );
    is ( $grid->cget ('-dragcmd'),             $drag3,    'TixGrid configure dragcmd' );
    is ( $grid->cget ('-dropcmd'),             $drop3,    'TixGrid configure dropcmd' );
    is ( $grid->cget ('-editclass'),           'Entry',   'TixGrid configure editclass' );
    is ( $grid->cget ('-xdndcommand'),         $xdnd2,    'TixGrid configure xdndcommand' );
    is ( $grid->cget ('-xdndexport'),          0,         'TixGrid configure xdndexport' );

    my %configured = (
        '-selectunit'          => 'row',
        '-selectmode'          => 'multiple',
        '-selectbackground'    => '#111111',
        '-selectforeground'    => '#222222',
        '-selectborderwidth'   => 3,
        '-state'               => 'normal',
        '-foreground'          => '#333333',
        '-background'          => '#444444',
        '-height'              => 7,
        '-width'               => 28,
        '-leftmargin'          => 1,
        '-topmargin'           => 2,
        '-browsecmd'           => $browse2,
        '-command'             => $command2,
        '-formatcmd'           => $format2,
        '-sizecmd'             => $size2,
        '-editnotifycmd'       => $notify2,
        '-editdonecmd'         => $done2,
        '-itemtype'            => 'text',
        '-floatingcols'        => 1,
        '-floatingrows'        => 2,
        '-borderwidth'         => 3,
        '-relief'              => 'groove',
        '-padx'                => 4,
        '-pady'                => 5,
        '-highlightthickness'  => 1,
        '-highlightbackground' => '#555555',
        '-highlightcolor'      => '#666666',
        '-takefocus'           => 1,
        '-cursor'              => 'watch',
        '-xscrollcommand'      => $xscroll2,
        '-yscrollcommand'      => $yscroll2,
    );

    for my $spec (@tixgrid_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $grid->configure ($option);
        is ( $row->[0], $option,              "TixGrid configured row $option option" );
        is ( $row->[1], $db,                  "TixGrid configured row $option database" );
        is ( $row->[2], $class,               "TixGrid configured row $option class" );
        is ( $row->[3], $default,             "TixGrid configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "TixGrid configured row $option current" );
    }
    is ( $grid->configure ('-font')->[4]->Name,
        'Helvetica 14', 'TixGrid configured font row current object' );
    is ( $grid->configure ('-editstartcmd')->[4],
        $start2, 'TixGrid configured editstartcmd row current' );
    is ( $grid->configure ('-editclass')->[4], 'Entry',
        'TixGrid configured editclass row current' );
    is ( $grid->configure ('-gridded')->[4], 1, 'TixGrid configured gridded row current' );
    is ( $grid->configure ('-bordercolor')->[4],
        '#777777', 'TixGrid configured bordercolor row current' );
    is ( $grid->configure ('-dragcmd')->[4], $drag3, 'TixGrid configured dragcmd row current' );
    is ( $grid->configure ('-dropcmd')->[4], $drop3, 'TixGrid configured dropcmd row current' );
    is ( $grid->configure ('-xdndcommand')->[4],
        $xdnd2, 'TixGrid configured xdndcommand row current' );
    is ( $grid->configure ('-xdndexport')->[4], 0, 'TixGrid configured xdndexport row current' );

    $rows = $grid->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TixGrid configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TixGrid configured option names are unique' );

    $grid->destroy;
}

# 3. TixGrid alias configure, width/height updates, undef resets, and scrolling.
{
    my $grid = $mw->TixGrid ( -leftmargin => 0, -topmargin => 0 );
    $grid->pack;
    my $canvas = $grid->Subwidget ('canvas');
    $grid->configure ( -width => 320, -height => 140 );
    is ( $grid->cget ('-width'),            320, 'TixGrid configure width updates cget' );
    is ( $grid->cget ('-height'),           140, 'TixGrid configure height updates cget' );
    is ( $canvas->cget ('-width'),          320, 'TixGrid configure width reaches canvas' );
    is ( $canvas->cget ('-height'),         140, 'TixGrid configure height reaches canvas' );
    is ( $grid->configure ('-width')->[4],  320, 'TixGrid configure width row current' );
    is ( $grid->configure ('-height')->[4], 140, 'TixGrid configure height row current' );

    my $format = sub { return };
    $grid->configure (
        -bd     => 5,
        -bg     => '#505050',
        -fg     => '#606060',
        -format => $format,
        -cursor => undef,
    );
    is ( $grid->cget ('-borderwidth'), 5, 'TixGrid configure bd alias updates borderwidth' );
    is ( $grid->cget ('-bd'),          5, 'TixGrid configure bd alias cget' );
    is ( $grid->cget ('-background'),  '#505050', 'TixGrid configure bg alias updates background' );
    is ( $grid->cget ('-bg'),          '#505050', 'TixGrid configure bg alias cget' );
    is ( $grid->cget ('-foreground'),  '#606060', 'TixGrid configure fg alias updates foreground' );
    is ( $grid->cget ('-fg'),          '#606060', 'TixGrid configure fg alias cget' );
    is ( $grid->cget ('-formatcmd'), $format, 'TixGrid configure format alias updates formatcmd' );
    is ( $grid->cget ('-format'),    $format, 'TixGrid configure format alias cget' );
    is ( $grid->cget ('-cursor'),    undef,   'TixGrid configure cursor undef resets' );
    is ( $canvas->cget ('-background'), '#505050', 'TixGrid configure bg alias reaches canvas' );

    $grid->configure ( -font => undef );
    is ( $grid->cget ('-font'),           undef, 'TixGrid configure font undef resets' );
    is ( $grid->configure ('-font')->[4], undef, 'TixGrid configure font undef row current' );
    $grid->configure ( -xscrollcommand => undef, -yscrollcommand => undef );
    is ( $grid->cget ('-xscrollcommand'), undef, 'TixGrid configure xscrollcommand undef resets' );
    is ( $grid->cget ('-yscrollcommand'), undef, 'TixGrid configure yscrollcommand undef resets' );

    my $rows = $grid->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TixGrid alias-configured rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TixGrid alias-configured option names are unique' );
    my $map = row_map ($grid);
    is ( $map->{'-bd'}->[4], 5,         'TixGrid alias-configured list bd current' );
    is ( $map->{'-bg'}->[4], '#505050', 'TixGrid alias-configured list bg current' );
    is ( $map->{'-fg'}->[4], '#606060', 'TixGrid alias-configured list fg current' );
    $grid->destroy;

    my ( @x_hits, @y_hits );
    my $scroll_grid = $mw->TixGrid (
        -width          => 100,
        -height         => 60,
        -leftmargin     => 0,
        -topmargin      => 0,
        -xscrollcommand => sub { push @x_hits, [@_] },
        -yscrollcommand => sub { push @y_hits, [@_] },
    );
    $scroll_grid->pack;
    $scroll_grid->set ( $_, $_, -text => "cell$_" ) for 0 .. 19;
    $mw->update;
    cmp_ok ( scalar(@x_hits), '>', 0, 'TixGrid xscrollcommand invoked on update' );
    cmp_ok ( scalar(@y_hits), '>', 0, 'TixGrid yscrollcommand invoked on update' );
    $scroll_grid->xview ( 'moveto', 0.5 );
    $scroll_grid->yview ( 'moveto', 0.5 );
    $mw->update;
    my $x_last = $x_hits[-1];
    my $y_last = $y_hits[-1];
    isa_ok ( $x_last->[0], 'Tk86::TixGrid', 'TixGrid xscrollcommand receives widget first' );
    isa_ok ( $y_last->[0], 'Tk86::TixGrid', 'TixGrid yscrollcommand receives widget first' );
    is     ( scalar( @{$x_last} ), 3, 'TixGrid xscrollcommand receives two fractions' );
    is     ( scalar( @{$y_last} ), 3, 'TixGrid yscrollcommand receives two fractions' );
    cmp_ok ( $x_last->[1], '>=', 0, 'TixGrid xscrollcommand first fraction is non-negative' );
    cmp_ok ( $x_last->[2], '<=', 1, 'TixGrid xscrollcommand second fraction is at most one' );
    cmp_ok ( $y_last->[1], '>=', 0, 'TixGrid yscrollcommand first fraction is non-negative' );
    cmp_ok ( $y_last->[2], '<=', 1, 'TixGrid yscrollcommand second fraction is at most one' );
    $scroll_grid->destroy;
}

$mw->destroy;
done_testing ();
