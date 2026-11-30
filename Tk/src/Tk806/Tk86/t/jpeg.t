use v5.44;
use utf8;
use Test::More;
use File::Basename qw(dirname);
use File::Spec;
use File::Temp   qw(tempdir tempfile);
use MIME::Base64 qw(decode_base64 encode_base64);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $jpegPath = File::Spec->catfile ( dirname (__FILE__), '..', '..', 'JPEG', 'Nick.jpg' );
open( my $jpegFile, '<:raw', $jpegPath ) or die "open $jpegPath: $!";
my $jpeg = do { local $/; <$jpegFile> };
close($jpegFile);
my $base64 = encode_base64 ($jpeg);

my $mw    = Tk::Tk86::MainWindow->new;
my $photo = $mw->Photo ( -file => $jpegPath );
isa_ok ( $photo, 'Tk::Tk86::Photo' );
is     ( $photo->width,  150, 'JPEG file width' );
is     ( $photo->height, 200, 'JPEG file height' );
ok     ( length( $photo->data ) > 0, 'JPEG photo exposes pixel data' );

my $dataPhoto = $mw->Photo ( -data => $jpeg, -format => 'jpeg' );
is ( $dataPhoto->width,  $photo->width,  'JPEG data width matches file' );
is ( $dataPhoto->height, $photo->height, 'JPEG data height matches file' );

my $autoRawPhoto = $mw->Photo ( -data => $jpeg );
is ( $autoRawPhoto->width, 150, 'raw JPEG data is detected without -format' );

my $base64Photo = $mw->Photo ( -format => 'jpeg', -data => $base64 );
is ( $base64Photo->width,  150, 'base64 JPEG input width' );
is ( $base64Photo->height, 200, 'base64 JPEG input height' );

my $autoBase64Photo = $mw->Photo ( -data => $base64 );
is ( $autoBase64Photo->width, 150, 'base64 JPEG data is detected without -format' );

my $binaryPhoto = $mw->Photo ( -data => Tk::Tk86::binary ($jpeg) );
is ( $binaryPhoto->width, 150, 'binary wrapper JPEG input is detected without -format' );

my ( $extensionHandle, $extensionPath ) = tempfile ( SUFFIX => '.dat', UNLINK => 1 );
close($extensionHandle);
open( my $extensionFile, '>:raw', $extensionPath ) or die "open $extensionPath: $!";
print {$extensionFile} $jpeg;
close($extensionFile);
my $extensionPhoto = $mw->Photo ( -file => $extensionPath );
is ( $extensionPhoto->width, 150, 'extensionless JPEG file is detected by content' );

my $png = decode_base64 (
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=='
);
my ( $misleadingHandle, $misleadingPath ) = tempfile ( SUFFIX => '.jpg', UNLINK => 1 );
close($misleadingHandle);
open( my $misleadingFile, '>:raw', $misleadingPath ) or die "open $misleadingPath: $!";
print {$misleadingFile} $png;
close($misleadingFile);
my $misleadingPhoto = $mw->Photo ( -file => $misleadingPath );
is ( $misleadingPhoto->width, 1, 'JPEG extension does not override PNG content detection' );

my $putPhoto = $mw->Photo;
$putPhoto->put ( $jpeg, -format => 'jpeg' );
is ( $putPhoto->width, 150, 'Photo put accepts raw JPEG' );
$putPhoto->blank;
$putPhoto->put ( $base64, -format => [ 'jpeg', '-fast' ] );
is ( $putPhoto->width, 150, 'Photo put accepts base64 JPEG and read options' );
$putPhoto->blank;
$putPhoto->put ( Tk::Tk86::binary ($jpeg) );
is ( $putPhoto->width, 150, 'Photo put auto-detects binary JPEG' );
$putPhoto->blank;
$putPhoto->put ($base64);
is ( $putPhoto->width, 150, 'Photo put auto-detects base64 JPEG' );
$putPhoto->blank;
$putPhoto->put ( $jpeg, -form => 'jpeg -g' );
is ( $putPhoto->width, 150, 'Photo put accepts abbreviated format options' );

my $putAt     = $mw->Photo ( -width => 4, -height => 4 );
my $smallJpeg = Tk::Tk86::jpegEncode ("P6\n1 1\n255\n\x80\x40\x20");
$putAt->put ( $smallJpeg, -to => [ 1, 1 ] );
is ( $putAt->width, 4, 'Photo put -to preserves destination width' );
$putAt->put ( $smallJpeg, -to => 1 );
is ( $putAt->width, 4, 'Photo put accepts one -to coordinate' );
$putAt->put ( $smallJpeg, -to => 1, 1, 2 );
is ( $putAt->width, 4, 'Photo put accepts three -to coordinates' );
$putAt->put ( $smallJpeg, -to => 0x1 );
is ( $putAt->width, 4, 'Photo put accepts Tcl hexadecimal coordinates' );
$putPhoto->put ( $png, -format => 'png', -to => 1 );
is ( $putPhoto->width, 150, 'non-JPEG put accepts one -to coordinate' );

my $ppm = Tk::Tk86::jpegToPpm ($jpeg);
like ( $ppm, qr/\AP6\n150 200\n255\n/, 'JPEG decoder returns binary PPM' );
ok   ( !utf8::is_utf8 ($ppm), 'JPEG decoder output is not UTF-8 flagged' );

my $grayPpmPhoto = $mw->Photo;
$grayPpmPhoto->put ( Tk::Tk86::binary ( Tk::Tk86::jpegToPpm ( $jpeg, 0, 1 ) ) );
my @grayPpm = Tk::Tk86::splitList ( $grayPpmPhoto->get ( 0, 0 ) );
is_deeply (
    \@grayPpm,
    [ $grayPpm[0], $grayPpm[0], $grayPpm[0] ],
    'jpegToPpm grayscale option expands equal RGB channels'
);

my $fastPhoto = $mw->Photo ( -file => $jpegPath, -format => 'jpeg -fast' );
is ( $fastPhoto->width, 150, 'JPEG read -fast option is accepted' );
my $abbreviatedPhoto = $mw->Photo ( -file => $jpegPath, -format => 'jpeg -gray' );
my @abbreviatedGray  = Tk::Tk86::splitList ( $abbreviatedPhoto->get ( 0, 0 ) );
is_deeply (
    \@abbreviatedGray,
    [ $abbreviatedGray[0], $abbreviatedGray[0], $abbreviatedGray[0] ],
    'JPEG format options accept unique abbreviations'
);
my $readGrayPhoto = $mw->Photo ( -file => $jpegPath, -format => [ 'jpeg', '-grayscale' ] );
my @readGray      = Tk::Tk86::splitList ( $readGrayPhoto->get ( 0, 0 ) );
is_deeply (
    \@readGray,
    [ $readGray[0], $readGray[0], $readGray[0] ],
    'JPEG read -grayscale option is honored'
);

my $ok = eval { Tk::Tk86::jpegToPpm ('not a jpeg'); 1 };
ok   ( !$ok, 'invalid JPEG data is rejected' );
like ( $@, qr/cannot decode Tk86 JPEG/, 'invalid JPEG reports a decoder error' );

my %formats = map { uc($_) => 1 } $photo->formats;
ok ( $formats{JPEG}, 'JPEG format is listed' );

my $colors = $mw->Photo ( -width => 16, -height => 16 );
$colors->put ( '#ff0000', -to => 0, 0, 7,  15 );
$colors->put ( '#00ff00', -to => 8, 0, 15, 15 );
my $encoded64 = $colors->data ( -format => 'jpeg -quality 90 -smooth 5 -optimize -progressive' );
like ( $encoded64, qr{\A/9j/}, 'Photo data returns legacy base64 JPEG' );
my $lastFormat = $colors->data ( -format => 'png', -format => 'jpeg -q 90' );
like ( $lastFormat, qr{\A/9j/}, 'last duplicate -format selects JPEG and accepts abbreviations' );
my $lastPng = $colors->data ( -format => 'jpeg', -format => 'png' );
is ( substr( $lastPng, 0, 8 ), "\x89PNG\r\n\x1a\n", 'last duplicate -format can select PNG' );
my $lastJpegAfterMalformed = $colors->data ( -format => 'png {', -format => 'jpeg' );
like ( $lastJpegAfterMalformed, qr{\A/9j/},
    'earlier malformed -format is ignored when JPEG is last' );
my $ppmFormatPhoto = $mw->Photo;
$ppmFormatPhoto->put ( Tk::Tk86::binary ("P6\n1 1\n255\n\x80\x40\x20"),
    -format => Tk::Tk86::binary ('ppm') );
is ( $ppmFormatPhoto->width, 1, 'Binary non-JPEG format is delegated unchanged' );
$ppmFormatPhoto->put ( Tk::Tk86::binary ("P6\n1 1\n255\n\x80\x40\x20"), -format => 'ppm {' );
is ( $ppmFormatPhoto->width, 1, 'malformed non-JPEG format is delegated unchanged' );
ok ( !utf8::is_utf8 ($encoded64), 'base64 JPEG data is not UTF-8 flagged' );
my $encoded = decode_base64 ($encoded64);
is   ( substr( $encoded, 0, 2 ), "\xff\xd8", 'decoded JPEG starts with SOI' );
is   ( substr( $encoded, -2 ), "\xff\xd9", 'decoded JPEG ends with EOI' );
like ( $encoded, qr/\xff\xc2/, 'progressive JPEG contains SOF2 marker' );

my $roundTrip = $mw->Photo ( -data => $encoded64 );
is ( $roundTrip->width,  16, 'JPEG data round-trip width' );
is ( $roundTrip->height, 16, 'JPEG data round-trip height' );
my @red   = Tk::Tk86::splitList ( $roundTrip->get ( 2,  2 ) );
my @green = Tk::Tk86::splitList ( $roundTrip->get ( 13, 2 ) );
cmp_ok ( $red[0],   '>', 230, 'JPEG round-trip red channel' );
cmp_ok ( $red[1],   '<', 40,  'JPEG round-trip red pixel green channel' );
cmp_ok ( $green[1], '>', 230, 'JPEG round-trip green channel' );
cmp_ok ( $green[0], '<', 40,  'JPEG round-trip green pixel red channel' );

my $grayData  = $colors->data ( -format => [ 'jpeg', '-quality', 95, '-grayscale' ] );
my $grayPhoto = $mw->Photo    ( -data => $grayData );
my @gray      = Tk::Tk86::splitList ( $grayPhoto->get ( 2, 2 ) );
is_deeply (
    \@gray,
    [ $gray[0], $gray[0], $gray[0] ],
    'grayscale JPEG expands to equal RGB channels'
);

my $cropped = $mw->Photo ( -data => $colors->data ( -format => 'jpeg', -from => [ 8, 0 ] ) );
is ( $cropped->width,  8,  'JPEG data -from crops width' );
is ( $cropped->height, 16, 'JPEG data -from crops height' );
my @croppedGreen = Tk::Tk86::splitList ( $cropped->get ( 2, 2 ) );
cmp_ok ( $croppedGreen[1], '>', 230, 'JPEG data -from selects the requested pixel' );
my $singleFrom = $mw->Photo ( -data => $colors->data ( -format => 'jpeg', -from => 0x0 ) );
is ( $singleFrom->width, 16, 'JPEG data accepts one -from coordinate in Tcl notation' );
my $threeFrom = $mw->Photo ( -data => $colors->data ( -format => 'jpeg', -from => 0, 0, 8 ) );
is ( $threeFrom->width, 8, 'JPEG data accepts three -from coordinates' );

my $tclListData = decode_base64 ( $colors->data ( -format => '{jpeg} -quality 90 -progressive' ) );
like ( $tclListData, qr/\xff\xc2/, 'Tcl list braces in format string are honored' );

my $transparent = $mw->Photo ( -width => 1, -height => 1 );
$transparent->put          ('#ff0000');
$transparent->transparency ( 'set', 0, 0, 1 );
for my $case ( [ 'white background', '#ffffff', 240, 255 ],
    [ 'default gray background', undef, 210, 225 ] )
{
    my ( $label, $background, $minimum, $maximum ) = @{$case};
    my $flat = $mw->Photo (
        -data => $transparent->data (
            -format => 'jpeg',
            defined($background) ? ( -background => $background ) : ()
        )
    );
    my @pixel = Tk::Tk86::splitList ( $flat->get ( 0, 0 ) );
    cmp_ok    ( $pixel[0], '>=', $minimum, "$label lower bound" );
    cmp_ok    ( $pixel[0], '<=', $maximum, "$label upper bound" );
    is_deeply ( \@pixel, [ $pixel[0], $pixel[0], $pixel[0] ], "$label is neutral" );
    $flat->delete;
}

my $readRegion = $mw->Photo;
$readRegion->read ( $jpegPath, -from => [ 0, 0, 2, 2 ], -to => 1, 1 );
is ( $readRegion->width,  3, 'JPEG read -from/-to expands destination width' );
is ( $readRegion->height, 3, 'JPEG read -from/-to expands destination height' );
my $readRectangle = $mw->Photo;
$readRectangle->read ( $jpegPath, -fro => [ 0, 0, 2, 2 ], -to => 1, 1, 3, 3 );
is ( $readRectangle->width, 3, 'JPEG read accepts abbreviated options and four -to coordinates' );
my $readSingle = $mw->Photo;
$readSingle->read ( $jpegPath, -from => 0, -to => 0x1 );
is ( $readSingle->width, 151, 'JPEG read accepts one coordinate and Tcl hexadecimal notation' );
my $readThree = $mw->Photo;
$readThree->read ( $jpegPath, -from => 0, 0, 2, -to => 1, 1, 3 );
is ( $readThree->width, 3, 'JPEG read accepts three coordinates' );
my $shrinkPhoto = $mw->Photo ( -width => 10, -height => 10 );
$shrinkPhoto->read ( $jpegPath, -from => 0, 0, 2, 2, -to => [ 1, 1 ], -shrink );
is ( $shrinkPhoto->width,  10, 'JPEG read -shrink preserves explicit width' );
is ( $shrinkPhoto->height, 10, 'JPEG read -shrink preserves explicit height' );

my ( $writeHandle, $writePath ) = tempfile ( SUFFIX => '.jpg', UNLINK => 1 );
close($writeHandle);
is ( $colors->write ($writePath), $writePath, 'Photo write returns the file name' );
my $temporaryDirectory = tempdir ( CLEANUP => 1 );
my @temporaryFiles     = glob( File::Spec->catfile ( $temporaryDirectory, '*' ) );
{
    local $ENV{TMPDIR} = $temporaryDirectory;
    $readRegion->read ( $jpegPath, -from => [ 0, 0, 2, 2 ], -to => 1, 1 );
}
is_deeply ( [ glob( File::Spec->catfile ( $temporaryDirectory, '*' ) ) ],
    \@temporaryFiles, 'JPEG read removes its temporary PPM immediately' );
{
    local $ENV{TMPDIR} = $temporaryDirectory;
    $ok = eval { $mw->Photo->read ( $jpegPath, -from => [ 0, 0, 2, 2 ], -to => -1 ); 1 };
}
ok ( !$ok, 'invalid JPEG read destination reports an error' );
is_deeply ( [ glob( File::Spec->catfile ( $temporaryDirectory, '*' ) ) ],
    \@temporaryFiles, 'JPEG read removes its temporary PPM after an error' );
ok ( -s $writePath, 'JPEG file has nonzero size' );
open( my $writtenFile, '<:raw', $writePath ) or die "open $writePath: $!";
my $written = do { local $/; <$writtenFile> };
close($writtenFile);
is ( substr( $written, 0, 2 ), "\xff\xd8", 'JPEG extension selects raw JPEG writer' );
my $writtenPhoto = $mw->Photo ( -file => $writePath );
is ( $writtenPhoto->width,  16, 'written JPEG width' );
is ( $writtenPhoto->height, 16, 'written JPEG height' );

my ( $optionHandle, $optionPath ) = tempfile ( SUFFIX => '.dat', UNLINK => 1 );
close($optionHandle);
$colors->write ( $optionPath, -format => [ 'jpeg', '-quality', 13, '-progressive' ] );
open( my $optionFile, '<:raw', $optionPath ) or die "open $optionPath: $!";
my $optionData = do { local $/; <$optionFile> };
close($optionFile);
like ( $optionData, qr/\xff\xc2/, 'array-reference format writes progressive JPEG' );
my ( $orderHandle, $orderPath ) = tempfile ( SUFFIX => '.jpg', UNLINK => 1 );
close($orderHandle);
is ( $colors->write ( '-format' => 'jpeg -quality 13', $orderPath ),
    $orderPath, 'JPEG write accepts options before the file name' );
open( my $orderFile, '<:raw', $orderPath ) or die "open $orderPath: $!";
my $orderData = do { local $/; <$orderFile> };
close($orderFile);
is ( substr( $orderData, 0, 2 ), "\xff\xd8", 'option-first JPEG write writes raw JPEG' );
$colors->write ( '-grayscale' => 0, $orderPath );
open( my $optionBooleanFile, '<:raw', $orderPath ) or die "open $orderPath: $!";
my $optionBooleanData = do { local $/; <$optionBooleanFile> };
close($optionBooleanFile);
my $optionBooleanPhoto = $mw->Photo ( -data => $optionBooleanData );
my @optionBooleanPixel = Tk::Tk86::splitList ( $optionBooleanPhoto->get ( 2, 2 ) );
cmp_ok (
    $optionBooleanPixel[0], '>',
    $optionBooleanPixel[1] + 100,
    'option-first write accepts an explicit false boolean value'
);
$colors->write ( '-format' => 'png {', '-format' => 'jpeg', $orderPath );
open( my $lastFormatFile, '<:raw', $orderPath ) or die "open $orderPath: $!";
my $lastFormatData = do { local $/; <$lastFormatFile> };
close($lastFormatFile);
is ( substr( $lastFormatData, 0, 2 ),
    "\xff\xd8", 'write ignores an earlier malformed format when JPEG is last' );
$colors->write ( $orderPath, -from => 0x0 );
open( my $singleWriteFile, '<:raw', $orderPath ) or die "open $orderPath: $!";
my $singleWriteData = do { local $/; <$singleWriteFile> };
close($singleWriteFile);
my $singleWritePhoto = $mw->Photo ( -data => $singleWriteData );
is ( $singleWritePhoto->width, 16, 'JPEG write accepts one -from coordinate in Tcl notation' );

my $empty = $mw->Photo;
$ok = eval { $empty->data ( -format => 'jpeg' ); 1 };
ok   ( !$ok, 'empty Photo cannot be encoded as JPEG' );
like ( $@, qr/cannot encode an empty image/, 'empty Photo reports a useful error' );

$ok = eval { $colors->data ( -format => 'jpeg -quality 101' ); 1 };
ok   ( !$ok, 'out-of-range JPEG quality is rejected' );
like ( $@, qr/quality must be an integer/, 'quality validation message' );

$ok = eval { $colors->data ( -format => 'jpeg -smooth 101' ); 1 };
ok ( !$ok, 'out-of-range JPEG smoothing is rejected' );
$ok = eval { $colors->data ( -format => 'jpeg -progressive maybe' ); 1 };
ok ( !$ok, 'unknown JPEG format option is rejected' );
$ok = eval { $mw->Photo ( -file => $jpegPath, -format => 'jpeg -quality 90' ); 1 };
ok ( !$ok, 'write-only JPEG option is rejected on read' );
$ok = eval { $mw->Photo->read ( $jpegPath, -unknown => 1 ); 1 };
ok ( !$ok, 'unknown Photo read option is rejected' );
$ok = eval { $putPhoto->put ( $jpeg, -format => 'png' ); 1 };
ok ( !$ok, 'explicit non-JPEG format disables JPEG content detection' );
$ok = eval { $putPhoto->put ( $jpeg, -format => 'jpeg', -format => 'png' ); 1 };
ok ( !$ok, 'put uses the last duplicate -format' );
$ok = eval { $mw->Photo->read ( $jpegPath, -format => 'jpeg', -format => 'png' ); 1 };
ok ( !$ok, 'read uses the last duplicate -format' );
$ok = eval { $colors->write ( $orderPath, -format => 'jpeg', -format => 'png' ); 1 };
ok ( $ok, 'write uses the last duplicate -format' );
open( my $duplicateWriteFile, '<:raw', $orderPath ) or die "open $orderPath: $!";
my $duplicateWriteData = do { local $/; <$duplicateWriteFile> };
close($duplicateWriteFile);
is ( substr( $duplicateWriteData, 0, 8 ),
    "\x89PNG\r\n\x1a\n", 'last duplicate write format selects PNG' );
$ok = eval { $putPhoto->put ( $jpeg, -format => '' ); 1 };
ok ( !$ok, 'empty put format is not treated as automatic detection' );
$ok = eval { $colors->write ( $orderPath, -format => '' ); 1 };
ok ( !$ok, 'empty write format does not fall back to the file extension' );
$ok = eval { $colors->data ( -format => '' ); 1 };
ok ( !$ok, 'empty data format is rejected' );
$ok = eval { $putPhoto->put ( $jpeg, -f => 'jpeg' ); 1 };
ok ( !$ok, 'ambiguous put option abbreviation is rejected' );
$ok = eval { $mw->Photo->read ( $jpegPath, '-s' ); 1 };
ok ( !$ok, 'ambiguous read option abbreviation is rejected' );
$ok = eval { $colors->data ( '-f' => 'jpeg' ); 1 };
ok ( !$ok, 'ambiguous data option abbreviation is rejected' );
my $invalidPut = $mw->Photo;
$ok = eval { $invalidPut->put ( $jpeg, -format => 'jpeg -quality 90' ); 1 };
ok ( !$ok, 'write-only JPEG option is rejected on put' );
$invalidPut->delete;
$ok = eval { Tk::Tk86::jpegEncode ('P6\n2 1\n255\n'); 1 };
ok   ( !$ok, 'truncated PPM is rejected by the encoder' );
like ( $@, qr/invalid Tk86 binary PPM/, 'PPM validation message' );
$ok = eval { Tk::Tk86::jpegEncode ("P6\n0 1\n255\n"); 1 };
ok ( !$ok, 'zero-width PPM is rejected' );

my $crPpm   = "P6\n1 1\n255\r" . "\n\x80\x40";
my $crPhoto = $mw->Photo ( -data => Tk::Tk86::jpegEncode ( $crPpm, 100 ) );
is ( $crPhoto->width, 1, 'PPM CR delimiter does not consume a newline pixel byte' );
my @crPixel = Tk::Tk86::splitList ( $crPhoto->get ( 0, 0 ) );
cmp_ok ( $crPixel[0], '<', 40,  'PPM CR delimiter preserves red channel' );
cmp_ok ( $crPixel[1], '>', 100, 'PPM CR delimiter preserves green channel' );

$writtenPhoto->delete;
my $optionPhoto = $mw->Photo ( -file => $optionPath );
is ( $optionPhoto->width, 16, 'explicit JPEG format writes readable data' );
$crPhoto->delete;
$empty->delete;
$transparent->delete;
$cropped->delete;
$grayPhoto->delete;
$roundTrip->delete;
$colors->delete;
$binaryPhoto->delete;
$autoBase64Photo->delete;
$base64Photo->delete;
$autoRawPhoto->delete;
$dataPhoto->delete;
$photo->delete;
$mw->destroy;
done_testing;
