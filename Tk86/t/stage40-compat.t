use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86::ReindexedText   ();
use Tk86::ReindexedROText ();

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

my @textlist_meta = (
    [ '-selectmode',         'selectMode',         'SelectMode',         'browse',  'browse' ],
    [ '-takefocus',          'takeFocus',          'TakeFocus',          1,         1 ],
    [ '-spacing3',           undef,                undef,                3,         3 ],
    [ '-insertwidth',        undef,                undef,                0,         0 ],
    [ '-borderwidth',        'borderWidth',        'BorderWidth',        2,         2 ],
    [ '-background',         undef,                undef,                undef,     '#d9d9d9' ],
    [ '-foreground',         undef,                undef,                undef,     '#000000' ],
    [ '-selectbackground',   'selectBackground',   'Foreground',         '#c3c3c3', '#c3c3c3' ],
    [ '-selectforeground',   'selectForeground',   'Background',         '#000000', '#000000' ],
    [ '-highlightthickness', 'highlightThickness', 'HighlightThickness', 1,         1 ],
    [ '-exportselection',    'exportSelection',    'ExportSelection',    1,         1 ],
    [ '-state',              'state',              'State',              'normal',  'normal' ],
    [ '-width',              'width',              'Width',              80,        80 ],
    [ '-height',             'height',             'Height',             24,        24 ],
);

# 1. ReindexedText/ReindexedROText single and full configure delegation.
{
    my $ri = $mw->ReindexedText;
    isa_ok ( $ri, 'Tk86::ReindexedText' );
    my $state_row = $ri->configure ('-state');
    is ( $state_row->[0], '-state', 'ReindexedText state single row option' );
    is ( $state_row->[1], 'state',  'ReindexedText state single row database' );
    is ( $state_row->[2], 'State',  'ReindexedText state single row class' );
    is ( $state_row->[3], 'normal', 'ReindexedText state single row default' );
    is ( $state_row->[4], 'normal', 'ReindexedText state single row current' );

    my $width_row = $ri->configure ('-width');
    is ( $width_row->[0], '-width', 'ReindexedText width single row option' );
    is ( $width_row->[1], 'width',  'ReindexedText width single row database' );
    is ( $width_row->[2], 'Width',  'ReindexedText width single row class' );
    is ( $width_row->[3], 80,       'ReindexedText width single row default' );
    is ( $width_row->[4], 80,       'ReindexedText width single row current' );

    my $linestart_row = $ri->configure ('-linestart');
    is ( $linestart_row->[0], '-linestart', 'ReindexedText linestart row option' );
    is ( $linestart_row->[1], 'lineStart',  'ReindexedText linestart row database' );
    is ( $linestart_row->[2], 'LineStart',  'ReindexedText linestart row class' );
    is ( $linestart_row->[3], 0,            'ReindexedText linestart row default' );
    is ( $linestart_row->[4], 0,            'ReindexedText linestart row current' );

    my $to_row = $ri->configure ('-toindexcmd');
    is ( $to_row->[0], '-toindexcmd', 'ReindexedText toindexcmd row option' );
    is ( $to_row->[1], 'toIndexCmd',  'ReindexedText toindexcmd row database' );
    is ( $to_row->[2], 'ToIndexCmd',  'ReindexedText toindexcmd row class' );
    is ( $to_row->[3], undef,         'ReindexedText toindexcmd row default' );
    is ( $to_row->[4], undef,         'ReindexedText toindexcmd row current' );

    my $from_row = $ri->configure ('-fromindexcmd');
    is ( $from_row->[0], '-fromindexcmd', 'ReindexedText fromindexcmd row option' );
    is ( $from_row->[1], 'fromIndexCmd',  'ReindexedText fromindexcmd row database' );
    is ( $from_row->[2], 'FromIndexCmd',  'ReindexedText fromindexcmd row class' );
    is ( $from_row->[3], undef,           'ReindexedText fromindexcmd row default' );
    is ( $from_row->[4], undef,           'ReindexedText fromindexcmd row current' );

    $ri->configure ( -state => 'disabled', -width => 40 );
    is ( $ri->cget ('-state'),           'disabled', 'ReindexedText configure state delegates' );
    is ( $ri->cget ('-width'),           40,         'ReindexedText configure width delegates' );
    is ( $ri->configure ('-state')->[4], 'disabled', 'ReindexedText state row current updates' );
    is ( $ri->configure ('-state')->[3], 'normal',   'ReindexedText state row default stays' );
    is ( $ri->configure ('-width')->[4], 40,         'ReindexedText width row current updates' );
    is ( $ri->configure ('-width')->[3], 80,         'ReindexedText width row default stays' );

    my $rows = $ri->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'ReindexedText configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'ReindexedText configure option names are unique' );
    my $map = row_map ($ri);
    for my $option (qw(-state -width -linestart -toindexcmd -fromindexcmd)) {
        ok ( exists $map->{$option}, "ReindexedText configure exposes $option" );
        is ( row_count ( $ri, $option ), 1, "ReindexedText configure lists $option once" );
    }
    is ( $map->{'-state'}->[4],     'disabled', 'ReindexedText configure list state current' );
    is ( $map->{'-width'}->[4],     40,         'ReindexedText configure list width current' );
    is ( $map->{'-linestart'}->[3], 0,          'ReindexedText configure list linestart default' );
    $ri->destroy;

    my $ro = $mw->ReindexedROText;
    isa_ok ( $ro, 'Tk86::ReindexedROText' );
    is     ( $ro->cget ('-state'), 'disabled', 'ReindexedROText default state disabled' );
    my $ro_state = $ro->configure ('-state');
    is ( $ro_state->[0], '-state',   'ReindexedROText state row option' );
    is ( $ro_state->[1], 'state',    'ReindexedROText state row database' );
    is ( $ro_state->[2], 'State',    'ReindexedROText state row class' );
    is ( $ro_state->[3], 'normal',   'ReindexedROText state row default' );
    is ( $ro_state->[4], 'disabled', 'ReindexedROText state row current' );
    $ro->configure ( -state => 'normal', -takefocus => 1 );
    is ( $ro->cget ('-state'),     'normal', 'ReindexedROText configure state delegates' );
    is ( $ro->cget ('-takefocus'), 1,        'ReindexedROText configure takefocus delegates' );
    is ( $ro->configure ('-state')->[4], 'normal', 'ReindexedROText state row current updates' );
    is ( $ro->configure ('-takefocus')->[0], '-takefocus', 'ReindexedROText takefocus row option' );
    is ( $ro->configure ('-takefocus')->[4], 1, 'ReindexedROText takefocus row current' );
    $ro->destroy;
}

# 2. TextList Tk 8.4 defaults and option metadata.
{
    my $list = $mw->TextList;
    isa_ok ( $list, 'Tk86::TextList' );
    is ( $list->cget ('-selectmode'),         'browse',     'TextList selectmode default' );
    is ( $list->cget ('-takefocus'),          1,            'TextList takefocus default' );
    is ( $list->cget ('-spacing3'),           3,            'TextList spacing3 default' );
    is ( $list->cget ('-insertwidth'),        0,            'TextList insertwidth default' );
    is ( $list->cget ('-borderwidth'),        2,            'TextList borderwidth default' );
    is ( $list->cget ('-background'),         '#d9d9d9',    'TextList background default' );
    is ( $list->cget ('-foreground'),         '#000000',    'TextList foreground default' );
    is ( $list->cget ('-selectbackground'),   '#c3c3c3',    'TextList selectbackground default' );
    is ( $list->cget ('-selectforeground'),   '#000000',    'TextList selectforeground default' );
    is ( $list->cget ('-highlightthickness'), 1,            'TextList highlightthickness default' );
    is ( $list->cget ('-exportselection'),    1,            'TextList exportselection default' );
    is ( $list->cget ('-state'),              'normal',     'TextList state default' );
    is ( $list->cget ('-width'),              80,           'TextList width default' );
    is ( $list->cget ('-height'),             24,           'TextList height default' );
    is ( ref( $list->cget ('-font') ),        'Tk86::Font', 'TextList font default object' );

    for my $spec (@textlist_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        my $row = $list->configure ($option);
        is ( $row->[0], $option,  "TextList $option row option" );
        is ( $row->[1], $db,      "TextList $option database name" );
        is ( $row->[2], $class,   "TextList $option class name" );
        is ( $row->[3], $default, "TextList $option row default" );
        is ( $row->[4], $current, "TextList $option row current" );
    }

    my $font_row = $list->configure ('-font');
    is ( $font_row->[0],        '-font',       'TextList font row option' );
    is ( $font_row->[1],        'font',        'TextList font row database' );
    is ( $font_row->[2],        'Font',        'TextList font row class' );
    is ( $font_row->[3],        'TkFixedFont', 'TextList font row default' );
    is ( ref( $font_row->[4] ), 'Tk86::Font',  'TextList font row current object' );

    my $rows = $list->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TextList configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TextList configure option names are unique' );

    my $map = row_map ($list);
    for my $spec (@textlist_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "TextList configure exposes $option" );
        is ( row_count ( $list, $option ), 1, "TextList configure lists $option once" );
    }
    ok ( exists $map->{'-font'}, 'TextList configure exposes -font' );
    is ( row_count ( $list, '-font' ), 1,           'TextList configure lists -font once' );
    is ( $map->{'-selectmode'}->[1],  'selectMode', 'TextList configure list selectmode database' );
    is ( $map->{'-selectmode'}->[2],  'SelectMode', 'TextList configure list selectmode class' );
    is ( $map->{'-takefocus'}->[3],   1,            'TextList configure list takefocus default' );
    is ( $map->{'-spacing3'}->[3],    3,            'TextList configure list spacing3 default' );
    is ( $map->{'-insertwidth'}->[3], 0,            'TextList configure list insertwidth default' );
    is ( $map->{'-background'}->[3],  undef,        'TextList configure list background default' );
    is ( $map->{'-selectforeground'}->[2],
        'Background', 'TextList configure list selectforeground class' );
    $list->destroy;
}

# 3. TextList constructor options and configure metadata updates.
{
    my $custom = $mw->TextList (
        -selectmode         => 'extended',
        -takefocus          => 0,
        -spacing3           => 5,
        -insertwidth        => 4,
        -borderwidth        => 3,
        -background         => '#101010',
        -foreground         => '#202020',
        -selectbackground   => '#303030',
        -selectforeground   => '#404040',
        -highlightthickness => 2,
        -exportselection    => 0,
        -state              => 'disabled',
        -width              => 40,
        -height             => 6,
        -font               => 'TkFixedFont',
    );
    is ( $custom->cget ('-selectmode'),       'extended', 'TextList constructor selectmode' );
    is ( $custom->cget ('-takefocus'),        0,          'TextList constructor takefocus' );
    is ( $custom->cget ('-spacing3'),         5,          'TextList constructor spacing3' );
    is ( $custom->cget ('-insertwidth'),      4,          'TextList constructor insertwidth' );
    is ( $custom->cget ('-borderwidth'),      3,          'TextList constructor borderwidth' );
    is ( $custom->cget ('-background'),       '#101010',  'TextList constructor background' );
    is ( $custom->cget ('-foreground'),       '#202020',  'TextList constructor foreground' );
    is ( $custom->cget ('-selectbackground'), '#303030',  'TextList constructor selectbackground' );
    is ( $custom->cget ('-selectforeground'), '#404040',  'TextList constructor selectforeground' );
    is ( $custom->cget ('-highlightthickness'), 2, 'TextList constructor highlightthickness' );
    is ( $custom->cget ('-exportselection'),    0, 'TextList constructor exportselection' );
    is ( $custom->cget ('-state'),              'disabled',   'TextList constructor state' );
    is ( $custom->cget ('-width'),              40,           'TextList constructor width' );
    is ( $custom->cget ('-height'),             6,            'TextList constructor height' );
    is ( ref( $custom->cget ('-font') ),        'Tk86::Font', 'TextList constructor font object' );

    my %expected = (
        '-selectmode'         => 'extended',
        '-takefocus'          => 0,
        '-spacing3'           => 5,
        '-insertwidth'        => 4,
        '-borderwidth'        => 3,
        '-background'         => '#101010',
        '-foreground'         => '#202020',
        '-selectbackground'   => '#303030',
        '-selectforeground'   => '#404040',
        '-highlightthickness' => 2,
        '-exportselection'    => 0,
        '-state'              => 'disabled',
        '-width'              => 40,
        '-height'             => 6,
    );

    for my $spec (@textlist_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $custom->configure ($option);
        is ( $row->[0], $option,            "TextList constructor row $option option" );
        is ( $row->[1], $db,                "TextList constructor row $option database" );
        is ( $row->[2], $class,             "TextList constructor row $option class" );
        is ( $row->[3], $default,           "TextList constructor row $option default" );
        is ( $row->[4], $expected{$option}, "TextList constructor row $option current" );
    }
    is ( ref( $custom->configure ('-font')->[4] ),
        'Tk86::Font', 'TextList constructor font row current object' );

    my $rows = $custom->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TextList constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TextList constructor option names are unique' );
    my $map = row_map ($custom);
    is ( $map->{'-selectmode'}->[4],  'extended', 'TextList constructor list selectmode current' );
    is ( $map->{'-spacing3'}->[4],    5,          'TextList constructor list spacing3 current' );
    is ( $map->{'-background'}->[3],  undef,      'TextList constructor list background default' );
    is ( $map->{'-background'}->[4],  '#101010',  'TextList constructor list background current' );
    is ( $map->{'-borderwidth'}->[3], 2,          'TextList constructor list borderwidth default' );

    $custom->configure (
        -selectmode         => 'multiple',
        -takefocus          => 1,
        -spacing3           => 7,
        -insertwidth        => 1,
        -borderwidth        => 4,
        -background         => '#111111',
        -foreground         => '#222222',
        -selectbackground   => '#333333',
        -selectforeground   => '#444444',
        -highlightthickness => 3,
        -exportselection    => 1,
        -state              => 'normal',
        -width              => 50,
        -height             => 8,
        -font               => 'TkFixedFont',
    );
    is ( $custom->cget ('-selectmode'),         'multiple', 'TextList configure selectmode' );
    is ( $custom->cget ('-takefocus'),          1,          'TextList configure takefocus' );
    is ( $custom->cget ('-spacing3'),           7,          'TextList configure spacing3' );
    is ( $custom->cget ('-insertwidth'),        1,          'TextList configure insertwidth' );
    is ( $custom->cget ('-borderwidth'),        4,          'TextList configure borderwidth' );
    is ( $custom->cget ('-background'),         '#111111',  'TextList configure background' );
    is ( $custom->cget ('-foreground'),         '#222222',  'TextList configure foreground' );
    is ( $custom->cget ('-selectbackground'),   '#333333',  'TextList configure selectbackground' );
    is ( $custom->cget ('-selectforeground'),   '#444444',  'TextList configure selectforeground' );
    is ( $custom->cget ('-highlightthickness'), 3,        'TextList configure highlightthickness' );
    is ( $custom->cget ('-exportselection'),    1,        'TextList configure exportselection' );
    is ( $custom->cget ('-state'),              'normal', 'TextList configure state' );
    is ( $custom->cget ('-width'),              50,       'TextList configure width' );
    is ( $custom->cget ('-height'),             8,        'TextList configure height' );
    is ( ref( $custom->cget ('-font') ),        'Tk86::Font', 'TextList configure font object' );

    my %configured = (
        '-selectmode'         => 'multiple',
        '-takefocus'          => 1,
        '-spacing3'           => 7,
        '-insertwidth'        => 1,
        '-borderwidth'        => 4,
        '-background'         => '#111111',
        '-foreground'         => '#222222',
        '-selectbackground'   => '#333333',
        '-selectforeground'   => '#444444',
        '-highlightthickness' => 3,
        '-exportselection'    => 1,
        '-state'              => 'normal',
        '-width'              => 50,
        '-height'             => 8,
    );

    for my $spec (@textlist_meta) {
        my ( $option, $db, $class, $default, undef ) = @{$spec};
        my $row = $custom->configure ($option);
        is ( $row->[0], $option,              "TextList configured row $option option" );
        is ( $row->[1], $db,                  "TextList configured row $option database" );
        is ( $row->[2], $class,               "TextList configured row $option class" );
        is ( $row->[3], $default,             "TextList configured row $option default stays" );
        is ( $row->[4], $configured{$option}, "TextList configured row $option current" );
    }
    is ( ref( $custom->configure ('-font')->[4] ),
        'Tk86::Font', 'TextList configured font row current object' );

    $rows = $custom->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'TextList configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'TextList configured option names are unique' );
    $map = row_map ($custom);
    is ( $map->{'-selectmode'}->[4],  'multiple', 'TextList configured list selectmode current' );
    is ( $map->{'-spacing3'}->[4],    7,          'TextList configured list spacing3 current' );
    is ( $map->{'-borderwidth'}->[4], 4,          'TextList configured list borderwidth current' );
    is ( $map->{'-state'}->[4],       'normal',   'TextList configured list state current' );
    $custom->destroy;
}

$mw->destroy;
done_testing ();
