use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86             ();
use Tk86::Menubutton ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $padx_default = int( 4 * $mw->scaling + 0.5 );
my $pady_default = int( 3 * $mw->scaling + 0.5 );

my @mb_meta = (
    [ '-activebackground',    'activeBackground',   'Foreground',         '#ececec',   '#ececec' ],
    [ '-activeforeground',    'activeForeground',   'Background',         'Black',     'Black' ],
    [ '-anchor',              'anchor',             'Anchor',             'center',    'center' ],
    [ '-background',          'background',         'Background',         '#d9d9d9',   '#d9d9d9' ],
    [ '-bitmap',              'bitmap',             'Bitmap',             '',          undef ],
    [ '-borderwidth',         'borderWidth',        'BorderWidth',        2,           2 ],
    [ '-compound',            'compound',           'Compound',           'none',      'none' ],
    [ '-cursor',              'cursor',             'Cursor',             '',          undef ],
    [ '-direction',           'direction',          'Direction',          'below',     'below' ],
    [ '-disabledforeground',  'disabledForeground', 'DisabledForeground', '#a3a3a3',   '#a3a3a3' ],
    [ '-font',                'font',       'Font',       'Helvetica -12 bold',        '__FONT__' ],
    [ '-foreground',          'foreground', 'Foreground', 'Black',                     'Black' ],
    [ '-height',              'height',     'Height',     0,                           0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-image',               'image',               'Image',               undef,     undef ],
    [ '-indicatoron',         'indicatorOn',         'IndicatorOn',         0,         0 ],
    [ '-justify',             'justify',             'Justify',             'center',  'center' ],
    [ '-menu',                'menu',                'Menu',                '',        undef ],
    [ '-padx',                'padX',                'Pad',        '4p',     $padx_default ],
    [ '-pady',                'padY',                'Pad',        '3p',     $pady_default ],
    [ '-relief',              'relief',              'Relief',     'flat',   'flat' ],
    [ '-state',               'state',               'State',      'normal', 'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',  0,        0 ],
    [ '-text',                'text',                'Text',       '',       '' ],
    [ '-textvariable',        'textVariable',        'Variable',   '',       undef ],
    [ '-underline',           'underline',           'Underline',  -1,       -1 ],
    [ '-width',               'width',               'Width',       0,        0 ],
    [ '-wraplength',          'wrapLength',          'WrapLength',  0,        0 ],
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

# 1. Menubutton Tk 8.4 defaults and option metadata.
{
    my $button = $mw->Menubutton;
    isa_ok ( $button, 'Tk86::Menubutton' );
    is ( $button->cget ('-activebackground'), '#ececec', 'Menubutton activebackground default' );
    is ( $button->cget ('-activeforeground'), 'Black',   'Menubutton activeforeground default' );
    is ( $button->cget ('-anchor'),           'center',  'Menubutton anchor default' );
    is ( $button->cget ('-background'),       '#d9d9d9', 'Menubutton background default' );
    is ( $button->cget ('-bitmap'),           undef,     'Menubutton bitmap default' );
    is ( $button->cget ('-borderwidth'),      2,         'Menubutton borderwidth default' );
    is ( $button->cget ('-bd'),               2,         'Menubutton bd default' );
    is ( $button->cget ('-compound'),         'none',    'Menubutton compound default' );
    is ( $button->cget ('-cursor'),           undef,     'Menubutton cursor default' );
    is ( $button->cget ('-direction'),        'below',   'Menubutton direction default' );
    is ( $button->cget ('-disabledforeground'), '#a3a3a3',
        'Menubutton disabledforeground default' );
    is ( ref( $button->cget ('-font') ), 'Tk86::Font', 'Menubutton font default object' );
    is ( scalar( $button->cget ('-font') ), 'Helvetica -12 bold',
        'Menubutton font default string' );
    is ( $button->cget ('-foreground'), 'Black', 'Menubutton foreground default' );
    is ( $button->cget ('-fg'),         'Black', 'Menubutton fg default' );
    is ( $button->cget ('-height'),     0,       'Menubutton height default' );
    is ( $button->cget ('-highlightbackground'),
        '#d9d9d9', 'Menubutton highlightbackground default' );
    is ( $button->cget ('-highlightcolor'),     'Black',  'Menubutton highlightcolor default' );
    is ( $button->cget ('-highlightthickness'), 0,        'Menubutton highlightthickness default' );
    is ( $button->cget ('-image'),              undef,    'Menubutton image default' );
    is ( $button->cget ('-indicatoron'),        0,        'Menubutton indicatoron default' );
    is ( $button->cget ('-justify'),            'center', 'Menubutton justify default' );
    is ( $button->cget ('-menu'),               undef,    'Menubutton menu default' );
    is ( $button->cget ('-padx'),               $padx_default, 'Menubutton padx default' );
    is ( $button->cget ('-pady'),               $pady_default, 'Menubutton pady default' );
    is ( $button->cget ('-relief'),             'flat',        'Menubutton relief default' );
    is ( $button->cget ('-state'),              'normal',      'Menubutton state default' );
    is ( $button->cget ('-takefocus'),          0,             'Menubutton takefocus default' );
    is ( $button->cget ('-text'),               '',            'Menubutton text default' );
    is ( $button->cget ('-textvariable'),       undef,         'Menubutton textvariable default' );
    is ( $button->cget ('-underline'),          -1,            'Menubutton underline default' );
    is ( $button->cget ('-width'),               0,            'Menubutton width default' );
    is ( $button->cget ('-wraplength'),          0,            'Menubutton wraplength default' );
    is ( $button->cget ('-bg'),                 '#d9d9d9',     'Menubutton bg default' );

    for my $spec (@mb_meta) {
        my $row = $button->configure ( $spec->[0] );
        check_row_values ( $row, $spec, 'Menubutton' );
    }
    my $font_row = $button->configure ('-font');
    is ( $font_row->[3],           'Helvetica -12 bold', 'Menubutton font row default' );
    is ( ref( $font_row->[4] ),    'Tk86::Font',         'Menubutton font row current object' );
    is ( scalar( $font_row->[4] ), 'Helvetica -12 bold', 'Menubutton font row current string' );

    my $bd_row = $button->configure ('-bd');
    is ( $bd_row->[0], '-borderwidth', 'Menubutton bd query resolves canonical option' );
    is ( $bd_row->[1], 'borderWidth',  'Menubutton bd query database name' );
    is ( $bd_row->[2], 'BorderWidth',  'Menubutton bd query class name' );
    is ( $bd_row->[3], 2,              'Menubutton bd query row default' );
    is ( $bd_row->[4], 2,              'Menubutton bd query row current' );
    my $bg_row = $button->configure ('-bg');
    is ( $bg_row->[0], '-background', 'Menubutton bg query resolves canonical option' );
    is ( $bg_row->[1], 'background',  'Menubutton bg query database name' );
    is ( $bg_row->[2], 'Background',  'Menubutton bg query class name' );
    is ( $bg_row->[3], '#d9d9d9',     'Menubutton bg query row default' );
    is ( $bg_row->[4], '#d9d9d9',     'Menubutton bg query row current' );
    my $fg_row = $button->configure ('-fg');
    is ( $fg_row->[0], '-foreground', 'Menubutton fg query resolves canonical option' );
    is ( $fg_row->[1], 'foreground',  'Menubutton fg query database name' );
    is ( $fg_row->[2], 'Foreground',  'Menubutton fg query class name' );
    is ( $fg_row->[3], 'Black',       'Menubutton fg query row default' );
    is ( $fg_row->[4], 'Black',       'Menubutton fg query row current' );

    my $rows = $button->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menubutton configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menubutton configure option names are unique' );
    my $map = row_map ($button);
    for my $spec (@mb_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "Menubutton configure exposes $option" );
        check_row_values ( $map->{$option}, $spec, 'Menubutton list' );
    }
    for my $option (qw(-bd -bg -fg)) {
        ok ( exists $map->{$option}, "Menubutton configure exposes $option" );
    }
    is ( $map->{'-bd'}->[1], 'borderWidth', 'Menubutton configure list bd database' );
    is ( $map->{'-bd'}->[2], 'BorderWidth', 'Menubutton configure list bd class' );
    is ( $map->{'-bd'}->[3], 2,             'Menubutton configure list bd default' );
    is ( $map->{'-bd'}->[4], 2,             'Menubutton configure list bd current' );
    is ( $map->{'-bg'}->[1], 'background',  'Menubutton configure list bg database' );
    is ( $map->{'-bg'}->[2], 'Background',  'Menubutton configure list bg class' );
    is ( $map->{'-bg'}->[3], '#d9d9d9',     'Menubutton configure list bg default' );
    is ( $map->{'-bg'}->[4], '#d9d9d9',     'Menubutton configure list bg current' );
    is ( $map->{'-fg'}->[1], 'foreground',  'Menubutton configure list fg database' );
    is ( $map->{'-fg'}->[2], 'Foreground',  'Menubutton configure list fg class' );
    is ( $map->{'-fg'}->[3], 'Black',       'Menubutton configure list fg default' );
    is ( $map->{'-fg'}->[4], 'Black',       'Menubutton configure list fg current' );
    $button->destroy;
}

# 2. Menubutton constructor overrides and metadata updates.
{
    my $menu   = $mw->Menu ( -tearoff => 0 );
    my $button = $mw->Menubutton (
        -activebackground    => '#101010',
        -activeforeground    => '#202020',
        -anchor              => 'e',
        -background          => '#303030',
        -bitmap              => 'info',
        -borderwidth         => 4,
        -compound            => 'left',
        -cursor              => 'hand2',
        -direction           => 'above',
        -disabledforeground  => '#404040',
        -font                => 'Courier 12',
        -foreground          => '#505050',
        -height              => 5,
        -highlightbackground => '#606060',
        -highlightcolor      => '#707070',
        -highlightthickness  => 2,
        -indicatoron         => 1,
        -justify             => 'right',
        -menu                => $menu,
        -padx                => 5,
        -pady                => 6,
        -relief              => 'raised',
        -state               => 'disabled',
        -takefocus           => 1,
        -text                => 'Choose',
        -underline           => 2,
        -width               => 20,
        -wraplength          => 100,
    );
    is ( $button->cget ('-activebackground'), '#101010',
        'Menubutton constructor activebackground' );
    is ( $button->cget ('-activeforeground'), '#202020',
        'Menubutton constructor activeforeground' );
    is ( $button->cget ('-anchor'),      'e',       'Menubutton constructor anchor' );
    is ( $button->cget ('-background'),  '#303030', 'Menubutton constructor background' );
    is ( $button->cget ('-bitmap'),      'info',    'Menubutton constructor bitmap' );
    is ( $button->cget ('-borderwidth'), 4,         'Menubutton constructor borderwidth' );
    is ( $button->cget ('-compound'),    'left',    'Menubutton constructor compound' );
    is ( $button->cget ('-cursor'),      'hand2',   'Menubutton constructor cursor' );
    is ( $button->cget ('-direction'),   'above',   'Menubutton constructor direction' );
    is ( $button->cget ('-disabledforeground'),
        '#404040', 'Menubutton constructor disabledforeground' );
    is ( ref( $button->cget ('-font') ),    'Tk86::Font', 'Menubutton constructor font object' );
    is ( scalar( $button->cget ('-font') ), 'Courier 12', 'Menubutton constructor font string' );
    is ( $button->cget ('-foreground'),     '#505050',    'Menubutton constructor foreground' );
    is ( $button->cget ('-height'),         5,            'Menubutton constructor height' );
    is ( $button->cget ('-highlightbackground'),
        '#606060', 'Menubutton constructor highlightbackground' );
    is ( $button->cget ('-highlightcolor'), '#707070', 'Menubutton constructor highlightcolor' );
    is ( $button->cget ('-highlightthickness'), 2, 'Menubutton constructor highlightthickness' );
    is ( $button->cget ('-indicatoron'),        1, 'Menubutton constructor indicatoron' );
    is ( $button->cget ('-justify'),            'right',    'Menubutton constructor justify' );
    is ( $button->cget ('-menu'),               $menu,      'Menubutton constructor menu object' );
    is ( $button->cget ('-padx'),               5,          'Menubutton constructor padx' );
    is ( $button->cget ('-pady'),               6,          'Menubutton constructor pady' );
    is ( $button->cget ('-relief'),             'raised',   'Menubutton constructor relief' );
    is ( $button->cget ('-state'),              'disabled', 'Menubutton constructor state' );
    is ( $button->cget ('-takefocus'),          1,          'Menubutton constructor takefocus' );
    is ( $button->cget ('-text'),               'Choose',   'Menubutton constructor text' );
    is ( $button->cget ('-underline'),          2,          'Menubutton constructor underline' );
    is ( $button->cget ('-width'),              20,         'Menubutton constructor width' );
    is ( $button->cget ('-wraplength'),         100,        'Menubutton constructor wraplength' );

    my %expected = (
        '-activebackground'    => '#101010',
        '-activeforeground'    => '#202020',
        '-anchor'              => 'e',
        '-background'          => '#303030',
        '-bitmap'              => 'info',
        '-borderwidth'         => 4,
        '-compound'            => 'left',
        '-cursor'              => 'hand2',
        '-direction'           => 'above',
        '-disabledforeground'  => '#404040',
        '-font'                => '__FONT__:Courier 12',
        '-foreground'          => '#505050',
        '-height'              => 5,
        '-highlightbackground' => '#606060',
        '-highlightcolor'      => '#707070',
        '-highlightthickness'  => 2,
        '-image'               => undef,
        '-indicatoron'         => 1,
        '-justify'             => 'right',
        '-menu'                => $menu,
        '-padx'                => 5,
        '-pady'                => 6,
        '-relief'              => 'raised',
        '-state'               => 'disabled',
        '-takefocus'           => 1,
        '-text'                => 'Choose',
        '-textvariable'        => undef,
        '-underline'           => 2,
        '-width'               => 20,
        '-wraplength'          => 100,
    );

    for my $spec (@mb_meta) {
        my $option = $spec->[0];
        my $row    = $button->configure ($option);
        check_row_values (
            $row,
            [ $option, $spec->[1], $spec->[2], $spec->[3], $expected{$option} ],
            'Menubutton constructor'
        );
    }
    is ( scalar( $button->configure ('-font')->[4] ),
        'Courier 12', 'Menubutton constructor font row current string' );
    my $rows = $button->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menubutton constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menubutton constructor option names are unique' );
    my $map = row_map ($button);
    is ( $map->{'-borderwidth'}->[4], 4, 'Menubutton constructor list borderwidth current' );
    is ( $map->{'-bd'}->[3],          2, 'Menubutton constructor list bd default' );
    is ( $map->{'-bd'}->[4],          4, 'Menubutton constructor list bd current' );
    is ( $map->{'-bg'}->[4],          '#303030', 'Menubutton constructor list bg current' );
    is ( $map->{'-fg'}->[4],          '#505050', 'Menubutton constructor list fg current' );

    my $menu2 = $mw->Menu ( -tearoff => 0 );
    $button->configure (
        -activebackground    => '#111111',
        -activeforeground    => '#222222',
        -anchor              => 'w',
        -background          => '#333333',
        -bitmap              => undef,
        -borderwidth         => 3,
        -compound            => 'right',
        -cursor              => 'watch',
        -direction           => 'below',
        -disabledforeground  => '#444444',
        -font                => 'Helvetica 14',
        -foreground          => '#555555',
        -height              => 6,
        -highlightbackground => '#666666',
        -highlightcolor      => '#777777',
        -highlightthickness  => 1,
        -indicatoron         => 0,
        -justify             => 'left',
        -menu                => $menu2,
        -padx                => 7,
        -pady                => 8,
        -relief              => 'groove',
        -state               => 'normal',
        -takefocus           => 0,
        -text                => 'Renamed',
        -underline           => 1,
        -width               => 22,
        -wraplength          => 120,
    );
    is ( $button->cget ('-activebackground'), '#111111', 'Menubutton configure activebackground' );
    is ( $button->cget ('-activeforeground'), '#222222', 'Menubutton configure activeforeground' );
    is ( $button->cget ('-anchor'),           'w',       'Menubutton configure anchor' );
    is ( $button->cget ('-background'),       '#333333', 'Menubutton configure background' );
    is ( $button->cget ('-bitmap'),           undef,     'Menubutton configure bitmap undef' );
    is ( $button->cget ('-borderwidth'),      3,         'Menubutton configure borderwidth' );
    is ( $button->cget ('-compound'),         'right',   'Menubutton configure compound' );
    is ( $button->cget ('-cursor'),           'watch',   'Menubutton configure cursor' );
    is ( $button->cget ('-direction'),        'below',   'Menubutton configure direction' );
    is ( $button->cget ('-disabledforeground'),
        '#444444', 'Menubutton configure disabledforeground' );
    is ( scalar( $button->cget ('-font') ), 'Helvetica 14', 'Menubutton configure font' );
    is ( $button->cget ('-foreground'),     '#555555',      'Menubutton configure foreground' );
    is ( $button->cget ('-height'),         6,              'Menubutton configure height' );
    is ( $button->cget ('-highlightbackground'),
        '#666666', 'Menubutton configure highlightbackground' );
    is ( $button->cget ('-highlightcolor'),     '#777777', 'Menubutton configure highlightcolor' );
    is ( $button->cget ('-highlightthickness'), 1,      'Menubutton configure highlightthickness' );
    is ( $button->cget ('-indicatoron'),        0,      'Menubutton configure indicatoron' );
    is ( $button->cget ('-justify'),            'left', 'Menubutton configure justify' );
    is ( $button->cget ('-menu'),               $menu2, 'Menubutton configure menu object' );
    is ( $button->cget ('-padx'),               7,      'Menubutton configure padx' );
    is ( $button->cget ('-pady'),               8,      'Menubutton configure pady' );
    is ( $button->cget ('-relief'),             'groove',  'Menubutton configure relief' );
    is ( $button->cget ('-state'),              'normal',  'Menubutton configure state' );
    is ( $button->cget ('-takefocus'),          0,         'Menubutton configure takefocus' );
    is ( $button->cget ('-text'),               'Renamed', 'Menubutton configure text' );
    is ( $button->cget ('-underline'),          1,         'Menubutton configure underline' );
    is ( $button->cget ('-width'),              22,        'Menubutton configure width' );
    is ( $button->cget ('-wraplength'),         120,       'Menubutton configure wraplength' );

    my %configured = (
        '-activebackground'    => '#111111',
        '-activeforeground'    => '#222222',
        '-anchor'              => 'w',
        '-background'          => '#333333',
        '-bitmap'              => undef,
        '-borderwidth'         => 3,
        '-compound'            => 'right',
        '-cursor'              => 'watch',
        '-direction'           => 'below',
        '-disabledforeground'  => '#444444',
        '-foreground'          => '#555555',
        '-height'              => 6,
        '-highlightbackground' => '#666666',
        '-highlightcolor'      => '#777777',
        '-highlightthickness'  => 1,
        '-image'               => undef,
        '-indicatoron'         => 0,
        '-justify'             => 'left',
        '-menu'                => $menu2,
        '-padx'                => 7,
        '-pady'                => 8,
        '-relief'              => 'groove',
        '-state'               => 'normal',
        '-takefocus'           => 0,
        '-text'                => 'Renamed',
        '-textvariable'        => undef,
        '-underline'           => 1,
        '-width'               => 22,
        '-wraplength'          => 120,
    );

    for my $spec (@mb_meta) {
        my $option = $spec->[0];
        next if $option eq '-font';
        my $row = $button->configure ($option);
        check_row_values (
            $row,
            [ $option, $spec->[1], $spec->[2], $spec->[3], $configured{$option} ],
            'Menubutton configured'
        );
    }
    is ( scalar( $button->configure ('-font')->[4] ),
        'Helvetica 14', 'Menubutton configured font row current string' );
    $rows = $button->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menubutton configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menubutton configured option names are unique' );
    $map = row_map ($button);
    is ( $map->{'-borderwidth'}->[4], 3,         'Menubutton configured list borderwidth current' );
    is ( $map->{'-bd'}->[4],          3,         'Menubutton configured list bd current' );
    is ( $map->{'-bg'}->[4],          '#333333', 'Menubutton configured list bg current' );
    is ( $map->{'-fg'}->[4],          '#555555', 'Menubutton configured list fg current' );
    is ( $map->{'-menu'}->[4],        $menu2,    'Menubutton configured list menu object' );

    $button->configure ( -bd => 5, -bg => '#888888', -fg => '#999999' );
    is ( $button->cget ('-borderwidth'), 5, 'Menubutton configure bd alias updates borderwidth' );
    is ( $button->cget ('-bd'),          5, 'Menubutton configure bd alias cget' );
    is ( $button->cget ('-background'),
        '#888888', 'Menubutton configure bg alias updates background' );
    is ( $button->cget ('-bg'), '#888888', 'Menubutton configure bg alias cget' );
    is ( $button->cget ('-foreground'),
        '#999999', 'Menubutton configure fg alias updates foreground' );
    is ( $button->cget ('-fg'), '#999999', 'Menubutton configure fg alias cget' );
    $map = row_map ($button);
    is ( $map->{'-bd'}->[4], 5,         'Menubutton alias-configured list bd current' );
    is ( $map->{'-bg'}->[4], '#888888', 'Menubutton alias-configured list bg current' );
    is ( $map->{'-fg'}->[4], '#999999', 'Menubutton alias-configured list fg current' );
    $rows = $button->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Menubutton alias-configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Menubutton alias-configured option names are unique' );

    my $photo = $mw->Photo ( -width => 4, -height => 4 );
    $button->configure ( -image => $photo );
    is ( ref( $button->cget ('-image') ), 'Tk86::Photo', 'Menubutton configure image object' );
    is (
        $button->configure ('-image')->[4],
        $button->cget ('-image'),
        'Menubutton image row current matches cget'
    );
    $button->configure ( -image => undef );
    is ( $button->cget ('-image'),           undef, 'Menubutton configure image undef resets' );
    is ( $button->configure ('-image')->[4], undef, 'Menubutton image row current undef' );

    $button->destroy;
}

# 3. Menubutton alias-only constructor keeps alias value.
{
    my $button = $mw->Menubutton ( -bd => 0, -bg => '#abcdef', -fg => '#123456' );
    is ( $button->cget ('-borderwidth'),  0,         'Menubutton constructor only bd keeps value' );
    is ( $button->cget ('-background'),   '#abcdef', 'Menubutton constructor only bg keeps value' );
    is ( $button->cget ('-foreground'),   '#123456', 'Menubutton constructor only fg keeps value' );
    is ( $button->configure ('-bd')->[3], 2, 'Menubutton bd-only constructor row default stays 2' );
    is ( $button->configure ('-bd')->[4], 0, 'Menubutton bd-only constructor row current' );
    $button->destroy;
}

$mw->destroy;
done_testing ();
