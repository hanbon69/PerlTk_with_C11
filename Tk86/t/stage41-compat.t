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

my @hlist_meta = (
    [ '-separator',         'separator',         'Separator',       '.',       '.' ],
    [ '-indent',            'indent',            'Indent',          10,        10 ],
    [ '-indicator',         'indicator',         'Indicator',       0,         0 ],
    [ '-selectmode',        'selectMode',        'SelectMode',      'browse',  'browse' ],
    [ '-selectbackground',  'selectBackground',  'Foreground',      '#ececec', '#ececec' ],
    [ '-selectforeground',  'selectForeground',  'Background',      'Black',   'Black' ],
    [ '-header',            'header',            'Header',          0,         0 ],
    [ '-itemtype',          'itemType',          'ItemType',        'text',    'text' ],
    [ '-width',             'width',             'Width',           20,        20 ],
    [ '-height',            'height',            'Height',          10,        10 ],
    [ '-columns',           'columns',           'Columns',         1,         1 ],
    [ '-browsecmd',         'browseCmd',         'BrowseCmd',       '',        undef ],
    [ '-command',           'command',           'Command',         '',        undef ],
    [ '-dragcmd',           'dragCmd',           'DragCmd',         '',        undef ],
    [ '-dropcmd',           'dropCmd',           'DropCmd',         '',        undef ],
    [ '-drawbranch',        'drawBranch',        'DrawBranch',      'true',    1 ],
    [ '-gap',               'gap',               'Gap',             5,         5 ],
    [ '-padx',              'padX',              'Pad',             2,         2 ],
    [ '-pady',              'padY',              'Pad',             2,         2 ],
    [ '-selectborderwidth', 'selectBorderWidth', 'BorderWidth',     1,         1 ],
    [ '-sizecmd',           'sizeCmd',           'SizeCmd',         '',        undef ],
    [ '-wideselection',     'wideSelection',     'WideSelection',   'true',    1 ],
    [ '-indicatorcmd',      'indicatorCmd',      'IndicatorCmd',    '',        undef ],
    [ '-exportselection',   'exportSelection',   'ExportSelection', 0,         0 ],
    [ '-foreground',        'foreground',        'Foreground',      'Black',   'Black' ],
    [ '-xscrollcommand',    'xScrollCommand',    'ScrollCommand',   '',        undef ],
    [ '-yscrollcommand',    'yScrollCommand',    'ScrollCommand',   '',        undef ],
    [ '-ignoreinvoke',      'ignoreInvoke',      'IgnoreInvoke',    0,         0 ],
    [ '-opencmd',           'openCmd',           'OpenCmd',         undef,     undef ],
    [ '-closecmd',          'closeCmd',          'CloseCmd',        undef,     undef ],
);

# 1. HList Tk 8.4 defaults and option metadata.
{
    my $hlist = $mw->HList;
    isa_ok ( $hlist, 'Tk86::HList' );
    is     ( $hlist->cget ('-separator'),         '.',       'HList separator default' );
    is     ( $hlist->cget ('-indent'),            10,        'HList indent default' );
    is     ( $hlist->cget ('-indicator'),         0,         'HList indicator default' );
    is     ( $hlist->cget ('-selectmode'),        'browse',  'HList selectmode default' );
    is     ( $hlist->cget ('-selectbackground'),  '#ececec', 'HList selectbackground default' );
    is     ( $hlist->cget ('-selectforeground'),  'Black',   'HList selectforeground default' );
    is     ( $hlist->cget ('-header'),            0,         'HList header default' );
    is     ( $hlist->cget ('-itemtype'),          'text',    'HList itemtype default' );
    is     ( $hlist->cget ('-width'),             20,        'HList width default' );
    is     ( $hlist->cget ('-height'),            10,        'HList height default' );
    is     ( $hlist->cget ('-columns'),           1,         'HList columns default' );
    is     ( $hlist->cget ('-drawbranch'),        1,         'HList drawbranch default' );
    is     ( $hlist->cget ('-gap'),               5,         'HList gap default' );
    is     ( $hlist->cget ('-padx'),              2,         'HList padx default' );
    is     ( $hlist->cget ('-pady'),              2,         'HList pady default' );
    is     ( $hlist->cget ('-selectborderwidth'), 1,         'HList selectborderwidth default' );
    is     ( $hlist->cget ('-wideselection'),     1,         'HList wideselection default' );
    is     ( $hlist->cget ('-exportselection'),   0,         'HList exportselection default' );
    is     ( $hlist->cget ('-foreground'),        'Black',   'HList foreground default' );
    is     ( $hlist->cget ('-ignoreinvoke'),      0,         'HList ignoreinvoke default' );

    for my $spec (@hlist_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $hlist->configure ($option);
        is ( $row->[0], $option,  "HList $option row option" );
        is ( $row->[1], $db,      "HList $option database name" );
        is ( $row->[2], $class,   "HList $option class name" );
        is ( $row->[3], $default, "HList $option row default" );
        is ( $row->[4], $current, "HList $option row current" );
    }

    my $rows = $hlist->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'HList configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'HList configure option names are unique' );

    my $map = row_map ($hlist);
    for my $spec (@hlist_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "HList configure exposes $option" );
        is ( row_count ( $hlist, $option ), 1, "HList configure lists $option once" );
    }
    for my $option (qw(-dragcommand -dropcommand -deselect -draws -xdndcommand -xdndexport -font)) {
        ok ( exists $map->{$option}, "HList configure exposes extension $option" );
        is ( row_count ( $hlist, $option ), 1, "HList configure lists extension $option once" );
    }
    is ( $map->{'-indent'}->[1],    'indent', 'HList configure list indent database' );
    is ( $map->{'-indicator'}->[3], 0,        'HList configure list indicator default' );
    is ( $map->{'-selectbackground'}->[2],
        'Foreground', 'HList configure list selectbackground class' );
    is ( $map->{'-drawbranch'}->[3],    'true', 'HList configure list drawbranch default' );
    is ( $map->{'-wideselection'}->[3], 'true', 'HList configure list wideselection default' );
    is ( $map->{'-ignoreinvoke'}->[1],
        'ignoreInvoke', 'HList configure list ignoreinvoke database' );
    is ( $map->{'-opencmd'}->[1],  'openCmd',  'HList configure list opencmd database' );
    is ( $map->{'-closecmd'}->[1], 'closeCmd', 'HList configure list closecmd database' );
    $hlist->destroy;
}

# 2. HList constructor and configure metadata updates.
{
    my $browse    = sub { return };
    my $command   = sub { return };
    my $drag      = sub { return };
    my $drop      = sub { return };
    my $sizecmd   = sub { return };
    my $indicator = sub { return };
    my $xscroll   = sub { return };
    my $yscroll   = sub { return };
    my $open      = sub { return };
    my $close     = sub { return };
    my $hlist     = $mw->HList (
        -separator         => ':',
        -indent            => 15,
        -indicator         => 1,
        -selectmode        => 'extended',
        -selectbackground  => '#101010',
        -selectforeground  => '#202020',
        -header            => 1,
        -itemtype          => 'imagetext',
        -width             => 40,
        -height            => 20,
        -columns           => 2,
        -browsecmd         => $browse,
        -command           => $command,
        -dragcmd           => $drag,
        -dropcmd           => $drop,
        -drawbranch        => 0,
        -gap               => 3,
        -padx              => 4,
        -pady              => 5,
        -selectborderwidth => 2,
        -sizecmd           => $sizecmd,
        -wideselection     => 0,
        -indicatorcmd      => $indicator,
        -exportselection   => 1,
        -foreground        => '#303030',
        -xscrollcommand    => $xscroll,
        -yscrollcommand    => $yscroll,
        -ignoreinvoke      => 1,
        -opencmd           => $open,
        -closecmd          => $close,
    );
    is ( $hlist->cget ('-separator'),         ':',         'HList constructor separator' );
    is ( $hlist->cget ('-indent'),            15,          'HList constructor indent' );
    is ( $hlist->cget ('-indicator'),         1,           'HList constructor indicator' );
    is ( $hlist->cget ('-selectmode'),        'extended',  'HList constructor selectmode' );
    is ( $hlist->cget ('-selectbackground'),  '#101010',   'HList constructor selectbackground' );
    is ( $hlist->cget ('-selectforeground'),  '#202020',   'HList constructor selectforeground' );
    is ( $hlist->cget ('-header'),            1,           'HList constructor header' );
    is ( $hlist->cget ('-itemtype'),          'imagetext', 'HList constructor itemtype' );
    is ( $hlist->cget ('-width'),             40,          'HList constructor width' );
    is ( $hlist->cget ('-height'),            20,          'HList constructor height' );
    is ( $hlist->cget ('-columns'),           2,           'HList constructor columns' );
    is ( $hlist->cget ('-browsecmd'),         $browse,     'HList constructor browsecmd' );
    is ( $hlist->cget ('-command'),           $command,    'HList constructor command' );
    is ( $hlist->cget ('-dragcmd'),           $drag,       'HList constructor dragcmd' );
    is ( $hlist->cget ('-dropcmd'),           $drop,       'HList constructor dropcmd' );
    is ( $hlist->cget ('-drawbranch'),        0,           'HList constructor drawbranch' );
    is ( $hlist->cget ('-gap'),               3,           'HList constructor gap' );
    is ( $hlist->cget ('-padx'),              4,           'HList constructor padx' );
    is ( $hlist->cget ('-pady'),              5,           'HList constructor pady' );
    is ( $hlist->cget ('-selectborderwidth'), 2,           'HList constructor selectborderwidth' );
    is ( $hlist->cget ('-sizecmd'),           $sizecmd,    'HList constructor sizecmd' );
    is ( $hlist->cget ('-wideselection'),     0,           'HList constructor wideselection' );
    is ( $hlist->cget ('-indicatorcmd'),      $indicator,  'HList constructor indicatorcmd' );
    is ( $hlist->cget ('-exportselection'),   1,           'HList constructor exportselection' );
    is ( $hlist->cget ('-foreground'),        '#303030',   'HList constructor foreground' );
    is ( $hlist->cget ('-xscrollcommand'),    $xscroll,    'HList constructor xscrollcommand' );
    is ( $hlist->cget ('-yscrollcommand'),    $yscroll,    'HList constructor yscrollcommand' );
    is ( $hlist->cget ('-ignoreinvoke'),      1,           'HList constructor ignoreinvoke' );
    is ( $hlist->cget ('-opencmd'),           $open,       'HList constructor opencmd' );
    is ( $hlist->cget ('-closecmd'),          $close,      'HList constructor closecmd' );

    my %expected = (
        '-separator'         => ':',
        '-indent'            => 15,
        '-indicator'         => 1,
        '-selectmode'        => 'extended',
        '-selectbackground'  => '#101010',
        '-selectforeground'  => '#202020',
        '-header'            => 1,
        '-itemtype'          => 'imagetext',
        '-width'             => 40,
        '-height'            => 20,
        '-columns'           => 2,
        '-browsecmd'         => $browse,
        '-command'           => $command,
        '-dragcmd'           => $drag,
        '-dropcmd'           => $drop,
        '-drawbranch'        => 0,
        '-gap'               => 3,
        '-padx'              => 4,
        '-pady'              => 5,
        '-selectborderwidth' => 2,
        '-sizecmd'           => $sizecmd,
        '-wideselection'     => 0,
        '-indicatorcmd'      => $indicator,
        '-exportselection'   => 1,
        '-foreground'        => '#303030',
        '-xscrollcommand'    => $xscroll,
        '-yscrollcommand'    => $yscroll,
        '-ignoreinvoke'      => 1,
        '-opencmd'           => $open,
        '-closecmd'          => $close,
    );

    for my $spec (@hlist_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $hlist->configure ($option);
        is ( $row->[0], $option,            "HList constructor row $option option" );
        is ( $row->[1], $db,                "HList constructor row $option database" );
        is ( $row->[2], $class,             "HList constructor row $option class" );
        is ( $row->[3], $default,           "HList constructor row $option default" );
        is ( $row->[4], $expected{$option}, "HList constructor row $option current" );
    }

    my $rows = $hlist->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'HList constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'HList constructor option names are unique' );
    my $map = row_map ($hlist);
    is ( $map->{'-indent'}->[4],    15,  'HList constructor list indent current' );
    is ( $map->{'-indicator'}->[4], 1,   'HList constructor list indicator current' );
    is ( $map->{'-separator'}->[4], ':', 'HList constructor list separator current' );
    is ( $map->{'-width'}->[4],     40,  'HList constructor list width current' );

    my $browse2    = sub { return };
    my $command2   = sub { return };
    my $drag2      = sub { return };
    my $drop2      = sub { return };
    my $sizecmd2   = sub { return };
    my $indicator2 = sub { return };
    my $xscroll2   = sub { return };
    my $yscroll2   = sub { return };
    my $open2      = sub { return };
    my $close2     = sub { return };
    $hlist->configure (
        -separator         => '.',
        -indent            => 12,
        -indicator         => 0,
        -selectmode        => 'browse',
        -selectbackground  => '#404040',
        -selectforeground  => '#505050',
        -header            => 0,
        -itemtype          => 'text',
        -width             => 60,
        -height            => 30,
        -columns           => 1,
        -browsecmd         => $browse2,
        -command           => $command2,
        -dragcmd           => $drag2,
        -dropcmd           => $drop2,
        -drawbranch        => 1,
        -gap               => 7,
        -padx              => 8,
        -pady              => 9,
        -selectborderwidth => 3,
        -sizecmd           => $sizecmd2,
        -wideselection     => 1,
        -indicatorcmd      => $indicator2,
        -exportselection   => 0,
        -foreground        => '#606060',
        -xscrollcommand    => $xscroll2,
        -yscrollcommand    => $yscroll2,
        -ignoreinvoke      => 0,
        -opencmd           => $open2,
        -closecmd          => $close2,
    );
    is ( $hlist->cget ('-separator'),         '.',         'HList configure separator' );
    is ( $hlist->cget ('-indent'),            12,          'HList configure indent' );
    is ( $hlist->cget ('-indicator'),         0,           'HList configure indicator' );
    is ( $hlist->cget ('-selectmode'),        'browse',    'HList configure selectmode' );
    is ( $hlist->cget ('-selectbackground'),  '#404040',   'HList configure selectbackground' );
    is ( $hlist->cget ('-selectforeground'),  '#505050',   'HList configure selectforeground' );
    is ( $hlist->cget ('-header'),            0,           'HList configure header' );
    is ( $hlist->cget ('-itemtype'),          'text',      'HList configure itemtype' );
    is ( $hlist->cget ('-width'),             60,          'HList configure width' );
    is ( $hlist->cget ('-height'),            30,          'HList configure height' );
    is ( $hlist->cget ('-columns'),           1,           'HList configure columns' );
    is ( $hlist->cget ('-browsecmd'),         $browse2,    'HList configure browsecmd' );
    is ( $hlist->cget ('-command'),           $command2,   'HList configure command' );
    is ( $hlist->cget ('-dragcmd'),           $drag2,      'HList configure dragcmd' );
    is ( $hlist->cget ('-dropcmd'),           $drop2,      'HList configure dropcmd' );
    is ( $hlist->cget ('-drawbranch'),        1,           'HList configure drawbranch' );
    is ( $hlist->cget ('-gap'),               7,           'HList configure gap' );
    is ( $hlist->cget ('-padx'),              8,           'HList configure padx' );
    is ( $hlist->cget ('-pady'),              9,           'HList configure pady' );
    is ( $hlist->cget ('-selectborderwidth'), 3,           'HList configure selectborderwidth' );
    is ( $hlist->cget ('-sizecmd'),           $sizecmd2,   'HList configure sizecmd' );
    is ( $hlist->cget ('-wideselection'),     1,           'HList configure wideselection' );
    is ( $hlist->cget ('-indicatorcmd'),      $indicator2, 'HList configure indicatorcmd' );
    is ( $hlist->cget ('-exportselection'),   0,           'HList configure exportselection' );
    is ( $hlist->cget ('-foreground'),        '#606060',   'HList configure foreground' );
    is ( $hlist->cget ('-xscrollcommand'),    $xscroll2,   'HList configure xscrollcommand' );
    is ( $hlist->cget ('-yscrollcommand'),    $yscroll2,   'HList configure yscrollcommand' );
    is ( $hlist->cget ('-ignoreinvoke'),      0,           'HList configure ignoreinvoke' );
    is ( $hlist->cget ('-opencmd'),           $open2,      'HList configure opencmd' );
    is ( $hlist->cget ('-closecmd'),          $close2,     'HList configure closecmd' );

    my %configured = (
        '-separator'         => '.',
        '-indent'            => 12,
        '-indicator'         => 0,
        '-selectmode'        => 'browse',
        '-selectbackground'  => '#404040',
        '-selectforeground'  => '#505050',
        '-header'            => 0,
        '-itemtype'          => 'text',
        '-width'             => 60,
        '-height'            => 30,
        '-columns'           => 1,
        '-browsecmd'         => $browse2,
        '-command'           => $command2,
        '-dragcmd'           => $drag2,
        '-dropcmd'           => $drop2,
        '-drawbranch'        => 1,
        '-gap'               => 7,
        '-padx'              => 8,
        '-pady'              => 9,
        '-selectborderwidth' => 3,
        '-sizecmd'           => $sizecmd2,
        '-wideselection'     => 1,
        '-indicatorcmd'      => $indicator2,
        '-exportselection'   => 0,
        '-foreground'        => '#606060',
        '-xscrollcommand'    => $xscroll2,
        '-yscrollcommand'    => $yscroll2,
        '-ignoreinvoke'      => 0,
        '-opencmd'           => $open2,
        '-closecmd'          => $close2,
    );

    for my $spec (@hlist_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $hlist->configure ($option);
        is ( $row->[0], $option,              "HList configured row $option option" );
        is ( $row->[1], $db,                  "HList configured row $option database" );
        is ( $row->[2], $class,               "HList configured row $option class" );
        is ( $row->[3], $default,             "HList configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "HList configured row $option current" );
    }

    $rows = $hlist->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'HList configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'HList configured option names are unique' );
    $map = row_map ($hlist);
    is ( $map->{'-indent'}->[4],     12,        'HList configured list indent current' );
    is ( $map->{'-indicator'}->[4],  0,         'HList configured list indicator current' );
    is ( $map->{'-separator'}->[4],  '.',       'HList configured list separator current' );
    is ( $map->{'-width'}->[4],      60,        'HList configured list width current' );
    is ( $map->{'-foreground'}->[4], '#606060', 'HList configured list foreground current' );
    $hlist->destroy;
}

# 3. Tree retains Tk 8.4 Tree defaults inherited from HList options.
{
    my $tree = $mw->Tree;
    is ( $tree->cget ('-indicator'), 1,  'Tree retains indicator default over HList' );
    is ( $tree->cget ('-indent'),    20, 'Tree retains indent default over HList' );
    is ( $tree->cget ('-width'),     20, 'Tree width default over HList' );
    is ( $tree->cget ('-height'),    10, 'Tree height default over HList' );
    $tree->destroy;
}

$mw->destroy;
done_testing ();
