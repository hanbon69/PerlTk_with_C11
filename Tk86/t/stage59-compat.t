use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86       ();
use Tk86::Font ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk86::MainWindow->new;
my $scaling = $mw->scaling;

sub point_to_pixel ($point) {
    return -int( $point * $scaling + 0.5 );
}

# 1. Font configure list, scalar, single-option, and pair semantics.
{
    my $font = $mw->Font ( -family => 'Courier', -size => 12 );
    isa_ok ( $font, 'Tk86::Font' );
    my @config = $font->configure;
    is ( scalar(@config), 12, 'Font configure returns twelve option/value items' );
    my $config_ref = $font->configure;
    is        ( ref($config_ref), 'ARRAY', 'Font configure scalar context returns arrayref' );
    is_deeply ( $config_ref, \@config, 'Font configure scalar matches list context' );
    my %config = @config;
    is ( $config{'-family'},     'Courier', 'Font configure family' );
    is ( $config{'-size'},       12,        'Font configure size' );
    is ( $config{'-weight'},     'normal',  'Font configure weight' );
    is ( $config{'-slant'},      'roman',   'Font configure slant' );
    is ( $config{'-underline'},  0,         'Font configure underline' );
    is ( $config{'-overstrike'}, 0,         'Font configure overstrike' );

    for my $option (qw(-family -size -weight -slant -underline -overstrike)) {
        is (
            $font->configure ($option),
            $font->cget ($option),
            "Font configure $option matches cget"
        );
    }
    my $result = $font->configure ( -size => 14 );
    is ( $result,                    undef, 'Font configure pair returns undef like Tk 8.4' );
    is ( $font->configure ('-size'), 14,    'Font configure pair updates size' );
    is ( $font->cget ('-size'),      14,    'Font cget reflects configure update' );
    $font->configure ( -family => 'Helvetica' );
    is ( $font->configure ('-family'), 'Helvetica', 'Font configure updates family' );
}

# 2. Font actual Tk 8.4 pixel size normalization.
{
    my @cases = (
        [ 'point size 12',  { size   =>  12 },       12 ],
        [ 'point size 10',  { size   =>  10 },       10 ],
        [ 'point size 14',  { size   =>  14 },       14 ],
        [ 'pixel size -16', { size   => -16 },       12 ],
        [ 'default size 0', { size   =>  0 },        12 ],
        [ 'bare pixel 16',  { pixel  =>  16 },       12 ],
        [ 'bare point 120', { point  =>  120 },      9 ],
        [ 'family only',    { family => 'Courier' }, 12 ],
    );
    for my $case (@cases) {
        my ( $label, $args, $points ) = @{$case};
        my $font     = $mw->Font ( %{$args} );
        my $expected = point_to_pixel ($points);
        is ( $font->actual ('-size'), $expected, "Font actual -size for $label" );
        my %actual = $font->actual;
        is ( $actual{'-size'}, $expected, "Font actual hash size for $label" );
        my $actual_ref = $font->actual;
        is ( ref($actual_ref), 'ARRAY', "Font actual scalar arrayref for $label" );
        my %actual_from_ref = @{$actual_ref};
        is ( $actual_from_ref{'-size'}, $expected, "Font actual scalar arrayref size for $label" );
        is (
            $actual{'-family'},
            $font->actual ('-family'),
            "Font actual family matches single option for $label"
        );
        is (
            $actual{'-weight'},
            $font->actual ('-weight'),
            "Font actual weight matches single option for $label"
        );
        is (
            $actual{'-slant'},
            $font->actual ('-slant'),
            "Font actual slant matches single option for $label"
        );
        is (
            $actual{'-underline'},
            $font->actual ('-underline'),
            "Font actual underline matches single option for $label"
        );
        is (
            $actual{'-overstrike'},
            $font->actual ('-overstrike'),
            "Font actual overstrike matches single option for $label"
        );
        $font->delete;
    }
}

# 3. Font metrics and measure Tk 8.4 shapes.
{
    my $font    = $mw->Font ( family => 'Courier', size => 12 );
    my @metrics = $font->metrics;
    is ( scalar(@metrics) % 2, 0, 'Font metrics list has option/value pairs' );
    is ( scalar(@metrics),     8, 'Font metrics list has four metric pairs' );
    my $metrics_ref = $font->metrics;
    is        ( ref($metrics_ref), 'ARRAY', 'Font metrics scalar context returns arrayref' );
    is_deeply ( $metrics_ref, \@metrics, 'Font metrics scalar matches list context' );
    my %metrics = @metrics;

    for my $option (qw(-ascent -descent -linespace -fixed)) {
        is ( $font->metrics ($option), $metrics{$option}, "Font metrics $option matches list" );
    }
    is     ( $font->ascent,  $metrics{'-ascent'},  'Font ascent matches metrics' );
    is     ( $font->descent, $metrics{'-descent'}, 'Font descent matches metrics' );
    cmp_ok ( $font->measure ('abc'), '>', 0, 'Font measure returns positive width' );
    is     ( $font->measure (''),        0,   'Font measure of empty string is zero' );
    is     ( $font->Pixel,               '*', 'Point font Pixel reports unknown old pixel size' );
    is     ( $font->Point,               120, 'Point font Point reports point size' );
    is     ( $font->Pixel (12),          '*', 'Font Pixel sets pixel size' );
    is     ( $font->configure ('-size'), -12, 'Font Pixel updates size' );
    is     ( $font->Point (120),         '*', 'Font Point sets point size' );
    is     ( $font->configure ('-size'), 12,  'Font Point updates size' );
}

# 4. Font Clone inherits Tk 8.4 resolved pixel size and supports overrides.
{
    my $font  = $mw->Font ( family => 'Courier', size => 12 );
    my $clone = $font->Clone;
    isa_ok ( $clone, 'Tk86::Font' );
    is (
        $clone->configure ('-size'),
        point_to_pixel (12),
        'Font Clone inherits resolved pixel size'
    );
    is (
        $clone->actual ('-size'),
        point_to_pixel (12),
        'Font Clone actual size matches inherited pixel size'
    );
    is (
        $clone->configure ('-family'),
        scalar $font->actual ('-family'),
        'Font Clone inherits resolved family'
    );
    my $override = $font->Clone ( -size => 14 );
    is ( $override->configure ('-size'), 14,                  'Font Clone override size' );
    is ( $override->actual ('-size'),    point_to_pixel (14), 'Font Clone override actual size' );
    is ( $font->configure ('-size'),     12,                  'Font Clone does not mutate source' );
}

# 5. Font constructors, X field getters, Pattern, Name, and creation.
{
    my $font = $mw->Font ( family => 'Courier', size => 12 );
    is ( $font->Family,     'Courier', 'Font Family getter' );
    is ( $font->Size,       12,        'Font Size getter' );
    is ( $font->Weight,     'normal',  'Font Weight getter' );
    is ( $font->Slant,      'roman',   'Font Slant getter' );
    is ( $font->Underline,  0,         'Font Underline getter' );
    is ( $font->Overstrike, 0,         'Font Overstrike getter' );
    for my $method (qw(Foundry Swidth Adstyle Xres Yres Space Avgwidth Registry Encoding)) {
        is ( $font->$method, '*', "Font X field $method returns wildcard" );
    }
    my $pattern = $font->Pattern;
    like ( $pattern, qr/^-/, 'Font Pattern is X font pattern' );
    is   ( scalar( split /-/, $pattern, -1 ), 15, 'Font Pattern has fourteen X fields' );
    like ( $font->Name, qr/\Afont\d+\z/, 'Font Name scalar returns font identifier' );
    my @names = $font->Name (3);
    cmp_ok ( scalar(@names), '<=', 3, 'Font Name list accepts maximum count' );
    my @families = Tk86::Font->families;
    ok ( scalar(@families), 'Font families returns family names' );
    my @font_names = Tk86::Font->names;
    ok ( ( grep { $_ eq 'TkDefaultFont' } @font_names ), 'Font names includes TkDefaultFont' );
    my $created = Tk86::Font->create ( 'Tk86Stage59Font', -family => 'Courier', -size => 12 );
    is ( $created, 'Tk86Stage59Font', 'Font create returns explicit name' );
    my $wrapped = $mw->Font ('Tk86Stage59Font');
    is ( $wrapped->configure ('-family'), 'Courier', 'Font wrapper resolves created font' );
    $wrapped->delete;
    my $pixel = $mw->Font ( family => 'Courier', pixel => 16 );
    is ( $pixel->cget ('-size'), -16, 'Font bare pixel maps to negative size' );
    my $point = $mw->Font ( family => 'Courier', point => 120 );
    is ( $point->cget ('-size'), -12, 'Font bare point maps to negative size' );
}

$mw->destroy;
done_testing ();
