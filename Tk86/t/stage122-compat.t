use v5.44;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp   qw(tempfile);
use MIME::Base64 qw(decode_base64 encode_base64);
use Tk86::MainWindow;
use Tk86::JPEG ();
use Tk86::PNG  ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

# 1. JPEG and PNG compatibility module contracts.
{
    is ( $Tk86::JPEG::VERSION,    '4.003',        'JPEG module version' );
    is ( $Tk86::JPEG::XS_VERSION, $Tk86::VERSION, 'JPEG XS_VERSION tracks Tk86 version' );
    is ( $Tk86::PNG::VERSION,     '4.004',        'PNG module version' );
    ok ( Tk86::JPEG->isa ('DynaLoader'), 'JPEG module declares DynaLoader ISA' );
    ok ( Tk86::PNG->isa ('DynaLoader'),  'PNG module declares DynaLoader ISA' );
    ok ( require Tk86::JPEG,             'JPEG module reload is idempotent' );
    ok ( require Tk86::PNG,              'PNG module reload is idempotent' );
    ok ( Tk86::JPEG->can ('VERSION'),    'JPEG module exposes VERSION' );
    ok ( Tk86::PNG->can ('VERSION'),     'PNG module exposes VERSION' );
}

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage122' );

# 2. Format listing remains complete with both loader modules loaded.
{
    my $photo   = $mw->Photo;
    my @formats = $photo->formats;
    ok ( ( grep { $_ eq 'JPEG' } @formats ), 'Photo formats include JPEG' );
    ok ( ( grep { $_ eq 'PNG' } @formats ),  'Photo formats include PNG' );
    ok ( ( grep { $_ eq 'GIF' } @formats ),  'Photo formats include GIF' );
    ok ( ( grep { $_ eq 'PPM' } @formats ),  'Photo formats include PPM' );
    my $formats_scalar = scalar $photo->formats;
    is        ( ref($formats_scalar), 'ARRAY', 'Photo formats scalar is arrayref' );
    is_deeply ( $formats_scalar, \@formats, 'Photo formats scalar and list agree' );
    my @class_formats = Tk86::Photo->formats;
    is_deeply ( \@class_formats, \@formats, 'Photo formats class call returns same list' );
    $photo->destroy;
}

# 3. JPEG compatibility module supports file, data, base64, data/write/read.
{
    my $jpeg_path = File::Spec->catfile ( dirname (__FILE__), '..', 'JPEG', 'Nick.jpg' );
    open( my $fh, '<:raw', $jpeg_path ) or die "open $jpeg_path: $!";
    my $jpeg = do { local $/; <$fh> };
    close($fh);

    my $photo = $mw->Photo ( -format => 'jpeg', -file => $jpeg_path );
    isa_ok ( $photo, 'Tk86::Photo', 'JPEG Photo object' );
    is     ( $photo->width,  150, 'JPEG file width' );
    is     ( $photo->height, 200, 'JPEG file height' );
    my $data    = $photo->data ( -format => 'jpeg' );
    my $decoded = decode_base64 ($data);
    is ( substr( $decoded, 0, 2 ), "\xff\xd8", 'JPEG data output has SOI marker' );
    is ( substr( $decoded, -2 ), "\xff\xd9", 'JPEG data output has EOI marker' );

    my $from_data = $mw->Photo ( -data => $jpeg, -format => 'jpeg' );
    is ( $from_data->width,  150, 'JPEG raw data width' );
    is ( $from_data->height, 200, 'JPEG raw data height' );
    my $from_data_scalar = $mw->Photo ( -data => $jpeg, -format => 'jpeg' )->data;
    ok ( length($from_data_scalar) > 0, 'JPEG default data returns encoded image' );

    my $from_base64 = $mw->Photo (
        -data   => encode_base64 ($jpeg),
        -format => 'jpeg',
    );
    is ( $from_base64->width,  150, 'JPEG base64 data width' );
    is ( $from_base64->height, 200, 'JPEG base64 data height' );

    my ( $tmp_fh, $tmp_path ) = tempfile ( SUFFIX => '.jpg', UNLINK => 1 );
    close($tmp_fh);
    is ( $photo->write ( $tmp_path, -format => 'jpeg' ), $tmp_path, 'JPEG write returns path' );
    open( my $out, '<:raw', $tmp_path ) or die "open $tmp_path: $!";
    my $written = do { local $/; <$out> };
    close($out);
    is ( substr( $written, 0, 2 ), "\xff\xd8", 'JPEG write raw SOI marker' );
    is ( substr( $written, -2 ), "\xff\xd9", 'JPEG write raw EOI marker' );
    my $roundtrip = $mw->Photo ( -file => $tmp_path );
    is ( $roundtrip->width,  150, 'JPEG file roundtrip width' );
    is ( $roundtrip->height, 200, 'JPEG file roundtrip height' );

    $photo->destroy;
    $from_data->destroy;
    $from_base64->destroy;
    $roundtrip->destroy;
}

# 4. PNG compatibility module supports data, file write/read, and format options.
{
    my $png = decode_base64 (
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=='
    );
    my $photo = $mw->Photo;
    $photo->put ( $png, -format => 'png' );
    is ( $photo->width,  1, 'PNG put width' );
    is ( $photo->height, 1, 'PNG put height' );
    is_deeply (
        [ Tk86::splitList ( $photo->get ( 0, 0 ) ) ],
        [ 255, 0, 0 ],
        'PNG pixel round trip'
    );
    my $encoded = $photo->data ( -format => 'png' );
    is ( substr( $encoded, 0, 8 ), "\x89PNG\r\n\x1a\n", 'PNG data signature' );
    ok ( !utf8::is_utf8 ($encoded), 'PNG data is binary' );
    my ( $tmp_fh, $tmp_path ) = tempfile ( SUFFIX => '.png', UNLINK => 1 );
    close($tmp_fh);
    is ( $photo->write ( $tmp_path, -format => 'png' ), '', 'PNG write returns empty string' );
    my $written = $mw->Photo ( -file => $tmp_path );
    is ( $written->width,  1, 'PNG write/read width' );
    is ( $written->height, 1, 'PNG write/read height' );
    is_deeply (
        [ Tk86::splitList ( $written->get ( 0, 0 ) ) ],
        [ 255, 0, 0 ],
        'PNG write/read pixel round trip'
    );

    my $from_data = $mw->Photo ( -data => $png, -format => 'png' );
    is ( $from_data->width,  1, 'PNG -data constructor width' );
    is ( $from_data->height, 1, 'PNG -data constructor height' );
    my $alpha = $mw->Photo;
    $alpha->put ( $png, -format => 'png -alpha 0.0' );
    is ( $alpha->transparency ( 'get', 0, 0 ), 1, 'PNG alpha option sets transparency' );

    $photo->destroy;
    $written->destroy;
    $from_data->destroy;
    $alpha->destroy;
}

# 5. Loader modules do not disturb GIF or PPM Photo support.
{
    my $gif_path = File::Spec->catfile ( dirname (__FILE__), '..', 'images', 'tk86-icon.gif' );
    my $gif      = $mw->Photo ( -file => $gif_path );
    isa_ok ( $gif, 'Tk86::Photo', 'GIF Photo object' );
    cmp_ok ( $gif->width,  '>', 0, 'GIF width remains available' );
    cmp_ok ( $gif->height, '>', 0, 'GIF height remains available' );

    my $ppm = $mw->Photo;
    $ppm->put ( "P6\n1 1\n255\n\x10\x20\x30", -format => 'ppm' );
    is_deeply (
        [ Tk86::splitList ( $ppm->get ( 0, 0 ) ) ],
        [ 16, 32, 48 ],
        'PPM pixel remains available'
    );
    $gif->destroy;
    $ppm->destroy;
}

$mw->destroy;
done_testing ();
