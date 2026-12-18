use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 photo high level' );

my $ppm   = "P6\n2 2\n255\n" . pack( 'C*', 255, 0, 0, 0, 255, 0, 0, 0, 255, 255, 255, 255 );
my $photo = $mw->Photo;
$photo->put ( Tk86::binary ($ppm), -format => 'ppm' );
is ( $photo->width,  2, 'Photo width after put' );
is ( $photo->height, 2, 'Photo height after put' );
is_deeply ( [ Tk86::splitList ( $photo->get ( 0, 0 ) ) ], [ 255, 0, 0 ], 'Photo get pixel' );

my $copy = $mw->Photo;
$copy->copy ($photo);
is        ( $copy->width, 2, 'Photo copy' );
is_deeply ( [ Tk86::splitList ( $copy->get ( 1, 0 ) ) ], [ 0, 255, 0 ], 'Photo copied pixel' );

$photo->transparency ( 'set', 0, 0, 1 );
is ( $photo->transparency ( 'get', 0, 0 ), 1, 'Photo transparency set/get' );
$photo->transparency ( 'set', 0, 0, 0 );
is ( $photo->transparency ( 'get', 0, 0 ), 0, 'Photo transparency clear' );

$photo->blank;
is ( $photo->width, 2, 'Photo blank preserves size' );
$photo->redither;
pass 'Photo redither';

my @names = $mw->imageNames;
ok ( ( grep { $_ eq $photo->Name } @names ),             'image names contains photo' );
ok ( ( grep { $_ eq 'Photo' } $mw->imageTypes ),         'image types contains Photo' );
ok ( ( grep { $_ eq $photo->Name } Tk86::Image->names ), 'Image class names' );

my $ppm_data = $photo->data ( -format => 'ppm' );
like ( $ppm_data, qr/^P6/, 'Photo data ppm' );

my @photo_config = $photo->configure;
ok (
    ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-width' } @photo_config ),
    'image configure without options returns option rows'
);
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-height' } @photo_config ),
    'image configuration includes height' );
my $sized      = $mw->Photo ( -width => 2, -height => 2 );
my @width_spec = $sized->configure ('-width');
is ( $width_spec[0], '-width', 'image configure single option returns its spec' );
is ( $width_spec[4], 2,        'image configure spec contains the value' );
my $width_ref = $sized->configure ('-width');
is ( ref($width_ref),      'ARRAY', 'image configure single option scalar returns an array ref' );
is ( scalar @{$width_ref}, 5,       'image configure scalar spec has five fields' );
ok ( ( grep { $_ eq 'Photo' } Tk86::Image->types ), 'Image class types contains Photo' );
$sized->configure ( -width => 3, -height => 4 );
is ( $sized->width,  3, 'image configure updates width' );
is ( $sized->height, 4, 'image configure updates height' );

$mw->destroy;
done_testing;
