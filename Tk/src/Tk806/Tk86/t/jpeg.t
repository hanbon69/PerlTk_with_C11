use v5.44;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $jpegPath = File::Spec->catfile ( dirname (__FILE__), '..', '..', 'JPEG', 'Nick.jpg' );
open( my $jpegFile, '<:raw', $jpegPath ) or die "open $jpegPath: $!";
my $jpeg = do { local $/; <$jpegFile> };
close($jpegFile);

my $mw    = Tk::Tk86::MainWindow->new;
my $photo = $mw->Photo ( -file => $jpegPath );
isa_ok ( $photo, 'Tk::Tk86::Photo' );
is     ( $photo->width,  150, 'JPEG file width' );
is     ( $photo->height, 200, 'JPEG file height' );
ok     ( length( $photo->data ) > 0, 'JPEG photo exposes pixel data' );

my $dataPhoto = $mw->Photo ( -data => $jpeg, -format => 'jpeg' );
is ( $dataPhoto->width,  $photo->width,  'JPEG data width matches file' );
is ( $dataPhoto->height, $photo->height, 'JPEG data height matches file' );

my $readPhoto = $mw->Photo;
$readPhoto->read ($jpegPath);
is ( $readPhoto->width, 150, 'Photo read detects JPEG extension' );

my $ppm = Tk::Tk86::jpegToPpm ($jpeg);
like ( $ppm, qr/\AP6\n150 200\n255\n/, 'JPEG decoder returns binary PPM' );
ok   ( !utf8::is_utf8 ($ppm), 'JPEG decoder output is not UTF-8 flagged' );

my $ok = eval { Tk::Tk86::jpegToPpm ('not a jpeg'); 1 };
ok   ( !$ok, 'invalid JPEG data is rejected' );
like ( $@, qr/cannot decode Tk86 JPEG/, 'invalid JPEG reports a decoder error' );

$readPhoto->delete;
$dataPhoto->delete;
$photo->delete;
$mw->destroy;
done_testing;
