use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $font = $mw->Font ( -family => 'Courier', -size => 10 );
isa_ok ( $font, 'Tk86::Font' );
is     ( $font->Family,   'Courier', 'family option' );
is     ( $font->Size,     10,        'size option' );
is     ( $font->Foundry,  '*',       'foundry is an unsupported X field' );
is     ( $font->Swidth,   '*',       'swidth is an unsupported X field' );
is     ( $font->Adstyle,  '*',       'adstyle is an unsupported X field' );
is     ( $font->Xres,     '*',       'xres is an unsupported X field' );
is     ( $font->Yres,     '*',       'yres is an unsupported X field' );
is     ( $font->Space,    '*',       'space is an unsupported X field' );
is     ( $font->Avgwidth, '*',       'avgwidth is an unsupported X field' );
is     ( $font->Registry, '*',       'registry is an unsupported X field' );
is     ( $font->Encoding, '*',       'encoding is an unsupported X field' );

my $pattern = $font->Pattern;
like ( $pattern, qr/^-/, 'Pattern returns an X font pattern' );
is   ( scalar( split /-/, $pattern, -1 ), 15, 'Pattern has the expected fourteen X fields' );

my $name = $font->Name;
ok ( defined($name) && length($name), 'Name returns the font name in scalar context' );
my @matching = $font->Name;
cmp_ok ( scalar(@matching), '<=', 128, 'Name limits the list context to 128 fonts by default' );
my @limited = $font->Name (3);
cmp_ok ( scalar(@limited), '<=', 3, 'Name accepts a maximum count in list context' );
ok     ( !( grep { ref($_) } @limited ), 'Name returns plain font name strings' );

my $pixel = $mw->Font ( family => 'Courier', pixel => 16 );
is ( $pixel->cget ('-size'), -16, 'bare pixel maps to negative size' );
my $point = $mw->Font ( family => 'Courier', point => 120 );
is ( $point->cget ('-size'), -12, 'bare point maps through the legacy point rule' );

my $clone = $font->Clone ( -size => 14 );
isa_ok ( $clone, 'Tk86::Font' );
is     ( $clone->cget ('-size'), 14, 'Clone applies overrides' );
is     ( $clone->cget ('-family'), $font->actual ('-family'),
    'Clone keeps the resolved source family' );

my $old_pixel = $font->Pixel (12);
is ( $old_pixel,            '*', 'Pixel reports unknown old pixel size for a point font' );
is ( $font->cget ('-size'), -12, 'Pixel sets a negative pixel size' );
my $old_point = $font->Point (120);
is ( $old_point,            '*', 'Point reports unknown old point size for a pixel font' );
is ( $font->cget ('-size'), 12,  'Point sets a positive point size' );

my @font_config = $font->configure;
ok (
    ( grep { $_ eq '-family' } @font_config ),
    'configure without options returns the option list'
);
ok ( ( grep { $_ eq '-size' } @font_config ), 'font configuration includes the size option' );
my @font_metrics = $font->metrics;
ok ( ( grep { $_ eq '-ascent' } @font_metrics ),
    'metrics without options returns the metric list' );
is ( scalar(@font_metrics) % 2, 0, 'metrics list has option/value pairs' );
my @families = Tk86::Font->families;
ok ( scalar(@families), 'families returns font family names' );
my @font_names = Tk86::Font->names;
ok ( ( grep { $_ eq 'TkDefaultFont' } @font_names ), 'names includes the default named font' );
my $created_name = Tk86::Font->create (
    'Tk86CreatedFont',
    -family => 'Courier',
    -size   => 12,
);
is ( $created_name, 'Tk86CreatedFont', 'create returns the explicit font name' );
my $created = $mw->Font ('Tk86CreatedFont');
is           ( $created->cget ('-family'), 'Courier', 'created font uses its family' );
Tk86::invoke ( 'font', 'delete', 'Tk86CreatedFont' );

my %widget_actual = $mw->fontActual ($font);
is (
    $widget_actual{-family},
    scalar $font->actual ('-family'),
    'widget fontActual returns the resolved family'
);
my @widget_families = $mw->fontFamilies;
ok ( scalar(@widget_families), 'widget fontFamilies returns names' );
my @widget_names = $mw->fontNames;
ok (
    ( grep { $_ eq 'TkDefaultFont' } @widget_names ),
    'widget fontNames includes the default font'
);
my $widget_font = $mw->fontCreate (
    'Tk86WidgetFont',
    -family => 'Courier',
    -size   => 12,
);
is     ( $widget_font, 'Tk86WidgetFont',                   'widget fontCreate returns the name' );
is     ( $mw->fontConfigure ( $widget_font, '-size' ), 12, 'widget fontConfigure queries a value' );
cmp_ok ( $mw->fontMeasure ( $widget_font, 'abc' ), '>', 0, 'widget fontMeasure returns a width' );
my %widget_metrics = $mw->fontMetrics ($widget_font);
ok ( defined( $widget_metrics{-ascent} ), 'widget fontMetrics returns metrics' );
$mw->fontDelete ($widget_font);

$mw->destroy;
done_testing ();
