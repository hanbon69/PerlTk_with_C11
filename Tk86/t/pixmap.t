use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $xpm = <<'END';
/* XPM */
static char * test_xpm[] = {
"2 2 3 1",
"  c #000000",
". c #FFFFFF",
"X c #FF0000",
" .",
"X "};
END

my $mw     = Tk::Tk86::MainWindow->new;
my $pixmap = $mw->Pixmap ( -data => $xpm );
isa_ok ( $pixmap, 'Tk::Tk86::Pixmap' );
isa_ok ( $pixmap, 'Tk::Tk86::Photo' );
is     ( $pixmap->width,  2, 'pixmap width' );
is     ( $pixmap->height, 2, 'pixmap height' );

my $alias = $mw->TixPixmap ( -data => $xpm );
isa_ok ( $alias, 'Tk::Tk86::Pixmap' );

my $error = eval { $mw->Pixmap ( -file => '/definitely/missing/tk86.xpm' ); 1 };
ok   ( !$error, 'missing pixmap is rejected' );
like ( $@, qr{can't open|Cannot open|couldn't read}, 'missing pixmap error' );

$mw->destroy;
done_testing ();
