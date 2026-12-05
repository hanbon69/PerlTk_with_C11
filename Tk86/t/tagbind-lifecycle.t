use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk::Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk::Tk86::MainWindow->new;

my $canvas          = $mw->Canvas;
my $canvas_hits     = 0;
my $canvas_callback = sub { $canvas_hits++ };
$canvas->tagBind ( 'marked', '<Button-1>', $canvas_callback );
is ( callback_count (), 1, 'Canvas tagBind registers a callback' );
is ( $canvas->tagBind ( 'marked', '<Button-1>' ),
    $canvas_callback, 'Canvas tagBind returns the original callback' );
$canvas->tagBind ( 'marked', '<Button-1>', sub { $canvas_hits += 10 } );
is ( callback_count (), 1, 'Canvas tagBind replaces its callback' );
$canvas->destroy;
is ( callback_count (), 0, 'Canvas destroy releases tag callbacks' );

my $text          = $mw->Text;
my $text_hits     = 0;
my $text_callback = sub { $text_hits++ };
$text->tagBind ( 'marked', '<Button-1>', $text_callback );
is ( callback_count (), 1, 'Text tagBind registers a callback' );
is ( $text->tagBind ( 'marked', '<Button-1>' ),
    $text_callback, 'Text tagBind returns the original callback' );
$text->destroy;
is ( callback_count (), 0, 'Text destroy releases tag callbacks' );

my $button     = $mw->Button->pack;
my $array_hits = 0;
$button->bind ( '<<ArrayCallback>>', [ sub { $array_hits++ }, 'ignored' ] );
is ( callback_count (),                          1, 'array bind registers its code callback' );
is ( ref( $button->bind ('<<ArrayCallback>>') ), 'ARRAY', 'array bind is tracked for query' );
Tk::Tk86::invoke ( 'wm', 'deiconify', '.' );
$mw->update;
$button->eventGenerate ('<<ArrayCallback>>');
$mw->update;
is ( $array_hits, 1, 'array bind invokes its code callback' );
$button->destroy;
is               ( callback_count (), 0, 'array bind callback is released on destroy' );
Tk::Tk86::invoke ( 'event', 'delete', '<<ArrayCallback>>' );

$mw->destroy;
done_testing;
