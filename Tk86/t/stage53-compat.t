use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86              ();
use Tk86::Frame       ();
use Tk86::Labelframe  ();
use Tk86::Panedwindow ();
use Tk86::Toplevel    ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @frame_meta = (
    [ '-background',          'background',          'Background',          '#d9d9d9', '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',         0,         0 ],
    [ '-class',               'class',               'Class',               'Frame',   'Frame' ],
    [ '-colormap',            'colormap',            'Colormap',            '',        undef ],
    [ '-container',           'container',           'Container',           0,         0 ],
    [ '-cursor',              'cursor',              'Cursor',              '',        undef ],
    [ '-foreground',          'foreground',          'Foreground',          'Black',   'Black' ],
    [ '-height',              'height',              'Height',              0,         0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-label',               undef,                 undef,                 undef,     undef ],
    [ '-labelPack',           undef,                 undef,                 undef,  '__ARRAY__' ],
    [ '-labelVariable',       undef,                 undef,                 undef,  undef ],
    [ '-padx',                'padX',                'Pad',                 0,      0 ],
    [ '-pady',                'padY',                'Pad',                 0,      0 ],
    [ '-relief',              'relief',              'Relief',              'flat', 'flat' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,      0 ],
    [ '-visual',              'visual',              'Visual',              '',     undef ],
    [ '-width',               'width',               'Width',               0,      0 ],
);

my @labelframe_meta = (
    [ '-background',          'background',  'Background',  '#d9d9d9',            '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth', 'BorderWidth', 2,                    2 ],
    [ '-class',               'class',       'Class',       'Labelframe',         'Labelframe' ],
    [ '-colormap',            'colormap',    'Colormap',    '',                   undef ],
    [ '-container',           'container',   'Container',   0,                    0 ],
    [ '-cursor',              'cursor',      'Cursor',      '',                   undef ],
    [ '-font',                'font',        'Font',        'Helvetica -12 bold', '__FONT__' ],
    [ '-foreground',          'foreground',  'Foreground',  'Black',              'Black' ],
    [ '-height',              'height',      'Height',      0,                    0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-label',               undef,                 undef,                 undef,     undef ],
    [ '-labelPack',           undef,                 undef,                 undef,    '__ARRAY__' ],
    [ '-labelVariable',       undef,                 undef,                 undef,    undef ],
    [ '-labelanchor',         'labelAnchor',         'LabelAnchor',         'nw',     'nw' ],
    [ '-labelwidget',         'labelWidget',         'LabelWidget',         '',       undef ],
    [ '-padx',                'padX',                'Pad',                 0,        0 ],
    [ '-pady',                'padY',                'Pad',                 0,        0 ],
    [ '-relief',              'relief',              'Relief',              'groove', 'groove' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,        0 ],
    [ '-text',                'text',                'Text',                '',       undef ],
    [ '-visual',              'visual',              'Visual',              '',       undef ],
    [ '-width',               'width',               'Width',               0,        0 ],
);

my @paned_meta = (
    [ '-background',   'background',   'Background',   '#d9d9d9',    '#d9d9d9' ],
    [ '-borderwidth',  'borderWidth',  'BorderWidth',  2,            2 ],
    [ '-cursor',       'cursor',       'Cursor',       '',           undef ],
    [ '-handlepad',    'handlePad',    'HandlePad',    8,            8 ],
    [ '-handlesize',   'handleSize',   'HandleSize',   8,            8 ],
    [ '-height',       'height',       'Height',       '',           undef ],
    [ '-opaqueresize', 'opaqueResize', 'OpaqueResize', 0,            0 ],
    [ '-orient',       'orient',       'Orient',       'horizontal', 'horizontal' ],
    [ '-relief',       'relief',       'Relief',       'flat',       'flat' ],
    [ '-sashcursor',   'sashCursor',   'Cursor',       '',           undef ],
    [ '-sashpad',      'sashPad',      'SashPad',      2,            2 ],
    [ '-sashrelief',   'sashRelief',   'Relief',       'raised',     'raised' ],
    [ '-sashwidth',    'sashWidth',    'Width',        2,            2 ],
    [ '-showhandle',   'showHandle',   'ShowHandle',   1,            1 ],
    [ '-width',        'width',        'Width',        '',           undef ],
);

my @toplevel_meta = (
    [ '-background',          'background',          'Background',  '#d9d9d9',         '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth', 0,                 0 ],
    [ '-class',               'class',               'Class',       'Toplevel',        'Toplevel' ],
    [ '-colormap',            'colormap',            'Colormap',    '',                undef ],
    [ '-container',           'container',           'Container',   0,                 0 ],
    [ '-cursor',              'cursor',              'Cursor',      '',                undef ],
    [ '-foreground',          'foreground',          'Foreground',  'Black',           'Black' ],
    [ '-height',              'height',              'Height',      0,                 0 ],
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
    [ '-screen',              'screen',              'Screen',              '',        undef ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,         0 ],
    [ '-title',               undef,                 undef,    'Toplevel',             'Toplevel' ],
    [ '-use',                 'use',                 'Use',    '',                     undef ],
    [ '-visual',              'visual',              'Visual', '',                     undef ],
    [ '-width',               'width',               'Width',  0,                      0 ],
);

my @bg_aliases = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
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
    elsif ( defined($current) && $current eq '__ARRAY__' ) {
        is ( ref( $row->[4] ), 'ARRAY', "$label $option row current array" );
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
        elsif ( defined($current) && $current eq '__ARRAY__' ) {
            is ( ref( $widget->cget ($option) ), 'ARRAY', "$label cget $option array" );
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

# 1. Frame Tk 8.4 defaults and option metadata.
{
    my $frame = $mw->Frame;
    isa_ok ( $frame, 'Tk86::Frame' );
    check_widget_defaults ( $frame, \@frame_meta, \@bg_aliases, 'Frame' );
    my $fg_row = $frame->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'Frame configure -fg query names alias' );
    is ( $fg_row->[1], 'foreground', 'Frame fg row database' );
    is ( $fg_row->[2], 'Foreground', 'Frame fg row class' );
    is ( $fg_row->[3], 'Black',      'Frame fg row default' );
    is ( $fg_row->[4], 'Black',      'Frame fg row current' );
    $frame->destroy;
}

# 2. Labelframe Tk 8.4 defaults and option metadata.
{
    my $frame = $mw->Labelframe;
    isa_ok ( $frame, 'Tk86::Labelframe' );
    check_widget_defaults ( $frame, \@labelframe_meta, \@bg_aliases, 'Labelframe' );
    my $fg_row = $frame->configure ('-fg');
    is ( $fg_row->[0], '-fg',   'Labelframe configure -fg query names alias' );
    is ( $fg_row->[3], 'Black', 'Labelframe fg row default' );
    is ( $fg_row->[4], 'Black', 'Labelframe fg row current' );
    $frame->destroy;
}

# 3. Panedwindow Tk 8.4 defaults and option metadata.
{
    my $paned = $mw->Panedwindow;
    isa_ok ( $paned, 'Tk86::Panedwindow' );
    check_widget_defaults ( $paned, \@paned_meta, \@bg_aliases, 'Panedwindow' );
    my $map = row_map ($paned);
    ok ( !exists $map->{'-fg'}, 'Panedwindow configure omits -fg alias' );
SKIP: {
        skip 'Panedwindow proxy options require newer Tk 8.6', 6
            unless exists $map->{'-proxybackground'};
        for my $option (qw(-proxybackground -proxyborderwidth -proxyrelief)) {
            ok ( exists $map->{$option}, "Panedwindow configure exposes Tk 8.6 $option" );
            is ( scalar( @{ $map->{$option} } ), 5, "Panedwindow $option row has five fields" );
        }
    }
    $paned->destroy;
}

# 4. Toplevel Tk 8.4 defaults and option metadata.
{
    my $top = $mw->Toplevel;
    isa_ok ( $top, 'Tk86::Toplevel' );
    check_widget_defaults ( $top, \@toplevel_meta, \@bg_aliases, 'Toplevel' );
    my $fg_row = $top->configure ('-fg');
    is ( $fg_row->[0], '-fg',   'Toplevel configure -fg query names alias' );
    is ( $fg_row->[3], 'Black', 'Toplevel fg row default' );
    is ( $fg_row->[4], 'Black', 'Toplevel fg row current' );
    $top->destroy;
}

# 5. Frame constructor, configure, aliases, and empty normalization.
{
    my $frame = $mw->Frame (
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -foreground          => '#404040',
        -height              => 100,
        -highlightbackground => '#202020',
        -highlightcolor      => '#303030',
        -highlightthickness  => 2,
        -padx                => 3,
        -pady                => 4,
        -relief              => 'raised',
        -takefocus           => 1,
        -width               => 200,
    );
    check_widget_current (
        $frame,
        {
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-class'               => 'Frame',
            '-colormap'            => undef,
            '-container'           => 0,
            '-cursor'              => 'hand2',
            '-foreground'          => '#404040',
            '-height'              => 100,
            '-highlightbackground' => '#202020',
            '-highlightcolor'      => '#303030',
            '-highlightthickness'  => 2,
            '-label'               => undef,
            '-labelVariable'       => undef,
            '-padx'                => 3,
            '-pady'                => 4,
            '-relief'              => 'raised',
            '-takefocus'           => 1,
            '-visual'              => undef,
            '-width'               => 200,
        },
        'Frame constructor'
    );
    check_configure_shape ( $frame, 'Frame constructor' );
    check_row_defaults    ( $frame, \@frame_meta, 'Frame constructor' );

    $frame->configure (
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -fg                  => '#444444',
        -height              => 150,
        -highlightbackground => '#222222',
        -highlightcolor      => '#333333',
        -highlightthickness  => 1,
        -padx                => 5,
        -pady                => 6,
        -relief              => 'sunken',
        -takefocus           => 0,
        -width               => 250,
    );
    check_widget_current (
        $frame,
        {
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-class'               => 'Frame',
            '-colormap'            => undef,
            '-container'           => 0,
            '-cursor'              => 'watch',
            '-foreground'          => '#444444',
            '-height'              => 150,
            '-highlightbackground' => '#222222',
            '-highlightcolor'      => '#333333',
            '-highlightthickness'  => 1,
            '-label'               => undef,
            '-labelVariable'       => undef,
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'sunken',
            '-takefocus'           => 0,
            '-visual'              => undef,
            '-width'               => 250,
        },
        'Frame configured'
    );
    is ( $frame->configure ('-fg')->[4], '#444444', 'Frame configure -fg row current' );
    check_configure_shape ( $frame, 'Frame configured' );
    check_row_defaults    ( $frame, \@frame_meta, 'Frame configured' );

    $frame->configure ( -cursor => '' );
    is ( $frame->cget ('-cursor'),           undef, 'Frame empty cursor becomes undef' );
    is ( $frame->configure ('-cursor')->[4], undef, 'Frame cursor row current undef' );
    $frame->destroy;
}

# 6. Labelframe constructor, configure, aliases, and empty normalization.
{
    my $frame = $mw->Labelframe (
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -font                => 'Courier 12',
        -foreground          => '#202020',
        -height              => 100,
        -highlightbackground => '#303030',
        -highlightcolor      => '#404040',
        -highlightthickness  => 2,
        -labelanchor         => 'ne',
        -padx                => 3,
        -pady                => 4,
        -relief              => 'ridge',
        -text                => 'Native',
        -takefocus           => 1,
        -width               => 200,
    );
    check_widget_current (
        $frame,
        {
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-class'               => 'Labelframe',
            '-colormap'            => undef,
            '-container'           => 0,
            '-cursor'              => 'hand2',
            '-font'                => 'Courier 12',
            '-foreground'          => '#202020',
            '-height'              => 100,
            '-highlightbackground' => '#303030',
            '-highlightcolor'      => '#404040',
            '-highlightthickness'  => 2,
            '-label'               => undef,
            '-labelVariable'       => undef,
            '-labelanchor'         => 'ne',
            '-labelwidget'         => undef,
            '-padx'                => 3,
            '-pady'                => 4,
            '-relief'              => 'ridge',
            '-takefocus'           => 1,
            '-text'                => 'Native',
            '-visual'              => undef,
            '-width'               => 200,
        },
        'Labelframe constructor'
    );
    check_configure_shape ( $frame, 'Labelframe constructor' );
    check_row_defaults    ( $frame, \@labelframe_meta, 'Labelframe constructor' );

    $frame->configure (
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -font                => 'Helvetica 14',
        -foreground          => '#333333',
        -height              => 150,
        -highlightbackground => '#222222',
        -highlightcolor      => '#444444',
        -highlightthickness  => 1,
        -labelanchor         => 'sw',
        -padx                => 5,
        -pady                => 6,
        -relief              => 'groove',
        -text                => 'Changed',
        -takefocus           => 0,
        -width               => 250,
    );
    check_widget_current (
        $frame,
        {
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-class'               => 'Labelframe',
            '-colormap'            => undef,
            '-container'           => 0,
            '-cursor'              => 'watch',
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#333333',
            '-height'              => 150,
            '-highlightbackground' => '#222222',
            '-highlightcolor'      => '#444444',
            '-highlightthickness'  => 1,
            '-label'               => undef,
            '-labelVariable'       => undef,
            '-labelanchor'         => 'sw',
            '-labelwidget'         => undef,
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'groove',
            '-takefocus'           => 0,
            '-text'                => 'Changed',
            '-visual'              => undef,
            '-width'               => 250,
        },
        'Labelframe configured'
    );
    check_configure_shape ( $frame, 'Labelframe configured' );
    check_row_defaults    ( $frame, \@labelframe_meta, 'Labelframe configured' );

    $frame->configure ( -text => '', -cursor => '' );
    is ( $frame->cget ('-text'),             undef, 'Labelframe empty text becomes undef' );
    is ( $frame->cget ('-cursor'),           undef, 'Labelframe empty cursor becomes undef' );
    is ( $frame->configure ('-text')->[4],   undef, 'Labelframe text row current undef' );
    is ( $frame->configure ('-cursor')->[4], undef, 'Labelframe cursor row current undef' );
    $frame->destroy;
}

# 7. Panedwindow constructor, configure, aliases, and empty normalization.
{
    my $paned = $mw->Panedwindow (
        -background   => '#101010',
        -borderwidth  => 4,
        -cursor       => 'hand2',
        -handlepad    => 10,
        -handlesize   => 12,
        -height       => 100,
        -opaqueresize => 1,
        -orient       => 'vertical',
        -relief       => 'raised',
        -sashcursor   => 'watch',
        -sashpad      => 3,
        -sashrelief   => 'sunken',
        -sashwidth    => 4,
        -showhandle   => 0,
        -width        => 200,
    );
    check_widget_current (
        $paned,
        {
            '-background'   => '#101010',
            '-borderwidth'  => 4,
            '-cursor'       => 'hand2',
            '-handlepad'    => 10,
            '-handlesize'   => 12,
            '-height'       => 100,
            '-opaqueresize' => 1,
            '-orient'       => 'vertical',
            '-relief'       => 'raised',
            '-sashcursor'   => 'watch',
            '-sashpad'      => 3,
            '-sashrelief'   => 'sunken',
            '-sashwidth'    => 4,
            '-showhandle'   => 0,
            '-width'        => 200,
        },
        'Panedwindow constructor'
    );
    check_configure_shape ( $paned, 'Panedwindow constructor' );
    check_row_defaults    ( $paned, \@paned_meta, 'Panedwindow constructor' );

    $paned->configure (
        -background   => '#111111',
        -borderwidth  => 3,
        -cursor       => 'watch',
        -handlepad    => 6,
        -handlesize   => 7,
        -height       => 150,
        -opaqueresize => 0,
        -orient       => 'horizontal',
        -relief       => 'sunken',
        -sashcursor   => 'hand2',
        -sashpad      => 4,
        -sashrelief   => 'flat',
        -sashwidth    => 5,
        -showhandle   => 1,
        -width        => 250,
    );
    check_widget_current (
        $paned,
        {
            '-background'   => '#111111',
            '-borderwidth'  => 3,
            '-cursor'       => 'watch',
            '-handlepad'    => 6,
            '-handlesize'   => 7,
            '-height'       => 150,
            '-opaqueresize' => 0,
            '-orient'       => 'horizontal',
            '-relief'       => 'sunken',
            '-sashcursor'   => 'hand2',
            '-sashpad'      => 4,
            '-sashrelief'   => 'flat',
            '-sashwidth'    => 5,
            '-showhandle'   => 1,
            '-width'        => 250,
        },
        'Panedwindow configured'
    );
    check_configure_shape ( $paned, 'Panedwindow configured' );
    check_row_defaults    ( $paned, \@paned_meta, 'Panedwindow configured' );

    $paned->configure (
        -cursor     => '',
        -height     => '',
        -sashcursor => '',
        -width      => '',
    );
    for my $option (qw(-cursor -height -sashcursor -width)) {
        is ( $paned->cget ($option), undef, "Panedwindow configure $option empty becomes undef" );
        is ( $paned->configure ($option)->[4], undef, "Panedwindow $option row current undef" );
    }
    $paned->destroy;
}

# 8. Toplevel constructor, configure, aliases, and empty normalization.
{
    my $top = $mw->Toplevel (
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -foreground          => '#404040',
        -height              => 100,
        -highlightbackground => '#202020',
        -highlightcolor      => '#303030',
        -highlightthickness  => 2,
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
    check_widget_current (
        $top,
        {
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-class'               => 'Toplevel',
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
            '-screen'              => undef,
            '-takefocus'           => 1,
            '-title'               => 'Initial',
            '-use'                 => undef,
            '-visual'              => undef,
            '-width'               => 200,
        },
        'Toplevel constructor'
    );
    check_configure_shape ( $top, 'Toplevel constructor' );
    check_row_defaults    ( $top, \@toplevel_meta, 'Toplevel constructor' );

    $top->configure (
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
        $top,
        {
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-class'               => 'Toplevel',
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
            '-screen'              => undef,
            '-takefocus'           => 0,
            '-title'               => 'Renamed',
            '-use'                 => undef,
            '-visual'              => undef,
            '-width'               => 250,
        },
        'Toplevel configured'
    );
    is ( $top->configure ('-fg')->[4], '#444444', 'Toplevel configure -fg row current' );
    check_configure_shape ( $top, 'Toplevel configured' );
    check_row_defaults    ( $top, \@toplevel_meta, 'Toplevel configured' );

    $top->configure ( -cursor => '', -menu => '' );
    is ( $top->cget ('-cursor'),           undef, 'Toplevel empty cursor becomes undef' );
    is ( $top->cget ('-menu'),             undef, 'Toplevel empty menu becomes undef' );
    is ( $top->configure ('-cursor')->[4], undef, 'Toplevel cursor row current undef' );
    is ( $top->configure ('-menu')->[4],   undef, 'Toplevel menu row current undef' );
    $top->destroy;
}

# 9. Container aliases in constructor and configure.
{
    for my $entry (
        [ Frame       => sub { $mw->Frame (@_) } ],
        [ Labelframe  => sub { $mw->Labelframe (@_) } ],
        [ Panedwindow => sub { $mw->Panedwindow (@_) } ],
        [ Toplevel    => sub { $mw->Toplevel (@_) } ],
        )
    {
        my ( $name, $make ) = @{$entry};
        my $widget = $make-> ( -bd => 4, -bg => '#123456' );
        is ( $widget->cget ('-borderwidth'), 4, "$name constructor bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          4, "$name constructor bd cget" );
        is ( $widget->cget ('-background'),  '#123456', "$name constructor bg updates background" );
        is ( $widget->cget ('-bg'),          '#123456', "$name constructor bg cget" );
        my $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 4,         "$name constructor list bd current" );
        is ( $map->{'-bg'}->[4], '#123456', "$name constructor list bg current" );

        $widget->configure ( -bd => 5, -bg => '#223344' );
        is ( $widget->cget ('-borderwidth'), 5,         "$name configure bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          5,         "$name configure bd cget" );
        is ( $widget->cget ('-background'),  '#223344', "$name configure bg updates background" );
        is ( $widget->cget ('-bg'),          '#223344', "$name configure bg cget" );
        $map = row_map ($widget);
        is ( $map->{'-bd'}->[4], 5,         "$name configured list bd current" );
        is ( $map->{'-bg'}->[4], '#223344', "$name configured list bg current" );
        $widget->destroy;
    }
}

$mw->destroy;
done_testing ();
