use v5.44;
use utf8;
use Test::More;
use File::Temp qw(tempfile);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my ( $fh, $filename ) = tempfile ( SUFFIX => '.pgm', UNLINK => 1 );
binmode($fh);
print {$fh} "P5\n8 4\n255\n";
print {$fh} pack( 'C*',
    0,  32, 64,  96,  128, 160, 192, 224, 32,  64,  96,  128, 160, 192, 224, 255,
    64, 96, 128, 160, 192, 224, 255, 224, 128, 160, 192, 224, 255, 224, 192, 160 );
close($fh);

my $mw    = Tk::Tk86::MainWindow->new;
my $photo = $mw->Photo ( -file => $filename );
is ( $photo->width,  8, 'raw PGM width' );
is ( $photo->height, 4, 'raw PGM height' );
is_deeply ( [ Tk::Tk86::splitList ( $photo->get ( 0, 0 ) ) ], [ 0, 0, 0 ], 'raw PGM first pixel' );
is_deeply (
    [ Tk::Tk86::splitList ( $photo->get ( 7, 0 ) ) ],
    [ 224, 224, 224 ],
    'raw PGM gradient pixel'
);
is_deeply (
    [ Tk::Tk86::splitList ( $photo->get ( 7, 3 ) ) ],
    [ 160, 160, 160 ],
    'raw PGM last pixel'
);

my $display = $mw->Photo ( -width => 320, -height => 160 );
$display->copy ( $photo, -zoom => 40 );
is_deeply (
    [ Tk::Tk86::splitList ( $display->get ( 319, 159 ) ) ],
    [ 160, 160, 160 ],
    'PGM zoom copy preserves final pixel'
);

$mw->destroy;
done_testing;
