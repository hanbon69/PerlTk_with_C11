use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86         ();
use Tk86::Canvas ();
use Tk86::Text   ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @canvas_meta = (
    [ '-activegroup',         'activeGroup',         'ActiveGroup', 0,         0 ],
    [ '-background',          'background',          'Background',  '#d9d9d9', '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth', 0,         0 ],
    [ '-closeenough',         'closeEnough',         'CloseEnough', 1,         1 ],
    [ '-confine',             'confine',             'Confine',     1,         1 ],
    [ '-cursor',              'cursor',              'Cursor',      '',        undef ],
    [ '-disabledtile',        'disabledtile',        'Tile',        undef,     undef ],
    [ '-height',              'height',              'Height',      '7c',      '__CURRENT__' ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-insertbackground',    'insertBackground',    'Foreground',          'Black',   'Black' ],
    [ '-insertborderwidth',   'insertBorderWidth',   'BorderWidth',         0,         0 ],
    [ '-insertofftime',       'insertOffTime',       'OffTime',             300,       300 ],
    [ '-insertontime',        'insertOnTime',        'OnTime',              600,       600 ],
    [ '-insertwidth',         'insertWidth',         'InsertWidth',         2,         2 ],
    [ '-offset',              'offset',              'Offset',              '0 0',     [ 0, 0 ] ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-scrollregion',        'scrollRegion',        'ScrollRegion',        '',        undef ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#c3c3c3', '#c3c3c3' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     '' ],
    [ '-tile',                'tile',                'Tile',                undef,     undef ],
    [ '-width',               'width',               'Width',               '10c', '__CURRENT__' ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',    undef ],
    [ '-xscrollincrement',    'xScrollIncrement',    'ScrollIncrement',     0,     0 ],
    [ '-yscrollcommand',      'yScrollCommand',      'ScrollCommand',       '',    undef ],
    [ '-yscrollincrement',    'yScrollIncrement',    'ScrollIncrement',     0,     0 ],
);

my @text_meta = (
    [ '-autoseparators',      'autoSeparators',      'AutoSeparators',  1,             1 ],
    [ '-background',          'background',          'Background',      '#d9d9d9',     '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',     2,             2 ],
    [ '-cursor',              'cursor',              'Cursor',          'xterm',       'xterm' ],
    [ '-exportselection',     'exportSelection',     'ExportSelection', 1,             1 ],
    [ '-font',                'font',                'Font',            'Courier -12', '__FONT__' ],
    [ '-foreground',          'foreground',          'Foreground',      'Black',       'Black' ],
    [ '-height',              'height',              'Height',          24,            24 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-insertbackground',    'insertBackground',    'Foreground',          'Black',   'Black' ],
    [ '-insertborderwidth',   'insertBorderWidth',   'BorderWidth',         0,         0 ],
    [ '-insertofftime',       'insertOffTime',       'OffTime',             300,       300 ],
    [ '-insertontime',        'insertOnTime',        'OnTime',              600,       600 ],
    [ '-insertwidth',         'insertWidth',         'InsertWidth',         2,         2 ],
    [ '-maxundo',             'maxUndo',             'MaxUndo',             0,         0 ],
    [ '-padx',                'padX',                'Pad',                 1,         1 ],
    [ '-pady',                'padY',                'Pad',                 1,         1 ],
    [ '-relief',              'relief',              'Relief',              'sunken',  'sunken' ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#c3c3c3', '#c3c3c3' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-setgrid',             'setGrid',             'SetGrid',             0,         0 ],
    [ '-spacing1',            'spacing1',            'Spacing',             0,         0 ],
    [ '-spacing2',            'spacing2',            'Spacing',             0,         0 ],
    [ '-spacing3',            'spacing3',            'Spacing',             0,         0 ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-tabs',                'tabs',                'Tabs',                '',        undef ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     '' ],
    [ '-undo',                'undo',                'Undo',                0,         0 ],
    [ '-width',               'width',               'Width',               80,        80 ],
    [ '-wrap',                'wrap',                'Wrap',                'char',    'char' ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',        undef ],
    [ '-yscrollcommand',      'yScrollCommand',      'ScrollCommand',       '',        undef ],
);

my @canvas_aliases = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
);
my @text_aliases = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
    [ '-fg', 'foreground',  'Foreground',  '-foreground' ],
);

sub check_row_values {
    my ( $row, $spec, $label, $widget ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,  "$label $option row option" );
    is ( $row->[1], $db,      "$label $option database name" );
    is ( $row->[2], $class,   "$label $option class name" );
    is ( $row->[3], $default, "$label $option row default" );
    if ( defined($current) && $current =~ /\A__FONT__(?::(.*))?\z/ ) {
        my $font_name = defined($1) ? $1 : $default;
        is ( ref( $row->[4] ),    'Tk86::Font', "$label $option row current font object" );
        is ( scalar( $row->[4] ), $font_name,   "$label $option row current font string" );
    }
    elsif ( defined($current) && $current eq '__CURRENT__' ) {
        is ( $row->[4], $widget->cget ($option), "$label $option row current matches cget" );
    }
    elsif ( ref($current) eq 'ARRAY' ) {
        is_deeply ( $row->[4], $current, "$label $option row current list" );
    }
    else {
        is ( $row->[4], $current, "$label $option row current" );
    }
}

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

sub check_configure_shape {
    my ( $widget, $label ) = @_;
    my $rows = $widget->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, "$label configure rows all have five fields" );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, "$label configure option names are unique" );
    return row_map ($widget);
}

sub check_widget_defaults {
    my ( $widget, $meta, $aliases, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        if ( defined($current) && $current eq '__FONT__' ) {
            is ( ref( $widget->cget ($option) ), 'Tk86::Font', "$label cget $option font object" );
            is ( scalar( $widget->cget ($option) ), $default,  "$label cget $option font name" );
        }
        elsif ( defined($current) && $current eq '__CURRENT__' ) {
            my $value = $widget->cget ($option);
            ok   ( defined($value) && length($value), "$label cget $option current value" );
            like ( $value, qr/\A\d+\z/, "$label cget $option numeric pixels" );
        }
        elsif ( ref($current) eq 'ARRAY' ) {
            is_deeply ( $widget->cget ($option), $current, "$label cget $option list" );
        }
        else {
            is ( $widget->cget ($option), $current, "$label cget $option" );
        }
        my $row = $widget->configure ($option);
        check_row_values ( $row, $spec, "$label query", $widget );
    }
    for my $alias ( @{$aliases} ) {
        my ( $short, $db, $class, $long ) = @{$alias};
        is ( $widget->cget ($short), $widget->cget ($long), "$label cget $short alias" );
        my $short_row = $widget->configure ($short);
        my $long_row  = $widget->configure ($long);
        for my $index ( 0 .. 4 ) {
            is ( $short_row->[$index], $long_row->[$index],
                "$label configure $short field $index resolves canonical" );
        }
    }
    my $map = check_configure_shape ( $widget, $label );
    for my $spec ( @{$meta} ) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "$label configure exposes $option" );
        check_row_values ( $map->{$option}, $spec, "$label list", $widget );
    }
    for my $alias ( @{$aliases} ) {
        my ( $short, $db, $class, $long ) = @{$alias};
        ok ( exists $map->{$short}, "$label configure exposes $short" );
        my $row = $map->{$short};
        is ( $row->[0], $short, "$label list $short option" );
        is ( $row->[1], $db,    "$label list $short database" );
        is ( $row->[2], $class, "$label list $short class" );
        my $canonical_row = $widget->configure ($long);
        is ( $row->[3], $canonical_row->[3],   "$label list $short default" );
        is ( $row->[4], $widget->cget ($long), "$label list $short current" );
    }
    return;
}

sub check_widget_current {
    my ( $widget, $expected, $label ) = @_;
    for my $option ( sort keys %{$expected} ) {
        my $want = $expected->{$option};
        if ( $option eq '-font' ) {
            is ( ref( $widget->cget ($option) ), 'Tk86::Font', "$label cget $option font object" );
            is ( scalar( $widget->cget ($option) ), $want,     "$label cget $option font name" );
            my $row = $widget->configure ($option);
            is ( ref( $row->[4] ),    'Tk86::Font', "$label row $option font object" );
            is ( scalar( $row->[4] ), $want,        "$label row $option font name" );
        }
        elsif ( ref($want) eq 'ARRAY' ) {
            my $row = $widget->configure ($option);
            is_deeply ( $widget->cget ($option), $want, "$label cget $option list" );
            is_deeply ( $row->[4],               $want, "$label row $option list" );
        }
        else {
            my $row = $widget->configure ($option);
            is ( $widget->cget ($option), $want, "$label cget $option" );
            is ( $row->[4],               $want, "$label row $option current" );
        }
    }
    return;
}

sub check_row_defaults {
    my ( $widget, $meta, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my $row = $widget->configure ( $spec->[0] );
        is ( $row->[3], $spec->[3], "$label $spec->[0] row default stays" );
    }
    return;
}

# 1. Canvas Tk 8.4 defaults and option metadata.
{
    my $canvas = $mw->Canvas;
    isa_ok ( $canvas, 'Tk86::Canvas' );
    check_widget_defaults ( $canvas, \@canvas_meta, \@canvas_aliases, 'Canvas' );
    my $map = row_map ($canvas);
    ok ( !exists $map->{'-fg'}, 'Canvas configure omits -fg alias' );
    is ( ref( $canvas->cget ('-offset') ), 'ARRAY', 'Canvas offset cget list' );
    $canvas->destroy;
}

# 2. Text Tk 8.4 defaults and option metadata.
{
    my $text = $mw->Text;
    isa_ok ( $text, 'Tk86::Text' );
    check_widget_defaults ( $text, \@text_meta, \@text_aliases, 'Text' );
    my $map = row_map ($text);
    for my $option (
        qw(-blockcursor -endline -inactiveselectbackground -insertunfocussed -startline -tabstyle))
    {
        ok ( exists $map->{$option}, "Text configure exposes Tk 8.6 $option" );
        is ( scalar( @{ $map->{$option} } ), 5, "Text $option row has five fields" );
    }
    is ( $text->cget ('-blockcursor'), 0,  'Text blockcursor default' );
    is ( $text->cget ('-endline'),     '', 'Text endline default' );
    is ( $text->cget ('-inactiveselectbackground'),
        '#c3c3c3', 'Text inactiveselectbackground default' );
    is ( $text->cget ('-insertunfocussed'), 'none',    'Text insertunfocussed default' );
    is ( $text->cget ('-startline'),        '',        'Text startline default' );
    is ( $text->cget ('-tabstyle'),         'tabular', 'Text tabstyle default' );
    $text->destroy;
}

# 3. Canvas constructor, configure, callbacks, and empty normalization.
{
    my $canvas = $mw->Canvas (
        -background          => '#101010',
        -borderwidth         => 4,
        -closeenough         => 2,
        -confine             => 0,
        -cursor              => 'hand2',
        -height              => 100,
        -highlightbackground => '#202020',
        -highlightcolor      => '#303030',
        -highlightthickness  => 2,
        -insertbackground    => '#404040',
        -insertborderwidth   => 1,
        -insertofftime       => 400,
        -insertontime        => 700,
        -insertwidth         => 3,
        -offset              => '3,4',
        -relief              => 'raised',
        -selectbackground    => '#505050',
        -selectborderwidth   => 2,
        -selectforeground    => '#606060',
        -state               => 'disabled',
        -takefocus           => 1,
        -width               => 200,
        -xscrollincrement    => 10,
        -yscrollincrement    => 20,
    );
    check_widget_current (
        $canvas,
        {
            '-activegroup'         => 0,
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-closeenough'         => 2,
            '-confine'             => 0,
            '-cursor'              => 'hand2',
            '-disabledtile'        => undef,
            '-height'              => 100,
            '-highlightbackground' => '#202020',
            '-highlightcolor'      => '#303030',
            '-highlightthickness'  => 2,
            '-insertbackground'    => '#404040',
            '-insertborderwidth'   => 1,
            '-insertofftime'       => 400,
            '-insertontime'        => 700,
            '-insertwidth'         => 3,
            '-offset'              => [ 3, 4 ],
            '-relief'              => 'raised',
            '-scrollregion'        => undef,
            '-selectbackground'    => '#505050',
            '-selectborderwidth'   => 2,
            '-selectforeground'    => '#606060',
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-tile'                => undef,
            '-width'               => 200,
            '-xscrollcommand'      => undef,
            '-xscrollincrement'    => 10,
            '-yscrollcommand'      => undef,
            '-yscrollincrement'    => 20,
        },
        'Canvas constructor'
    );
    check_configure_shape ( $canvas, 'Canvas constructor' );
    check_row_defaults    ( $canvas, \@canvas_meta, 'Canvas constructor' );

    $canvas->configure (
        -activegroup         => 1,
        -background          => '#111111',
        -borderwidth         => 3,
        -closeenough         => 1.5,
        -confine             => 1,
        -cursor              => 'watch',
        -disabledtile        => 'gray50',
        -height              => 150,
        -highlightbackground => '#222222',
        -highlightcolor      => '#333333',
        -highlightthickness  => 1,
        -insertbackground    => '#444444',
        -insertborderwidth   => 0,
        -insertofftime       => 500,
        -insertontime        => 800,
        -insertwidth         => 4,
        -offset              => '5,6',
        -relief              => 'sunken',
        -scrollregion        => [ 0, 0, 100, 50 ],
        -selectbackground    => '#555555',
        -selectborderwidth   => 3,
        -selectforeground    => '#666666',
        -state               => 'normal',
        -takefocus           => 0,
        -tile                => 'gray75',
        -width               => 250,
        -xscrollincrement    => 15,
        -yscrollincrement    => 25,
    );
    check_widget_current (
        $canvas,
        {
            '-activegroup'         => 1,
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-closeenough'         => 1.5,
            '-confine'             => 1,
            '-cursor'              => 'watch',
            '-disabledtile'        => 'gray50',
            '-height'              => 150,
            '-highlightbackground' => '#222222',
            '-highlightcolor'      => '#333333',
            '-highlightthickness'  => 1,
            '-insertbackground'    => '#444444',
            '-insertborderwidth'   => 0,
            '-insertofftime'       => 500,
            '-insertontime'        => 800,
            '-insertwidth'         => 4,
            '-offset'              => [ 5, 6 ],
            '-relief'              => 'sunken',
            '-selectbackground'    => '#555555',
            '-selectborderwidth'   => 3,
            '-selectforeground'    => '#666666',
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-tile'                => 'gray75',
            '-width'               => 250,
            '-xscrollincrement'    => 15,
            '-yscrollincrement'    => 25,
        },
        'Canvas configured'
    );
    is_deeply (
        [ Tk86::splitList ( $canvas->cget ('-scrollregion') ) ],
        [ 0, 0, 100, 50 ],
        'Canvas scrollregion configures'
    );
    is_deeply (
        [ Tk86::splitList ( $canvas->configure ('-scrollregion')->[4] ) ],
        [ 0, 0, 100, 50 ],
        'Canvas scrollregion row current updates'
    );
    check_configure_shape ( $canvas, 'Canvas configured' );
    check_row_defaults    ( $canvas, \@canvas_meta, 'Canvas configured' );

    my $xscroll = sub { return 1 };
    my $yscroll = sub { return 1 };
    $canvas->configure ( -xscrollcommand => $xscroll, -yscrollcommand => $yscroll );
    isa_ok ( $canvas->cget ('-xscrollcommand'),
        'Tk86::Callback', 'Canvas xscrollcommand cget Callback' );
    isa_ok ( $canvas->cget ('-yscrollcommand'),
        'Tk86::Callback', 'Canvas yscrollcommand cget Callback' );
    isa_ok ( $canvas->configure ('-xscrollcommand')->[4],
        'Tk86::Callback', 'Canvas xscrollcommand row current Callback' );
    isa_ok ( $canvas->configure ('-yscrollcommand')->[4],
        'Tk86::Callback', 'Canvas yscrollcommand row current Callback' );
    $canvas->configure (
        -cursor         => '',
        -scrollregion   => '',
        -xscrollcommand => '',
        -yscrollcommand => '',
    );

    for my $option (qw(-cursor -scrollregion -xscrollcommand -yscrollcommand)) {
        is ( $canvas->cget ($option), undef, "Canvas configure $option empty becomes undef" );
        is ( $canvas->configure ($option)->[4], undef, "Canvas $option row current undef" );
    }
    $canvas->destroy;
}

# 4. Text constructor, configure, callbacks, and empty normalization.
{
    my $text = $mw->Text (
        -autoseparators      => 0,
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -exportselection     => 0,
        -font                => 'Courier 12',
        -foreground          => '#202020',
        -height              => 10,
        -highlightbackground => '#303030',
        -highlightcolor      => '#404040',
        -highlightthickness  => 2,
        -insertbackground    => '#505050',
        -insertborderwidth   => 1,
        -insertofftime       => 400,
        -insertontime        => 700,
        -insertwidth         => 3,
        -maxundo             => 10,
        -padx                => 3,
        -pady                => 4,
        -relief              => 'raised',
        -selectbackground    => '#606060',
        -selectborderwidth   => 2,
        -selectforeground    => '#707070',
        -setgrid             => 1,
        -spacing1            => 2,
        -spacing2            => 3,
        -spacing3            => 4,
        -state               => 'disabled',
        -takefocus           => 1,
        -undo                => 1,
        -width               => 40,
        -wrap                => 'word',
    );
    check_widget_current (
        $text,
        {
            '-autoseparators'      => 0,
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-cursor'              => 'hand2',
            '-exportselection'     => 0,
            '-font'                => 'Courier 12',
            '-foreground'          => '#202020',
            '-height'              => 10,
            '-highlightbackground' => '#303030',
            '-highlightcolor'      => '#404040',
            '-highlightthickness'  => 2,
            '-insertbackground'    => '#505050',
            '-insertborderwidth'   => 1,
            '-insertofftime'       => 400,
            '-insertontime'        => 700,
            '-insertwidth'         => 3,
            '-maxundo'             => 10,
            '-padx'                => 3,
            '-pady'                => 4,
            '-relief'              => 'raised',
            '-selectbackground'    => '#606060',
            '-selectborderwidth'   => 2,
            '-selectforeground'    => '#707070',
            '-setgrid'             => 1,
            '-spacing1'            => 2,
            '-spacing2'            => 3,
            '-spacing3'            => 4,
            '-state'               => 'disabled',
            '-tabs'                => undef,
            '-takefocus'           => 1,
            '-undo'                => 1,
            '-width'               => 40,
            '-wrap'                => 'word',
            '-xscrollcommand'      => undef,
            '-yscrollcommand'      => undef,
        },
        'Text constructor'
    );
    check_configure_shape ( $text, 'Text constructor' );
    check_row_defaults    ( $text, \@text_meta, 'Text constructor' );

    $text->configure (
        -autoseparators      => 1,
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -exportselection     => 1,
        -font                => 'Helvetica 14',
        -foreground          => '#222222',
        -height              => 12,
        -highlightbackground => '#333333',
        -highlightcolor      => '#444444',
        -highlightthickness  => 1,
        -insertbackground    => '#555555',
        -insertborderwidth   => 0,
        -insertofftime       => 500,
        -insertontime        => 800,
        -insertwidth         => 4,
        -maxundo             => 20,
        -padx                => 2,
        -pady                => 3,
        -relief              => 'sunken',
        -selectbackground    => '#666666',
        -selectborderwidth   => 3,
        -selectforeground    => '#777777',
        -setgrid             => 0,
        -spacing1            => 3,
        -spacing2            => 4,
        -spacing3            => 5,
        -state               => 'normal',
        -takefocus           => 0,
        -undo                => 0,
        -width               => 50,
        -wrap                => 'none',
    );
    check_widget_current (
        $text,
        {
            '-autoseparators'      => 1,
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-cursor'              => 'watch',
            '-exportselection'     => 1,
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#222222',
            '-height'              => 12,
            '-highlightbackground' => '#333333',
            '-highlightcolor'      => '#444444',
            '-highlightthickness'  => 1,
            '-insertbackground'    => '#555555',
            '-insertborderwidth'   => 0,
            '-insertofftime'       => 500,
            '-insertontime'        => 800,
            '-insertwidth'         => 4,
            '-maxundo'             => 20,
            '-padx'                => 2,
            '-pady'                => 3,
            '-relief'              => 'sunken',
            '-selectbackground'    => '#666666',
            '-selectborderwidth'   => 3,
            '-selectforeground'    => '#777777',
            '-setgrid'             => 0,
            '-spacing1'            => 3,
            '-spacing2'            => 4,
            '-spacing3'            => 5,
            '-state'               => 'normal',
            '-tabs'                => undef,
            '-takefocus'           => 0,
            '-undo'                => 0,
            '-width'               => 50,
            '-wrap'                => 'none',
            '-xscrollcommand'      => undef,
            '-yscrollcommand'      => undef,
        },
        'Text configured'
    );
    check_configure_shape ( $text, 'Text configured' );
    check_row_defaults    ( $text, \@text_meta, 'Text configured' );

    my $xscroll = sub { return 1 };
    my $yscroll = sub { return 1 };
    $text->configure ( -xscrollcommand => $xscroll, -yscrollcommand => $yscroll );
    isa_ok ( $text->cget ('-xscrollcommand'),
        'Tk86::Callback', 'Text xscrollcommand cget Callback' );
    isa_ok ( $text->cget ('-yscrollcommand'),
        'Tk86::Callback', 'Text yscrollcommand cget Callback' );
    isa_ok ( $text->configure ('-xscrollcommand')->[4],
        'Tk86::Callback', 'Text xscrollcommand row current Callback' );
    isa_ok ( $text->configure ('-yscrollcommand')->[4],
        'Tk86::Callback', 'Text yscrollcommand row current Callback' );
    $text->configure (
        -tabs           => '',
        -xscrollcommand => '',
        -yscrollcommand => '',
    );

    for my $option (qw(-tabs -xscrollcommand -yscrollcommand)) {
        is ( $text->cget ($option),           undef, "Text configure $option empty becomes undef" );
        is ( $text->configure ($option)->[4], undef, "Text $option row current undef" );
    }
    $text->configure ( -takefocus => '' );
    is ( $text->cget ('-takefocus'), '', 'Text empty takefocus stays empty string' );
    $text->destroy;
}

# 5. Canvas/Text aliases in constructor and configure.
{
    for my $entry (
        [ Canvas => \@canvas_aliases, sub { $mw->Canvas (@_) } ],
        [ Text   => \@text_aliases,   sub { $mw->Text (@_) } ],
        )
    {
        my ( $name, $aliases, $make ) = @{$entry};
        my @alias_args = ( -bd => 4, -bg => '#123456' );
        push @alias_args, ( -fg => '#654321' ) if $name eq 'Text';
        my $widget = $make-> (@alias_args);
        is ( $widget->cget ('-borderwidth'), 4, "$name constructor bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          4, "$name constructor bd cget" );
        is ( $widget->cget ('-background'),  '#123456', "$name constructor bg updates background" );
        is ( $widget->cget ('-bg'),          '#123456', "$name constructor bg cget" );

        if ( $name eq 'Text' ) {
            is ( $widget->cget ('-foreground'),
                '#654321', "$name constructor fg updates foreground" );
            is ( $widget->cget ('-fg'), '#654321', "$name constructor fg cget" );
        }
        my $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 4,         "$name constructor list bd current" );
        is ( $map->{'-bg'}->[4], '#123456', "$name constructor list bg current" );
        if ( $name eq 'Text' ) {
            is ( $map->{'-fg'}->[4], '#654321', "$name constructor list fg current" );
        }
        else {
            ok ( !exists $map->{'-fg'}, 'Canvas constructor list omits -fg' );
        }

        my @configure_args = ( -bd => 5, -bg => '#223344' );
        push @configure_args, ( -fg => '#556677' ) if $name eq 'Text';
        $widget->configure (@configure_args);
        is ( $widget->cget ('-borderwidth'), 5,         "$name configure bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          5,         "$name configure bd cget" );
        is ( $widget->cget ('-background'),  '#223344', "$name configure bg updates background" );
        is ( $widget->cget ('-bg'),          '#223344', "$name configure bg cget" );
        if ( $name eq 'Text' ) {
            is ( $widget->cget ('-foreground'), '#556677',
                "$name configure fg updates foreground" );
            is ( $widget->cget ('-fg'), '#556677', "$name configure fg cget" );
        }
        $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 5,         "$name configured list bd current" );
        is ( $map->{'-bg'}->[4], '#223344', "$name configured list bg current" );
        if ( $name eq 'Text' ) {
            is ( $map->{'-fg'}->[4], '#556677', "$name configured list fg current" );
        }
        $widget->destroy;
    }
}

$mw->destroy;
done_testing ();
