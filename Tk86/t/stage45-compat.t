use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86        ();
use Tk86::HList ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $ref = $mw->HList;

my @text_specs = (
    [ '-anchor',             'anchor',             'Anchor',     'w',                  'w' ],
    [ '-bg',                 'background',         'Background', '#d9d9d9',            '#d9d9d9' ],
    [ '-fg',                 'foreground',         'Foreground', 'Black',              'Black' ],
    [ '-font',               'font',               'Font',       'Helvetica -12 bold', '__FONT__' ],
    [ '-justify',            'justify',            'Justyfy',    'left',               'left' ],
    [ '-padx',               'padX',               'Pad',        2,                    2 ],
    [ '-pady',               'padY',               'Pad',        2,                    2 ],
    [ '-wraplength',         'wrapLength',         'WrapLength', 0,                    0 ],
    [ '-background',         'background',         'Background', '#d9d9d9',            '#d9d9d9' ],
    [ '-foreground',         'foreground',         'Foreground', 'Black',              'Black' ],
    [ '-activebackground',   'activeBackground',   'ActiveBackground',   '#ececec',    '#ececec' ],
    [ '-activeforeground',   'activeForeground',   'ActiveForeground',   'Black',      'Black' ],
    [ '-selectbackground',   'selectBackground',   'SelectBackground',   '#c3c3c3',    '#c3c3c3' ],
    [ '-selectforeground',   'selectForeground',   'SelectForeground',   'Black',      'Black' ],
    [ '-disabledbackground', 'disabledBackground', 'DisabledBackground', '#a3a3a3',    '#a3a3a3' ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', 'Black',      'Black' ],
);

my @image_specs = (
    [ '-anchor',             'anchor',             'Anchor',             'w',       'w' ],
    [ '-bg',                 'background',         'Background',         '#d9d9d9', '#d9d9d9' ],
    [ '-fg',                 'foreground',         'Foreground',         'Black',   'Black' ],
    [ '-padx',               'padX',               'Pad',                0,         0 ],
    [ '-pady',               'padY',               'Pad',                0,         0 ],
    [ '-background',         'background',         'Background',         '#d9d9d9', '#d9d9d9' ],
    [ '-foreground',         'foreground',         'Foreground',         'Black',   'Black' ],
    [ '-activebackground',   'activeBackground',   'ActiveBackground',   '#ececec', '#ececec' ],
    [ '-activeforeground',   'activeForeground',   'ActiveForeground',   'Black',   'Black' ],
    [ '-selectbackground',   'selectBackground',   'SelectBackground',   '#c3c3c3', '#c3c3c3' ],
    [ '-selectforeground',   'selectForeground',   'SelectForeground',   'Black',   'Black' ],
    [ '-disabledbackground', 'disabledBackground', 'DisabledBackground', '#a3a3a3', '#a3a3a3' ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', 'Black',   'Black' ],
);

my @imagetext_specs = (
    [ '-anchor',             'anchor',             'Anchor',     'w',                  'w' ],
    [ '-bg',                 'background',         'Background', '#d9d9d9',            '#d9d9d9' ],
    [ '-fg',                 'foreground',         'Foreground', 'Black',              'Black' ],
    [ '-font',               'font',               'Font',       'Helvetica -12 bold', '__FONT__' ],
    [ '-gap',                'gap',                'Gap',        4,                    4 ],
    [ '-justify',            'justify',            'Justyfy',    'left',               'left' ],
    [ '-padx',               'padX',               'Pad',        2,                    2 ],
    [ '-pady',               'padY',               'Pad',        2,                    2 ],
    [ '-textanchor',         'textAnchor',         'TextAnchor', 'e',                  'e' ],
    [ '-wraplength',         'wrapLength',         'WrapLength', 0,                    0 ],
    [ '-background',         'background',         'Background', '#d9d9d9',            '#d9d9d9' ],
    [ '-foreground',         'foreground',         'Foreground', 'Black',              'Black' ],
    [ '-activebackground',   'activeBackground',   'ActiveBackground',   '#ececec',    '#ececec' ],
    [ '-activeforeground',   'activeForeground',   'ActiveForeground',   'Black',      'Black' ],
    [ '-selectbackground',   'selectBackground',   'SelectBackground',   '#c3c3c3',    '#c3c3c3' ],
    [ '-selectforeground',   'selectForeground',   'SelectForeground',   'Black',      'Black' ],
    [ '-disabledbackground', 'disabledBackground', 'DisabledBackground', '#a3a3a3',    '#a3a3a3' ],
    [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', 'Black',      'Black' ],
);

my @window_specs = (
    [ '-anchor', 'anchor', 'Anchor', 'w', 'w' ],
    [ '-padx',   'padX',   'Pad',    0,   0 ],
    [ '-pady',   'padY',   'Pad',    0,   0 ],
);

my %ALIAS = ( '-bg' => '-background', '-fg' => '-foreground' );

sub check_row_values {
    my ( $row, $spec, $label ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,  "$label $option row option" );
    is ( $row->[1], $db,      "$label $option database name" );
    is ( $row->[2], $class,   "$label $option class name" );
    is ( $row->[3], $default, "$label $option row default" );
    if ( defined($current) && $current =~ /\A__FONT__(?::(.*))?\z/ ) {
        my $font_name = defined($1) ? $1 : $default;
        is ( ref( $row->[4] ), 'Tk86::Font', "$label $option row current font object" );
        is ( $row->[4]->Name,  $font_name,   "$label $option row current font name" );
    }
    else {
        is ( $row->[4], $current, "$label $option row current" );
    }
}

sub check_type_rows {
    my ( $style, $specs, $label ) = @_;
    my $rows = $style->configure;
    is ( ref($rows), 'ARRAY', "$label configure returns an array ref" );
    my @bad = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, "$label configure rows all have five fields" );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, "$label configure option names are unique" );
    my %map = map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows};
    is ( scalar( keys %map ), scalar( @{$specs} ), "$label configure row count matches Tk 8.4" );

    for my $spec ( @{$specs} ) {
        my $option = $spec->[0];
        ok ( exists $map{$option}, "$label configure exposes $option" );
        check_row_values ( $map{$option}, $spec, $label );
        my $row = $style->configure ($option);
        if ( exists $ALIAS{$option} ) {
            my $canonical = $ALIAS{$option};
            is ( $row->[0], $canonical, "$label $option query resolves $canonical" );
            is ( $row->[1], $spec->[1], "$label $option query database" );
            is ( $row->[2], $spec->[2], "$label $option query class" );
            is ( $row->[3], $spec->[3], "$label $option query default" );
            if ( defined( $spec->[4] ) && $spec->[4] eq '__FONT__' ) {
                is ( ref( $row->[4] ), 'Tk86::Font', "$label $option query font object" );
            }
            else {
                is ( $row->[4], $spec->[4], "$label $option query current" );
            }
        }
        else {
            check_row_values ( $row, $spec, "$label query" );
        }
    }
}

# 1. Tix ItemStyle text type defaults and metadata.
{
    my $style = $mw->ItemStyle (
        'text',
        -refwindow => $ref,
        -stylename => 'stage45Text',
    );
    isa_ok ( $style, 'Tk86::ItemStyle' );
    is ( $style->type,                       'text',    'ItemStyle text type' );
    is ( $style->widget,                     $mw,       'ItemStyle text widget' );
    is ( $style->cget ('-anchor'),           'w',       'ItemStyle text anchor default' );
    is ( $style->cget ('-justify'),          'left',    'ItemStyle text justify default' );
    is ( $style->cget ('-padx'),             2,         'ItemStyle text padx default' );
    is ( $style->cget ('-pady'),             2,         'ItemStyle text pady default' );
    is ( $style->cget ('-wraplength'),       0,         'ItemStyle text wraplength default' );
    is ( $style->cget ('-background'),       '#d9d9d9', 'ItemStyle text background default' );
    is ( $style->cget ('-foreground'),       'Black',   'ItemStyle text foreground default' );
    is ( $style->cget ('-activebackground'), '#ececec', 'ItemStyle text activebackground default' );
    is ( $style->cget ('-activeforeground'), 'Black',   'ItemStyle text activeforeground default' );
    is ( $style->cget ('-selectbackground'), '#c3c3c3', 'ItemStyle text selectbackground default' );
    is ( $style->cget ('-selectforeground'), 'Black',   'ItemStyle text selectforeground default' );
    is ( $style->cget ('-disabledbackground'),
        '#a3a3a3', 'ItemStyle text disabledbackground default' );
    is ( $style->cget ('-disabledforeground'),
        'Black', 'ItemStyle text disabledforeground default' );
    is ( $style->cget ('-bg'),          '#d9d9d9',    'ItemStyle text bg alias default' );
    is ( $style->cget ('-fg'),          'Black',      'ItemStyle text fg alias default' );
    is ( ref( $style->cget ('-font') ), 'Tk86::Font', 'ItemStyle text font default object' );
    is ( $style->cget ('-font')->Name,  'Helvetica -12 bold', 'ItemStyle text font default name' );

    check_type_rows ( $style, \@text_specs, 'ItemStyle text' );
    my $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{ $style->configure } };
    ok ( !exists $map->{'-refwindow'}, 'ItemStyle text omits -refwindow option row' );
    ok ( !exists $map->{'-stylename'}, 'ItemStyle text omits -stylename option row' );
    ok (
        !eval { $style->configure ('-refwindow'); 1 },
        'ItemStyle configure -refwindow is unknown'
    );
    like ( $@, qr/unknown option/, 'ItemStyle configure -refwindow error' );
    ok   ( !eval { $style->cget ('-stylename'); 1 }, 'ItemStyle cget -stylename is unknown' );
    like ( $@, qr/unknown option/, 'ItemStyle cget -stylename error' );
    ok   ( !eval { $style->configure ( -refwindow => $ref ); 1 },
        'ItemStyle cannot configure -refwindow' );
    like ( $@, qr/Bad option/, 'ItemStyle configure -refwindow bad option error' );
    ok ( !eval { $style->configure ( -stylename => 'other' ); 1 },
        'ItemStyle cannot configure -stylename' );
    like ( $@, qr/Bad option/, 'ItemStyle configure -stylename bad option error' );
    $style->delete;
}

# 2. Tix ItemStyle image type defaults and metadata.
{
    my $style = $mw->ItemStyle ( 'image', -refwindow => $ref );
    isa_ok ( $style, 'Tk86::ItemStyle' );
    is     ( $style->type,                 'image',   'ItemStyle image type' );
    is     ( $style->cget ('-anchor'),     'w',       'ItemStyle image anchor default' );
    is     ( $style->cget ('-padx'),       0,         'ItemStyle image padx default' );
    is     ( $style->cget ('-pady'),       0,         'ItemStyle image pady default' );
    is     ( $style->cget ('-background'), '#d9d9d9', 'ItemStyle image background default' );
    is     ( $style->cget ('-foreground'), 'Black',   'ItemStyle image foreground default' );
    is     ( $style->cget ('-selectbackground'), '#c3c3c3',
        'ItemStyle image selectbackground default' );
    is ( $style->cget ('-selectforeground'), 'Black', 'ItemStyle image selectforeground default' );

    check_type_rows ( $style, \@image_specs, 'ItemStyle image' );
    my $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{ $style->configure } };
    for my $option (qw(-font -justify -wraplength -gap -textanchor)) {
        ok   ( !exists $map->{$option},             "ItemStyle image omits $option row" );
        ok   ( !eval { $style->cget ($option); 1 }, "ItemStyle image cget $option is unknown" );
        like ( $@, qr/unknown option/, "ItemStyle image cget $option error" );
    }
    ok ( !eval { $style->configure ( -font => 'Courier 10' ); 1 },
        'ItemStyle image cannot configure -font' );
    like ( $@, qr/Bad option/, 'ItemStyle image configure -font bad option error' );
    $style->delete;
}

# 3. Tix ItemStyle imagetext type defaults and metadata.
{
    my $style = $mw->ItemStyle ( 'imagetext', -refwindow => $ref );
    isa_ok ( $style, 'Tk86::ItemStyle' );
    is     ( $style->type,                 'imagetext', 'ItemStyle imagetext type' );
    is     ( $style->cget ('-anchor'),     'w',         'ItemStyle imagetext anchor default' );
    is     ( $style->cget ('-gap'),        4,           'ItemStyle imagetext gap default' );
    is     ( $style->cget ('-justify'),    'left',      'ItemStyle imagetext justify default' );
    is     ( $style->cget ('-padx'),       2,           'ItemStyle imagetext padx default' );
    is     ( $style->cget ('-pady'),       2,           'ItemStyle imagetext pady default' );
    is     ( $style->cget ('-textanchor'), 'e',         'ItemStyle imagetext textanchor default' );
    is     ( $style->cget ('-wraplength'), 0,           'ItemStyle imagetext wraplength default' );
    is     ( $style->cget ('-background'), '#d9d9d9',   'ItemStyle imagetext background default' );
    is     ( $style->cget ('-foreground'), 'Black',     'ItemStyle imagetext foreground default' );
    is     ( $style->cget ('-selectbackground'),
        '#c3c3c3', 'ItemStyle imagetext selectbackground default' );
    is ( $style->cget ('-selectforeground'),
        'Black', 'ItemStyle imagetext selectforeground default' );
    is ( ref( $style->cget ('-font') ), 'Tk86::Font', 'ItemStyle imagetext font object' );
    is (
        $style->cget ('-font')->Name,
        'Helvetica -12 bold',
        'ItemStyle imagetext font default name'
    );

    check_type_rows ( $style, \@imagetext_specs, 'ItemStyle imagetext' );
    my $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{ $style->configure } };
    ok ( !exists $map->{'-underline'}, 'ItemStyle imagetext omits -underline row' );
    ok (
        !eval { $style->cget ('-underline'); 1 },
        'ItemStyle imagetext cget -underline is unknown'
    );
    $style->delete;
}

# 4. Tix ItemStyle window type defaults and metadata.
{
    my $style = $mw->ItemStyle ( 'window', -refwindow => $ref );
    isa_ok ( $style, 'Tk86::ItemStyle' );
    is     ( $style->type,             'window', 'ItemStyle window type' );
    is     ( $style->cget ('-anchor'), 'w',      'ItemStyle window anchor default' );
    is     ( $style->cget ('-padx'),   0,        'ItemStyle window padx default' );
    is     ( $style->cget ('-pady'),   0,        'ItemStyle window pady default' );

    check_type_rows ( $style, \@window_specs, 'ItemStyle window' );
    my $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{ $style->configure } };
    for my $option (qw(-background -foreground -font -justify -wraplength -selectbackground)) {
        ok   ( !exists $map->{$option},             "ItemStyle window omits $option row" );
        ok   ( !eval { $style->cget ($option); 1 }, "ItemStyle window cget $option is unknown" );
        like ( $@, qr/unknown option/, "ItemStyle window cget $option error" );
    }
    $style->delete;
}

# 5. Constructor overrides, aliases, and configure metadata updates.
{
    my $style = $mw->ItemStyle (
        'text',
        -refwindow          => $ref,
        -anchor             => 'e',
        -background         => '#101010',
        -foreground         => '#202020',
        -font               => 'Courier 10',
        -justify            => 'right',
        -padx               => 5,
        -pady               => 6,
        -wraplength         => 120,
        -activebackground   => '#303030',
        -activeforeground   => '#404040',
        -selectbackground   => '#505050',
        -selectforeground   => '#606060',
        -disabledbackground => '#707070',
        -disabledforeground => '#808080',
    );
    is ( $style->cget ('-anchor'),           'e',          'ItemStyle constructor anchor' );
    is ( $style->cget ('-background'),       '#101010',    'ItemStyle constructor background' );
    is ( $style->cget ('-foreground'),       '#202020',    'ItemStyle constructor foreground' );
    is ( $style->cget ('-bg'),               '#101010',    'ItemStyle constructor bg alias' );
    is ( $style->cget ('-fg'),               '#202020',    'ItemStyle constructor fg alias' );
    is ( $style->cget ('-font')->Name,       'Courier 10', 'ItemStyle constructor font name' );
    is ( $style->cget ('-justify'),          'right',      'ItemStyle constructor justify' );
    is ( $style->cget ('-padx'),             5,            'ItemStyle constructor padx' );
    is ( $style->cget ('-pady'),             6,            'ItemStyle constructor pady' );
    is ( $style->cget ('-wraplength'),       120,          'ItemStyle constructor wraplength' );
    is ( $style->cget ('-activebackground'), '#303030', 'ItemStyle constructor activebackground' );
    is ( $style->cget ('-activeforeground'), '#404040', 'ItemStyle constructor activeforeground' );
    is ( $style->cget ('-selectbackground'), '#505050', 'ItemStyle constructor selectbackground' );
    is ( $style->cget ('-selectforeground'), '#606060', 'ItemStyle constructor selectforeground' );
    is ( $style->cget ('-disabledbackground'),
        '#707070', 'ItemStyle constructor disabledbackground' );
    is ( $style->cget ('-disabledforeground'),
        '#808080', 'ItemStyle constructor disabledforeground' );

    my %configured = (
        '-anchor'             => 'e',
        '-background'         => '#101010',
        '-foreground'         => '#202020',
        '-justify'            => 'right',
        '-padx'               => 5,
        '-pady'               => 6,
        '-wraplength'         => 120,
        '-activebackground'   => '#303030',
        '-activeforeground'   => '#404040',
        '-selectbackground'   => '#505050',
        '-selectforeground'   => '#606060',
        '-disabledbackground' => '#707070',
        '-disabledforeground' => '#808080',
    );

    for my $spec (@text_specs) {
        my $option = $spec->[0];
        next if exists $ALIAS{$option};
        my $row = $style->configure ($option);
        check_row_values (
            $row,
            [
                $option, $spec->[1], $spec->[2], $spec->[3],
                $configured{$option} // '__FONT__:Courier 10'
            ],
            'ItemStyle constructor'
        );
    }
    is ( $style->configure ('-font')->[4]->Name,
        'Courier 10', 'ItemStyle constructor font row name' );
    my $rows = $style->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'ItemStyle constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'ItemStyle constructor option names are unique' );
    my $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
    is ( $map->{'-bg'}->[4],     '#101010', 'ItemStyle constructor list bg current' );
    is ( $map->{'-fg'}->[4],     '#202020', 'ItemStyle constructor list fg current' );
    is ( $map->{'-anchor'}->[4], 'e',       'ItemStyle constructor list anchor current' );

    my $self = $style->configure (
        -anchor             => 'center',
        -font               => 'Helvetica 14',
        -justify            => 'center',
        -padx               => 7,
        -pady               => 8,
        -wraplength         => 200,
        -background         => '#333333',
        -foreground         => '#444444',
        -activebackground   => '#555555',
        -activeforeground   => '#666666',
        -selectbackground   => '#777777',
        -selectforeground   => '#888888',
        -disabledbackground => '#999999',
        -disabledforeground => '#aaaaaa',
    );
    is ( $self,                              undef,          'ItemStyle configure returns undef' );
    is ( $style->cget ('-anchor'),           'center',       'ItemStyle configure anchor' );
    is ( $style->cget ('-background'),       '#333333',      'ItemStyle configure background' );
    is ( $style->cget ('-foreground'),       '#444444',      'ItemStyle configure foreground' );
    is ( $style->cget ('-font')->Name,       'Helvetica 14', 'ItemStyle configure font name' );
    is ( $style->cget ('-justify'),          'center',       'ItemStyle configure justify' );
    is ( $style->cget ('-padx'),             7,              'ItemStyle configure padx' );
    is ( $style->cget ('-pady'),             8,              'ItemStyle configure pady' );
    is ( $style->cget ('-wraplength'),       200,            'ItemStyle configure wraplength' );
    is ( $style->cget ('-activebackground'), '#555555', 'ItemStyle configure activebackground' );
    is ( $style->cget ('-activeforeground'), '#666666', 'ItemStyle configure activeforeground' );
    is ( $style->cget ('-selectbackground'), '#777777', 'ItemStyle configure selectbackground' );
    is ( $style->cget ('-selectforeground'), '#888888', 'ItemStyle configure selectforeground' );
    is ( $style->cget ('-disabledbackground'), '#999999',
        'ItemStyle configure disabledbackground' );
    is ( $style->cget ('-disabledforeground'), '#aaaaaa',
        'ItemStyle configure disabledforeground' );

    my %updated = (
        '-anchor'             => 'center',
        '-background'         => '#333333',
        '-foreground'         => '#444444',
        '-justify'            => 'center',
        '-padx'               => 7,
        '-pady'               => 8,
        '-wraplength'         => 200,
        '-activebackground'   => '#555555',
        '-activeforeground'   => '#666666',
        '-selectbackground'   => '#777777',
        '-selectforeground'   => '#888888',
        '-disabledbackground' => '#999999',
        '-disabledforeground' => '#aaaaaa',
    );

    for my $spec (@text_specs) {
        my $option = $spec->[0];
        next if exists $ALIAS{$option};
        my $row = $style->configure ($option);
        check_row_values (
            $row,
            [
                $option, $spec->[1], $spec->[2], $spec->[3],
                $updated{$option} // '__FONT__:Helvetica 14'
            ],
            'ItemStyle configured'
        );
    }
    is ( $style->configure ('-font')->[4]->Name,
        'Helvetica 14', 'ItemStyle configured font row name' );
    my @list_row = $style->configure ('-foreground');
    is ( scalar(@list_row), 5, 'ItemStyle configure query list context has five fields' );
    my $scalar_rows = $style->configure;
    is ( ref($scalar_rows), 'ARRAY', 'ItemStyle configure no args scalar returns array ref' );
    $rows = $scalar_rows;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'ItemStyle configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'ItemStyle configured option names are unique' );
    $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
    is ( $map->{'-bg'}->[4],         '#333333',      'ItemStyle configured list bg current' );
    is ( $map->{'-fg'}->[4],         '#444444',      'ItemStyle configured list fg current' );
    is ( $map->{'-font'}->[4]->Name, 'Helvetica 14', 'ItemStyle configured list font current' );

    $style->configure ( -bg => '#ababab', -fg => '#cdcdcd' );
    is ( $style->cget ('-background'),
        '#ababab', 'ItemStyle configure bg alias updates background' );
    is ( $style->cget ('-foreground'),
        '#cdcdcd', 'ItemStyle configure fg alias updates foreground' );
    is ( $style->cget ('-bg'), '#ababab', 'ItemStyle configure bg alias cget' );
    is ( $style->cget ('-fg'), '#cdcdcd', 'ItemStyle configure fg alias cget' );
    $map = { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{ $style->configure } };
    is ( $map->{'-background'}->[4], '#ababab',
        'ItemStyle alias configure background row current' );
    is ( $map->{'-foreground'}->[4], '#cdcdcd',
        'ItemStyle alias configure foreground row current' );
    is ( $map->{'-bg'}->[4], '#ababab', 'ItemStyle alias configure bg row current' );
    is ( $map->{'-fg'}->[4], '#cdcdcd', 'ItemStyle alias configure fg row current' );

    ok ( !eval { $style->configure ( -anchor => 'w', -bogus => 1 ); 1 },
        'ItemStyle configure rejects unknown option' );
    like ( $@, qr/Bad option/, 'ItemStyle configure unknown option error' );
    ok ( !eval { $style->configure ( -anchor => 'w', -padx ); 1 },
        'ItemStyle configure rejects odd arguments' );
    like ( $@, qr/odd number of arguments/, 'ItemStyle configure odd argument error' );
    ok (
        !eval { $style->configure ('-bogus'); 1 },
        'ItemStyle configure query rejects unknown option'
    );
    like ( $@, qr/unknown option/, 'ItemStyle configure query unknown option error' );
    $style->delete;
}

# 6. Invalid type and constructor option errors.
{
    ok   ( !eval { $mw->ItemStyle ('bogus'); 1 }, 'ItemStyle rejects unknown display type' );
    like ( $@, qr/unknown display type "bogus"/, 'ItemStyle unknown display type error' );
    ok (
        !eval { $mw->ItemStyle ( 'text', -bogus => 1 ); 1 },
        'ItemStyle rejects unknown constructor option'
    );
    like ( $@, qr/Bad option/, 'ItemStyle unknown constructor option error' );
    ok   ( !eval { $mw->ItemStyle (); 1 }, 'ItemStyle requires a type' );
    like ( $@, qr/type is required/, 'ItemStyle missing type error' );
    ok   ( !eval { Tk86::ItemStyle->new ( 'not a widget', 'text' ); 1 },
        'ItemStyle requires a widget object' );
    like ( $@, qr/requires a widget/, 'ItemStyle missing widget error' );
}

# 7. HList rendering uses ItemStyle defaults and overrides.
{
    my $style = $mw->ItemStyle ('text');
    my $list  = $mw->HList;
    $list->pack;
    $list->add ( 'default', -text => 'default', -style => $style );
    $mw->update;
    my $canvas = $list->Subwidget ('canvas');
    my $item   = $list->_entry ('default')->{item};
    is ( $canvas->itemCget ( $item, '-anchor' ), 'w', 'ItemStyle default anchor reaches HList' );
    is ( $canvas->itemCget ( $item, '-fill' ),
        'Black', 'ItemStyle default foreground reaches HList' );
    is ( $canvas->itemCget ( $item, '-justify' ),
        'left', 'ItemStyle default justify reaches HList' );
    $list->itemConfigure ( 'default', 0, -anchor => 'nw', -foreground => 'red' );
    $mw->update;
    $item = $list->_entry ('default')->{item};
    is ( $canvas->itemCget ( $item, '-anchor' ),
        'nw', 'HList item anchor overrides ItemStyle default' );
    is ( $canvas->itemCget ( $item, '-fill' ),
        'red', 'HList item foreground overrides ItemStyle default' );
    $list->destroy;
    $style->delete;
}

# 8. ItemStyle delete lifecycle.
{
    my $style = $mw->ItemStyle ( 'text', -anchor => 'e' );
    is ( $style->cget ('-anchor'), 'e', 'ItemStyle before delete cget' );
    $style->delete;
    ok   ( !eval { $style->cget ('-anchor'); 1 }, 'ItemStyle cget after delete fails' );
    like ( $@, qr/deleted/, 'ItemStyle cget after delete error' );
    ok (
        !eval { $style->configure ( -anchor => 'w' ); 1 },
        'ItemStyle configure after delete fails'
    );
    like ( $@, qr/deleted/, 'ItemStyle configure after delete error' );
    $style->delete;
    pass ('ItemStyle delete is idempotent');
}

$mw->destroy;
done_testing ();
