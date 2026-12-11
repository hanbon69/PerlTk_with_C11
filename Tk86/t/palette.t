use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Tk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $frame = $mw->Frame ( -width => 20, -height => 20 );
$frame->pack;
$mw->update;

Tk86::Tk->setPalette ('lightblue');
my $new_frame  = $mw->Frame ( -width => 10, -height => 10 );
my $background = lc( $new_frame->cget ('-background') );
ok (
    $background eq 'lightblue' || $background eq '#add8e6',
    'setPalette updates the default background for new widgets'
);

my $darkened = Tk86::Tk->darken ( '#808080', 50 );
like ( $darkened, qr/^#[0-9a-fA-F]{6}\z/, 'darken returns a hex color' );

Tk86::Tk->setPalette (
    background => '#ddeeff',
    foreground => '#112233',
);
my $hash_frame = $mw->Frame ( -width => 10, -height => 10 );
like ( lc( $hash_frame->cget ('-background') ), qr/^#ddeeff\z/, 'setPalette accepts option pairs' );

Tk86::Tk->setPalette ( { background => '#f0e0d0' } );
my $hashref_frame = $mw->Frame ( -width => 10, -height => 10 );
like ( lc( $hashref_frame->cget ('-background') ),
    qr/^#f0e0d0\z/, 'setPalette accepts a hash reference' );

Tk86::Tk->bisque;
pass ('bisque resets the palette without error');

$mw->destroy;
done_testing ();
