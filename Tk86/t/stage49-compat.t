use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86              ();
use Tk86::Button      ();
use Tk86::Label       ();
use Tk86::Checkbutton ();
use Tk86::Radiobutton ();
use Tk86::Message     ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @button_meta = (
    [ '-activebackground',    'activeBackground',   'Foreground',         '#ececec',   '#ececec' ],
    [ '-activeforeground',    'activeForeground',   'Background',         'Black',     'Black' ],
    [ '-anchor',              'anchor',             'Anchor',             'center',    'center' ],
    [ '-background',          'background',         'Background',         '#d9d9d9',   '#d9d9d9' ],
    [ '-bitmap',              'bitmap',             'Bitmap',             '',          undef ],
    [ '-borderwidth',         'borderWidth',        'BorderWidth',        2,           2 ],
    [ '-command',             'command',            'Command',            '',          undef ],
    [ '-compound',            'compound',           'Compound',           'none',      'none' ],
    [ '-cursor',              'cursor',             'Cursor',             '',          undef ],
    [ '-default',             'default',            'Default',            'disabled',  'disabled' ],
    [ '-disabledforeground',  'disabledForeground', 'DisabledForeground', '#a3a3a3',   '#a3a3a3' ],
    [ '-font',                'font',       'Font',       'Helvetica -12 bold',        '__FONT__' ],
    [ '-foreground',          'foreground', 'Foreground', 'Black',                     'Black' ],
    [ '-height',              'height',     'Height',     0,                           0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-image',               'image',               'Image',               undef,     undef ],
    [ '-justify',             'justify',             'Justify',             'center',  'center' ],
    [ '-overrelief',          'overRelief',          'OverRelief',          '',        '' ],
    [ '-padx',                'padX',                'Pad',                 '3m',      '3m' ],
    [ '-pady',                'padY',                'Pad',                 '1m',      '1m' ],
    [ '-relief',              'relief',              'Relief',              'raised',  'raised' ],
    [ '-repeatdelay',         'repeatDelay',         'RepeatDelay',         0,         0 ],
    [ '-repeatinterval',      'repeatInterval',      'RepeatInterval',      0,         0 ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     undef ],
    [ '-text',                'text',                'Text',                '',        '' ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-underline',           'underline',           'Underline',           -1,        -1 ],
    [ '-width',               'width',               'Width',                0,         0 ],
    [ '-wraplength',          'wrapLength',          'WrapLength',           0,         0 ],
);

my @label_meta = (
    [ '-activebackground',    'activeBackground',   'Foreground',         '#ececec',   '#ececec' ],
    [ '-activeforeground',    'activeForeground',   'Background',         'Black',     'Black' ],
    [ '-anchor',              'anchor',             'Anchor',             'center',    'center' ],
    [ '-background',          'background',         'Background',         '#d9d9d9',   '#d9d9d9' ],
    [ '-bitmap',              'bitmap',             'Bitmap',             '',          undef ],
    [ '-borderwidth',         'borderWidth',        'BorderWidth',        2,           2 ],
    [ '-compound',            'compound',           'Compound',           'none',      'none' ],
    [ '-cursor',              'cursor',             'Cursor',             '',          undef ],
    [ '-disabledforeground',  'disabledForeground', 'DisabledForeground', '#a3a3a3',   '#a3a3a3' ],
    [ '-font',                'font',       'Font',       'Helvetica -12 bold',        '__FONT__' ],
    [ '-foreground',          'foreground', 'Foreground', 'Black',                     'Black' ],
    [ '-height',              'height',     'Height',     0,                           0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-image',               'image',               'Image',               undef,     undef ],
    [ '-justify',             'justify',             'Justify',             'center',  'center' ],
    [ '-padx',                'padX',                'Pad',                 1,         1 ],
    [ '-pady',                'padY',                'Pad',                 1,         1 ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,         0 ],
    [ '-text',                'text',                'Text',                '',        '' ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-underline',           'underline',           'Underline',           -1,        -1 ],
    [ '-width',               'width',               'Width',                0,         0 ],
    [ '-wraplength',          'wrapLength',          'WrapLength',           0,         0 ],
);

my @check_meta = (
    [ '-activebackground',    'activeBackground',   'Foreground',         '#ececec',   '#ececec' ],
    [ '-activeforeground',    'activeForeground',   'Background',         'Black',     'Black' ],
    [ '-anchor',              'anchor',             'Anchor',             'center',    'center' ],
    [ '-background',          'background',         'Background',         '#d9d9d9',   '#d9d9d9' ],
    [ '-bitmap',              'bitmap',             'Bitmap',             '',          undef ],
    [ '-borderwidth',         'borderWidth',        'BorderWidth',        2,           2 ],
    [ '-command',             'command',            'Command',            '',          undef ],
    [ '-compound',            'compound',           'Compound',           'none',      'none' ],
    [ '-cursor',              'cursor',             'Cursor',             '',          undef ],
    [ '-disabledforeground',  'disabledForeground', 'DisabledForeground', '#a3a3a3',   '#a3a3a3' ],
    [ '-font',                'font',       'Font',       'Helvetica -12 bold',        '__FONT__' ],
    [ '-foreground',          'foreground', 'Foreground', 'Black',                     'Black' ],
    [ '-height',              'height',     'Height',     0,                           0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-image',               'image',               'Image',               undef,     undef ],
    [ '-indicatoron',         'indicatorOn',         'IndicatorOn',         1,         1 ],
    [ '-justify',             'justify',             'Justify',             'center',  'center' ],
    [ '-offrelief',           'offRelief',           'OffRelief',           'raised',  'raised' ],
    [ '-offvalue',            'offValue',            'Value',               0,         0 ],
    [ '-onvalue',             'onValue',             'Value',               1,         1 ],
    [ '-overrelief',          'overRelief',          'OverRelief',          '',        '' ],
    [ '-padx',                'padX',                'Pad',                 1,         1 ],
    [ '-pady',                'padY',                'Pad',                 1,         1 ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-selectcolor',         'selectColor',         'Background',          '#b03060', '#b03060' ],
    [ '-selectimage',         'selectImage',         'SelectImage',         undef,     undef ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     undef ],
    [ '-text',                'text',                'Text',                '',        '' ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-underline',           'underline',           'Underline',           -1,        -1 ],
    [ '-variable',            'variable',            'Variable',            '', '__SCALAR__' ],
    [ '-width',               'width',               'Width',               0,  0 ],
    [ '-wraplength',          'wrapLength',          'WrapLength',          0,  0 ],
);

my @radio_meta = (
    [ '-activebackground',    'activeBackground',   'Foreground',         '#ececec',   '#ececec' ],
    [ '-activeforeground',    'activeForeground',   'Background',         'Black',     'Black' ],
    [ '-anchor',              'anchor',             'Anchor',             'center',    'center' ],
    [ '-background',          'background',         'Background',         '#d9d9d9',   '#d9d9d9' ],
    [ '-bitmap',              'bitmap',             'Bitmap',             '',          undef ],
    [ '-borderwidth',         'borderWidth',        'BorderWidth',        2,           2 ],
    [ '-command',             'command',            'Command',            '',          undef ],
    [ '-compound',            'compound',           'Compound',           'none',      'none' ],
    [ '-cursor',              'cursor',             'Cursor',             '',          undef ],
    [ '-disabledforeground',  'disabledForeground', 'DisabledForeground', '#a3a3a3',   '#a3a3a3' ],
    [ '-font',                'font',       'Font',       'Helvetica -12 bold',        '__FONT__' ],
    [ '-foreground',          'foreground', 'Foreground', 'Black',                     'Black' ],
    [ '-height',              'height',     'Height',     0,                           0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-image',               'image',               'Image',               undef,     undef ],
    [ '-indicatoron',         'indicatorOn',         'IndicatorOn',         1,         1 ],
    [ '-justify',             'justify',             'Justify',             'center',  'center' ],
    [ '-offrelief',           'offRelief',           'OffRelief',           'raised',  'raised' ],
    [ '-overrelief',          'overRelief',          'OverRelief',          '',        '' ],
    [ '-padx',                'padX',                'Pad',                 1,         1 ],
    [ '-pady',                'padY',                'Pad',                 1,         1 ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-selectcolor',         'selectColor',         'Background',          '#b03060', '#b03060' ],
    [ '-selectimage',         'selectImage',         'SelectImage',         undef,     undef ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     undef ],
    [ '-text',                'text',                'Text',                '',        '' ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-underline',           'underline',           'Underline',           -1,        -1 ],
    [ '-value',               'value',               'Value',               '',        '' ],
    [ '-variable',            'variable',            'Variable',   'selectedButton', '__SCALAR__' ],
    [ '-width',               'width',               'Width',      0,                0 ],
    [ '-wraplength',          'wrapLength',          'WrapLength', 0,                0 ],
);

my @message_meta = (
    [ '-anchor',              'anchor',      'Anchor',      'center',                  'center' ],
    [ '-aspect',              'aspect',      'Aspect',      150,                       150 ],
    [ '-background',          'background',  'Background',  '#d9d9d9',                 '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth', 'BorderWidth', 2,                         2 ],
    [ '-cursor',              'cursor',      'Cursor',      '',                        undef ],
    [ '-font',                'font',        'Font',        'Helvetica -12 bold',      '__FONT__' ],
    [ '-foreground',          'foreground',  'Foreground',  'Black',                   'Black' ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-justify',             'justify',             'Justify',             'left',    'left' ],
    [ '-padx',                'padX',                'Pad',                 -1,        -1 ],
    [ '-pady',                'padY',                'Pad',                 -1,        -1 ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,         0 ],
    [ '-text',                'text',                'Text',                '',        '' ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-width',               'width',               'Width',               0,         0 ],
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
        elsif ( defined($current) && $current eq '__SCALAR__' ) {
            is ( ref( $widget->cget ($option) ), 'SCALAR', "$label cget $option scalar ref" );
        }
        else {
            is ( $widget->cget ($option), $current, "$label cget $option" );
        }
        my $row = $widget->configure ($option);
        check_row_values ( $row, $spec, "$label query" );
    }
    for my $alias ( [ '-bd', '-borderwidth' ], [ '-bg', '-background' ], [ '-fg', '-foreground' ], )
    {
        my ( $short, $long ) = @{$alias};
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
    for my $alias (
        [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
        [ '-bg', 'background',  'Background',  '-background' ],
        [ '-fg', 'foreground',  'Foreground',  '-foreground' ],
        )
    {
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

# 1. Button Tk 8.4 defaults and option metadata.
{
    my $button = $mw->Button;
    isa_ok ( $button, 'Tk86::Button' );
    check_widget_defaults ( $button, \@button_meta, 'Button' );
    $button->destroy;
}

# 2. Label Tk 8.4 defaults and option metadata.
{
    my $label = $mw->Label;
    isa_ok ( $label, 'Tk86::Label' );
    check_widget_defaults ( $label, \@label_meta, 'Label' );
    $label->destroy;
}

# 3. Checkbutton Tk 8.4 defaults and option metadata.
{
    my $check = $mw->Checkbutton;
    isa_ok ( $check, 'Tk86::Checkbutton' );
    check_widget_defaults ( $check, \@check_meta, 'Checkbutton' );
    is ( $check->configure ('-variable')->[3], '', 'Checkbutton variable row default empty' );
    $check->destroy;
}

# 4. Radiobutton Tk 8.4 defaults and option metadata.
{
    my $radio = $mw->Radiobutton;
    isa_ok ( $radio, 'Tk86::Radiobutton' );
    check_widget_defaults ( $radio, \@radio_meta, 'Radiobutton' );
    is ( $radio->configure ('-variable')->[3],
        'selectedButton', 'Radiobutton variable row default selectedButton' );
    $radio->destroy;
}

# 5. Message Tk 8.4 defaults and option metadata.
{
    my $message = $mw->Message;
    isa_ok ( $message, 'Tk86::Message' );
    check_widget_defaults ( $message, \@message_meta, 'Message' );
    $message->destroy;
}

# 6. Button constructor, configure, empty normalization, and font metadata.
{
    my $button = $mw->Button (
        -activebackground    => '#101010',
        -activeforeground    => '#202020',
        -anchor              => 'e',
        -background          => '#303030',
        -bitmap              => 'info',
        -borderwidth         => 4,
        -compound            => 'left',
        -cursor              => 'hand2',
        -default             => 'active',
        -disabledforeground  => '#404040',
        -font                => 'Courier 12',
        -foreground          => '#505050',
        -height              => 5,
        -highlightbackground => '#606060',
        -highlightcolor      => '#707070',
        -highlightthickness  => 2,
        -justify             => 'right',
        -overrelief          => 'ridge',
        -padx                => 5,
        -pady                => 6,
        -relief              => 'groove',
        -repeatdelay         => 300,
        -repeatinterval      => 50,
        -state               => 'disabled',
        -takefocus           => 1,
        -text                => 'Choose',
        -underline           => 2,
        -width               => 20,
        -wraplength          => 100,
    );
    check_widget_current (
        $button,
        {
            '-activebackground'    => '#101010',
            '-activeforeground'    => '#202020',
            '-anchor'              => 'e',
            '-background'          => '#303030',
            '-bitmap'              => 'info',
            '-borderwidth'         => 4,
            '-command'             => undef,
            '-compound'            => 'left',
            '-cursor'              => 'hand2',
            '-default'             => 'active',
            '-disabledforeground'  => '#404040',
            '-font'                => 'Courier 12',
            '-foreground'          => '#505050',
            '-height'              => 5,
            '-highlightbackground' => '#606060',
            '-highlightcolor'      => '#707070',
            '-highlightthickness'  => 2,
            '-image'               => undef,
            '-justify'             => 'right',
            '-overrelief'          => 'ridge',
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'groove',
            '-repeatdelay'         => 300,
            '-repeatinterval'      => 50,
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-text'                => 'Choose',
            '-textvariable'        => undef,
            '-underline'           => 2,
            '-width'               => 20,
            '-wraplength'          => 100,
        },
        'Button constructor'
    );
    check_configure_shape ( $button, 'Button constructor' );
    check_row_defaults    ( $button, \@button_meta, 'Button constructor' );

    $button->configure (
        -activebackground    => '#111111',
        -activeforeground    => '#222222',
        -anchor              => 'w',
        -background          => '#333333',
        -bitmap              => undef,
        -borderwidth         => 3,
        -compound            => 'right',
        -cursor              => 'watch',
        -default             => 'normal',
        -disabledforeground  => '#444444',
        -font                => 'Helvetica 14',
        -foreground          => '#555555',
        -height              => 6,
        -highlightbackground => '#666666',
        -highlightcolor      => '#777777',
        -highlightthickness  => 1,
        -justify             => 'left',
        -overrelief          => 'flat',
        -padx                => 7,
        -pady                => 8,
        -relief              => 'sunken',
        -repeatdelay         => 400,
        -repeatinterval      => 60,
        -state               => 'normal',
        -takefocus           => 0,
        -text                => 'Renamed',
        -underline           => 1,
        -width               => 22,
        -wraplength          => 120,
    );
    check_widget_current (
        $button,
        {
            '-activebackground'    => '#111111',
            '-activeforeground'    => '#222222',
            '-anchor'              => 'w',
            '-background'          => '#333333',
            '-bitmap'              => undef,
            '-borderwidth'         => 3,
            '-command'             => undef,
            '-compound'            => 'right',
            '-cursor'              => 'watch',
            '-default'             => 'normal',
            '-disabledforeground'  => '#444444',
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#555555',
            '-height'              => 6,
            '-highlightbackground' => '#666666',
            '-highlightcolor'      => '#777777',
            '-highlightthickness'  => 1,
            '-image'               => undef,
            '-justify'             => 'left',
            '-overrelief'          => 'flat',
            '-padx'                => 7,
            '-pady'                => 8,
            '-relief'              => 'sunken',
            '-repeatdelay'         => 400,
            '-repeatinterval'      => 60,
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-text'                => 'Renamed',
            '-textvariable'        => undef,
            '-underline'           => 1,
            '-width'               => 22,
            '-wraplength'          => 120,
        },
        'Button configured'
    );
    check_configure_shape ( $button, 'Button configured' );
    check_row_defaults    ( $button, \@button_meta, 'Button configured' );

    $button->configure (
        -bitmap       => undef,
        -command      => undef,
        -cursor       => undef,
        -image        => undef,
        -takefocus    => undef,
        -textvariable => undef,
        -text         => '',
    );

    for my $option (qw(-bitmap -command -cursor -image -takefocus -textvariable)) {
        is ( $button->cget ($option),           undef, "Button configure $option undef" );
        is ( $button->configure ($option)->[4], undef, "Button $option row current undef" );
    }
    is ( $button->cget ('-text'), '', 'Button empty text stays empty string' );
    $button->destroy;
}

# 7. Label constructor, configure, empty normalization, and font metadata.
{
    my $label = $mw->Label (
        -activebackground    => '#101010',
        -activeforeground    => '#202020',
        -anchor              => 'e',
        -background          => '#303030',
        -bitmap              => 'info',
        -borderwidth         => 4,
        -compound            => 'left',
        -cursor              => 'hand2',
        -disabledforeground  => '#404040',
        -font                => 'Courier 12',
        -foreground          => '#505050',
        -height              => 5,
        -highlightbackground => '#606060',
        -highlightcolor      => '#707070',
        -highlightthickness  => 2,
        -justify             => 'right',
        -padx                => 5,
        -pady                => 6,
        -relief              => 'groove',
        -state               => 'disabled',
        -takefocus           => 1,
        -text                => 'Choose',
        -underline           => 2,
        -width               => 20,
        -wraplength          => 100,
    );
    check_widget_current (
        $label,
        {
            '-activebackground'    => '#101010',
            '-activeforeground'    => '#202020',
            '-anchor'              => 'e',
            '-background'          => '#303030',
            '-bitmap'              => 'info',
            '-borderwidth'         => 4,
            '-compound'            => 'left',
            '-cursor'              => 'hand2',
            '-disabledforeground'  => '#404040',
            '-font'                => 'Courier 12',
            '-foreground'          => '#505050',
            '-height'              => 5,
            '-highlightbackground' => '#606060',
            '-highlightcolor'      => '#707070',
            '-highlightthickness'  => 2,
            '-image'               => undef,
            '-justify'             => 'right',
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'groove',
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-text'                => 'Choose',
            '-textvariable'        => undef,
            '-underline'           => 2,
            '-width'               => 20,
            '-wraplength'          => 100,
        },
        'Label constructor'
    );
    check_configure_shape ( $label, 'Label constructor' );
    check_row_defaults    ( $label, \@label_meta, 'Label constructor' );

    $label->configure (
        -activebackground    => '#111111',
        -activeforeground    => '#222222',
        -anchor              => 'w',
        -background          => '#333333',
        -bitmap              => undef,
        -borderwidth         => 3,
        -compound            => 'right',
        -cursor              => 'watch',
        -disabledforeground  => '#444444',
        -font                => 'Helvetica 14',
        -foreground          => '#555555',
        -height              => 6,
        -highlightbackground => '#666666',
        -highlightcolor      => '#777777',
        -highlightthickness  => 1,
        -justify             => 'left',
        -padx                => 7,
        -pady                => 8,
        -relief              => 'sunken',
        -state               => 'normal',
        -takefocus           => 0,
        -text                => 'Renamed',
        -underline           => 1,
        -width               => 22,
        -wraplength          => 120,
    );
    check_widget_current (
        $label,
        {
            '-activebackground'    => '#111111',
            '-activeforeground'    => '#222222',
            '-anchor'              => 'w',
            '-background'          => '#333333',
            '-bitmap'              => undef,
            '-borderwidth'         => 3,
            '-compound'            => 'right',
            '-cursor'              => 'watch',
            '-disabledforeground'  => '#444444',
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#555555',
            '-height'              => 6,
            '-highlightbackground' => '#666666',
            '-highlightcolor'      => '#777777',
            '-highlightthickness'  => 1,
            '-image'               => undef,
            '-justify'             => 'left',
            '-padx'                => 7,
            '-pady'                => 8,
            '-relief'              => 'sunken',
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-text'                => 'Renamed',
            '-textvariable'        => undef,
            '-underline'           => 1,
            '-width'               => 22,
            '-wraplength'          => 120,
        },
        'Label configured'
    );
    check_configure_shape ( $label, 'Label configured' );
    check_row_defaults    ( $label, \@label_meta, 'Label configured' );

    $label->configure (
        -bitmap       => undef,
        -cursor       => undef,
        -image        => undef,
        -textvariable => undef,
        -text         => '',
    );
    for my $option (qw(-bitmap -cursor -image -textvariable)) {
        is ( $label->cget ($option),           undef, "Label configure $option undef" );
        is ( $label->configure ($option)->[4], undef, "Label $option row current undef" );
    }
    is ( $label->cget ('-text'), '', 'Label empty text stays empty string' );
    $label->destroy;
}

# 8. Checkbutton constructor, configure, variables, empty normalization.
{
    my $variable = 0;
    my $check    = $mw->Checkbutton (
        -activebackground    => '#101010',
        -activeforeground    => '#202020',
        -anchor              => 'e',
        -background          => '#303030',
        -bitmap              => 'info',
        -borderwidth         => 4,
        -compound            => 'left',
        -cursor              => 'hand2',
        -disabledforeground  => '#404040',
        -font                => 'Courier 12',
        -foreground          => '#505050',
        -height              => 5,
        -highlightbackground => '#606060',
        -highlightcolor      => '#707070',
        -highlightthickness  => 2,
        -indicatoron         => 0,
        -justify             => 'right',
        -offrelief           => 'flat',
        -offvalue            => 'off',
        -onvalue             => 'on',
        -overrelief          => 'ridge',
        -padx                => 5,
        -pady                => 6,
        -relief              => 'groove',
        -selectcolor         => '#c04070',
        -state               => 'disabled',
        -takefocus           => 1,
        -text                => 'Choose',
        -underline           => 2,
        -variable            => \$variable,
        -width               => 20,
        -wraplength          => 100,
    );
    check_widget_current (
        $check,
        {
            '-activebackground'    => '#101010',
            '-activeforeground'    => '#202020',
            '-anchor'              => 'e',
            '-background'          => '#303030',
            '-bitmap'              => 'info',
            '-borderwidth'         => 4,
            '-command'             => undef,
            '-compound'            => 'left',
            '-cursor'              => 'hand2',
            '-disabledforeground'  => '#404040',
            '-font'                => 'Courier 12',
            '-foreground'          => '#505050',
            '-height'              => 5,
            '-highlightbackground' => '#606060',
            '-highlightcolor'      => '#707070',
            '-highlightthickness'  => 2,
            '-image'               => undef,
            '-indicatoron'         => 0,
            '-justify'             => 'right',
            '-offrelief'           => 'flat',
            '-offvalue'            => 'off',
            '-onvalue'             => 'on',
            '-overrelief'          => 'ridge',
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'groove',
            '-selectcolor'         => '#c04070',
            '-selectimage'         => undef,
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-text'                => 'Choose',
            '-textvariable'        => undef,
            '-underline'           => 2,
            '-variable'            => \$variable,
            '-width'               => 20,
            '-wraplength'          => 100,
        },
        'Checkbutton constructor'
    );
    check_configure_shape ( $check, 'Checkbutton constructor' );
    check_row_defaults    ( $check, \@check_meta, 'Checkbutton constructor' );
    is ( $check->configure ('-variable')->[3],
        '', 'Checkbutton constructor variable default stays' );

    my $other = 1;
    $check->configure (
        -activebackground    => '#111111',
        -activeforeground    => '#222222',
        -anchor              => 'w',
        -background          => '#333333',
        -bitmap              => undef,
        -borderwidth         => 3,
        -compound            => 'right',
        -cursor              => 'watch',
        -disabledforeground  => '#444444',
        -font                => 'Helvetica 14',
        -foreground          => '#555555',
        -height              => 6,
        -highlightbackground => '#666666',
        -highlightcolor      => '#777777',
        -highlightthickness  => 1,
        -indicatoron         => 1,
        -justify             => 'left',
        -offrelief           => 'sunken',
        -offvalue            => 0,
        -onvalue             => 1,
        -overrelief          => 'flat',
        -padx                => 7,
        -pady                => 8,
        -relief              => 'sunken',
        -selectcolor         => '#d05080',
        -state               => 'normal',
        -takefocus           => 0,
        -text                => 'Renamed',
        -underline           => 1,
        -variable            => \$other,
        -width               => 22,
        -wraplength          => 120,
    );
    check_widget_current (
        $check,
        {
            '-activebackground'    => '#111111',
            '-activeforeground'    => '#222222',
            '-anchor'              => 'w',
            '-background'          => '#333333',
            '-bitmap'              => undef,
            '-borderwidth'         => 3,
            '-command'             => undef,
            '-compound'            => 'right',
            '-cursor'              => 'watch',
            '-disabledforeground'  => '#444444',
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#555555',
            '-height'              => 6,
            '-highlightbackground' => '#666666',
            '-highlightcolor'      => '#777777',
            '-highlightthickness'  => 1,
            '-image'               => undef,
            '-indicatoron'         => 1,
            '-justify'             => 'left',
            '-offrelief'           => 'sunken',
            '-offvalue'            => 0,
            '-onvalue'             => 1,
            '-overrelief'          => 'flat',
            '-padx'                => 7,
            '-pady'                => 8,
            '-relief'              => 'sunken',
            '-selectcolor'         => '#d05080',
            '-selectimage'         => undef,
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-text'                => 'Renamed',
            '-textvariable'        => undef,
            '-underline'           => 1,
            '-variable'            => \$other,
            '-width'               => 22,
            '-wraplength'          => 120,
        },
        'Checkbutton configured'
    );
    check_configure_shape ( $check, 'Checkbutton configured' );
    check_row_defaults    ( $check, \@check_meta, 'Checkbutton configured' );
    is ( $check->configure ('-variable')->[3], '',
        'Checkbutton configured variable default stays' );

    $check->configure (
        -bitmap       => undef,
        -command      => undef,
        -cursor       => undef,
        -image        => undef,
        -selectimage  => undef,
        -takefocus    => undef,
        -textvariable => undef,
        -text         => '',
        -overrelief   => '',
    );

    for my $option (qw(-bitmap -command -cursor -image -selectimage -takefocus -textvariable)) {
        is ( $check->cget ($option),           undef, "Checkbutton configure $option undef" );
        is ( $check->configure ($option)->[4], undef, "Checkbutton $option row current undef" );
    }
    is ( $check->cget ('-text'),       '', 'Checkbutton empty text stays empty string' );
    is ( $check->cget ('-overrelief'), '', 'Checkbutton empty overrelief stays empty string' );
    $check->destroy;
}

# 9. Radiobutton constructor, configure, variables, empty normalization.
{
    my $variable = 0;
    my $radio    = $mw->Radiobutton (
        -activebackground    => '#101010',
        -activeforeground    => '#202020',
        -anchor              => 'e',
        -background          => '#303030',
        -bitmap              => 'info',
        -borderwidth         => 4,
        -compound            => 'left',
        -cursor              => 'hand2',
        -disabledforeground  => '#404040',
        -font                => 'Courier 12',
        -foreground          => '#505050',
        -height              => 5,
        -highlightbackground => '#606060',
        -highlightcolor      => '#707070',
        -highlightthickness  => 2,
        -indicatoron         => 0,
        -justify             => 'right',
        -offrelief           => 'flat',
        -overrelief          => 'ridge',
        -padx                => 5,
        -pady                => 6,
        -relief              => 'groove',
        -selectcolor         => '#c04070',
        -state               => 'disabled',
        -takefocus           => 1,
        -text                => 'Choose',
        -underline           => 2,
        -value               => 'choice2',
        -variable            => \$variable,
        -width               => 20,
        -wraplength          => 100,
    );
    check_widget_current (
        $radio,
        {
            '-activebackground'    => '#101010',
            '-activeforeground'    => '#202020',
            '-anchor'              => 'e',
            '-background'          => '#303030',
            '-bitmap'              => 'info',
            '-borderwidth'         => 4,
            '-command'             => undef,
            '-compound'            => 'left',
            '-cursor'              => 'hand2',
            '-disabledforeground'  => '#404040',
            '-font'                => 'Courier 12',
            '-foreground'          => '#505050',
            '-height'              => 5,
            '-highlightbackground' => '#606060',
            '-highlightcolor'      => '#707070',
            '-highlightthickness'  => 2,
            '-image'               => undef,
            '-indicatoron'         => 0,
            '-justify'             => 'right',
            '-offrelief'           => 'flat',
            '-overrelief'          => 'ridge',
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'groove',
            '-selectcolor'         => '#c04070',
            '-selectimage'         => undef,
            '-state'               => 'disabled',
            '-takefocus'           => 1,
            '-text'                => 'Choose',
            '-textvariable'        => undef,
            '-underline'           => 2,
            '-value'               => 'choice2',
            '-variable'            => \$variable,
            '-width'               => 20,
            '-wraplength'          => 100,
        },
        'Radiobutton constructor'
    );
    check_configure_shape ( $radio, 'Radiobutton constructor' );
    check_row_defaults    ( $radio, \@radio_meta, 'Radiobutton constructor' );
    is ( $radio->configure ('-variable')->[3],
        'selectedButton', 'Radiobutton constructor variable default stays' );

    my $other = 1;
    $radio->configure (
        -activebackground    => '#111111',
        -activeforeground    => '#222222',
        -anchor              => 'w',
        -background          => '#333333',
        -bitmap              => undef,
        -borderwidth         => 3,
        -compound            => 'right',
        -cursor              => 'watch',
        -disabledforeground  => '#444444',
        -font                => 'Helvetica 14',
        -foreground          => '#555555',
        -height              => 6,
        -highlightbackground => '#666666',
        -highlightcolor      => '#777777',
        -highlightthickness  => 1,
        -indicatoron         => 1,
        -justify             => 'left',
        -offrelief           => 'sunken',
        -overrelief          => 'flat',
        -padx                => 7,
        -pady                => 8,
        -relief              => 'sunken',
        -selectcolor         => '#d05080',
        -state               => 'normal',
        -takefocus           => 0,
        -text                => 'Renamed',
        -underline           => 1,
        -value               => 'choice3',
        -variable            => \$other,
        -width               => 22,
        -wraplength          => 120,
    );
    check_widget_current (
        $radio,
        {
            '-activebackground'    => '#111111',
            '-activeforeground'    => '#222222',
            '-anchor'              => 'w',
            '-background'          => '#333333',
            '-bitmap'              => undef,
            '-borderwidth'         => 3,
            '-command'             => undef,
            '-compound'            => 'right',
            '-cursor'              => 'watch',
            '-disabledforeground'  => '#444444',
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#555555',
            '-height'              => 6,
            '-highlightbackground' => '#666666',
            '-highlightcolor'      => '#777777',
            '-highlightthickness'  => 1,
            '-image'               => undef,
            '-indicatoron'         => 1,
            '-justify'             => 'left',
            '-offrelief'           => 'sunken',
            '-overrelief'          => 'flat',
            '-padx'                => 7,
            '-pady'                => 8,
            '-relief'              => 'sunken',
            '-selectcolor'         => '#d05080',
            '-selectimage'         => undef,
            '-state'               => 'normal',
            '-takefocus'           => 0,
            '-text'                => 'Renamed',
            '-textvariable'        => undef,
            '-underline'           => 1,
            '-value'               => 'choice3',
            '-variable'            => \$other,
            '-width'               => 22,
            '-wraplength'          => 120,
        },
        'Radiobutton configured'
    );
    check_configure_shape ( $radio, 'Radiobutton configured' );
    check_row_defaults    ( $radio, \@radio_meta, 'Radiobutton configured' );
    is ( $radio->configure ('-variable')->[3],
        'selectedButton', 'Radiobutton configured variable default stays' );

    $radio->configure (
        -bitmap       => undef,
        -command      => undef,
        -cursor       => undef,
        -image        => undef,
        -selectimage  => undef,
        -takefocus    => undef,
        -textvariable => undef,
        -text         => '',
        -overrelief   => '',
        -value        => '',
    );

    for my $option (qw(-bitmap -command -cursor -image -selectimage -takefocus -textvariable)) {
        is ( $radio->cget ($option),           undef, "Radiobutton configure $option undef" );
        is ( $radio->configure ($option)->[4], undef, "Radiobutton $option row current undef" );
    }
    is ( $radio->cget ('-text'),       '', 'Radiobutton empty text stays empty string' );
    is ( $radio->cget ('-overrelief'), '', 'Radiobutton empty overrelief stays empty string' );
    is ( $radio->cget ('-value'),      '', 'Radiobutton empty value stays empty string' );
    $radio->destroy;
}

# 10. Message constructor, configure, empty normalization, and font metadata.
{
    my $message = $mw->Message (
        -anchor              => 'e',
        -aspect              => 200,
        -background          => '#303030',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -font                => 'Courier 12',
        -foreground          => '#505050',
        -highlightbackground => '#606060',
        -highlightcolor      => '#707070',
        -highlightthickness  => 2,
        -justify             => 'right',
        -padx                => 5,
        -pady                => 6,
        -relief              => 'groove',
        -takefocus           => 1,
        -text                => 'Choose',
        -width               => 20,
    );
    check_widget_current (
        $message,
        {
            '-anchor'              => 'e',
            '-aspect'              => 200,
            '-background'          => '#303030',
            '-borderwidth'         => 4,
            '-cursor'              => 'hand2',
            '-font'                => 'Courier 12',
            '-foreground'          => '#505050',
            '-highlightbackground' => '#606060',
            '-highlightcolor'      => '#707070',
            '-highlightthickness'  => 2,
            '-justify'             => 'right',
            '-padx'                => 5,
            '-pady'                => 6,
            '-relief'              => 'groove',
            '-takefocus'           => 1,
            '-text'                => 'Choose',
            '-textvariable'        => undef,
            '-width'               => 20,
        },
        'Message constructor'
    );
    check_configure_shape ( $message, 'Message constructor' );
    check_row_defaults    ( $message, \@message_meta, 'Message constructor' );

    $message->configure (
        -anchor              => 'w',
        -aspect              => 100,
        -background          => '#333333',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -font                => 'Helvetica 14',
        -foreground          => '#555555',
        -highlightbackground => '#666666',
        -highlightcolor      => '#777777',
        -highlightthickness  => 1,
        -justify             => 'left',
        -padx                => 7,
        -pady                => 8,
        -relief              => 'sunken',
        -takefocus           => 0,
        -text                => 'Renamed',
        -width               => 22,
    );
    check_widget_current (
        $message,
        {
            '-anchor'              => 'w',
            '-aspect'              => 100,
            '-background'          => '#333333',
            '-borderwidth'         => 3,
            '-cursor'              => 'watch',
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#555555',
            '-highlightbackground' => '#666666',
            '-highlightcolor'      => '#777777',
            '-highlightthickness'  => 1,
            '-justify'             => 'left',
            '-padx'                => 7,
            '-pady'                => 8,
            '-relief'              => 'sunken',
            '-takefocus'           => 0,
            '-text'                => 'Renamed',
            '-textvariable'        => undef,
            '-width'               => 22,
        },
        'Message configured'
    );
    check_configure_shape ( $message, 'Message configured' );
    check_row_defaults    ( $message, \@message_meta, 'Message configured' );

    $message->configure (
        -cursor       => undef,
        -textvariable => undef,
        -text         => '',
    );
    for my $option (qw(-cursor -textvariable)) {
        is ( $message->cget ($option),           undef, "Message configure $option undef" );
        is ( $message->configure ($option)->[4], undef, "Message $option row current undef" );
    }
    is ( $message->cget ('-text'), '', 'Message empty text stays empty string' );
    $message->destroy;
}

# 11. Core alias constructor, configure, and row behavior.
{
    for my $entry (
        [ Button      => sub { $mw->Button (@_) } ],
        [ Label       => sub { $mw->Label (@_) } ],
        [ Checkbutton => sub { $mw->Checkbutton (@_) } ],
        [ Radiobutton => sub { $mw->Radiobutton (@_) } ],
        [ Message     => sub { $mw->Message (@_) } ],
        )
    {
        my ( $name, $make ) = @{$entry};
        my $widget = $make-> ( -bd => 4, -bg => '#123456', -fg => '#654321' );
        is ( $widget->cget ('-borderwidth'), 4, "$name constructor bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          4, "$name constructor bd cget" );
        is ( $widget->cget ('-background'),  '#123456', "$name constructor bg updates background" );
        is ( $widget->cget ('-bg'),          '#123456', "$name constructor bg cget" );
        is ( $widget->cget ('-foreground'),  '#654321', "$name constructor fg updates foreground" );
        is ( $widget->cget ('-fg'),          '#654321', "$name constructor fg cget" );
        my $map = row_map ($widget);
        is ( $map->{'-bd'}->[4],          4,         "$name constructor list bd current" );
        is ( $map->{'-bg'}->[4],          '#123456', "$name constructor list bg current" );
        is ( $map->{'-fg'}->[4],          '#654321', "$name constructor list fg current" );
        is ( $map->{'-borderwidth'}->[4], 4,         "$name constructor list borderwidth current" );
        is ( $map->{'-background'}->[4],  '#123456', "$name constructor list background current" );
        is ( $map->{'-foreground'}->[4],  '#654321', "$name constructor list foreground current" );

        $widget->configure ( -bd => 5, -bg => '#223344', -fg => '#556677' );
        is ( $widget->cget ('-borderwidth'), 5,         "$name configure bd updates borderwidth" );
        is ( $widget->cget ('-bd'),          5,         "$name configure bd cget" );
        is ( $widget->cget ('-background'),  '#223344', "$name configure bg updates background" );
        is ( $widget->cget ('-bg'),          '#223344', "$name configure bg cget" );
        is ( $widget->cget ('-foreground'),  '#556677', "$name configure fg updates foreground" );
        is ( $widget->cget ('-fg'),          '#556677', "$name configure fg cget" );
        $map = row_map ($widget);
        is ( $map->{'-bd'}->[4],          5,         "$name configured list bd current" );
        is ( $map->{'-bg'}->[4],          '#223344', "$name configured list bg current" );
        is ( $map->{'-fg'}->[4],          '#556677', "$name configured list fg current" );
        is ( $map->{'-borderwidth'}->[4], 5,         "$name configured list borderwidth current" );
        is ( $map->{'-background'}->[4],  '#223344', "$name configured list background current" );
        is ( $map->{'-foreground'}->[4],  '#556677', "$name configured list foreground current" );
        $widget->destroy;
    }
}

# 12. Tk 8.6 Checkbutton/Radiobutton tristate options remain exposed.
{
    for my $entry (
        [ Checkbutton => sub { $mw->Checkbutton (@_) } ],
        [ Radiobutton => sub { $mw->Radiobutton (@_) } ],
        )
    {
        my ( $name, $make ) = @{$entry};
        my $widget = $make-> ();
        my $map    = row_map ($widget);
        for my $option (qw(-tristateimage -tristatevalue)) {
            ok ( exists $map->{$option}, "$name configure exposes $option" );
            is ( scalar( @{ $map->{$option} } ), 5,  "$name $option row has five fields" );
            is ( $widget->cget ($option),        '', "$name $option default empty" );
        }
        $widget->configure ( -tristatevalue => 'mixed' );
        is ( $widget->cget ('-tristatevalue'), 'mixed', "$name tristatevalue configures" );
        is ( $widget->configure ('-tristatevalue')->[4],
            'mixed', "$name tristatevalue row current updates" );
        $widget->destroy;
    }
}

$mw->destroy;
done_testing ();
