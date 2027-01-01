use v5.44;
use Test::More;
use File::Temp   qw(tempfile);
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86            ();
use Tk86::Image     ();
use Tk86::Photo     ();
use Tk86::Bitmap    ();
use Tk86::Pixmap    ();
use Tk86::TixPixmap ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage111' );

# 1. Image base names/types contexts and subclass metadata.
{
    my @names = Tk86::Image->names;
    ok ( scalar(@names) >= 1, 'Image names list non-empty' );
    my $names_ref = scalar Tk86::Image->names;
    is        ( ref($names_ref), 'ARRAY', 'Image names scalar arrayref' );
    is_deeply ( $names_ref, \@names, 'Image names list and scalar agree' );

    my @types = Tk86::Image->types;
    ok ( ( grep { $_ eq 'Photo' } @types ),  'Image types list includes Photo' );
    ok ( ( grep { $_ eq 'Bitmap' } @types ), 'Image types list includes Bitmap' );
    my $types_ref = scalar Tk86::Image->types;
    is        ( ref($types_ref), 'ARRAY', 'Image types scalar arrayref' );
    is_deeply ( $types_ref, \@types, 'Image types list and scalar agree' );

    is ( Tk86::Photo->Tk_image,     'photo',  'Photo class Tk_image' );
    is ( Tk86::Bitmap->Tk_image,    'bitmap', 'Bitmap class Tk_image' );
    is ( Tk86::Pixmap->Tk_image,    'pixmap', 'Pixmap class Tk_image' );
    is ( Tk86::TixPixmap->Tk_image, 'pixmap', 'TixPixmap class Tk_image' );
}

# 2. Image base constructor, query, configure, delete, and lifetime contracts.
{
    my $photo = $mw->Photo ( -name => 'stage111_named', -width => 2, -height => 3 );
    isa_ok ( $photo, 'Tk86::Photo', 'Photo constructor' );
    is     ( $photo->Name,            'stage111_named', 'Image Name method' );
    is     ( $photo->type,            'photo',          'Photo type method' );
    is     ( $photo->Tk_image,        'photo',          'Photo object Tk_image' );
    is     ( $photo->width,           2,                'Photo width method' );
    is     ( $photo->height,          3,                'Photo height method' );
    is     ( $photo->inuse,           0,                'Photo inuse false' );
    is     ( $photo->image ('width'), 2,                'Image image method delegates width' );
    is     ( $photo->image ('type'),  'photo',          'Image image method delegates type' );

    is ( scalar $photo->configure ( -width => 4 ), '', 'Image configure scalar setter empty' );
    my @configure_empty = $photo->configure ( -height => 5 );
    is ( scalar(@configure_empty), 0, 'Image configure list setter empty' );
    is ( $photo->width,            4, 'Image configure updates width' );
    is ( $photo->height,           5, 'Image configure updates height' );
    is ( $photo->cget ('-width'),  4, 'Image cget reads width option' );
    my $row = scalar $photo->cget ('-nonexistent') || '';
    like ( $row, qr/unknown option|unknown/i, 'Image cget unknown option diagnostic' );

    my $name = $photo->Name;
    is   ( $photo->delete, undef, 'Image delete returns undef' );
    ok   ( !( grep { $_ eq $name } Tk86::Image->names ), 'Image delete removes image name' );
    is   ( $photo->delete,  undef, 'Image delete is idempotent' );
    is   ( $photo->destroy, undef, 'Image destroy after delete returns undef' );
    ok   ( !eval { $photo->width; 1 }, 'Image width after delete dies' );
    like ( $@, qr/destroyed|no longer exists/, 'Image deleted width error' );
    ok   ( !eval { $photo->configure; 1 }, 'Image configure after delete dies' );

    my $bitmap = $mw->Bitmap ( -foreground => 'red' );
    isa_ok ( $bitmap, 'Tk86::Bitmap', 'Bitmap constructor' );
    is     ( $bitmap->type,                 'bitmap', 'Bitmap type method' );
    is     ( $bitmap->cget ('-foreground'), 'red',    'Bitmap foreground cget' );
    is     ( scalar $bitmap->configure ( -foreground => 'blue' ),
        '', 'Bitmap configure scalar setter empty' );
    is ( $bitmap->cget ('-foreground'), 'blue', 'Bitmap configure updates foreground' );
    $bitmap->delete;

    my $pixmap = $mw->Pixmap;
    isa_ok ( $pixmap, 'Tk86::Pixmap', 'Pixmap constructor' );
    isa_ok ( $pixmap, 'Tk86::Photo',  'Pixmap is Photo-based' );
    is     ( $pixmap->type,     'pixmap', 'Pixmap type method' );
    is     ( $pixmap->Tk_image, 'pixmap', 'Pixmap object Tk_image' );
    is     ( $pixmap->width,    0,        'Pixmap default width' );
    is     ( $pixmap->height,   0,        'Pixmap default height' );
    $pixmap->delete;
}

# 3. Image new_existing discovery, wrapper class selection, and caching.
{
    Tk86::invoke ( 'image', 'create', 'photo', 'stage111_raw_photo', '-width', 2, '-height', 2 );
    Tk86::invoke ( 'image', 'create', 'bitmap', 'stage111_raw_bitmap' );
    ok (
        !defined Tk86::Image->new_existing ( $mw, undef ),
        'new_existing undef name returns undef'
    );
    ok ( !defined Tk86::Image->new_existing ( $mw, '' ), 'new_existing empty name returns undef' );
    ok ( !defined Tk86::Image->new_existing ( $mw, 'stage111_missing_image' ),
        'new_existing missing image returns undef' );

    my $raw_photo = Tk86::Image->new_existing ( $mw, 'stage111_raw_photo' );
    isa_ok ( $raw_photo, 'Tk86::Photo', 'new_existing photo wrapper' );
    is     ( $raw_photo->Name,  'stage111_raw_photo', 'new_existing photo name' );
    is     ( $raw_photo->width, 2,                    'new_existing photo width' );
    my $raw_photo_again = Tk86::Image->new_existing ( $mw, 'stage111_raw_photo' );
    is (
        refaddr ($raw_photo_again),
        refaddr ($raw_photo),
        'new_existing reuses live wrapper object'
    );

    my $raw_bitmap = Tk86::Image->new_existing ( $mw, 'stage111_raw_bitmap' );
    isa_ok ( $raw_bitmap, 'Tk86::Bitmap', 'new_existing bitmap wrapper' );
    is     ( $raw_bitmap->type, 'bitmap', 'new_existing bitmap type' );

    my $xpm = <<'END';
/* XPM */
static char * stage111_cache[] = {
"1 1 1 1",
"a c red",
"a"};
END
    my $pixmap       = $mw->Pixmap ( -data => $xpm );
    my $pixmap_again = Tk86::Image->new_existing ( $mw, $pixmap->Name );
    is (
        refaddr ($pixmap_again),
        refaddr ($pixmap),
        'new_existing returns cached Pixmap wrapper for photo-backed pixmap'
    );

    $raw_photo->delete;
    $raw_bitmap->delete;
    $pixmap->delete;
    ok (
        !( grep { $_ eq 'stage111_raw_photo' } Tk86::Image->names ),
        'new_existing wrapper delete removes raw Tcl image'
    );
}

# 4. Photo formats, pixel, data, copy, transparency, and mutation contracts.
{
    my $photo   = $mw->Photo;
    my @formats = $photo->formats;
    ok ( scalar(@formats) >= 4,              'Photo formats list non-empty' );
    ok ( ( grep { $_ eq 'JPEG' } @formats ), 'Photo formats includes JPEG' );
    ok ( ( grep { $_ eq 'PNG' } @formats ),  'Photo formats includes PNG' );
    ok ( ( grep { $_ eq 'GIF' } @formats ),  'Photo formats includes GIF' );
    ok ( ( grep { $_ eq 'PPM' } @formats ),  'Photo formats includes PPM' );
    my $formats_ref = scalar $photo->formats;
    is        ( ref($formats_ref), 'ARRAY', 'Photo formats scalar arrayref' );
    is_deeply ( $formats_ref, \@formats, 'Photo formats list and scalar agree' );

    my $ppm = "P6\n2 1\n255\n" . pack( 'C*', 255, 0, 0, 0, 255, 0 );
    is ( $photo->put ( Tk86::binary ($ppm), -format => 'ppm' ), undef, 'Photo put returns undef' );
    is ( $photo->width,                                         2,     'Photo put updates width' );
    is ( $photo->height,                                        1,     'Photo put updates height' );
    my $pixel = scalar $photo->get ( 0, 0 );
    is        ( ref($pixel), 'ARRAY', 'Photo get scalar arrayref' );
    is_deeply ( $pixel, [ 255, 0, 0 ], 'Photo get first pixel' );
    is_deeply ( [ $photo->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Photo get list pixel' );
    is_deeply ( [ $photo->get ( 1, 0 ) ], [ 0, 255, 0 ], 'Photo get second pixel' );
    ok        ( !eval { $photo->get ( 5, 5 ); 1 }, 'Photo get out of range dies' );
    like      ( $@, qr/out of range/, 'Photo get out of range error' );

    my $data = $photo->data ( -format => 'ppm' );
    like ( $data, qr/\AP6\n2 1\n255\n/s, 'Photo data PPM payload' );
    my $plain_data = $photo->data;
    ok ( defined($plain_data) && length($plain_data), 'Photo data without format returns payload' );

    my $copy = $mw->Photo;
    is        ( $copy->copy ($photo), undef, 'Photo copy returns undef' );
    is        ( $copy->width,         2,     'Photo copy updates width' );
    is_deeply ( [ $copy->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Photo copy copies first pixel' );
    is_deeply ( [ $copy->get ( 1, 0 ) ], [ 0, 255, 0 ], 'Photo copy copies second pixel' );

    is ( $photo->transparency ( 'get', 0, 0 ),    0,     'Photo transparency default opaque' );
    is ( $photo->transparency ( 'set', 0, 0, 1 ), undef, 'Photo transparency set returns undef' );
    is ( $photo->transparency ( 'get', 0, 0 ),    1,     'Photo transparency set updates pixel' );
    is ( $photo->transparencySet ( 1, 0, 1 ),
        undef, 'Photo transparencySet submethod returns undef' );
    is ( $photo->transparencyGet ( 1, 0 ),    1, 'Photo transparencyGet submethod reads value' );
    is ( $photo->transparencySet ( 0, 0, 0 ), undef, 'Photo transparency clear returns undef' );
    is ( $photo->transparencyGet ( 0, 0 ),    0,     'Photo transparency clear updates pixel' );
    ok ( !eval { $photo->transparency; 1 }, 'Photo transparency without option dies' );

    is ( $photo->blank,    undef, 'Photo blank returns undef' );
    is ( $photo->redither, undef, 'Photo redither returns undef' );

    my ( $fh, $file ) = tempfile ( SUFFIX => '.ppm', UNLINK => 1 );
    close($fh);
    is ( $photo->write ( $file, -format => 'ppm' ), '', 'Photo PPM write returns empty string' );
    ok ( -s $file, 'Photo PPM write creates file' );
    my $loaded = $mw->Photo;
    is ( $loaded->read ( $file, -format => 'ppm' ), undef, 'Photo read returns undef' );
    is ( $loaded->width,                            2,     'Photo read loads width' );
    is ( $loaded->height,                           1,     'Photo read loads height' );

    my $from_data = $mw->Photo ( -data => Tk86::binary ($ppm), -format => 'ppm' );
    is        ( $from_data->width, 2, 'Photo data constructor loads width' );
    is_deeply ( [ $from_data->get ( 1, 0 ) ], [ 0, 255, 0 ], 'Photo data constructor loads pixel' );
    is        ( $from_data->read ( -data => Tk86::binary ($ppm), -format => 'ppm' ),
        undef, 'Photo read -data returns undef' );

    $photo->delete;
    $copy->delete;
    $loaded->delete;
    $from_data->delete;
}

# 5. Pixmap XPM key parsing, transparency, color parsing, and aliases.
{
    my $xpm = <<'END';
/* XPM */
static char * stage111_space[] = {
"2 1 2 1",
"  c red",
"X c None",
" X"};
END
    my $pixmap = $mw->Pixmap ( -data => $xpm );
    isa_ok    ( $pixmap, 'Tk86::Pixmap', 'Pixmap XPM constructor' );
    is        ( $pixmap->width,  2,        'Pixmap space-key width' );
    is        ( $pixmap->height, 1,        'Pixmap space-key height' );
    is        ( $pixmap->type,   'pixmap', 'Pixmap type reports pixmap' );
    is_deeply ( [ $pixmap->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Pixmap space key maps to red color' );
    is        ( $pixmap->transparency ( 'get', 0, 0 ), 0, 'Pixmap opaque pixel transparency' );
    is ( $pixmap->transparency ( 'get', 1, 0 ), 1, 'Pixmap None key maps to transparent pixel' );
    is_deeply (
        [ $pixmap->get ( 1, 0 ) ],
        [ 0, 0, 0 ],
        'Pixmap transparent pixel stores fallback black'
    );

    my $xpm_multi = <<'END';
/* XPM */
static char * stage111_multi[] = {
"3 1 4 2",
"aa c #f00",
"bb c rgb:0000/ffff/0000",
"cc c None",
"dd c #0000ff",
"aabbcc"};
END
    my $multi = $mw->Pixmap ( -data => $xpm_multi );
    is        ( $multi->width, 3, 'Pixmap multi-char key width' );
    is_deeply ( [ $multi->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Pixmap short hex color parses to red' );
    is_deeply ( [ $multi->get ( 1, 0 ) ], [ 0, 255, 0 ], 'Pixmap rgb: color parses to green' );
    is        ( $multi->transparency ( 'get', 2, 0 ),
        1, 'Pixmap multi-char None key maps to transparent pixel' );
    is ( $multi->transparency ( 'get', 0, 0 ), 0, 'Pixmap multi-char color key remains opaque' );

    my ( $fh, $file ) = tempfile ( SUFFIX => '.xpm', UNLINK => 1 );
    binmode( $fh, ':raw' );
    print {$fh} $xpm or die "write xpm: $!";
    close($fh)       or die "close xpm: $!";
    my $from_file = $mw->Pixmap ( -file => $file );
    is        ( $from_file->width, 2, 'Pixmap XPM file loads width' );
    is_deeply ( [ $from_file->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Pixmap XPM file loads color pixel' );

    my $alias = $mw->TixPixmap ( -data => $xpm );
    isa_ok ( $alias, 'Tk86::Pixmap', 'TixPixmap alias class' );
    is ( $alias->transparency ( 'get', 1, 0 ), 1, 'TixPixmap alias preserves None transparency' );

    ok (
        !eval { $mw->Pixmap ( -data => "/* XPM */\n" ); 1 },
        'Pixmap rejects XPM without quoted rows'
    );
    like ( $@, qr/invalid XPM data/, 'Pixmap malformed XPM data error' );
    ok (
        !eval {
            $mw->Pixmap (
                -data => qq{/* XPM */\nstatic char *t[] = {\n"x 1 1 1",\n"a c red",\n"a"};\n} );
            1;
        },
        'Pixmap rejects invalid XPM dimensions'
    );
    like ( $@, qr/invalid XPM dimensions/, 'Pixmap invalid dimensions error' );
    ok (
        !eval {
            $mw->Pixmap (
                -data => qq{/* XPM */\nstatic char *t[] = {\n"2 1 1 1",\n"a c red",\n"a"};\n} );
            1;
        },
        'Pixmap rejects short XPM pixel row'
    );
    like ( $@, qr/short XPM row 0/, 'Pixmap short row error' );
    ok ( !eval { $mw->Pixmap ( -data => "/* XPM */\nstatic char *t[] = {\n" ); 1 },
        'Pixmap rejects truncated XPM structure' );
    like ( $@, qr/invalid XPM/, 'Pixmap truncated XPM error' );

    my $ppm = Tk86::Pixmap::_xpm_to_ppm ($xpm);
    like ( $ppm, qr/\AP6\n2 1\n255\n/s, 'Pixmap _xpm_to_ppm still returns PPM data' );

    $pixmap->delete;
    $multi->delete;
    $from_file->delete;
    $alias->delete;
}

$mw->destroy;
done_testing ();
