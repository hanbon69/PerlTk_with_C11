use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86            ();
use Tk86::Photo     ();
use Tk86::Pixmap    ();
use Tk86::TixPixmap ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @photo_meta = (
    [ '-data',    undef,     undef,     undef, undef ],
    [ '-format',  undef,     undef,     undef, undef ],
    [ '-file',    undef,     undef,     undef, undef ],
    [ '-gamma',   'gamma',   'Gamma',   1,     1 ],
    [ '-height',  undef,     undef,     0,     0 ],
    [ '-palette', 'palette', 'Palette', '',    '' ],
    [ '-width',   undef,     undef,     0,     0 ],
);

sub check_row_values {
    my ( $row, $spec, $label ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,  "$label $option row option" );
    is ( $row->[1], $db,      "$label $option database name" );
    is ( $row->[2], $class,   "$label $option class name" );
    is ( $row->[3], $default, "$label $option row default" );
    is ( $row->[4], $current, "$label $option row current" );
}

sub row_map {
    my ($image) = @_;
    my $rows = $image->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. Photo Tk 8.4 option metadata and defaults.
{
    my $photo = $mw->Photo;
    isa_ok ( $photo, 'Tk86::Photo' );
    is     ( $photo->cget ('-data'),    undef, 'Photo data default' );
    is     ( $photo->cget ('-format'),  undef, 'Photo format default' );
    is     ( $photo->cget ('-file'),    undef, 'Photo file default' );
    is     ( $photo->cget ('-gamma'),   1,     'Photo gamma default' );
    is     ( $photo->cget ('-height'),  0,     'Photo height default' );
    is     ( $photo->cget ('-palette'), '',    'Photo palette default' );
    is     ( $photo->cget ('-width'),   0,     'Photo width default' );

    for my $spec (@photo_meta) {
        my $row = $photo->configure ( $spec->[0] );
        check_row_values ( $row, $spec, 'Photo' );
    }
    my $rows = $photo->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Photo configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups),      0, 'Photo configure option names are unique' );
    is ( scalar( @{$rows} ), 7, 'Photo configure row count matches Tk 8.4' );
    my $map = row_map ($photo);

    for my $spec (@photo_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "Photo configure exposes $option" );
        check_row_values ( $map->{$option}, $spec, 'Photo list' );
    }
    $photo->delete;
}

# 2. Photo constructor and configure metadata updates.
{
    my $photo = $mw->Photo ( -width => 2, -height => 3, -gamma => 1.5 );
    is ( $photo->cget ('-width'),   2,   'Photo constructor width' );
    is ( $photo->cget ('-height'),  3,   'Photo constructor height' );
    is ( $photo->cget ('-gamma'),   1.5, 'Photo constructor gamma' );
    is ( $photo->cget ('-palette'), '',  'Photo constructor palette default' );
    is ( $photo->width,             2,   'Photo width method after constructor' );
    is ( $photo->height,            3,   'Photo height method after constructor' );

    my %expected = (
        '-data'    => undef,
        '-format'  => undef,
        '-file'    => undef,
        '-gamma'   => 1.5,
        '-height'  => 3,
        '-palette' => '',
        '-width'   => 2,
    );

    for my $spec (@photo_meta) {
        my $option = $spec->[0];
        my $row    = $photo->configure ($option);
        check_row_values (
            $row,
            [ $option, $spec->[1], $spec->[2], $spec->[3], $expected{$option} ],
            'Photo constructor'
        );
    }
    my $rows = $photo->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Photo constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Photo constructor option names are unique' );

    $photo->configure (
        -width   => 4,
        -height  => 5,
        -gamma   => 2.2,
        -palette => 'red 2 green 2',
    );
    is ( $photo->cget ('-width'),   4,               'Photo configure width' );
    is ( $photo->cget ('-height'),  5,               'Photo configure height' );
    is ( $photo->cget ('-gamma'),   2.2,             'Photo configure gamma' );
    is ( $photo->cget ('-palette'), 'red 2 green 2', 'Photo configure palette' );
    is ( $photo->width,             4,               'Photo width method after configure' );
    is ( $photo->height,            5,               'Photo height method after configure' );

    my %configured = (
        '-data'    => undef,
        '-format'  => undef,
        '-file'    => undef,
        '-gamma'   => 2.2,
        '-height'  => 5,
        '-palette' => 'red 2 green 2',
        '-width'   => 4,
    );

    for my $spec (@photo_meta) {
        my $option = $spec->[0];
        my $row    = $photo->configure ($option);
        check_row_values (
            $row,
            [ $option, $spec->[1], $spec->[2], $spec->[3], $configured{$option} ],
            'Photo configured'
        );
    }
    $rows = $photo->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Photo configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Photo configured option names are unique' );
    my $map = row_map ($photo);
    is ( $map->{'-width'}->[4],   4,               'Photo configured list width current' );
    is ( $map->{'-height'}->[4],  5,               'Photo configured list height current' );
    is ( $map->{'-gamma'}->[4],   2.2,             'Photo configured list gamma current' );
    is ( $map->{'-palette'}->[4], 'red 2 green 2', 'Photo configured list palette current' );

    $photo->delete;
}

# 3. Photo data load keeps metadata defaults normalized.
{
    my $ppm   = "P6\n1 1\n255\n" . pack( 'C3', 255, 0, 0 );
    my $photo = $mw->Photo ( -data => $ppm, -format => 'ppm' );
    is ( $photo->width,            1,     'Photo data load width' );
    is ( $photo->height,           1,     'Photo data load height' );
    is ( $photo->cget ('-data'),   undef, 'Photo loaded data cget undef' );
    is ( $photo->cget ('-format'), undef, 'Photo loaded format cget undef' );
    is ( $photo->cget ('-file'),   undef, 'Photo loaded file cget undef' );
    my $map = row_map ($photo);
    is ( $map->{'-data'}->[1],   undef, 'Photo loaded data row database' );
    is ( $map->{'-data'}->[3],   undef, 'Photo loaded data row default' );
    is ( $map->{'-data'}->[4],   undef, 'Photo loaded data row current' );
    is ( $map->{'-format'}->[4], undef, 'Photo loaded format row current' );
    is ( $map->{'-file'}->[4],   undef, 'Photo loaded file row current' );
    is ( $map->{'-width'}->[4],  0,     'Photo loaded width row current' );
    is ( $map->{'-height'}->[4], 0,     'Photo loaded height row current' );
    $photo->delete;
}

# 4. Pixmap and TixPixmap share the Photo option metadata.
{
    my $xpm = <<'END';
/* XPM */
static char * test_xpm[] = {
"2 2 2 1",
"  c #000000",
". c #FFFFFF",
" .",
". "};
END
    for my $class (qw(Pixmap TixPixmap)) {
        my $image = $mw->$class ( -data => $xpm );
        isa_ok ( $image, 'Tk86::Pixmap' );
        is     ( $image->width,  2, "$class width" );
        is     ( $image->height, 2, "$class height" );
        my $rows = $image->configure;
        my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
        is ( scalar(@bad), 0, "$class configure rows all have five fields" );
        my %seen;
        my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
        is ( scalar(@dups), 0, "$class configure option names are unique" );
        my $map = row_map ($image);

        for my $spec (@photo_meta) {
            my $option = $spec->[0];
            ok ( exists $map->{$option}, "$class configure exposes $option" );
            my $row = $map->{$option};
            is ( $row->[1], $spec->[1], "$class $option database name" );
            is ( $row->[2], $spec->[2], "$class $option class name" );
            is ( $row->[3], $spec->[3], "$class $option row default" );
        }
        is ( $map->{'-data'}->[4],    undef, "$class data current undef" );
        is ( $map->{'-format'}->[4],  undef, "$class format current undef" );
        is ( $map->{'-file'}->[4],    undef, "$class file current undef" );
        is ( $map->{'-gamma'}->[4],   1,     "$class gamma current" );
        is ( $map->{'-palette'}->[4], '',    "$class palette current" );
        $image->delete;
    }
}

$mw->destroy;
done_testing ();
