use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86          ();
use Tk86::Entry   ();
use Tk86::Spinbox ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @entry_meta = (
    [ '-background',          'background',          'Background',         '#d9d9d9',  '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',        2,          2 ],
    [ '-cursor',              'cursor',              'Cursor',             'xterm',    'xterm' ],
    [ '-disabledbackground',  'disabledBackground',  'DisabledBackground', '#d9d9d9',  '#d9d9d9' ],
    [ '-disabledforeground',  'disabledForeground',  'DisabledForeground', '#a3a3a3',  '#a3a3a3' ],
    [ '-exportselection',     'exportSelection',     'ExportSelection',    1,          1 ],
    [ '-font',                'font',                'Font',       'Helvetica -12',    '__FONT__' ],
    [ '-foreground',          'foreground',          'Foreground', 'Black',            'Black' ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-insertbackground',    'insertBackground',    'Foreground',          'Black',   'Black' ],
    [ '-insertborderwidth',   'insertBorderWidth',   'BorderWidth',         0,         0 ],
    [ '-insertofftime',       'insertOffTime',       'OffTime',             300,       300 ],
    [ '-insertontime',        'insertOnTime',        'OnTime',              600,       600 ],
    [ '-insertwidth',         'insertWidth',         'InsertWidth',         2,         2 ],
    [ '-invalidcommand',      'invalidCommand',      'InvalidCommand',      '',        undef ],
    [ '-justify',             'justify',             'Justify',             'left',    'left' ],
    [ '-readonlybackground',  'readonlyBackground',  'ReadonlyBackground',  '#d9d9d9', '#d9d9d9' ],
    [ '-relief',              'relief',              'Relief',              'sunken',  'sunken' ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#c3c3c3', '#c3c3c3' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-show',                'show',                'Show',                undef,     undef ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     undef ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-validate',            'validate',            'Validate',            'none',    'none' ],
    [ '-validatecommand',     'validateCommand',     'ValidateCommand',     undef,     undef ],
    [ '-width',               'width',               'Width',               20,        20 ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',        undef ],
);

my @spin_meta = (
    [ '-activebackground',    'activeBackground',    'Background',         '#ececec',  '#ececec' ],
    [ '-background',          'background',          'Background',         '#d9d9d9',  '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',        2,          2 ],
    [ '-buttonbackground',    'Button.background',   'Background',         '#d9d9d9',  '#d9d9d9' ],
    [ '-buttoncursor',        'Button.cursor',       'Cursor',             '',         undef ],
    [ '-buttondownrelief',    'Button.relief',       'Relief',             'raised',   'raised' ],
    [ '-buttonuprelief',      'Button.relief',       'Relief',             'raised',   'raised' ],
    [ '-command',             'command',             'Command',            '',         undef ],
    [ '-cursor',              'cursor',              'Cursor',             'xterm',    'xterm' ],
    [ '-disabledbackground',  'disabledBackground',  'DisabledBackground', '#d9d9d9',  '#d9d9d9' ],
    [ '-disabledforeground',  'disabledForeground',  'DisabledForeground', '#a3a3a3',  '#a3a3a3' ],
    [ '-exportselection',     'exportSelection',     'ExportSelection',    1,          1 ],
    [ '-font',                'font',                'Font',       'Helvetica -12',    '__FONT__' ],
    [ '-foreground',          'foreground',          'Foreground', 'Black',            'Black' ],
    [ '-format',              'format',              'Format',     '',                 undef ],
    [ '-from',                'from',                'From',       0,                  0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-increment',           'increment',           'Increment',           1,         1 ],
    [ '-insertbackground',    'insertBackground',    'Foreground',          'Black',   'Black' ],
    [ '-insertborderwidth',   'insertBorderWidth',   'BorderWidth',         0,         0 ],
    [ '-insertofftime',       'insertOffTime',       'OffTime',             300,       300 ],
    [ '-insertontime',        'insertOnTime',        'OnTime',              600,       600 ],
    [ '-insertwidth',         'insertWidth',         'InsertWidth',         2,         2 ],
    [ '-invalidcommand',      'invalidCommand',      'InvalidCommand',      '',        undef ],
    [ '-justify',             'justify',             'Justify',             'left',    'left' ],
    [ '-relief',              'relief',              'Relief',              'sunken',  'sunken' ],
    [ '-readonlybackground',  'readonlyBackground',  'ReadonlyBackground',  '#d9d9d9', '#d9d9d9' ],
    [ '-repeatdelay',         'repeatDelay',         'RepeatDelay',         400,       400 ],
    [ '-repeatinterval',      'repeatInterval',      'RepeatInterval',      100,       100 ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#c3c3c3', '#c3c3c3' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     undef ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-to',                  'to',                  'To',                  0,         0 ],
    [ '-validate',            'validate',            'Validate',            'none',    'none' ],
    [ '-validatecommand',     'validateCommand',     'ValidateCommand',     undef,     undef ],
    [ '-values',              'values',              'Values',              '',        undef ],
    [ '-width',               'width',               'Width',               20,        20 ],
    [ '-wrap',                'wrap',                'Wrap',                0,         0 ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',        undef ],
);

my @aliases = (
    [ '-bd',     'borderWidth',     'BorderWidth',     '-borderwidth' ],
    [ '-bg',     'background',      'Background',      '-background' ],
    [ '-fg',     'foreground',      'Foreground',      '-foreground' ],
    [ '-vcmd',   'validateCommand', 'ValidateCommand', '-validatecommand' ],
    [ '-invcmd', 'invalidCommand',  'InvalidCommand',  '-invalidcommand' ],
);

sub check_row_values {
    my ( $row, $spec, $label ) = @_;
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
    elsif ( defined($current) && $current eq '__SCALAR__' ) {
        is ( ref( $row->[4] ), 'SCALAR', "$label $option row current scalar ref" );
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
    my ( $widget, $meta, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        if ( defined($current) && $current eq '__FONT__' ) {
            is ( ref( $widget->cget ($option) ), 'Tk86::Font', "$label cget $option font object" );
            is ( scalar( $widget->cget ($option) ), $default,  "$label cget $option font name" );
        }
        else {
            is ( $widget->cget ($option), $current, "$label cget $option" );
        }
        my $row = $widget->configure ($option);
        check_row_values ( $row, $spec, "$label query" );
    }
    for my $alias (@aliases) {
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
        check_row_values ( $map->{$option}, $spec, "$label list" );
    }
    for my $alias (@aliases) {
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

# 1. Entry Tk 8.4 defaults and option metadata.
{
    my $entry = $mw->Entry;
    isa_ok ( $entry, 'Tk86::Entry' );
    check_widget_defaults ( $entry, \@entry_meta, 'Entry' );
    $entry->destroy;
}

# 2. Spinbox Tk 8.4 defaults and option metadata.
{
    my $spin = $mw->Spinbox;
    isa_ok ( $spin, 'Tk86::Spinbox' );
    check_widget_defaults ( $spin, \@spin_meta, 'Spinbox' );
    is ( $spin->cget ('-from'),      '0', 'Spinbox from default string' );
    is ( $spin->cget ('-to'),        '0', 'Spinbox to default string' );
    is ( $spin->cget ('-increment'), '1', 'Spinbox increment default string' );
    $spin->destroy;
}

# 3. Entry constructor, configure, empty normalization, and callbacks.
{
    my $variable = 'initial';
    my $entry    = $mw->Entry (
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'watch',
        -disabledbackground  => '#202020',
        -disabledforeground  => '#303030',
        -exportselection     => 0,
        -font                => 'Courier 12',
        -foreground          => '#404040',
        -highlightbackground => '#505050',
        -highlightcolor      => '#606060',
        -highlightthickness  => 2,
        -insertbackground    => '#707070',
        -insertborderwidth   => 1,
        -insertofftime       => 400,
        -insertontime        => 700,
        -insertwidth         => 3,
        -justify             => 'right',
        -readonlybackground  => '#808080',
        -relief              => 'raised',
        -selectbackground    => '#909090',
        -selectborderwidth   => 2,
        -selectforeground    => '#a0a0a0',
        -show                => '*',
        -state               => 'disabled',
        -takefocus           => 1,
        -textvariable        => \$variable,
        -validate            => 'key',
        -width               => 30,
    );
    check_widget_current (
        $entry,
        {
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-cursor'              => 'watch',
            '-disabledbackground'  => '#202020',
            '-disabledforeground'  => '#303030',
            '-exportselection'     => 0,
            '-font'                => 'Courier 12',
            '-foreground'          => '#404040',
            '-highlightbackground' => '#505050',
            '-highlightcolor'      => '#606060',
            '-highlightthickness'  => 2,
            '-insertbackground'    => '#707070',
            '-insertborderwidth'   => 1,
            '-insertofftime'       => 400,
            '-insertontime'        => 700,
            '-insertwidth'         => 3,
            '-invalidcommand'      => undef,
            '-justify'             => 'right',
            '-readonlybackground'  => '#808080',
            '-relief'              => 'raised',
            '-selectbackground'    => '#909090',
            '-selectborderwidth'   => 2,
            '-selectforeground'    => '#a0a0a0',
            '-show'                => '*',
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-textvariable'        => \$variable,
            '-validate'            => 'key',
            '-validatecommand'     => undef,
            '-width'               => 30,
            '-xscrollcommand'      => undef,
        },
        'Entry constructor'
    );
    check_configure_shape ( $entry, 'Entry constructor' );
    check_row_defaults    ( $entry, \@entry_meta, 'Entry constructor' );

    my $other = 'second';
    $entry->configure (
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'hand2',
        -disabledbackground  => '#222222',
        -disabledforeground  => '#333333',
        -exportselection     => 1,
        -font                => 'Helvetica 14',
        -foreground          => '#444444',
        -highlightbackground => '#555555',
        -highlightcolor      => '#666666',
        -highlightthickness  => 1,
        -insertbackground    => '#777777',
        -insertborderwidth   => 0,
        -insertofftime       => 500,
        -insertontime        => 800,
        -insertwidth         => 4,
        -justify             => 'center',
        -readonlybackground  => '#888888',
        -relief              => 'sunken',
        -selectbackground    => '#999999',
        -selectborderwidth   => 3,
        -selectforeground    => '#aaaaaa',
        -show                => '#',
        -state               => 'normal',
        -takefocus           => 0,
        -textvariable        => \$other,
        -validate            => 'all',
        -width               => 40,
    );
    check_widget_current (
        $entry,
        {
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-cursor'              => 'hand2',
            '-disabledbackground'  => '#222222',
            '-disabledforeground'  => '#333333',
            '-exportselection'     => 1,
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#444444',
            '-highlightbackground' => '#555555',
            '-highlightcolor'      => '#666666',
            '-highlightthickness'  => 1,
            '-insertbackground'    => '#777777',
            '-insertborderwidth'   => 0,
            '-insertofftime'       => 500,
            '-insertontime'        => 800,
            '-insertwidth'         => 4,
            '-invalidcommand'      => undef,
            '-justify'             => 'center',
            '-readonlybackground'  => '#888888',
            '-relief'              => 'sunken',
            '-selectbackground'    => '#999999',
            '-selectborderwidth'   => 3,
            '-selectforeground'    => '#aaaaaa',
            '-show'                => '#',
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-textvariable'        => \$other,
            '-validate'            => 'all',
            '-validatecommand'     => undef,
            '-width'               => 40,
            '-xscrollcommand'      => undef,
        },
        'Entry configured'
    );
    check_configure_shape ( $entry, 'Entry configured' );
    check_row_defaults    ( $entry, \@entry_meta, 'Entry configured' );

    $entry->configure (
        -show            => '',
        -takefocus       => '',
        -textvariable    => '',
        -validatecommand => '',
        -invalidcommand  => '',
        -xscrollcommand  => '',
    );

    for my $option (
        qw(-show -takefocus -textvariable -validatecommand -invalidcommand -xscrollcommand))
    {
        is ( $entry->cget ($option), undef, "Entry configure $option empty becomes undef" );
        is ( $entry->configure ($option)->[4], undef, "Entry $option row current undef" );
    }

    my $validate = sub { return 1 };
    my $invalid  = sub { return 0 };
    $entry->configure ( -validatecommand => $validate, -invalidcommand => $invalid );
    isa_ok ( $entry->cget ('-validatecommand'),
        'Tk86::Callback', 'Entry validatecommand cget Callback' );
    isa_ok ( $entry->cget ('-vcmd'), 'Tk86::Callback', 'Entry vcmd alias cget Callback' );
    isa_ok ( $entry->cget ('-invalidcommand'),
        'Tk86::Callback', 'Entry invalidcommand cget Callback' );
    isa_ok ( $entry->cget ('-invcmd'), 'Tk86::Callback', 'Entry invcmd alias cget Callback' );
    my $map = row_map ($entry);
    isa_ok ( $map->{'-validatecommand'}->[4],
        'Tk86::Callback', 'Entry validatecommand row current Callback' );
    isa_ok ( $map->{'-vcmd'}->[4], 'Tk86::Callback', 'Entry vcmd row current Callback' );
    isa_ok ( $map->{'-invalidcommand'}->[4],
        'Tk86::Callback', 'Entry invalidcommand row current Callback' );
    isa_ok ( $map->{'-invcmd'}->[4], 'Tk86::Callback', 'Entry invcmd row current Callback' );
    is ( $entry->configure ('-vcmd')->[0],
        '-validatecommand', 'Entry configure -vcmd resolves validatecommand' );
    is ( $entry->configure ('-invcmd')->[0],
        '-invalidcommand', 'Entry configure -invcmd resolves invalidcommand' );
    $entry->destroy;
}

# 4. Spinbox constructor, configure, numeric normalization, empty values.
{
    my $variable = 5;
    my $spin     = $mw->Spinbox (
        -activebackground    => '#101010',
        -background          => '#202020',
        -borderwidth         => 4,
        -buttonbackground    => '#303030',
        -buttoncursor        => 'watch',
        -buttondownrelief    => 'flat',
        -buttonuprelief      => 'sunken',
        -cursor              => 'hand2',
        -disabledbackground  => '#404040',
        -disabledforeground  => '#505050',
        -exportselection     => 0,
        -font                => 'Courier 12',
        -foreground          => '#606060',
        -format              => '%.2f',
        -from                => 5,
        -highlightbackground => '#707070',
        -highlightcolor      => '#808080',
        -highlightthickness  => 2,
        -increment           => 2.5,
        -insertbackground    => '#909090',
        -insertborderwidth   => 1,
        -insertofftime       => 400,
        -insertontime        => 700,
        -insertwidth         => 3,
        -justify             => 'right',
        -readonlybackground  => '#a0a0a0',
        -relief              => 'raised',
        -repeatdelay         => 300,
        -repeatinterval      => 50,
        -selectbackground    => '#b0b0b0',
        -selectborderwidth   => 2,
        -selectforeground    => '#c0c0c0',
        -state               => 'disabled',
        -takefocus           => 1,
        -textvariable        => \$variable,
        -to                  => 20,
        -validate            => 'key',
        -values              => [qw(one two)],
        -width               => 30,
        -wrap                => 1,
    );
    check_widget_current (
        $spin,
        {
            '-activebackground'    => '#101010',
            '-background'          => '#202020',
            '-borderwidth'         => 4,
            '-buttonbackground'    => '#303030',
            '-buttoncursor'        => 'watch',
            '-buttondownrelief'    => 'flat',
            '-buttonuprelief'      => 'sunken',
            '-command'             => undef,
            '-cursor'              => 'hand2',
            '-disabledbackground'  => '#404040',
            '-disabledforeground'  => '#505050',
            '-exportselection'     => 0,
            '-font'                => 'Courier 12',
            '-foreground'          => '#606060',
            '-format'              => '%.2f',
            '-from'                => '5',
            '-highlightbackground' => '#707070',
            '-highlightcolor'      => '#808080',
            '-highlightthickness'  => 2,
            '-increment'           => '2.5',
            '-insertbackground'    => '#909090',
            '-insertborderwidth'   => 1,
            '-insertofftime'       => 400,
            '-insertontime'        => 700,
            '-insertwidth'         => 3,
            '-invalidcommand'      => undef,
            '-justify'             => 'right',
            '-readonlybackground'  => '#a0a0a0',
            '-relief'              => 'raised',
            '-repeatdelay'         => 300,
            '-repeatinterval'      => 50,
            '-selectbackground'    => '#b0b0b0',
            '-selectborderwidth'   => 2,
            '-selectforeground'    => '#c0c0c0',
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-textvariable'        => \$variable,
            '-to'                  => '20',
            '-validate'            => 'key',
            '-validatecommand'     => undef,
            '-values'              => 'one two',
            '-width'               => 30,
            '-wrap'                => 1,
            '-xscrollcommand'      => undef,
        },
        'Spinbox constructor'
    );
    check_configure_shape ( $spin, 'Spinbox constructor' );
    check_row_defaults    ( $spin, \@spin_meta, 'Spinbox constructor' );

    my $other = 10;
    $spin->configure (
        -activebackground    => '#111111',
        -background          => '#222222',
        -borderwidth         => 3,
        -buttonbackground    => '#333333',
        -buttoncursor        => 'hand2',
        -buttondownrelief    => 'sunken',
        -buttonuprelief      => 'flat',
        -cursor              => 'watch',
        -disabledbackground  => '#444444',
        -disabledforeground  => '#555555',
        -exportselection     => 1,
        -font                => 'Helvetica 14',
        -foreground          => '#666666',
        -format              => '%.1f',
        -from                => 0,
        -highlightbackground => '#777777',
        -highlightcolor      => '#888888',
        -highlightthickness  => 1,
        -increment           => 10,
        -insertbackground    => '#999999',
        -insertborderwidth   => 0,
        -insertofftime       => 500,
        -insertontime        => 800,
        -insertwidth         => 4,
        -justify             => 'center',
        -readonlybackground  => '#aaaaaa',
        -relief              => 'sunken',
        -repeatdelay         => 500,
        -repeatinterval      => 80,
        -selectbackground    => '#bbbbbb',
        -selectborderwidth   => 3,
        -selectforeground    => '#cccccc',
        -state               => 'normal',
        -takefocus           => 0,
        -textvariable        => \$other,
        -to                  => 100,
        -validate            => 'all',
        -values              => 'a b',
        -width               => 40,
        -wrap                => 0,
    );
    check_widget_current (
        $spin,
        {
            '-activebackground'    => '#111111',
            '-background'          => '#222222',
            '-borderwidth'         => 3,
            '-buttonbackground'    => '#333333',
            '-buttoncursor'        => 'hand2',
            '-buttondownrelief'    => 'sunken',
            '-buttonuprelief'      => 'flat',
            '-command'             => undef,
            '-cursor'              => 'watch',
            '-disabledbackground'  => '#444444',
            '-disabledforeground'  => '#555555',
            '-exportselection'     => 1,
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#666666',
            '-format'              => '%.1f',
            '-from'                => '0',
            '-highlightbackground' => '#777777',
            '-highlightcolor'      => '#888888',
            '-highlightthickness'  => 1,
            '-increment'           => '10',
            '-insertbackground'    => '#999999',
            '-insertborderwidth'   => 0,
            '-insertofftime'       => 500,
            '-insertontime'        => 800,
            '-insertwidth'         => 4,
            '-invalidcommand'      => undef,
            '-justify'             => 'center',
            '-readonlybackground'  => '#aaaaaa',
            '-relief'              => 'sunken',
            '-repeatdelay'         => 500,
            '-repeatinterval'      => 80,
            '-selectbackground'    => '#bbbbbb',
            '-selectborderwidth'   => 3,
            '-selectforeground'    => '#cccccc',
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-textvariable'        => \$other,
            '-to'                  => '100',
            '-validate'            => 'all',
            '-validatecommand'     => undef,
            '-values'              => 'a b',
            '-width'               => 40,
            '-wrap'                => 0,
            '-xscrollcommand'      => undef,
        },
        'Spinbox configured'
    );
    check_configure_shape ( $spin, 'Spinbox configured' );
    check_row_defaults    ( $spin, \@spin_meta, 'Spinbox configured' );

    $spin->configure (
        -buttoncursor    => '',
        -command         => '',
        -format          => '',
        -invalidcommand  => '',
        -takefocus       => '',
        -textvariable    => '',
        -validatecommand => '',
        -values          => '',
        -xscrollcommand  => '',
    );

    for my $option (
        qw(-buttoncursor -command -format -invalidcommand -takefocus
        -textvariable -validatecommand -values -xscrollcommand)
        )
    {
        is ( $spin->cget ($option), undef, "Spinbox configure $option empty becomes undef" );
        is ( $spin->configure ($option)->[4], undef, "Spinbox $option row current undef" );
    }
    $spin->destroy;
}

# 5. Entry/Spinbox aliases in constructor, configure, and callback metadata.
{
    for my $entry ( [ Entry => sub { $mw->Entry (@_) } ],
        [ Spinbox => sub { $mw->Spinbox (@_) } ], )
    {
        my ( $name, $make ) = @{$entry};
        my $validate = sub { return 1 };
        my $invalid  = sub { return 0 };
        my $widget   = $make-> (
            -bd     => 4,
            -bg     => '#123456',
            -fg     => '#654321',
            -vcmd   => $validate,
            -invcmd => $invalid,
        );
        is ( $widget->cget ('-borderwidth'), 4, "$name constructor bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          4, "$name constructor bd cget" );
        is ( $widget->cget ('-background'),  '#123456', "$name constructor bg updates background" );
        is ( $widget->cget ('-bg'),          '#123456', "$name constructor bg cget" );
        is ( $widget->cget ('-foreground'),  '#654321', "$name constructor fg updates foreground" );
        is ( $widget->cget ('-fg'),          '#654321', "$name constructor fg cget" );
        isa_ok ( $widget->cget ('-validatecommand'),
            'Tk86::Callback', "$name constructor vcmd updates validatecommand" );
        isa_ok ( $widget->cget ('-vcmd'), 'Tk86::Callback', "$name constructor vcmd cget" );
        isa_ok ( $widget->cget ('-invalidcommand'),
            'Tk86::Callback', "$name constructor invcmd updates invalidcommand" );
        isa_ok ( $widget->cget ('-invcmd'), 'Tk86::Callback', "$name constructor invcmd cget" );
        my $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 4,         "$name constructor list bd current" );
        is ( $map->{'-bg'}->[4], '#123456', "$name constructor list bg current" );
        is ( $map->{'-fg'}->[4], '#654321', "$name constructor list fg current" );
        isa_ok ( $map->{'-vcmd'}->[4], 'Tk86::Callback', "$name constructor list vcmd current" );
        isa_ok ( $map->{'-invcmd'}->[4], 'Tk86::Callback',
            "$name constructor list invcmd current" );

        my $validate2 = sub { return 0 };
        my $invalid2  = sub { return 1 };
        $widget->configure (
            -bd     => 5,
            -bg     => '#223344',
            -fg     => '#556677',
            -vcmd   => $validate2,
            -invcmd => $invalid2,
        );
        is ( $widget->cget ('-borderwidth'), 5,         "$name configure bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          5,         "$name configure bd cget" );
        is ( $widget->cget ('-background'),  '#223344', "$name configure bg updates background" );
        is ( $widget->cget ('-bg'),          '#223344', "$name configure bg cget" );
        is ( $widget->cget ('-foreground'),  '#556677', "$name configure fg updates foreground" );
        is ( $widget->cget ('-fg'),          '#556677', "$name configure fg cget" );
        isa_ok ( $widget->cget ('-vcmd'),   'Tk86::Callback', "$name configure vcmd cget" );
        isa_ok ( $widget->cget ('-invcmd'), 'Tk86::Callback', "$name configure invcmd cget" );
        $map = row_map ($widget);
        is     ( $map->{'-bd'}->[4], 5,         "$name configured list bd current" );
        is     ( $map->{'-bg'}->[4], '#223344', "$name configured list bg current" );
        is     ( $map->{'-fg'}->[4], '#556677', "$name configured list fg current" );
        isa_ok ( $map->{'-vcmd'}->[4],   'Tk86::Callback', "$name configured list vcmd current" );
        isa_ok ( $map->{'-invcmd'}->[4], 'Tk86::Callback', "$name configured list invcmd current" );
        $widget->destroy;
    }
}

$mw->destroy;
done_testing ();
