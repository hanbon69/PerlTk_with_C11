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

my @optionmenu_meta = (
    [ '-command',            undef,                undef,                undef ],
    [ '-options',            undef,                undef,                undef ],
    [ '-variable',           undef,                undef,                undef ],
    [ '-textvariable',       'textVariable',       'Variable',           '' ],
    [ '-font',               undef,                undef,                undef ],
    [ '-foreground',         undef,                undef,                undef ],
    [ '-takefocus',          'takefocus',          'Takefocus',          1 ],
    [ '-highlightthickness', 'highlightThickness', 'HighlightThickness', 1 ],
    [ '-relief',             'relief',             'Relief',             'raised' ],
    [ '-borderwidth',        'borderWidth',        'BorderWidth',        2 ],
);

# 1. Optionmenu Tk 8.4 defaults and option metadata.
{
    my $om = $mw->Optionmenu ( -options => [ 'One', 'Two' ] );
    isa_ok ( $om, 'Tk86::Optionmenu' );
    is ( $om->cget ('-relief'),             'raised', 'Optionmenu relief default' );
    is ( $om->cget ('-highlightthickness'), 1,        'Optionmenu highlightthickness default' );
    is ( $om->cget ('-takefocus'),          1,        'Optionmenu takefocus default' );
    is ( $om->cget ('-bd'),                 2,        'Optionmenu bd default' );
    is ( $om->cget ('-borderwidth'),        2,        'Optionmenu borderwidth default' );
    is ( $om->cget ('-command'),            undef,    'Optionmenu command default' );
    is ( ref( $om->cget ('-options') ),     'ARRAY',  'Optionmenu options default is arrayref' );
    is ( ref( $om->cget ('-variable') ),    'SCALAR', 'Optionmenu variable default is scalarref' );
    is ( ref( $om->cget ('-textvariable') ),
        'SCALAR', 'Optionmenu textvariable default is scalarref' );
    is ( ref( $om->cget ('-font') ), 'Tk86::Font', 'Optionmenu font default is font object' );
    is ( $om->cget ('-foreground'),  '#000000',    'Optionmenu foreground default' );

    for my $spec (@optionmenu_meta) {
        my ( $option, $db, $class, $default ) = @{$spec};
        my $row = $om->configure ($option);
        is ( $row->[0], $option,  "Optionmenu $option row option" );
        is ( $row->[1], $db,      "Optionmenu $option database name" );
        is ( $row->[2], $class,   "Optionmenu $option class name" );
        is ( $row->[3], $default, "Optionmenu $option row default" );
    }

    my %expected_current = (
        '-takefocus'          => 1,
        '-highlightthickness' => 1,
        '-relief'             => 'raised',
        '-borderwidth'        => 2,
        '-foreground'         => '#000000',
    );
    for my $option (qw(-takefocus -highlightthickness -relief -borderwidth -foreground)) {
        is (
            $om->configure ($option)->[4],
            $expected_current{$option},
            "Optionmenu $option row current"
        );
    }
    is ( $om->configure ('-command')->[4], undef, 'Optionmenu command row current' );
    is ( ref( $om->configure ('-options')->[4] ),
        'ARRAY', 'Optionmenu options row current is arrayref' );
    is ( ref( $om->configure ('-variable')->[4] ),
        'SCALAR', 'Optionmenu variable row current is scalarref' );
    is ( ref( $om->configure ('-textvariable')->[4] ),
        'SCALAR', 'Optionmenu textvariable row current is scalarref' );
    is ( ref( $om->configure ('-font')->[4] ),
        'Tk86::Font', 'Optionmenu font row current is font object' );

    my $bd_row = $om->configure ('-bd');
    is ( $bd_row->[0], '-borderwidth', 'Optionmenu bd query resolves canonical option' );
    is ( $bd_row->[1], 'borderWidth',  'Optionmenu bd query database name' );
    is ( $bd_row->[2], 'BorderWidth',  'Optionmenu bd query class name' );
    is ( $bd_row->[3], 2,              'Optionmenu bd query row default' );
    is ( $bd_row->[4], 2,              'Optionmenu bd query row current' );

    my $rows = $om->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Optionmenu configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Optionmenu configure option names are unique' );

    my $map = row_map ($om);
    for my $option (
        qw(-command -options -variable -textvariable -font -foreground
        -takefocus -highlightthickness -relief -borderwidth -bd)
        )
    {
        ok ( exists $map->{$option}, "Optionmenu configure exposes $option" );
        is ( row_count ( $om, $option ), 1, "Optionmenu configure lists $option once" );
    }
    is ( $map->{'-command'}->[1], undef, 'Optionmenu configure list command database' );
    is ( $map->{'-options'}->[2], undef, 'Optionmenu configure list options class' );
    is ( $map->{'-textvariable'}->[1],
        'textVariable', 'Optionmenu configure list textvariable database' );
    is ( $map->{'-takefocus'}->[1],   'takefocus', 'Optionmenu configure list takefocus database' );
    is ( $map->{'-takefocus'}->[2],   'Takefocus', 'Optionmenu configure list takefocus class' );
    is ( $map->{'-relief'}->[3],      'raised',    'Optionmenu configure list relief default' );
    is ( $map->{'-borderwidth'}->[3], 2,     'Optionmenu configure list borderwidth default' );
    is ( $map->{'-bd'}->[0],          '-bd', 'Optionmenu configure list bd alias option' );
    is ( $map->{'-bd'}->[1], 'borderWidth',  'Optionmenu configure list bd alias database' );
    is ( $map->{'-bd'}->[3], 2,              'Optionmenu configure list bd alias default' );
    $om->destroy;
}

# 2. Optionmenu constructor options and configure metadata updates.
{
    my $hit;
    my $value   = 'r';
    my $text    = '';
    my $command = sub { $hit = $_[0] };
    my $om      = $mw->Optionmenu (
        -options            => [ [ 'Red' => 'r' ], [ 'Green' => 'g' ] ],
        -command            => $command,
        -variable           => \$value,
        -textvariable       => \$text,
        -font               => '-family Courier',
        -foreground         => '#202020',
        -takefocus          => 0,
        -highlightthickness => 3,
        -relief             => 'sunken',
        -borderwidth        => 4,
        -background         => '#101010',
    );
    is ( $om->cget ('-command'), $command, 'Optionmenu constructor command' );
    is_deeply (
        $om->cget ('-options'),
        [ [ 'Red' => 'r' ], [ 'Green' => 'g' ] ],
        'Optionmenu constructor options'
    );
    is ( $om->cget ('-variable'),     \$value,   'Optionmenu constructor variable reference' );
    is ( $om->cget ('-textvariable'), \$text,    'Optionmenu constructor textvariable reference' );
    is ( $om->cget ('-foreground'),   '#202020', 'Optionmenu constructor foreground' );
    is ( $om->cget ('-takefocus'),    0,         'Optionmenu constructor takefocus' );
    is ( $om->cget ('-highlightthickness'), 3,        'Optionmenu constructor highlightthickness' );
    is ( $om->cget ('-relief'),             'sunken', 'Optionmenu constructor relief' );
    is ( $om->cget ('-borderwidth'),        4,        'Optionmenu constructor borderwidth' );
    is ( $om->cget ('-background'),         '#101010', 'Optionmenu constructor background' );
    is ( $om->cget ('-bd'),                 4,         'Optionmenu constructor bd alias' );
    is ( $value,                     'r',   'Optionmenu constructor selects first option value' );
    is ( $text,                      'Red', 'Optionmenu constructor selects first option label' );
    is ( $hit,                       'r',   'Optionmenu constructor invokes command callback' );
    is ( ref( $om->cget ('-font') ), 'Tk86::Font', 'Optionmenu constructor font object' );

    my %expected_current = (
        '-command'            => $command,
        '-options'            => [ [ 'Red' => 'r' ], [ 'Green' => 'g' ] ],
        '-variable'           => \$value,
        '-textvariable'       => \$text,
        '-foreground'         => '#202020',
        '-takefocus'          => 0,
        '-highlightthickness' => 3,
        '-relief'             => 'sunken',
        '-borderwidth'        => 4,
    );

    for my $spec (@optionmenu_meta) {
        my ( $option, $db, $class, $default ) = @{$spec};
        my $row = $om->configure ($option);
        is ( $row->[0], $option,  "Optionmenu constructor row $option option" );
        is ( $row->[1], $db,      "Optionmenu constructor row $option database" );
        is ( $row->[2], $class,   "Optionmenu constructor row $option class" );
        is ( $row->[3], $default, "Optionmenu constructor row $option default" );
        next if $option eq '-font';
        if ( $option eq '-options' ) {
            is_deeply (
                $row->[4],
                $expected_current{$option},
                "Optionmenu constructor row $option current options"
            );
        }
        elsif ( ref( $expected_current{$option} ) ) {
            is (
                $row->[4],
                $expected_current{$option},
                "Optionmenu constructor row $option current reference"
            );
        }
        else {
            is (
                $row->[4],
                $expected_current{$option},
                "Optionmenu constructor row $option current"
            );
        }
    }
    is ( ref( $om->configure ('-font')->[4] ),
        'Tk86::Font', 'Optionmenu constructor row font current object' );
    is ( $om->configure ('-bd')->[0], '-borderwidth', 'Optionmenu constructor bd query option' );
    is ( $om->configure ('-bd')->[3], 2,              'Optionmenu constructor bd query default' );
    is ( $om->configure ('-bd')->[4], 4,              'Optionmenu constructor bd query current' );

    my $rows = $om->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Optionmenu constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Optionmenu constructor option names are unique' );
    my $map = row_map ($om);
    is ( $map->{'-bd'}->[3],          2,         'Optionmenu constructor list bd alias default' );
    is ( $map->{'-bd'}->[4],          4,         'Optionmenu constructor list bd alias current' );
    is ( $map->{'-relief'}->[4],      'sunken',  'Optionmenu constructor list relief current' );
    is ( $map->{'-foreground'}->[4],  '#202020', 'Optionmenu constructor list foreground current' );
    is ( $map->{'-borderwidth'}->[4], 4, 'Optionmenu constructor list borderwidth current' );

    my $value2 = 'b';
    my $text2  = '';
    my $hit2;
    my $command2 = sub { $hit2 = $_[0] };
    $om->configure (
        -command            => $command2,
        -variable           => \$value2,
        -textvariable       => \$text2,
        -font               => 'TkFixedFont',
        -foreground         => '#303030',
        -takefocus          => 1,
        -highlightthickness => 2,
        -relief             => 'ridge',
        -borderwidth        => 5,
        -background         => '#404040',
        -options            => [ [ 'Blue' => 'b' ], [ 'Cyan' => 'c' ] ],
    );
    is ( $om->cget ('-command'), $command2, 'Optionmenu configure command' );
    is_deeply (
        $om->cget ('-options'),
        [ [ 'Blue' => 'b' ], [ 'Cyan' => 'c' ] ],
        'Optionmenu configure options'
    );
    is ( $om->cget ('-variable'),     \$value2,  'Optionmenu configure variable reference' );
    is ( $om->cget ('-textvariable'), \$text2,   'Optionmenu configure textvariable reference' );
    is ( $om->cget ('-foreground'),   '#303030', 'Optionmenu configure foreground' );
    is ( $om->cget ('-takefocus'),    1,         'Optionmenu configure takefocus' );
    is ( $om->cget ('-highlightthickness'), 2,         'Optionmenu configure highlightthickness' );
    is ( $om->cget ('-relief'),             'ridge',   'Optionmenu configure relief' );
    is ( $om->cget ('-borderwidth'),        5,         'Optionmenu configure borderwidth' );
    is ( $om->cget ('-background'),         '#404040', 'Optionmenu configure background' );
    is ( $om->cget ('-bd'),                 5,         'Optionmenu configure bd alias' );
    is ( $value2,                    'b',    'Optionmenu configure selects first option value' );
    is ( $text2,                     'Blue', 'Optionmenu configure selects first option label' );
    is ( $hit2,                      'b',    'Optionmenu configure invokes command callback' );
    is ( ref( $om->cget ('-font') ), 'Tk86::Font', 'Optionmenu configure font object' );

    my %configured = (
        '-command'            => $command2,
        '-options'            => [ [ 'Blue' => 'b' ], [ 'Cyan' => 'c' ] ],
        '-variable'           => \$value2,
        '-textvariable'       => \$text2,
        '-foreground'         => '#303030',
        '-takefocus'          => 1,
        '-highlightthickness' => 2,
        '-relief'             => 'ridge',
        '-borderwidth'        => 5,
    );

    for my $spec (@optionmenu_meta) {
        my ( $option, $db, $class, $default ) = @{$spec};
        my $row = $om->configure ($option);
        is ( $row->[0], $option,  "Optionmenu configured row $option option" );
        is ( $row->[1], $db,      "Optionmenu configured row $option database" );
        is ( $row->[2], $class,   "Optionmenu configured row $option class" );
        is ( $row->[3], $default, "Optionmenu configured row $option default stays" );
        next if $option eq '-font';
        if ( $option eq '-options' ) {
            is_deeply ( $row->[4], $configured{$option},
                "Optionmenu configured row $option current options" );
        }
        elsif ( ref( $configured{$option} ) ) {
            is ( $row->[4], $configured{$option},
                "Optionmenu configured row $option current reference" );
        }
        else {
            is ( $row->[4], $configured{$option}, "Optionmenu configured row $option current" );
        }
    }
    is ( ref( $om->configure ('-font')->[4] ),
        'Tk86::Font', 'Optionmenu configured row font current object' );
    is ( $om->configure ('-bd')->[0], '-borderwidth', 'Optionmenu configured bd query option' );
    is ( $om->configure ('-bd')->[3], 2,              'Optionmenu configured bd query default' );
    is ( $om->configure ('-bd')->[4], 5,              'Optionmenu configured bd query current' );

    $rows = $om->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Optionmenu configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Optionmenu configured option names are unique' );
    $map = row_map ($om);
    is ( $map->{'-bd'}->[3],          2,         'Optionmenu configured list bd alias default' );
    is ( $map->{'-bd'}->[4],          5,         'Optionmenu configured list bd alias current' );
    is ( $map->{'-relief'}->[4],      'ridge',   'Optionmenu configured list relief current' );
    is ( $map->{'-foreground'}->[4],  '#303030', 'Optionmenu configured list foreground current' );
    is ( $map->{'-borderwidth'}->[4], 5,         'Optionmenu configured list borderwidth current' );
    $om->destroy;
}

$mw->destroy;
done_testing ();
