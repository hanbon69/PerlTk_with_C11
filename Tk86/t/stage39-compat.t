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

my @tree_meta = (
    [ '-ignoreinvoke', 'ignoreInvoke', 'IgnoreInvoke', 0,              0 ],
    [ '-opencmd',      'openCmd',      'OpenCmd',      'OpenCmd',      'OpenCmd' ],
    [ '-indicatorcmd', 'indicatorCmd', 'IndicatorCmd', 'IndicatorCmd', 'IndicatorCmd' ],
    [ '-closecmd',     'closeCmd',     'CloseCmd',     'CloseCmd',     'CloseCmd' ],
    [ '-indicator',    'indicator',    'Indicator',    1,              1 ],
    [ '-indent',       'indent',       'Indent',       20,             20 ],
    [ '-width',        'width',        'Width',        20,             20 ],
    [ '-height',       'height',       'Height',       10,             10 ],
    [ '-itemtype',     'itemtype',     'Itemtype',     'imagetext',    'imagetext' ],
    [ '-foreground',   undef,          undef,          undef,          'Black' ],
    [ '-separator',    'separator',    'Separator',    '.',            '.' ],
    [ '-browsecmd',    'browseCmd',    'BrowseCmd',    '',             undef ],
    [ '-command',      'command',      'Command',      '',             undef ],
    [ '-openwait',     'openwait',     'Openwait',     0,              0 ],
);

# 1. Tree Tk 8.4 defaults and option metadata.
{
    my $tree = $mw->Tree;
    isa_ok ( $tree, 'Tk86::Tree' );
    is     ( $tree->cget ('-ignoreinvoke'), 0,              'Tree ignoreinvoke default' );
    is     ( $tree->cget ('-opencmd'),      'OpenCmd',      'Tree opencmd default' );
    is     ( $tree->cget ('-indicatorcmd'), 'IndicatorCmd', 'Tree indicatorcmd default' );
    is     ( $tree->cget ('-closecmd'),     'CloseCmd',     'Tree closecmd default' );
    is     ( $tree->cget ('-indicator'),    1,              'Tree indicator default' );
    is     ( $tree->cget ('-indent'),       20,             'Tree indent default' );
    is     ( $tree->cget ('-width'),        20,             'Tree width default' );
    is     ( $tree->cget ('-height'),       10,             'Tree height default' );
    is     ( $tree->cget ('-itemtype'),     'imagetext',    'Tree itemtype default' );
    is     ( $tree->cget ('-foreground'),   'Black',        'Tree foreground default' );
    is     ( $tree->cget ('-separator'),    '.',            'Tree separator default' );
    is     ( $tree->cget ('-browsecmd'),    undef,          'Tree browsecmd default' );
    is     ( $tree->cget ('-command'),      undef,          'Tree command default' );
    is     ( $tree->cget ('-openwait'),     0,              'Tree openwait default' );

    for my $spec (@tree_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $tree->configure ($option);
        is ( $row->[0], $option,  "Tree $option row option" );
        is ( $row->[1], $db,      "Tree $option database name" );
        is ( $row->[2], $class,   "Tree $option class name" );
        is ( $row->[3], $default, "Tree $option row default" );
        is ( $row->[4], $current, "Tree $option row current" );
    }

    my $rows = $tree->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Tree configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Tree configure option names are unique' );

    my $map = row_map ($tree);
    for my $spec (@tree_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "Tree configure exposes $option" );
        is ( row_count ( $tree, $option ), 1, "Tree configure lists $option once" );
    }
    is ( $map->{'-opencmd'}->[1],      'openCmd',      'Tree configure list opencmd database' );
    is ( $map->{'-indicatorcmd'}->[2], 'IndicatorCmd', 'Tree configure list indicatorcmd class' );
    is ( $map->{'-width'}->[3],        20,             'Tree configure list width default' );
    is ( $map->{'-height'}->[4],       10,             'Tree configure list height current' );
    is ( $map->{'-itemtype'}->[3],     'imagetext',    'Tree configure list itemtype default' );
    is ( $map->{'-foreground'}->[1],   undef,          'Tree configure list foreground database' );
    is ( $map->{'-openwait'}->[4],     0,              'Tree configure list openwait current' );

    $tree->add     ( 'root',   -text => 'root' );
    $tree->add     ( 'root.a', -text => 'a' );
    $tree->setmode ( 'root', 'close' );
    is ( $tree->infoHidden ('root.a'), 0, 'Tree setmode leaves children visible' );
    $tree->close ('root');
    is ( $tree->getmode ('root'),      'open', 'Tree default closecmd sets reopenable mode' );
    is ( $tree->infoHidden ('root.a'), 1,      'Tree default closecmd hides children' );
    $tree->open ('root');
    is ( $tree->getmode ('root'),      'close', 'Tree default opencmd sets expanded mode' );
    is ( $tree->infoHidden ('root.a'), 0,       'Tree default opencmd shows children' );
    $tree->destroy;
}

# 2. Tree constructor defaults, configure updates, and custom callbacks.
{
    my $browse    = sub { return };
    my $command   = sub { return };
    my $open      = sub { return };
    my $close     = sub { return };
    my $indicator = sub { return };
    my $tree      = $mw->Tree (
        -ignoreinvoke => 1,
        -opencmd      => $open,
        -indicatorcmd => $indicator,
        -closecmd     => $close,
        -indicator    => 0,
        -indent       => 30,
        -width        => 40,
        -height       => 20,
        -itemtype     => 'text',
        -foreground   => '#202020',
        -separator    => '/',
        -browsecmd    => $browse,
        -command      => $command,
        -openwait     => 25,
    );
    is ( $tree->cget ('-ignoreinvoke'), 1,          'Tree constructor ignoreinvoke' );
    is ( $tree->cget ('-opencmd'),      $open,      'Tree constructor opencmd' );
    is ( $tree->cget ('-indicatorcmd'), $indicator, 'Tree constructor indicatorcmd' );
    is ( $tree->cget ('-closecmd'),     $close,     'Tree constructor closecmd' );
    is ( $tree->cget ('-indicator'),    0,          'Tree constructor indicator' );
    is ( $tree->cget ('-indent'),       30,         'Tree constructor indent' );
    is ( $tree->cget ('-width'),        40,         'Tree constructor width' );
    is ( $tree->cget ('-height'),       20,         'Tree constructor height' );
    is ( $tree->cget ('-itemtype'),     'text',     'Tree constructor itemtype' );
    is ( $tree->cget ('-foreground'),   '#202020',  'Tree constructor foreground' );
    is ( $tree->cget ('-separator'),    '/',        'Tree constructor separator' );
    is ( $tree->cget ('-browsecmd'),    $browse,    'Tree constructor browsecmd' );
    is ( $tree->cget ('-command'),      $command,   'Tree constructor command' );
    is ( $tree->cget ('-openwait'),     25,         'Tree constructor openwait' );

    my %expected = (
        '-ignoreinvoke' => 1,
        '-opencmd'      => $open,
        '-indicatorcmd' => $indicator,
        '-closecmd'     => $close,
        '-indicator'    => 0,
        '-indent'       => 30,
        '-width'        => 40,
        '-height'       => 20,
        '-itemtype'     => 'text',
        '-foreground'   => '#202020',
        '-separator'    => '/',
        '-browsecmd'    => $browse,
        '-command'      => $command,
        '-openwait'     => 25,
    );

    for my $spec (@tree_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $tree->configure ($option);
        is ( $row->[0], $option,            "Tree constructor row $option option" );
        is ( $row->[1], $db,                "Tree constructor row $option database" );
        is ( $row->[2], $class,             "Tree constructor row $option class" );
        is ( $row->[3], $default,           "Tree constructor row $option default" );
        is ( $row->[4], $expected{$option}, "Tree constructor row $option current" );
    }

    my $rows = $tree->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Tree constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Tree constructor option names are unique' );
    my $map = row_map ($tree);
    is ( $map->{'-width'}->[4],     40,     'Tree constructor list width current' );
    is ( $map->{'-itemtype'}->[4],  'text', 'Tree constructor list itemtype current' );
    is ( $map->{'-separator'}->[4], '/',    'Tree constructor list separator current' );
    is ( $map->{'-openwait'}->[4],  25,     'Tree constructor list openwait current' );

    my $browse2    = sub { return };
    my $command2   = sub { return };
    my $open2      = sub { return };
    my $close2     = sub { return };
    my $indicator2 = sub { return };
    $tree->configure (
        -ignoreinvoke => 0,
        -opencmd      => $open2,
        -indicatorcmd => $indicator2,
        -closecmd     => $close2,
        -indicator    => 1,
        -indent       => 15,
        -width        => 60,
        -height       => 30,
        -itemtype     => 'imagetext',
        -foreground   => '#303030',
        -separator    => '.',
        -browsecmd    => $browse2,
        -command      => $command2,
        -openwait     => 0,
    );
    is ( $tree->cget ('-ignoreinvoke'), 0,           'Tree configure ignoreinvoke' );
    is ( $tree->cget ('-opencmd'),      $open2,      'Tree configure opencmd' );
    is ( $tree->cget ('-indicatorcmd'), $indicator2, 'Tree configure indicatorcmd' );
    is ( $tree->cget ('-closecmd'),     $close2,     'Tree configure closecmd' );
    is ( $tree->cget ('-indicator'),    1,           'Tree configure indicator' );
    is ( $tree->cget ('-indent'),       15,          'Tree configure indent' );
    is ( $tree->cget ('-width'),        60,          'Tree configure width' );
    is ( $tree->cget ('-height'),       30,          'Tree configure height' );
    is ( $tree->cget ('-itemtype'),     'imagetext', 'Tree configure itemtype' );
    is ( $tree->cget ('-foreground'),   '#303030',   'Tree configure foreground' );
    is ( $tree->cget ('-separator'),    '.',         'Tree configure separator' );
    is ( $tree->cget ('-browsecmd'),    $browse2,    'Tree configure browsecmd' );
    is ( $tree->cget ('-command'),      $command2,   'Tree configure command' );
    is ( $tree->cget ('-openwait'),     0,           'Tree configure openwait' );

    my %configured = (
        '-ignoreinvoke' => 0,
        '-opencmd'      => $open2,
        '-indicatorcmd' => $indicator2,
        '-closecmd'     => $close2,
        '-indicator'    => 1,
        '-indent'       => 15,
        '-width'        => 60,
        '-height'       => 30,
        '-itemtype'     => 'imagetext',
        '-foreground'   => '#303030',
        '-separator'    => '.',
        '-browsecmd'    => $browse2,
        '-command'      => $command2,
        '-openwait'     => 0,
    );

    for my $spec (@tree_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $tree->configure ($option);
        is ( $row->[0], $option,              "Tree configured row $option option" );
        is ( $row->[1], $db,                  "Tree configured row $option database" );
        is ( $row->[2], $class,               "Tree configured row $option class" );
        is ( $row->[3], $default,             "Tree configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "Tree configured row $option current" );
    }

    $rows = $tree->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Tree configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Tree configured option names are unique' );
    $map = row_map ($tree);
    is ( $map->{'-width'}->[4],      60,        'Tree configured list width current' );
    is ( $map->{'-height'}->[4],     30,        'Tree configured list height current' );
    is ( $map->{'-indent'}->[4],     15,        'Tree configured list indent current' );
    is ( $map->{'-foreground'}->[4], '#303030', 'Tree configured list foreground current' );
    is ( $map->{'-openwait'}->[3],   0,         'Tree configured list openwait default' );
    $tree->destroy;

    my ( $open_hits, $close_hits ) = ( 0, 0 );
    my $custom = $mw->Tree (
        -opencmd  => sub { $open_hits++ },
        -closecmd => sub { $close_hits++ },
    );
    $custom->add     ('r');
    $custom->add     ( 'r.c', -text => 'child' );
    $custom->setmode ( 'r', 'close' );
    $custom->close   ('r');
    is ( $close_hits, 1, 'Tree custom closecmd runs once when closing' );
    $custom->open ('r');
    is ( $open_hits, 1, 'Tree custom opencmd runs once when opening' );
    $custom->destroy;
}

$mw->destroy;
done_testing ();
