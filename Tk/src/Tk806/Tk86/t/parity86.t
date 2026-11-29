use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk::Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk::Tk86::MainWindow->new;

my $top = $mw->Toplevel ( -title => 'Tk86 child', -geometry => '320x240+0+0' );
isa_ok ( $top, 'Tk::Tk86::Toplevel' );
is     ( $top->PathName, '.toplevel',  'Toplevel receives a Tk-style path' );
is     ( $top->title,    'Tk86 child', 'Toplevel title option' );
$top->update;
like ( $top->geometry, qr/^320x240/, 'Toplevel geometry option' );
my $childLabel = $top->Label ( -text => 'child' )->pack;
ok ( $childLabel->Exists, 'Toplevel owns child widgets' );

my $protocolHits     = 0;
my $protocolCallback = sub { $protocolHits++ };
$top->protocol ( 'WM_DELETE_WINDOW', $protocolCallback );
is ( ref( $top->protocol ('WM_DELETE_WINDOW') ), 'CODE', 'Toplevel protocol returns its callback' );
$top->protocol ('WM_DELETE_WINDOW')-> ();
is ( $protocolHits, 1, 'Toplevel protocol callback is callable' );
$top->destroy;
ok ( !$top->Exists, 'Toplevel destroy removes the window' );
is ( callback_count (), 0, 'Toplevel destroy releases its protocol callback' );

my $menu              = $mw->Menu;
my $menuHits          = 0;
my $firstMenuCallback = sub { $menuHits += 1 };
my $firstIndex        = $menu->command ( -label => 'First', -command => $firstMenuCallback );
like ( $firstIndex, qr/^\d+\z/, 'Menu add returns a numeric entry index' );
is ( $menu->entrycget ( $firstIndex, '-command' ),
    $firstMenuCallback, 'Menu entrycget returns the original callback' );
$menu->invoke ($firstIndex);
is ( $menuHits, 1, 'Menu invoke calls its Perl command' );

my $replacementHits     = 0;
my $replacementCallback = sub { $replacementHits++ };
$menu->entryconfigure ( $firstIndex, '-command', $replacementCallback );
$menu->invoke         ($firstIndex);
is ( $replacementHits, 1, 'Menu entryconfigure replaces the callback' );
is ( $menuHits,        1, 'replaced Menu callback is not called' );

my $insertHits     = 0;
my $insertCallback = sub { $insertHits++ };
$menu->insert ( $firstIndex, 'command', -label => 'Inserted', -command => $insertCallback );
$menu->invoke ($firstIndex);
is ( $insertHits, 1, 'Menu insert callback is callable' );
is ( $menu->entrycget ( $firstIndex + 1, '-command' ),
    $replacementCallback, 'Menu insert shifts tracked callbacks' );
$menu->delete ($firstIndex);
is ( $menu->entrycget ( $firstIndex, '-command' ),
    $replacementCallback, 'Menu delete shifts tracked callbacks back' );
$menu->destroy;
is ( callback_count (), 0, 'Menu destroy releases entry callbacks' );

my $bitmapData = <<'XBM';
#define im_width 2
#define im_height 2
static char im_bits[] = {
  0x01, 0x02
};
XBM
my $bitmap = $mw->Bitmap ( -data => $bitmapData );
isa_ok ( $bitmap, 'Tk::Tk86::Image' );
isa_ok ( $bitmap, 'Tk::Tk86::Bitmap' );
is     ( $bitmap->type,   'bitmap', 'Bitmap image type' );
is     ( $bitmap->width,  2,        'Bitmap XBM width' );
is     ( $bitmap->height, 2,        'Bitmap XBM height' );
my $bitmapButton = $mw->Button ( -image => $bitmap );
is ( $bitmapButton->cget ('-image'), $bitmap->Name, 'Bitmap is accepted as a widget image' );
ok ( scalar grep { $_ eq $bitmap->Name } $mw->imageNames, 'imageNames lists Bitmap' );
$bitmap->delete;
ok ( !scalar( grep { $_ eq $bitmap->Name } $mw->imageNames ), 'Bitmap delete removes the image' );

my $canvas    = $mw->Canvas         ( -width => 200, -height => 100 )->pack;
my $lowerItem = $canvas->createLine ( 0, 0, 50, 50 );
my $upperItem = $canvas->createLine ( 0, 0, 50, 50 );
$canvas->raise ($upperItem);
$canvas->lower ($upperItem);
is ( $canvas->type ($upperItem), 'line', 'Canvas raise and lower preserve item type' );
$canvas->scanMark ( 1, 1 );
$canvas->scanDrag ( 2, 2 );
my $selectText = $canvas->createText ( 20, 20, -text => 'select me' );
$canvas->selectFrom ( $selectText, 0 );
$canvas->selectTo   ( $selectText, 3 );
$canvas->selectClear;
pass ('Canvas scan and select submethods dispatch correctly');

$mw->destroy;
done_testing;
