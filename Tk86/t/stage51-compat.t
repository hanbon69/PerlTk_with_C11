use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86            ();
use Tk86::Scale     ();
use Tk86::Scrollbar ();
use Tk86::Listbox   ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @scale_meta = (
    [ '-activebackground', 'activeBackground', 'Foreground',   '#ececec',              '#ececec' ],
    [ '-background',       'background',       'Background',   '#d9d9d9',              '#d9d9d9' ],
    [ '-bigincrement',     'bigIncrement',     'BigIncrement', 0,                      0 ],
    [ '-borderwidth',      'borderWidth',      'BorderWidth',  2,                      2 ],
    [ '-command',          'command',          'Command',      '',                     undef ],
    [ '-cursor',           'cursor',           'Cursor',       '',                     undef ],
    [ '-digits',           'digits',           'Digits',       0,                      0 ],
    [ '-font',             'font',             'Font',         'Helvetica -12 bold',   '__FONT__' ],
    [ '-foreground',       'foreground',       'Foreground',   'Black',                'Black' ],
    [ '-from',             'from',             'From',         0,                      0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-label',               'label',               'Label',               '',        undef ],
    [ '-length',              'length',              'Length',              100,       100 ],
    [ '-orient',              'orient',              'Orient',         'vertical', 'vertical' ],
    [ '-relief',              'relief',              'Relief',         'flat',     'flat' ],
    [ '-repeatdelay',         'repeatDelay',         'RepeatDelay',    300,        300 ],
    [ '-repeatinterval',      'repeatInterval',      'RepeatInterval', 100,        100 ],
    [ '-resolution',          'resolution',          'Resolution',     1,          1 ],
    [ '-showvalue',           'showValue',           'ShowValue',      1,          1 ],
    [ '-sliderlength',        'sliderLength',        'SliderLength',   '10m',      '__CURRENT__' ],
    [ '-sliderrelief',        'sliderRelief',        'SliderRelief',   'raised',   'raised' ],
    [ '-state',               'state',               'State',          'normal',   'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',      undef,      undef ],
    [ '-tickinterval',        'tickInterval',        'TickInterval',   0,          0 ],
    [ '-to',                  'to',                  'To',             100,        100 ],
    [ '-troughcolor',         'troughColor',         'Background',     '#c3c3c3',  '#c3c3c3' ],
    [ '-variable',            'variable',            'Variable',       '',         undef ],
    [ '-width',               'width',               'Width',          '5m',       '__CURRENT__' ],
);

my @scrollbar_meta = (
    [ '-activebackground',    'activeBackground',    'Foreground',          '#ececec', '#ececec' ],
    [ '-activerelief',        'activeRelief',        'Relief',              'raised',  'raised' ],
    [ '-background',          'background',          'Background',          '#d9d9d9', '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',         2,         2 ],
    [ '-command',             'command',             'Command',             '',        undef ],
    [ '-cursor',              'cursor',              'Cursor',              '',        undef ],
    [ '-elementborderwidth',  'elementBorderWidth',  'BorderWidth',         -1,        -1 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-jump',                'jump',                'Jump',                0,         0 ],
    [ '-orient',              'orient',              'Orient',         'vertical', 'vertical' ],
    [ '-relief',              'relief',              'Relief',         'sunken',   'sunken' ],
    [ '-repeatdelay',         'repeatDelay',         'RepeatDelay',    300,        300 ],
    [ '-repeatinterval',      'repeatInterval',      'RepeatInterval', 100,        100 ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',      undef,      '' ],
    [ '-troughcolor',         'troughColor',         'Background',     '#c3c3c3',  '#c3c3c3' ],
    [ '-width',               'width',               'Width',          '4m',       '__CURRENT__' ],
);

my @listbox_meta = (
    [ '-activestyle',        'activeStyle',        'ActiveStyle',        'underline', 'underline' ],
    [ '-background',         'background',         'Background',         '#d9d9d9',   '#d9d9d9' ],
    [ '-borderwidth',        'borderWidth',        'BorderWidth',        2,           2 ],
    [ '-cursor',             'cursor',             'Cursor',             '',          undef ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', '#a3a3a3',   '#a3a3a3' ],
    [ '-exportselection',    'exportSelection',    'ExportSelection',    1,           1 ],
    [ '-font',               'font',               'Font',       'Helvetica -12 bold', '__FONT__' ],
    [ '-foreground',         'foreground',         'Foreground', 'Black',              'Black' ],
    [ '-height',             'height',             'Height',     10,                   10 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-relief',              'relief',              'Relief',              'sunken',  'sunken' ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#c3c3c3', '#c3c3c3' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-selectmode',          'selectMode',          'SelectMode',          'browse',  'browse' ],
    [ '-setgrid',             'setGrid',             'SetGrid',             0,         0 ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     undef ],
    [ '-width',               'width',               'Width',               20,        20 ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',        undef ],
    [ '-yscrollcommand',      'yScrollCommand',      'ScrollCommand',       '',        undef ],
    [ '-listvariable',        'listVariable',        'Variable',            '',        undef ],
);

my @scale_aliases = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
    [ '-fg', 'foreground',  'Foreground',  '-foreground' ],
);
my @scrollbar_aliases = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
);
my @listbox_aliases = @scale_aliases;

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
        elsif ( ref($want) eq 'SCALAR' ) {
            my $row = $widget->configure ($option);
            is ( $widget->cget ($option), $want, "$label cget $option scalar ref" );
            is ( $row->[4],               $want, "$label row $option scalar ref" );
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

# 1. Scale Tk 8.4 defaults and option metadata.
{
    my $scale = $mw->Scale;
    isa_ok ( $scale, 'Tk86::Scale' );
    check_widget_defaults ( $scale, \@scale_meta, \@scale_aliases, 'Scale' );
    $scale->destroy;
}

# 2. Scrollbar Tk 8.4 defaults and option metadata.
{
    my $scrollbar = $mw->Scrollbar;
    isa_ok ( $scrollbar, 'Tk86::Scrollbar' );
    check_widget_defaults ( $scrollbar, \@scrollbar_meta, \@scrollbar_aliases, 'Scrollbar' );
    my $map = row_map ($scrollbar);
    ok ( !exists $map->{'-fg'}, 'Scrollbar configure omits -fg alias' );
    $scrollbar->destroy;
}

# 3. Listbox Tk 8.4 defaults and option metadata.
{
    my $listbox = $mw->Listbox;
    isa_ok ( $listbox, 'Tk86::Listbox' );
    check_widget_defaults ( $listbox, \@listbox_meta, \@listbox_aliases, 'Listbox' );
    my $map = row_map ($listbox);
SKIP: {
        skip 'Listbox -justify requires newer Tk 8.6', 3 unless exists $map->{'-justify'};
        is ( scalar( @{ $map->{'-justify'} } ), 5,      'Listbox -justify row has five fields' );
        is ( $listbox->cget ('-justify'),       'left', 'Listbox justify default' );
        is ( $listbox->configure ('-justify')->[4], 'left', 'Listbox justify row current' );
    }
    $listbox->destroy;
}

# 4. Scale constructor, configure, callback metadata, and empty normalization.
{
    my $variable = 20;
    my $scale    = $mw->Scale (
        -activebackground    => '#101010',
        -background          => '#202020',
        -bigincrement        => 5,
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -digits              => 2,
        -font                => 'Courier 12',
        -foreground          => '#303030',
        -from                => 10,
        -highlightbackground => '#404040',
        -highlightcolor      => '#505050',
        -highlightthickness  => 2,
        -label               => 'Volume',
        -length              => 200,
        -orient              => 'horizontal',
        -relief              => 'raised',
        -repeatdelay         => 400,
        -repeatinterval      => 50,
        -resolution          => 2,
        -showvalue           => 0,
        -sliderlength        => 50,
        -sliderrelief        => 'sunken',
        -state               => 'disabled',
        -takefocus           => 1,
        -tickinterval        => 10,
        -to                  => 90,
        -troughcolor         => '#606060',
        -variable            => \$variable,
        -width               => 30,
    );
    check_widget_current (
        $scale,
        {
            '-activebackground'    => '#101010',
            '-background'          => '#202020',
            '-bigincrement'        => 5,
            '-borderwidth'         => 4,
            '-command'             => undef,
            '-cursor'              => 'hand2',
            '-digits'              => 2,
            '-font'                => 'Courier 12',
            '-foreground'          => '#303030',
            '-from'                => 10,
            '-highlightbackground' => '#404040',
            '-highlightcolor'      => '#505050',
            '-highlightthickness'  => 2,
            '-label'               => 'Volume',
            '-length'              => 200,
            '-orient'              => 'horizontal',
            '-relief'              => 'raised',
            '-repeatdelay'         => 400,
            '-repeatinterval'      => 50,
            '-resolution'          => 2,
            '-showvalue'           => 0,
            '-sliderlength'        => 50,
            '-sliderrelief'        => 'sunken',
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-tickinterval'        => 10,
            '-to'                  => 90,
            '-troughcolor'         => '#606060',
            '-variable'            => \$variable,
            '-width'               => 30,
        },
        'Scale constructor'
    );
    check_configure_shape ( $scale, 'Scale constructor' );
    check_row_defaults    ( $scale, \@scale_meta, 'Scale constructor' );

    $scale->configure (
        -activebackground    => '#111111',
        -background          => '#222222',
        -bigincrement        => 2,
        -borderwidth         => 3,
        -cursor              => 'watch',
        -digits              => 1,
        -font                => 'Helvetica 14',
        -foreground          => '#333333',
        -from                => 0,
        -highlightbackground => '#444444',
        -highlightcolor      => '#555555',
        -highlightthickness  => 1,
        -label               => 'Level',
        -length              => 150,
        -orient              => 'vertical',
        -relief              => 'sunken',
        -repeatdelay         => 500,
        -repeatinterval      => 80,
        -resolution          => 1,
        -showvalue           => 1,
        -sliderlength        => 40,
        -sliderrelief        => 'flat',
        -state               => 'normal',
        -takefocus           => 0,
        -tickinterval        => 5,
        -to                  => 100,
        -troughcolor         => '#666666',
        -width               => 25,
    );
    check_widget_current (
        $scale,
        {
            '-activebackground'    => '#111111',
            '-background'          => '#222222',
            '-bigincrement'        => 2,
            '-borderwidth'         => 3,
            '-command'             => undef,
            '-cursor'              => 'watch',
            '-digits'              => 1,
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#333333',
            '-from'                => 0,
            '-highlightbackground' => '#444444',
            '-highlightcolor'      => '#555555',
            '-highlightthickness'  => 1,
            '-label'               => 'Level',
            '-length'              => 150,
            '-orient'              => 'vertical',
            '-relief'              => 'sunken',
            '-repeatdelay'         => 500,
            '-repeatinterval'      => 80,
            '-resolution'          => 1,
            '-showvalue'           => 1,
            '-sliderlength'        => 40,
            '-sliderrelief'        => 'flat',
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-tickinterval'        => 5,
            '-to'                  => 100,
            '-troughcolor'         => '#666666',
            '-width'               => 25,
        },
        'Scale configured'
    );
    check_configure_shape ( $scale, 'Scale configured' );
    check_row_defaults    ( $scale, \@scale_meta, 'Scale configured' );

    my $command = sub { return 1 };
    $scale->configure ( -command => $command );
    isa_ok ( $scale->cget ('-command'), 'Tk86::Callback', 'Scale command cget Callback' );
    isa_ok ( $scale->configure ('-command')->[4],
        'Tk86::Callback', 'Scale command row current Callback' );
    $scale->configure (
        -command   => undef,
        -cursor    => '',
        -label     => '',
        -takefocus => '',
        -variable  => '',
    );

    for my $option (qw(-command -cursor -label -takefocus -variable)) {
        is ( $scale->cget ($option), undef, "Scale configure $option empty becomes undef" );
        is ( $scale->configure ($option)->[4], undef, "Scale $option row current undef" );
    }
    $scale->destroy;
}

# 5. Scrollbar constructor, configure, callback metadata, and empty normalization.
{
    my $scrollbar = $mw->Scrollbar (
        -activebackground    => '#101010',
        -activerelief        => 'flat',
        -background          => '#202020',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -elementborderwidth  => 2,
        -highlightbackground => '#303030',
        -highlightcolor      => '#404040',
        -highlightthickness  => 2,
        -jump                => 1,
        -orient              => 'horizontal',
        -relief              => 'raised',
        -repeatdelay         => 400,
        -repeatinterval      => 50,
        -takefocus           => 1,
        -troughcolor         => '#505050',
        -width               => 20,
    );
    check_widget_current (
        $scrollbar,
        {
            '-activebackground'    => '#101010',
            '-activerelief'        => 'flat',
            '-background'          => '#202020',
            '-borderwidth'         => 4,
            '-command'             => undef,
            '-cursor'              => 'hand2',
            '-elementborderwidth'  => 2,
            '-highlightbackground' => '#303030',
            '-highlightcolor'      => '#404040',
            '-highlightthickness'  => 2,
            '-jump'                => 1,
            '-orient'              => 'horizontal',
            '-relief'              => 'raised',
            '-repeatdelay'         => 400,
            '-repeatinterval'      => 50,
            '-takefocus'           => 1,
            '-troughcolor'         => '#505050',
            '-width'               => 20,
        },
        'Scrollbar constructor'
    );
    check_configure_shape ( $scrollbar, 'Scrollbar constructor' );
    check_row_defaults    ( $scrollbar, \@scrollbar_meta, 'Scrollbar constructor' );

    $scrollbar->configure (
        -activebackground    => '#111111',
        -activerelief        => 'sunken',
        -background          => '#222222',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -elementborderwidth  => 1,
        -highlightbackground => '#333333',
        -highlightcolor      => '#444444',
        -highlightthickness  => 1,
        -jump                => 0,
        -orient              => 'vertical',
        -relief              => 'sunken',
        -repeatdelay         => 500,
        -repeatinterval      => 80,
        -takefocus           => 0,
        -troughcolor         => '#555555',
        -width               => 25,
    );
    check_widget_current (
        $scrollbar,
        {
            '-activebackground'    => '#111111',
            '-activerelief'        => 'sunken',
            '-background'          => '#222222',
            '-borderwidth'         => 3,
            '-command'             => undef,
            '-cursor'              => 'watch',
            '-elementborderwidth'  => 1,
            '-highlightbackground' => '#333333',
            '-highlightcolor'      => '#444444',
            '-highlightthickness'  => 1,
            '-jump'                => 0,
            '-orient'              => 'vertical',
            '-relief'              => 'sunken',
            '-repeatdelay'         => 500,
            '-repeatinterval'      => 80,
            '-takefocus'           => 0,
            '-troughcolor'         => '#555555',
            '-width'               => 25,
        },
        'Scrollbar configured'
    );
    check_configure_shape ( $scrollbar, 'Scrollbar configured' );
    check_row_defaults    ( $scrollbar, \@scrollbar_meta, 'Scrollbar configured' );

    my $command = sub { return 1 };
    $scrollbar->configure ( -command => $command );
    isa_ok ( $scrollbar->cget ('-command'), 'Tk86::Callback', 'Scrollbar command cget Callback' );
    isa_ok ( $scrollbar->configure ('-command')->[4],
        'Tk86::Callback', 'Scrollbar command row current Callback' );
    $scrollbar->configure ( -command => undef, -cursor => '' );
    for my $option (qw(-command -cursor)) {
        is ( $scrollbar->cget ($option), undef, "Scrollbar configure $option empty becomes undef" );
        is ( $scrollbar->configure ($option)->[4], undef, "Scrollbar $option row current undef" );
    }
    $scrollbar->destroy;
}

# 6. Listbox constructor, configure, callbacks, and empty normalization.
{
    my $listbox = $mw->Listbox (
        -activestyle         => 'dotbox',
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -disabledforeground  => '#202020',
        -exportselection     => 0,
        -font                => 'Courier 12',
        -foreground          => '#303030',
        -height              => 15,
        -highlightbackground => '#404040',
        -highlightcolor      => '#505050',
        -highlightthickness  => 2,
        -relief              => 'raised',
        -selectbackground    => '#606060',
        -selectborderwidth   => 3,
        -selectforeground    => '#707070',
        -selectmode          => 'multiple',
        -setgrid             => 1,
        -state               => 'disabled',
        -takefocus           => 1,
        -width               => 30,
    );
    check_widget_current (
        $listbox,
        {
            '-activestyle'         => 'dotbox',
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-cursor'              => 'hand2',
            '-disabledforeground'  => '#202020',
            '-exportselection'     => 0,
            '-font'                => 'Courier 12',
            '-foreground'          => '#303030',
            '-height'              => 15,
            '-highlightbackground' => '#404040',
            '-highlightcolor'      => '#505050',
            '-highlightthickness'  => 2,
            '-relief'              => 'raised',
            '-selectbackground'    => '#606060',
            '-selectborderwidth'   => 3,
            '-selectforeground'    => '#707070',
            '-selectmode'          => 'multiple',
            '-setgrid'             => 1,
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-width'               => 30,
            '-xscrollcommand'      => undef,
            '-yscrollcommand'      => undef,
            '-listvariable'        => undef,
        },
        'Listbox constructor'
    );
    check_configure_shape ( $listbox, 'Listbox constructor' );
    check_row_defaults    ( $listbox, \@listbox_meta, 'Listbox constructor' );

    $listbox->configure (
        -activestyle         => 'underline',
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -disabledforeground  => '#222222',
        -exportselection     => 1,
        -font                => 'Helvetica 14',
        -foreground          => '#333333',
        -height              => 12,
        -highlightbackground => '#444444',
        -highlightcolor      => '#555555',
        -highlightthickness  => 1,
        -relief              => 'sunken',
        -selectbackground    => '#666666',
        -selectborderwidth   => 2,
        -selectforeground    => '#777777',
        -selectmode          => 'extended',
        -setgrid             => 0,
        -state               => 'normal',
        -takefocus           => 0,
        -width               => 40,
    );
    check_widget_current (
        $listbox,
        {
            '-activestyle'         => 'underline',
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-cursor'              => 'watch',
            '-disabledforeground'  => '#222222',
            '-exportselection'     => 1,
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#333333',
            '-height'              => 12,
            '-highlightbackground' => '#444444',
            '-highlightcolor'      => '#555555',
            '-highlightthickness'  => 1,
            '-relief'              => 'sunken',
            '-selectbackground'    => '#666666',
            '-selectborderwidth'   => 2,
            '-selectforeground'    => '#777777',
            '-selectmode'          => 'extended',
            '-setgrid'             => 0,
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-width'               => 40,
            '-xscrollcommand'      => undef,
            '-yscrollcommand'      => undef,
            '-listvariable'        => undef,
        },
        'Listbox configured'
    );
    check_configure_shape ( $listbox, 'Listbox configured' );
    check_row_defaults    ( $listbox, \@listbox_meta, 'Listbox configured' );

    my $xscroll = sub { return 1 };
    my $yscroll = sub { return 1 };
    $listbox->configure ( -xscrollcommand => $xscroll, -yscrollcommand => $yscroll );
    isa_ok ( $listbox->cget ('-xscrollcommand'),
        'Tk86::Callback', 'Listbox xscrollcommand cget Callback' );
    isa_ok ( $listbox->cget ('-yscrollcommand'),
        'Tk86::Callback', 'Listbox yscrollcommand cget Callback' );
    isa_ok ( $listbox->configure ('-xscrollcommand')->[4],
        'Tk86::Callback', 'Listbox xscrollcommand row current Callback' );
    isa_ok ( $listbox->configure ('-yscrollcommand')->[4],
        'Tk86::Callback', 'Listbox yscrollcommand row current Callback' );

    $listbox->configure (
        -cursor         => '',
        -takefocus      => '',
        -xscrollcommand => '',
        -yscrollcommand => '',
        -listvariable   => '',
    );
    for my $option (qw(-cursor -takefocus -xscrollcommand -yscrollcommand -listvariable)) {
        is ( $listbox->cget ($option), undef, "Listbox configure $option empty becomes undef" );
        is ( $listbox->configure ($option)->[4], undef, "Listbox $option row current undef" );
    }
    $listbox->destroy;
}

# 7. Scale/Scrollbar/Listbox aliases in constructor and configure.
{
    for my $entry (
        [ Scale     => \@scale_aliases,     sub { $mw->Scale (@_) } ],
        [ Scrollbar => \@scrollbar_aliases, sub { $mw->Scrollbar (@_) } ],
        [ Listbox   => \@listbox_aliases,   sub { $mw->Listbox (@_) } ],
        )
    {
        my ( $name, $aliases, $make ) = @{$entry};
        my @alias_args = ( -bd => 4, -bg => '#123456' );
        push @alias_args, ( -fg => '#654321' ) if $name ne 'Scrollbar';
        my $widget = $make-> (@alias_args);
        is ( $widget->cget ('-borderwidth'), 4, "$name constructor bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          4, "$name constructor bd cget" );
        is ( $widget->cget ('-background'),  '#123456', "$name constructor bg updates background" );
        is ( $widget->cget ('-bg'),          '#123456', "$name constructor bg cget" );

        if ( $name ne 'Scrollbar' ) {
            is ( $widget->cget ('-foreground'),
                '#654321', "$name constructor fg updates foreground" );
            is ( $widget->cget ('-fg'), '#654321', "$name constructor fg cget" );
        }
        my $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 4,         "$name constructor list bd current" );
        is ( $map->{'-bg'}->[4], '#123456', "$name constructor list bg current" );
        if ( $name ne 'Scrollbar' ) {
            is ( $map->{'-fg'}->[4], '#654321', "$name constructor list fg current" );
        }
        else {
            ok ( !exists $map->{'-fg'}, 'Scrollbar constructor list omits -fg' );
        }

        my @configure_args = ( -bd => 5, -bg => '#223344' );
        push @configure_args, ( -fg => '#556677' ) if $name ne 'Scrollbar';
        $widget->configure (@configure_args);
        is ( $widget->cget ('-borderwidth'), 5,         "$name configure bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          5,         "$name configure bd cget" );
        is ( $widget->cget ('-background'),  '#223344', "$name configure bg updates background" );
        is ( $widget->cget ('-bg'),          '#223344', "$name configure bg cget" );
        if ( $name ne 'Scrollbar' ) {
            is ( $widget->cget ('-foreground'), '#556677',
                "$name configure fg updates foreground" );
            is ( $widget->cget ('-fg'), '#556677', "$name configure fg cget" );
        }
        $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 5,         "$name configured list bd current" );
        is ( $map->{'-bg'}->[4], '#223344', "$name configured list bg current" );
        if ( $name ne 'Scrollbar' ) {
            is ( $map->{'-fg'}->[4], '#556677', "$name configured list fg current" );
        }
        $widget->destroy;
    }
}

$mw->destroy;
done_testing ();
