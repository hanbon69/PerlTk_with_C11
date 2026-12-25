use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(refaddr blessed);
use Tk86::MainWindow;
use Tk86         ();
use Tk86::Region ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $frame = $mw->Frame ( -width => 120, -height => 90 );
$frame->place ( -x => 37, -y => 53, -width => 120, -height => 90 );
$mw->update;

my $region = Tk86::Region->new (
    $frame,
    -x      => 2,
    -y      => 3,
    -width  => 10,
    -height => 5,
);
isa_ok ( $region, 'Tk86::Region' );
is     ( $region->widget, $frame, 'Region widget accessor returns parent widget' );

# 1. Attribute, configure list/scalar return, and option metadata.
{
    is ( $region->x,      2,              'Region x accessor' );
    is ( $region->y,      3,              'Region y accessor' );
    is ( $region->width,  10,             'Region width accessor' );
    is ( $region->height, 5,              'Region height accessor' );
    is ( $region->X,      $region->rootx, 'Region X accessor alias matches rootx' );
    is ( $region->Y,      $region->rooty, 'Region Y accessor alias matches rooty' );
    is ( $region->Width,  10,             'Region Width accessor alias' );
    is ( $region->Height, 5,              'Region Height accessor alias' );

    my @rows = $region->configure;
    is ( scalar(@rows), 5, 'Region configure returns five option rows' );
    my $rows_ref = $region->configure;
    is ( ref($rows_ref),         'ARRAY', 'Region configure scalar returns arrayref' );
    is ( scalar( @{$rows_ref} ), 5,       'Region configure scalar has five rows' );
    my @row_names = map { $_->[0] } @rows;
    is_deeply (
        \@row_names,
        [ '-height', '-widget', '-width', '-x', '-y' ],
        'Region configure lists options in Tk 8.4 order'
    );

    for my $row (@rows) {
        is ( scalar( @{$row} ), 5,     "Region configure $row->[0] row has five fields" );
        is ( $row->[3],         undef, "Region configure $row->[0] default is undef" );
        is ( $row->[1], $region->cfgName ( $row->[0] ),  "Region configure $row->[0] name" );
        is ( $row->[2], $region->cfgClass ( $row->[0] ), "Region configure $row->[0] class" );
    }
    is ( $rows[0][1], 'height', 'Region cfgName strips hyphen and lowercases' );
    is ( $rows[0][2], 'Height', 'Region cfgClass capitalizes name' );
    is ( Tk86::Region->cfgDefault ('-height'), undef, 'Region cfgDefault returns undef' );

    my @single = $region->configure ('-height');
    is ( scalar(@single), 5, 'Region single configure returns five fields in list context' );
    is ( $single[0],      '-height', 'Region single configure option name' );
    is ( $single[1],      'height',  'Region single configure database name' );
    is ( $single[2],      'Height',  'Region single configure class name' );
    is ( $single[3],      undef,     'Region single configure default' );
    is ( $single[4],      5,         'Region single configure current value' );
    my $single_ref = $region->configure ('-height');
    is        ( ref($single_ref), 'ARRAY', 'Region single configure scalar returns arrayref' );
    is_deeply ( $single_ref, \@single, 'Region single configure scalar matches list' );
    is        ( $region->cget ('-height'), 5, 'Region cget returns option value' );

    my $result = $region->configure ( -x => 4, -y => 6, -width => 12, -height => 8 );
    is ( refaddr ($result), refaddr ($region), 'Region configure pair returns self' );
    is ( $region->x,        4,                 'Region configure updates x' );
    is ( $region->y,        6,                 'Region configure updates y' );
    is ( $region->width,    12,                'Region configure updates width' );
    is ( $region->height,   8,                 'Region configure updates height' );
    is_deeply (
        [ $region->configure ('-x') ],
        [ '-x', 'x', 'X', undef, 4 ],
        'Region configure row reflects updated x'
    );

    my $ok = eval { $region->configure ( -bogus => 1 ); 1 };
    ok   ( !$ok, 'Region configure rejects invalid option' );
    like ( $@, qr/Invalid Region option -bogus/, 'Region invalid option error' );
    $ok = eval { $region->configure ( -x => 1, 2 ); 1 };
    ok   ( !$ok, 'Region configure rejects odd arguments' );
    like ( $@, qr/odd number/, 'Region odd configure error' );
    $ok = eval { $region->cget ('-bogus'); 1 };
    ok   ( !$ok, 'Region cget rejects invalid option' );
    like ( $@, qr/Invalid Region option -bogus/, 'Region cget invalid option error' );
}

# 2. bbox inputs, scalar/list results, normalization, and errors.
{
    my @list = $region->bbox ( 10, 20, 30, 40 );
    is_deeply ( \@list, [ 10, 20, 30, 40 ], 'Region bbox sets normalized rectangle' );
    is ( $region->x,      10, 'Region bbox x' );
    is ( $region->y,      20, 'Region bbox y' );
    is ( $region->width,  20, 'Region bbox width' );
    is ( $region->height, 20, 'Region bbox height' );
    my $scalar = $region->bbox;
    is        ( ref($scalar), 'ARRAY', 'Region bbox scalar query returns arrayref' );
    is_deeply ( $scalar,           \@list, 'Region bbox scalar matches list query' );
    is_deeply ( [ $region->bbox ], \@list, 'Region bbox list query matches' );

    is_deeply (
        [ $region->bbox ( 30, 40, 10, 20 ) ],
        [ 10, 20, 30, 40 ],
        'Region bbox normalizes reversed coordinates'
    );
    is_deeply (
        [ $region->bbox ( [ 1, 2, 5, 8 ] ) ],
        [ 1, 2, 5, 8 ],
        'Region bbox accepts arrayref coordinates'
    );
    is_deeply (
        [ $region->bbox ('7 9 17 29') ],
        [ 7, 9, 17, 29 ],
        'Region bbox accepts whitespace-separated string coordinates'
    );
    is_deeply (
        [ $region->bbox ("  4\t6  14\t26  ") ],
        [ 4, 6, 14, 26 ],
        'Region bbox string accepts leading and tab whitespace'
    );
    my $set_scalar = $region->bbox ( 2, 3, 12, 23 );
    is        ( ref($set_scalar), 'ARRAY', 'Region bbox set returns arrayref in scalar context' );
    is_deeply ( $set_scalar, [ 2, 3, 12, 23 ], 'Region bbox set scalar result' );
    my $ok = eval { $region->bbox ('1 2 3'); 1 };
    ok   ( !$ok, 'Region bbox rejects three coordinates' );
    like ( $@, qr/Region bbox requires x1 y1 x2 y2/, 'Region bbox invalid coordinate error' );
    $ok = eval { $region->bbox ( 1, 2, 3, 4, 5 ); 1 };
    ok   ( !$ok, 'Region bbox rejects five coordinates' );
    like ( $@, qr/Region bbox requires x1 y1 x2 y2/, 'Region bbox five-coordinate error' );
}

# 3. root coordinates, setters, aliases, and rootbbox scalar/list results.
{
    $region->bbox ( 10, 15, 50, 65 );
    my $wx = $frame->rootx;
    my $wy = $frame->rooty;
    is ( $region->rootx, $wx + 10, 'Region rootx adds widget rootx' );
    is ( $region->rooty, $wy + 15, 'Region rooty adds widget rooty' );
    my @rootxy = $region->rootxy;
    is_deeply ( \@rootxy, [ $wx + 10, $wy + 15 ], 'Region rootxy list' );
    my $rootxy_ref = $region->rootxy;
    is        ( ref($rootxy_ref), 'ARRAY', 'Region rootxy scalar returns arrayref' );
    is_deeply ( $rootxy_ref, \@rootxy, 'Region rootxy scalar matches list' );

    $region->rootx ( $wx + 25 );
    is ( $region->x,     25,       'Region rootx setter updates x' );
    is ( $region->rootx, $wx + 25, 'Region rootx setter updates rootx' );
    is ( $region->y,     15,       'Region rootx setter keeps y' );
    $region->rooty ( $wy + 35 );
    is ( $region->y,     35,       'Region rooty setter updates y' );
    is ( $region->rooty, $wy + 35, 'Region rooty setter updates rooty' );
    is ( $region->x,     25,       'Region rooty setter keeps x' );

    $region->rootxy ( $wx + 5, $wy + 7 );
    is ( $region->x, 5, 'Region rootxy setter updates x' );
    is ( $region->y, 7, 'Region rootxy setter updates y' );
    is_deeply ( [ $region->rootxy ], [ $wx + 5, $wy + 7 ], 'Region rootxy setter result' );

    $region->X ( $wx + 12 );
    is ( $region->x, 12,       'Region X alias setter updates x' );
    is ( $region->X, $wx + 12, 'Region X alias setter result' );
    $region->Y ( $wy + 14 );
    is ( $region->y, 14,       'Region Y alias setter updates y' );
    is ( $region->Y, $wy + 14, 'Region Y alias setter result' );

    $region->Width  (40);
    $region->Height (50);
    is ( $region->width,  40, 'Region Width alias setter' );
    is ( $region->height, 50, 'Region Height alias setter' );
    my @rootbbox = $region->rootbbox;
    is_deeply (
        \@rootbbox,
        [ $wx + 12, $wy + 14, $wx + 52, $wy + 64 ],
        'Region rootbbox list combines root position and size'
    );
    my $rootbbox_ref = $region->rootbbox;
    is        ( ref($rootbbox_ref), 'ARRAY', 'Region rootbbox scalar returns arrayref' );
    is_deeply ( $rootbbox_ref, \@rootbbox, 'Region rootbbox scalar matches list' );
}

$mw->destroy;
done_testing ();
