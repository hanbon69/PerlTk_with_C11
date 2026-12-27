use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use Tk86::MainWindow;
use Tk86::Photo  ();
use Tk86::Bitmap ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. Image/Photo configure, query, mutation and void-operation contracts.
{
    my $photo = $mw->Photo ( -width => 10, -height => 8 );
    isa_ok ( $photo, 'Tk86::Photo', 'Photo class' );
    is     ( $photo->cget ('-width'),  10, 'Photo width cget' );
    is     ( $photo->cget ('-height'), 8,  'Photo height cget' );
    like (
        $photo->cget ('-nosuch'),
        qr/unknown option/,
        'Photo cget unknown option returns diagnostic text'
    );
    is ( $photo->width,         10, 'Photo width method' );
    is ( $photo->height,        8,  'Photo height method' );
    is ( $photo->inuse ? 1 : 0, 0,  'Photo starts unused' );

    is ( $photo->configure ( -width => 12 ), '', 'Photo configure setter returns empty scalar' );
    my @configure_result = $photo->configure ( -height => 9 );
    is ( scalar(@configure_result), 0,  'Photo configure setter returns empty list' );
    is ( $photo->width,             12, 'Photo configure updates width' );
    is ( $photo->height,            9,  'Photo configure updates height' );
    my $width_row = $photo->configure ('-width');
    is ( $width_row->[0], '-width', 'Photo width query row option' );
    is ( $width_row->[4], 12,       'Photo width query row current' );

    my $ppm    = "P6\n2 1\n255\n" . pack( 'C*', 255, 0, 0, 0, 255, 0 );
    my $pixels = $mw->Photo;
    is ( $pixels->put ( Tk86::binary ($ppm), -format => 'ppm' ), undef, 'Photo put returns undef' );
    is ( $pixels->width,                                         2,     'Photo put updates width' );
    is ( $pixels->height,                                        1, 'Photo put updates height' );
    is_deeply ( [ $pixels->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Photo get pixel' );
    is ( $pixels->transparency ( 'set', 0, 0, 1 ), undef, 'Photo transparency set returns undef' );
    is ( $pixels->transparency ( 'get', 0, 0 ), 1, 'Photo transparency get returns value' );
    is ( $pixels->transparency ( 'set', 0, 0, 0 ), undef,
        'Photo transparency clear returns undef' );
    is ( $pixels->transparency ( 'get', 0, 0 ), 0, 'Photo transparency cleared' );

    my $copy = $mw->Photo;
    is        ( $copy->copy ($pixels), undef, 'Photo copy returns undef' );
    is        ( $copy->width,          2,     'Photo copy updates width' );
    is_deeply ( [ $copy->get ( 1, 0 ) ], [ 0, 255, 0 ], 'Photo copy copies pixels' );
    is        ( $pixels->blank,    undef, 'Photo blank returns undef' );
    is        ( $pixels->width,    2,     'Photo blank preserves width' );
    is        ( $pixels->redither, undef, 'Photo redither returns undef' );

    my ( $fh, $file ) = tempfile ( SUFFIX => '.ppm', UNLINK => 1 );
    close($fh);
    is ( $pixels->write ( $file, -format => 'ppm' ), '', 'Photo write returns empty string' );
    ok ( -s $file, 'Photo write creates file' );
    my $loaded = $mw->Photo;
    is ( $loaded->read ( $file, -format => 'ppm' ), undef, 'Photo read returns undef' );
    is ( $loaded->width,                            2,     'Photo read loads dimensions' );

    my $data = $pixels->data ( -format => 'ppm' );
    like ( $data, qr/^P6\n2 1\n255\n/s, 'Photo data returns PPM data' );
    my @names = Tk86::Image->names;
    ok ( ( grep { $_ eq $photo->Name } @names ), 'Image names exposes Photo' );
    my @types = Tk86::Image->types;
    ok ( ( grep { $_ eq 'Photo' } @types ), 'Image types exposes Photo' );
    my $copy_name = $copy->Name;
    is ( $copy->delete, undef, 'Photo delete returns undef' );
    ok (
        !grep ( { $_ eq $copy_name } Tk86::Image->names ),
        'Photo delete removes image from Tk image names'
    );
    $loaded->destroy;
    $copy->destroy;
    $pixels->destroy;
    $photo->destroy;
}

# 2. Bitmap/Pixmap image base configure/cget contracts.
{
    my $bitmap = $mw->Bitmap ( -foreground => 'red' );
    isa_ok ( $bitmap, 'Tk86::Bitmap', 'Bitmap class' );
    is     ( $bitmap->cget ('-foreground'), 'red', 'Bitmap foreground cget' );
    is     ( $bitmap->configure ( -foreground => 'blue' ),
        '', 'Bitmap configure setter returns empty scalar' );
    my @configure_result = $bitmap->configure ( -foreground => 'red' );
    is ( scalar(@configure_result),     0,     'Bitmap configure setter returns empty list' );
    is ( $bitmap->cget ('-foreground'), 'red', 'Bitmap configure updates foreground' );
    $bitmap->destroy;

    my $pixmap = $mw->Pixmap;
    isa_ok ( $pixmap, 'Tk86::Pixmap', 'Pixmap class' );
    is     ( $pixmap->width,  0, 'Pixmap default width' );
    is     ( $pixmap->height, 0, 'Pixmap default height' );
    $pixmap->destroy;
}

$mw->destroy;
done_testing ();
