use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $frame = $mw->Frame;
my $photo = $frame->Photo ( -width => 4, -height => 3, -name => 'generationPhoto' );
my $font  = $mw->Font     ( -family => 'Courier', -size => 10 );
is ( $photo->width,  4, 'photo width' );
is ( $photo->height, 3, 'photo height' );
ok ( defined $font->Name, 'font has a name' );
is ( $font->cget ('-size'), 10, 'font size' );

my $photo_name = $photo->Name;
my $font_name  = $font->Name;
$mw->destroy;

$mw = Tk::Tk86::MainWindow->new;
my $new_photo = $mw->Photo ( -width => 7, -height => 5, -name => $photo_name );
my $new_font  = $mw->Font  ( -family => 'Courier', -size => 12 );
is ( $new_photo->width, 7, 'new generation photo is usable' );

my $old_photo_ok = eval { $photo->width; 1 };
ok   ( !$old_photo_ok, 'old generation image access fails' );
like ( $@, qr/previous Tk86 backend generation/, 'old image reports a generation error' );

my $old_font_ok = eval { $font->cget ('-size'); 1 };
ok   ( !$old_font_ok, 'old generation font access fails' );
like ( $@, qr/previous Tk86 backend generation/, 'old font reports a generation error' );

$photo->delete;
is ( $new_photo->width, 7, 'old image delete does not remove the new image' );
$font->delete;
ok ( defined $new_font->cget ('-size'), 'old font delete does not remove the new font' );

Tk::Tk86::invoke ( 'image', 'delete', $new_photo->Name );
my $gone_ok = eval { $new_photo->width; 1 };
ok   ( !$gone_ok, 'externally deleted image cannot be used' );
like ( $@, qr/no longer exists/, 'externally deleted image reports a missing error' );
$new_photo->delete;
pass 'deleting an externally removed image is idempotent';

Tk::Tk86::invoke ( 'font', 'delete', $new_font->Name );
my $font_gone = eval { $new_font->cget ('-size'); 1 };
ok ( !$font_gone, 'externally deleted font cannot be used' );
$new_font->delete;
pass 'deleting an externally removed font is idempotent';

$mw->destroy;
done_testing;
