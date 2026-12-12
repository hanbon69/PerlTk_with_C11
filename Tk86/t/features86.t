use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 8.6 features' );

my $canvas = $mw->Canvas         ( -width => 240, -height => 120 )->pack;
my $line   = $canvas->createLine ( 0, 0, 100, 100, -fill => 'red' );
my ( $x1, $y1 ) = Tk86::splitList ( $canvas->bbox ($line) );
my @before = Tk86::splitList ( $canvas->coords ($line) );
$canvas->moveto ( $line, $x1 + 10, $y1 + 20 );
my @after = Tk86::splitList ( $canvas->coords ($line) );
is ( $after[0] - $before[0], 10, 'Canvas moveto introduced in Tk 8.6' );
is ( $after[1] - $before[1], 20, 'Canvas moveto vertical displacement' );

my $moveLine = $canvas->createLine ( 0, 0, 100, 100 );
$canvas->imove ( $moveLine, 0, 50, 60 );
is_deeply (
    [ Tk86::splitList ( $canvas->coords ($moveLine) ) ],
    [ '50.0', '60.0', '100.0', '100.0' ],
    'Canvas imove point replacement'
);

my $textItem = $canvas->createText ( 20, 20, -text => 'abc', -angle => 45 );
is ( $canvas->itemCget ( $textItem, '-angle' ), '45.0', 'Canvas text -angle introduced in Tk 8.6' );
$canvas->rChars ( $textItem, 0, 1, 'Z' );
is ( $canvas->itemCget ( $textItem, '-text' ), 'Zc', 'Canvas rChars introduced in Tk 8.6' );

my $text = $mw->Text ( -width => 30, -height => 4 )->pack;
$text->configure ( -insertunfocussed => 'hollow' );
is ( $text->cget ('-insertunfocussed'), 'hollow', 'Text insertunfocussed introduced in Tk 8.6' );

my $button = $mw->Button ( -text => 'busy' )->pack;
$button->busyHold;
ok        ( $button->busyIsPresent, 'tk busy hold' );
is_deeply ( [ Tk86::busyCurrent () ], [ $button->PathName ], 'tk busy current' );
$button->busyForget;
ok ( !$button->busyIsPresent, 'tk busy forget' );

my $chooser = Tk86::fontChooser ( -font => 'TkDefaultFont' );
isa_ok ( $chooser, 'Tk86::FontChooser' );
is     ( $chooser->cget ('-font'), 'TkDefaultFont', 'tk fontchooser configure' );
my @chooser_config = $chooser->configure;
ok ( ( grep { /^-font\b/ } @chooser_config ), 'font chooser configure returns the option list' );
is ( $chooser->configure ('-font'), 'TkDefaultFont', 'font chooser configure queries one option' );
$chooser->hide;
$chooser->destroy;

$mw->wmAttributes ( -type => 'normal' );
is ( $mw->wmAttributes ('-type'), 'normal', 'wm attributes -type introduced in Tk 8.6' );

my $hits = 0;
Tk86::invoke ( 'event', 'add', '<<Perl86Test>>', '<Control-Key-p>' );
is ( Tk86::eval ('event info <<Perl86Test>>'), '<Control-Key-p>', 'virtual event registration' );
$button->bind          ( '<<Perl86Test>>', sub { $hits++ } );
$button->eventGenerate ('<<Perl86Test>>');
is           ( $hits, 1, 'Perl callback through virtual event' );
Tk86::invoke ( 'event', 'delete', '<<Perl86Test>>' );

my $timerFired = 0;
my $timer      = Tk86::after ( 1, sub { $timerFired++ } );
ok ( $timer, 'Tcl after timer registered' );
$mw->update;
is ( $timerFired, 1, 'Tcl after invokes Perl callback' );

my $cancelled = Tk86::after ( 60000, sub { } );
Tk86::afterCancel ($cancelled);
is                ( Tk86::afterInfo ($cancelled), '', 'Tcl after cancellation' );

my $ok = eval {
    Tk86::call ( sub { die "callback boom\n" }, 'arg' );
};
ok   ( !$ok, 'callback exception becomes Tcl error' );
like ( $@, qr/callback boom/, 'callback exception reaches Perl' );

my $oldCallback  = Tk86::callback ( sub { return 'old' } );
my $keptCallback = Tk86::callback ( sub { return 'kept' } );
Tk86::callbackDelete ($oldCallback);
my $newCallback = Tk86::callback ( sub { return 'new' } );
ok ( $newCallback ne $keptCallback, 'callback names remain unique after deletion' );
is ( Tk86::invoke ($newCallback), 'new', 'callback registered after deletion' );

$mw->destroy;
done_testing;
