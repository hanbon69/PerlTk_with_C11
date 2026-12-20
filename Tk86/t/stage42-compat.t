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

my @tlist_meta = (
    [ '-selectmode',        'selectMode',        'SelectMode',    'browse',   'browse' ],
    [ '-selectbackground',  'selectBackground',  'Foreground',    '#ececec',  '#ececec' ],
    [ '-selectforeground',  'selectForeground',  'Background',    'Black',    'Black' ],
    [ '-foreground',        'foreground',        'Foreground',    'Black',    'Black' ],
    [ '-height',            'height',            'Height',        10,         10 ],
    [ '-width',             'width',             'Width',         20,         20 ],
    [ '-itemtype',          'itemType',          'ItemType',      'text',     'text' ],
    [ '-separator',         'separator',         'Separator',     '.',        '.' ],
    [ '-indent',            'indent',            'Indent',        2,          2 ],
    [ '-indicator',         'indicator',         'Indicator',     1,          1 ],
    [ '-browsecmd',         'browseCmd',         'BrowseCmd',     '',         undef ],
    [ '-command',           'command',           'Command',       '',         undef ],
    [ '-orient',            'orient',            'Orient',        'vertical', 'vertical' ],
    [ '-state',             undef,               undef,           'normal',   'normal' ],
    [ '-selectborderwidth', 'selectBorderWidth', 'BorderWidth',   1,          1 ],
    [ '-padx',              'padX',              'Pad',           2,          2 ],
    [ '-pady',              'padY',              'Pad',           2,          2 ],
    [ '-sizecmd',           'sizeCmd',           'SizeCmd',       '',         undef ],
    [ '-data',              'data',              'Data',          undef,      undef ],
    [ '-xscrollcommand',    'xScrollCommand',    'ScrollCommand', '',         undef ],
    [ '-yscrollcommand',    'yScrollCommand',    'ScrollCommand', '',         undef ],
);

# 1. TList text mode Tk 8.4 defaults and option metadata.
{
    my $list = $mw->TList;
    isa_ok ( $list, 'Tk86::TList' );
    is     ( $list->cget ('-selectmode'),        'browse',     'TList selectmode default' );
    is     ( $list->cget ('-selectbackground'),  '#ececec',    'TList selectbackground default' );
    is     ( $list->cget ('-selectforeground'),  'Black',      'TList selectforeground default' );
    is     ( $list->cget ('-foreground'),        'Black',      'TList foreground default' );
    is     ( $list->cget ('-height'),            10,           'TList height default' );
    is     ( $list->cget ('-width'),             20,           'TList width default' );
    is     ( $list->cget ('-itemtype'),          'text',       'TList itemtype default' );
    is     ( $list->cget ('-separator'),         '.',          'TList separator default' );
    is     ( $list->cget ('-indent'),            2,            'TList indent default' );
    is     ( $list->cget ('-indicator'),         1,            'TList indicator default' );
    is     ( $list->cget ('-orient'),            'vertical',   'TList orient default' );
    is     ( $list->cget ('-state'),             'normal',     'TList state default' );
    is     ( $list->cget ('-selectborderwidth'), 1,            'TList selectborderwidth default' );
    is     ( $list->cget ('-padx'),              2,            'TList padx default' );
    is     ( $list->cget ('-pady'),              2,            'TList pady default' );
    is     ( $list->cget ('-data'),              undef,        'TList data default' );
    is     ( $list->cget ('-xscrollcommand'),    undef,        'TList xscrollcommand default' );
    is     ( $list->cget ('-yscrollcommand'),    undef,        'TList yscrollcommand default' );
    is     ( ref( $list->cget ('-font') ),       'Tk86::Font', 'TList font default object' );

    for my $spec (@tlist_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $list->configure ($option);
        is ( $row->[0], $option,  "TList $option row option" );
        is ( $row->[1], $db,      "TList $option database name" );
        is ( $row->[2], $class,   "TList $option class name" );
        is ( $row->[3], $default, "TList $option row default" );
        is ( $row->[4], $current, "TList $option row current" );
    }

    my $font_row = $list->configure ('-font');
    is ( $font_row->[0],        '-font',      'TList font row option' );
    is ( $font_row->[1],        'font',       'TList font row database' );
    is ( $font_row->[2],        'Font',       'TList font row class' );
    is ( $font_row->[3],        undef,        'TList font row default' );
    is ( ref( $font_row->[4] ), 'Tk86::Font', 'TList font row current object' );

    my $rows = $list->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TList configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TList configure option names are unique' );

    my $map = row_map ($list);
    for my $spec (@tlist_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "TList configure exposes $option" );
        is ( row_count ( $list, $option ), 1, "TList configure lists $option once" );
    }
    for my $option (qw(-font -dragcmd -dragcommand -dropcmd -dropcommand -xdndcommand -xdndexport))
    {
        ok ( exists $map->{$option}, "TList configure exposes extension $option" );
        is ( row_count ( $list, $option ), 1, "TList configure lists extension $option once" );
    }
    is ( $map->{'-selectmode'}->[1], 'selectMode', 'TList configure list selectmode database' );
    is ( $map->{'-selectmode'}->[2], 'SelectMode', 'TList configure list selectmode class' );
    is ( $map->{'-selectbackground'}->[2],
        'Foreground', 'TList configure list selectbackground class' );
    is ( $map->{'-selectforeground'}->[2],
        'Background', 'TList configure list selectforeground class' );
    is ( $map->{'-state'}->[1],  undef,      'TList configure list state database' );
    is ( $map->{'-orient'}->[3], 'vertical', 'TList configure list orient default' );
    is ( $map->{'-data'}->[1],   'data',     'TList configure list data database' );
    is ( $map->{'-xscrollcommand'}->[1],
        'xScrollCommand', 'TList configure list xscrollcommand database' );
    is ( $map->{'-yscrollcommand'}->[2],
        'ScrollCommand', 'TList configure list yscrollcommand class' );
    $list->destroy;
}

# 2. TList image mode Tk 8.4 defaults and metadata.
{
    my $list = $mw->TList ( -itemtype => 'imagetext' );
    isa_ok ( $list, 'Tk86::TList' );
    is     ( $list->cget ('-itemtype'),   'imagetext', 'TList image mode itemtype' );
    is     ( $list->cget ('-selectmode'), 'browse',    'TList image mode selectmode default' );
    is     ( $list->cget ('-selectbackground'), '#ececec',
        'TList image mode selectbackground default' );
    is ( $list->cget ('-selectforeground'),  'Black', 'TList image mode selectforeground default' );
    is ( $list->cget ('-foreground'),        'Black', 'TList image mode foreground default' );
    is ( $list->cget ('-height'),            10,      'TList image mode height default' );
    is ( $list->cget ('-width'),             20,      'TList image mode width default' );
    is ( $list->cget ('-selectborderwidth'), 1, 'TList image mode selectborderwidth default' );
    is ( $list->cget ('-padx'),              2, 'TList image mode padx default' );
    is ( $list->cget ('-pady'),              2, 'TList image mode pady default' );

    my $item_row = $list->configure ('-itemtype');
    is ( $item_row->[0], '-itemtype', 'TList image mode itemtype row option' );
    is ( $item_row->[1], 'itemType',  'TList image mode itemtype row database' );
    is ( $item_row->[2], 'ItemType',  'TList image mode itemtype row class' );
    is ( $item_row->[3], 'text',      'TList image mode itemtype row default' );
    is ( $item_row->[4], 'imagetext', 'TList image mode itemtype row current' );

    my $rows = $list->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TList image mode rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TList image mode option names are unique' );
    my $map = row_map ($list);
    for my $spec (@tlist_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "TList image mode configure exposes $option" );
        is ( row_count ( $list, $option ), 1, "TList image mode configure lists $option once" );
    }
    my $hlist = $list->Subwidget ('hlist');
    is ( $hlist->cget ('-selectbackground'),
        '#ececec', 'TList image mode selectbackground reaches HList' );
    is ( $hlist->cget ('-selectforeground'),
        'Black', 'TList image mode selectforeground reaches HList' );
    is ( $hlist->cget ('-selectborderwidth'),
        1, 'TList image mode selectborderwidth reaches HList' );
    is ( $hlist->cget ('-padx'), 2, 'TList image mode padx reaches HList' );
    is ( $hlist->cget ('-pady'), 2, 'TList image mode pady reaches HList' );
    $list->destroy;
}

# 3. TList text mode constructor and configure metadata updates.
{
    my $browse  = sub { return };
    my $command = sub { return };
    my $drag    = sub { return };
    my $drop    = sub { return };
    my $sizecmd = sub { return };
    my $xscroll = sub { return };
    my $yscroll = sub { return };
    my $xdnd    = sub { return };
    my $list    = $mw->TList (
        -selectmode        => 'extended',
        -selectbackground  => '#101010',
        -selectforeground  => '#202020',
        -font              => 'TkFixedFont',
        -foreground        => '#303030',
        -height            => 5,
        -width             => 30,
        -itemtype          => 'text',
        -separator         => ':',
        -indent            => 4,
        -indicator         => 0,
        -browsecmd         => $browse,
        -command           => $command,
        -dragcmd           => $drag,
        -dropcmd           => $drop,
        -orient            => 'horizontal',
        -state             => 'disabled',
        -selectborderwidth => 2,
        -padx              => 3,
        -pady              => 4,
        -sizecmd           => $sizecmd,
        -data              => 'payload',
        -xscrollcommand    => $xscroll,
        -yscrollcommand    => $yscroll,
        -xdndcommand       => $xdnd,
        -xdndexport        => 1,
    );
    is ( $list->cget ('-selectmode'),        'extended',    'TList constructor selectmode' );
    is ( $list->cget ('-selectbackground'),  '#101010',     'TList constructor selectbackground' );
    is ( $list->cget ('-selectforeground'),  '#202020',     'TList constructor selectforeground' );
    is ( $list->cget ('-font'),              'TkFixedFont', 'TList constructor font' );
    is ( $list->cget ('-foreground'),        '#303030',     'TList constructor foreground' );
    is ( $list->cget ('-height'),            5,             'TList constructor height' );
    is ( $list->cget ('-width'),             30,            'TList constructor width' );
    is ( $list->cget ('-itemtype'),          'text',        'TList constructor itemtype' );
    is ( $list->cget ('-separator'),         ':',           'TList constructor separator' );
    is ( $list->cget ('-indent'),            4,             'TList constructor indent' );
    is ( $list->cget ('-indicator'),         0,             'TList constructor indicator' );
    is ( $list->cget ('-browsecmd'),         $browse,       'TList constructor browsecmd' );
    is ( $list->cget ('-command'),           $command,      'TList constructor command' );
    is ( $list->cget ('-dragcmd'),           $drag,         'TList constructor dragcmd' );
    is ( $list->cget ('-dropcmd'),           $drop,         'TList constructor dropcmd' );
    is ( $list->cget ('-orient'),            'horizontal',  'TList constructor orient' );
    is ( $list->cget ('-state'),             'disabled',    'TList constructor state' );
    is ( $list->cget ('-selectborderwidth'), 2,             'TList constructor selectborderwidth' );
    is ( $list->cget ('-padx'),              3,             'TList constructor padx' );
    is ( $list->cget ('-pady'),              4,             'TList constructor pady' );
    is ( $list->cget ('-sizecmd'),           $sizecmd,      'TList constructor sizecmd' );
    is ( $list->cget ('-data'),              'payload',     'TList constructor data' );
    is ( $list->cget ('-xscrollcommand'),    $xscroll,      'TList constructor xscrollcommand' );
    is ( $list->cget ('-yscrollcommand'),    $yscroll,      'TList constructor yscrollcommand' );
    is ( $list->cget ('-xdndcommand'),       $xdnd,         'TList constructor xdndcommand' );
    is ( $list->cget ('-xdndexport'),        1,             'TList constructor xdndexport' );

    my %expected = (
        '-selectmode'        => 'extended',
        '-selectbackground'  => '#101010',
        '-selectforeground'  => '#202020',
        '-foreground'        => '#303030',
        '-height'            => 5,
        '-width'             => 30,
        '-itemtype'          => 'text',
        '-separator'         => ':',
        '-indent'            => 4,
        '-indicator'         => 0,
        '-browsecmd'         => $browse,
        '-command'           => $command,
        '-orient'            => 'horizontal',
        '-state'             => 'disabled',
        '-selectborderwidth' => 2,
        '-padx'              => 3,
        '-pady'              => 4,
        '-sizecmd'           => $sizecmd,
        '-data'              => 'payload',
        '-xscrollcommand'    => $xscroll,
        '-yscrollcommand'    => $yscroll,
    );

    for my $spec (@tlist_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $list->configure ($option);
        is ( $row->[0], $option,            "TList constructor row $option option" );
        is ( $row->[1], $db,                "TList constructor row $option database" );
        is ( $row->[2], $class,             "TList constructor row $option class" );
        is ( $row->[3], $default,           "TList constructor row $option default" );
        is ( $row->[4], $expected{$option}, "TList constructor row $option current" );
    }
    is ( $list->configure ('-font')->[4], 'TkFixedFont', 'TList constructor font row current' );

    my $rows = $list->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TList constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TList constructor option names are unique' );
    my $map = row_map ($list);
    is ( $map->{'-selectmode'}->[4], 'extended', 'TList constructor list selectmode current' );
    is ( $map->{'-selectbackground'}->[4],
        '#101010', 'TList constructor list selectbackground current' );
    is ( $map->{'-data'}->[4],   'payload',    'TList constructor list data current' );
    is ( $map->{'-orient'}->[4], 'horizontal', 'TList constructor list orient current' );
    is ( $map->{'-state'}->[4],  'disabled',   'TList constructor list state current' );

    my $browse2  = sub { return };
    my $command2 = sub { return };
    my $drag2    = sub { return };
    my $drop2    = sub { return };
    my $sizecmd2 = sub { return };
    my $xscroll2 = sub { return };
    my $yscroll2 = sub { return };
    my $xdnd2    = sub { return };
    $list->configure (
        -selectmode        => 'browse',
        -selectbackground  => '#404040',
        -selectforeground  => '#505050',
        -font              => 'TkFixedFont',
        -foreground        => '#606060',
        -height            => 8,
        -width             => 40,
        -itemtype          => 'text',
        -separator         => '.',
        -indent            => 6,
        -indicator         => 1,
        -browsecmd         => $browse2,
        -command           => $command2,
        -dragcmd           => $drag2,
        -dropcmd           => $drop2,
        -orient            => 'vertical',
        -state             => 'normal',
        -selectborderwidth => 3,
        -padx              => 4,
        -pady              => 5,
        -sizecmd           => $sizecmd2,
        -data              => 'changed',
        -xscrollcommand    => $xscroll2,
        -yscrollcommand    => $yscroll2,
        -xdndcommand       => $xdnd2,
        -xdndexport        => 0,
    );
    is ( $list->cget ('-selectmode'),        'browse',      'TList configure selectmode' );
    is ( $list->cget ('-selectbackground'),  '#404040',     'TList configure selectbackground' );
    is ( $list->cget ('-selectforeground'),  '#505050',     'TList configure selectforeground' );
    is ( $list->cget ('-font'),              'TkFixedFont', 'TList configure font' );
    is ( $list->cget ('-foreground'),        '#606060',     'TList configure foreground' );
    is ( $list->cget ('-height'),            8,             'TList configure height' );
    is ( $list->cget ('-width'),             40,            'TList configure width' );
    is ( $list->cget ('-itemtype'),          'text',        'TList configure itemtype' );
    is ( $list->cget ('-separator'),         '.',           'TList configure separator' );
    is ( $list->cget ('-indent'),            6,             'TList configure indent' );
    is ( $list->cget ('-indicator'),         1,             'TList configure indicator' );
    is ( $list->cget ('-browsecmd'),         $browse2,      'TList configure browsecmd' );
    is ( $list->cget ('-command'),           $command2,     'TList configure command' );
    is ( $list->cget ('-dragcmd'),           $drag2,        'TList configure dragcmd' );
    is ( $list->cget ('-dropcmd'),           $drop2,        'TList configure dropcmd' );
    is ( $list->cget ('-orient'),            'vertical',    'TList configure orient' );
    is ( $list->cget ('-state'),             'normal',      'TList configure state' );
    is ( $list->cget ('-selectborderwidth'), 3,             'TList configure selectborderwidth' );
    is ( $list->cget ('-padx'),              4,             'TList configure padx' );
    is ( $list->cget ('-pady'),              5,             'TList configure pady' );
    is ( $list->cget ('-sizecmd'),           $sizecmd2,     'TList configure sizecmd' );
    is ( $list->cget ('-data'),              'changed',     'TList configure data' );
    is ( $list->cget ('-xscrollcommand'),    $xscroll2,     'TList configure xscrollcommand' );
    is ( $list->cget ('-yscrollcommand'),    $yscroll2,     'TList configure yscrollcommand' );
    is ( $list->cget ('-xdndcommand'),       $xdnd2,        'TList configure xdndcommand' );
    is ( $list->cget ('-xdndexport'),        0,             'TList configure xdndexport' );

    my %configured = (
        '-selectmode'        => 'browse',
        '-selectbackground'  => '#404040',
        '-selectforeground'  => '#505050',
        '-foreground'        => '#606060',
        '-height'            => 8,
        '-width'             => 40,
        '-itemtype'          => 'text',
        '-separator'         => '.',
        '-indent'            => 6,
        '-indicator'         => 1,
        '-browsecmd'         => $browse2,
        '-command'           => $command2,
        '-orient'            => 'vertical',
        '-state'             => 'normal',
        '-selectborderwidth' => 3,
        '-padx'              => 4,
        '-pady'              => 5,
        '-sizecmd'           => $sizecmd2,
        '-data'              => 'changed',
        '-xscrollcommand'    => $xscroll2,
        '-yscrollcommand'    => $yscroll2,
    );

    for my $spec (@tlist_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $list->configure ($option);
        is ( $row->[0], $option,              "TList configured row $option option" );
        is ( $row->[1], $db,                  "TList configured row $option database" );
        is ( $row->[2], $class,               "TList configured row $option class" );
        is ( $row->[3], $default,             "TList configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "TList configured row $option current" );
    }
    is ( $list->configure ('-font')->[4], 'TkFixedFont', 'TList configured font row current' );

    $rows = $list->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TList configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TList configured option names are unique' );
    $map = row_map ($list);
    is ( $map->{'-selectmode'}->[4], 'browse', 'TList configured list selectmode current' );
    is ( $map->{'-selectbackground'}->[4],
        '#404040', 'TList configured list selectbackground current' );
    is ( $map->{'-data'}->[4],   'changed',  'TList configured list data current' );
    is ( $map->{'-orient'}->[4], 'vertical', 'TList configured list orient current' );
    is ( $map->{'-state'}->[4],  'normal',   'TList configured list state current' );
    $list->destroy;
}

$mw->destroy;
done_testing ();
