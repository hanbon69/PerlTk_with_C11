use v5.44;
use utf8;
use Test::More;
use File::Temp   qw(tempfile);
use MIME::Base64 qw(decode_base64);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $png = decode_base64 (
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=='
);

my $mw    = Tk::Tk86::MainWindow->new ( -title => 'Tk86 PNG' );
my $photo = $mw->Photo ( -name => 'perl86Png' );
isa_ok ( $photo, 'Tk::Tk86::Photo' );
is     ( $photo->Name, 'perl86Png', 'Photo name' );

$photo->put ( $png, -format => 'png' );
is ( $photo->width,  1, 'built-in PNG width' );
is ( $photo->height, 1, 'built-in PNG height' );
is_deeply (
    [ Tk::Tk86::splitList ( $photo->get ( 0, 0 ) ) ],
    [ 255, 0, 0 ],
    'PNG pixel round trip'
);

my $imageLabel = $mw->Label ( -image => $photo )->pack;
is ( $imageLabel->cget ('-image'), $photo->Name, 'Photo object as widget image' );

my $data = $photo->data ( -format => 'png' );
is     ( substr( $data, 0, 8 ), "\x89PNG\r\n\x1a\n", 'PNG data signature' );
ok     ( !utf8::is_utf8 ($data), 'PNG data remains binary' );
cmp_ok ( length($data), '>', 0, 'PNG data returned' );

my %formats = map { uc($_) => 1 } $photo->formats;
ok ( $formats{PNG},  'PNG format registered' );
ok ( $formats{GIF},  'GIF format registered' );
ok ( $formats{PPM},  'PPM format registered' );
ok ( $formats{JPEG}, 'JPEG format registered' );

my $copy = $mw->Photo ( -name => 'perl86PngCopy' );
$copy->put ( Tk::Tk86::binary ($data), -format => 'png' );
is ( $copy->width, 1, 'binary wrapper preserves PNG' );
is_deeply (
    [ Tk::Tk86::splitList ( $copy->get ( 0, 0 ) ) ],
    [ 255, 0, 0 ],
    'binary PNG copy pixel'
);

$copy->transparency ( 'set', 0, 0, 1 );
is ( $copy->transparency ( 'get', 0, 0 ), 1, 'Photo transparency set/get' );

my $alpha = $mw->Photo ( -name => 'perl86PngAlpha' );
$alpha->put ( $png, -format => 'png -alpha 0.0' );
is ( $alpha->width,                        1, 'PNG alpha format option' );
is ( $alpha->transparency ( 'get', 0, 0 ), 1, 'PNG alpha makes pixel transparent' );

my ( $fh, $filename ) = tempfile ( SUFFIX => '.png', UNLINK => 1 );
close($fh);
$photo->write ($filename);
ok ( -s $filename, 'PNG file written' );
my $loaded = $mw->Photo ( -name => 'perl86PngLoaded' );
$loaded->read ($filename);
is ( $loaded->width, 1, 'PNG file extension read' );
is_deeply (
    [ Tk::Tk86::splitList ( $loaded->get ( 0, 0 ) ) ],
    [ 255, 0, 0 ],
    'PNG file pixel round trip'
);

my $pixels = $mw->Photo ( -name => 'perl86Pixels', -width => 2, -height => 1 );
$pixels->put ( '#ff0000', -to => 0, 0 );
$pixels->put ( '#00ff00', -to => 1, 0 );
is_deeply (
    [ Tk::Tk86::splitList ( $pixels->get ( 0, 0 ) ) ],
    [ 255, 0, 0 ],
    'Photo put first pixel'
);
is_deeply (
    [ Tk::Tk86::splitList ( $pixels->get ( 1, 0 ) ) ],
    [ 0, 255, 0 ],
    'Photo put second pixel'
);

$copy->destroy;
ok ( !grep ( { $_ eq 'perl86PngCopy' } Tk::Tk86::splitList ( Tk::Tk86::eval ('image names') ) ),
    'Photo deletion' );

$mw->destroy;
done_testing;
