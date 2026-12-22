use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub expected_class ($mw) {
    return ucfirst( $mw->appname );
}

sub expected_screen () {
    return $ENV{DISPLAY};
}

my @mw_meta = (
    [ '-background',          'background',          'Background',  '#d9d9d9',  '#d9d9d9' ],
    [ '-bd',                  'borderWidth',         'BorderWidth', 0,          0 ],
    [ '-bg',                  'background',          'Background',  '#d9d9d9',  '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth', 0,          0 ],
    [ '-class',               'class',               'Class',       'Toplevel', '__CLASS__' ],
    [ '-colormap',            'colormap',            'Colormap',    '',         undef ],
    [ '-container',           'container',           'Container',   0,          0 ],
    [ '-cursor',              'cursor',              'Cursor',      '',         undef ],
    [ '-fg',                  'foreground',          'Foreground',  'Black',    'Black' ],
    [ '-foreground',          'foreground',          'Foreground',  'Black',    'Black' ],
    [ '-height',              'height',              'Height',      0,          0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-menu',                'menu',                'Menu',                '',        undef ],
    [ '-overanchor',          undef,                 undef,                 undef,     undef ],
    [ '-padx',                'padX',                'Pad',                 0,         0 ],
    [ '-pady',                'padY',                'Pad',                 0,         0 ],
    [ '-popanchor',           undef,                 undef,                 undef,     undef ],
    [ '-popover',             undef,                 undef,                 undef,     undef ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-screen',              'screen',              'Screen',    '',          '__SCREEN__' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus', 0,           0 ],
    [ '-title',               undef,                 undef,       '__CLASS__', '__TITLE__' ],
    [ '-use',                 'use',                 'Use',       '',          undef ],
    [ '-visual',              'visual',              'Visual',    '',          undef ],
    [ '-width',               'width',               'Width',     0,           0 ],
);

my @alias_options = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
);

sub resolve_expected {
    my ( $value, $widget ) = @_;
    return $widget->class     if defined($value) && $value eq '__CLASS__';
    return expected_screen () if defined($value) && $value eq '__SCREEN__';
    return $widget->title     if defined($value) && $value eq '__TITLE__';
    return $value;
}

sub check_row_values {
    my ( $row, $spec, $label, $widget ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,                                "$label $option row option" );
    is ( $row->[1], $db,                                    "$label $option database name" );
    is ( $row->[2], $class,                                 "$label $option class name" );
    is ( $row->[3], resolve_expected ( $default, $widget ), "$label $option row default" );
    is ( $row->[4], resolve_expected ( $current, $widget ), "$label $option row current" );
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
    my @order = map { ref($_) eq 'ARRAY' ? $_->[0] : () } @{$rows};
    is (
        join( ',', @order ),
        join( ',', map { $_->[0] } @mw_meta ),
        "$label configure row order matches Tk 8.4"
    );
    return row_map ($widget);
}

sub check_widget_defaults {
    my ( $widget, $meta, $aliases, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        is (
            $widget->cget ($option),
            resolve_expected ( $current, $widget ),
            "$label cget $option"
        );
        my $row = $widget->configure ($option);
        if ( $option eq '-bd' || $option eq '-bg' ) {
            my $canonical = $option eq '-bd' ? '-borderwidth' : '-background';
            my $long      = $widget->configure ($canonical);
            is ( $row->[0], $canonical, "$label query $option row canonical option" );
            for my $index ( 1 .. 4 ) {
                is ( $row->[$index], $long->[$index],
                    "$label query $option field $index matches canonical row" );
            }
        }
        else {
            check_row_values ( $row, $spec, "$label query", $widget );
        }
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
        my $row  = $widget->configure ($option);
        is ( $widget->cget ($option), $want, "$label cget $option" );
        is ( $row->[4],               $want, "$label row $option current" );
    }
    return;
}

sub check_row_defaults {
    my ( $widget, $meta, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my $row = $widget->configure ( $spec->[0] );
        is (
            $row->[3],
            resolve_expected ( $spec->[3], $widget ),
            "$label $spec->[0] row default stays"
        );
    }
    return;
}

# 1. MainWindow Tk 8.4 defaults, class derivation, title, and option metadata.
my $mw = Tk86::MainWindow->new;
{
    my $class = expected_class ($mw);
    is ( $mw->class,            $class, 'MainWindow class derives from script name' );
    is ( $mw->winfo ('class'),  $class, 'MainWindow winfo class matches derived class' );
    is ( $mw->cget ('-class'),  $class, 'MainWindow class option matches derived class' );
    is ( $mw->cget ('-title'),  $class, 'MainWindow title defaults to class' );
    is ( $mw->title,            $class, 'MainWindow wm title defaults to class' );
    is ( $mw->cget ('-screen'), expected_screen (), 'MainWindow screen defaults to display' );
    is ( $mw->cget ('-fg'),     'Black',            'MainWindow foreground default is Black' );
    is ( $mw->cget ('-foreground'),     'Black', 'MainWindow foreground alias default is Black' );
    is ( $mw->cget ('-highlightcolor'), 'Black', 'MainWindow highlightcolor default is Black' );
    is ( join( ',', $mw->bindtags ),
        'Tk86::MainWindow,.,all', 'MainWindow bindtags match Tk 8.4 main window shape' );

    my $old_app = $mw->appname;
    $mw->appname ('Stage54Changed');
    is ( $mw->appname, 'Stage54Changed', 'MainWindow appname can be changed' );
    is ( $mw->class,   $class,           'MainWindow class stays after appname change' );
    is ( $mw->title,   $class,           'MainWindow title stays after appname change' );
    $mw->appname ($old_app);

    check_widget_defaults ( $mw, \@mw_meta, \@alias_options, 'MainWindow' );
    my $fg_row = $mw->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'MainWindow configure -fg query names alias' );
    is ( $fg_row->[1], 'foreground', 'MainWindow fg row database' );
    is ( $fg_row->[2], 'Foreground', 'MainWindow fg row class' );
    is ( $fg_row->[3], 'Black',      'MainWindow fg row default' );
    is ( $fg_row->[4], 'Black',      'MainWindow fg row current' );
}
$mw->destroy;

# 2. MainWindow normal constructor options and configure updates.
{
    my $app = Tk86::MainWindow->new (
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -foreground          => '#404040',
        -height              => 100,
        -highlightbackground => '#202020',
        -highlightcolor      => '#303030',
        -highlightthickness  => 2,
        -menu                => '',
        -overanchor          => 'se',
        -padx                => 3,
        -pady                => 4,
        -popanchor           => 'nw',
        -popover             => 'cursor',
        -relief              => 'raised',
        -takefocus           => 1,
        -title               => 'Initial',
        -width               => 200,
    );
    my $class = expected_class ($app);
    check_widget_current (
        $app,
        {
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-class'               => $class,
            '-colormap'            => undef,
            '-container'           => 0,
            '-cursor'              => 'hand2',
            '-foreground'          => '#404040',
            '-height'              => 100,
            '-highlightbackground' => '#202020',
            '-highlightcolor'      => '#303030',
            '-highlightthickness'  => 2,
            '-menu'                => undef,
            '-overanchor'          => 'se',
            '-padx'                => 3,
            '-pady'                => 4,
            '-popanchor'           => 'nw',
            '-popover'             => 'cursor',
            '-relief'              => 'raised',
            '-screen'              => expected_screen (),
            '-takefocus'           => 1,
            '-title'               => 'Initial',
            '-use'                 => undef,
            '-visual'              => undef,
            '-width'               => 200,
        },
        'MainWindow constructor'
    );
    check_configure_shape ( $app, 'MainWindow constructor' );
    check_row_defaults    ( $app, \@mw_meta, 'MainWindow constructor' );
    is ( $app->title, 'Initial', 'MainWindow constructor updates wm title' );
    is ( $app->configure ('-title')->[3],
        $class, 'MainWindow title row default stays class after title constructor' );

    $app->configure (
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -fg                  => '#444444',
        -height              => 150,
        -highlightbackground => '#222222',
        -highlightcolor      => '#333333',
        -highlightthickness  => 1,
        -overanchor          => 'n',
        -padx                => 5,
        -pady                => 6,
        -popanchor           => 'c',
        -popover             => 'widget',
        -relief              => 'sunken',
        -takefocus           => 0,
        -title               => 'Renamed',
        -width               => 250,
    );
    check_widget_current (
        $app,
        {
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-class'               => $class,
            '-colormap'            => undef,
            '-container'           => 0,
            '-cursor'              => 'watch',
            '-foreground'          => '#444444',
            '-height'              => 150,
            '-highlightbackground' => '#222222',
            '-highlightcolor'      => '#333333',
            '-highlightthickness'  => 1,
            '-menu'                => undef,
            '-overanchor'          => 'n',
            '-padx'                => 5,
            '-pady'                => 6,
            '-popanchor'           => 'c',
            '-popover'             => 'widget',
            '-relief'              => 'sunken',
            '-screen'              => expected_screen (),
            '-takefocus'           => 0,
            '-title'               => 'Renamed',
            '-use'                 => undef,
            '-visual'              => undef,
            '-width'               => 250,
        },
        'MainWindow configured'
    );
    is ( $app->title,                  'Renamed', 'MainWindow configure updates wm title' );
    is ( $app->configure ('-fg')->[4], '#444444', 'MainWindow configure -fg row current' );
    check_configure_shape ( $app, 'MainWindow configured' );
    check_row_defaults    ( $app, \@mw_meta, 'MainWindow configured' );

    $app->configure ( -cursor => '', -menu => '' );
    is ( $app->cget ('-cursor'),           undef, 'MainWindow empty cursor becomes undef' );
    is ( $app->cget ('-menu'),             undef, 'MainWindow empty menu becomes undef' );
    is ( $app->configure ('-cursor')->[4], undef, 'MainWindow cursor row current undef' );
    is ( $app->configure ('-menu')->[4],   undef, 'MainWindow menu row current undef' );

    $app->configure ( -bd => 6, -bg => '#223344' );
    is ( $app->cget ('-borderwidth'), 6,         'MainWindow configure bd updates borderwidth' );
    is ( $app->cget ('-bd'),          6,         'MainWindow configure bd cget' );
    is ( $app->cget ('-background'),  '#223344', 'MainWindow configure bg updates background' );
    is ( $app->cget ('-bg'),          '#223344', 'MainWindow configure bg cget' );
    my $map = row_map ($app);
    is ( $map->{'-bd'}->[4], 6,         'MainWindow configured list bd current' );
    is ( $map->{'-bg'}->[4], '#223344', 'MainWindow configured list bg current' );
    is ( $app->configure ('-bd')->[0],
        '-borderwidth', 'MainWindow configure -bd query resolves canonical option' );
    $app->destroy;
}

# 3. MainWindow creation-only options, custom class, and -name behavior.
{
    my $custom = Tk86::MainWindow->new (
        -class     => 'CustomClass',
        -colormap  => 'custom-map',
        -container => 0,
        -name      => 'renamedapp',
        -screen    => expected_screen (),
        -use       => 'use-id',
        -visual    => 'default',
    );
    is ( $custom->class, 'CustomClass', 'MainWindow constructor class option' );
    is ( $custom->winfo ('class'),
        'CustomClass', 'MainWindow winfo class honors constructor class' );
    is ( $custom->cget ('-class'), 'CustomClass',
        'MainWindow cget class honors constructor class' );
    is ( $custom->cget ('-title'),
        'CustomClass', 'MainWindow default title honors constructor class' );
    is ( $custom->title,   'CustomClass', 'MainWindow wm title honors constructor class' );
    is ( $custom->appname, 'renamedapp',  'MainWindow -name constructor changes appname' );
    is ( $custom->cget ('-colormap'),  'custom-map',       'MainWindow constructor colormap' );
    is ( $custom->cget ('-container'), 0,                  'MainWindow constructor container' );
    is ( $custom->cget ('-screen'),    expected_screen (), 'MainWindow constructor screen' );
    is ( $custom->cget ('-use'),       'use-id',           'MainWindow constructor use' );
    is ( $custom->cget ('-visual'),    'default',          'MainWindow constructor visual' );
    my $map = check_configure_shape ( $custom, 'MainWindow custom class' );

    for my $option (qw(-colormap -container -screen -use -visual)) {
        my $spec = ( grep { $_->[0] eq $option } @mw_meta )[0];
        ok ( exists $map->{$option}, "MainWindow custom class configure exposes $option" );
        is (
            $map->{$option}->[3],
            resolve_expected ( $spec->[3], $custom ),
            "MainWindow custom class $option row default stays"
        );
    }
    is ( $map->{'-colormap'}->[4],  'custom-map', 'MainWindow custom class colormap current' );
    is ( $map->{'-container'}->[4], 0,            'MainWindow custom class container current' );
    is ( $map->{'-screen'}->[4],    expected_screen (), 'MainWindow custom class screen current' );
    is ( $map->{'-use'}->[4],       'use-id',           'MainWindow custom class use current' );
    is ( $map->{'-visual'}->[4],    'default',          'MainWindow custom class visual current' );
    is ( $map->{'-title'}->[3], 'CustomClass',
        'MainWindow custom class title default stays class' );

    for my $pair (
        [ '-class',     'Other' ],
        [ '-colormap',  'other' ],
        [ '-container', 1 ],
        [ '-screen',    expected_screen () ],
        [ '-use',       'other' ],
        [ '-visual',    'other' ],
        )
    {
        my ( $option, $value ) = @{$pair};
        my $ok = eval { $custom->configure ( $option => $value ); 1 };
        ok   ( !$ok, "MainWindow configure $option is creation-only" );
        like ( $@, qr/can't modify/, "MainWindow configure $option rejects after creation" );
    }
    $custom->destroy;
}

done_testing ();
