use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk86::MainWindow->new;
for ( 1 .. 3 ) {
    is ( Tk86::call ( sub { return 'ok' } ), 'ok', 'temporary call completes' );
}
is ( callback_count (), 0, 'call removes temporary callbacks' );

my $ok = eval {
    Tk86::call ( sub { die "call boom\n" } );
    1;
};
ok ( !$ok, 'call propagates callback exception' );
is ( callback_count (), 0, 'failed call removes temporary callback' );
$mw->destroy;

$mw = Tk86::MainWindow->new;
my $fired = 0;
Tk86::after ( 1, sub { $fired++ } );
$mw->update;
is ( $fired,            1, 'one-shot after fires' );
is ( callback_count (), 0, 'fired after removes callback' );

my $cancelled = Tk86::after ( 60000, sub { } );
Tk86::afterCancel ($cancelled);
is ( Tk86::afterInfo ($cancelled), '', 'cancelled after is removed' );
is ( callback_count (),            0,  'cancelled after removes callback' );
$mw->destroy;

$mw = Tk86::MainWindow->new;
my ( $oldCommand, $newCommand ) = ( 0, 0 );
my $button = $mw->Button ( -command => sub { $oldCommand++ } )->pack;
is ( callback_count (), 1, 'widget option callback registered' );
$ok = eval {
    $button->configure ( -bogus => 1, -command => sub { $newCommand++ } );
    1;
};
ok ( !$ok, 'failed configure reports an error' );
is ( callback_count (), 1, 'failed configure removes only the new callback' );
$button->invoke;
is ( $oldCommand, 1, 'failed configure keeps the previous command' );
is ( $newCommand, 0, 'failed configure does not install the new command' );
$button->configure ( -command => sub { $newCommand++ } );
is ( callback_count (), 1, 'configure replaces option callback' );

my $oldBind = 0;
$mw->update;
Tk86::invoke ( 'event', 'add', '<<PerlBindTest>>', '<Control-Key-p>' );
$button->bind ( '<<PerlBindTest>>', sub { $oldBind++ } );
$ok = eval {
    $button->bind ( '<<PerlBindTest', sub { } );
    1;
};
ok ( !$ok, 'failed bind reports an error' );
is ( callback_count (), 2, 'failed bind removes only the new callback' );
$button->eventGenerate ('<<PerlBindTest>>');
is ( $oldBind, 1, 'failed bind keeps the previous binding' );
$button->bind ( '<<PerlBindTest>>', sub { } );
is           ( callback_count (), 2, 'bind replaces previous callback' );
Tk86::invoke ( 'event', 'delete', '<<PerlBindTest>>' );
$button->destroy;
is ( callback_count (), 0, 'widget destroy removes callbacks' );

my $destroyed     = 0;
my $destroyButton = $mw->Button;
$destroyButton->bind ( '<Destroy>', sub { $destroyed++ } );
$destroyButton->destroy;
is ( $destroyed,        1, 'Destroy binding runs before callback cleanup' );
is ( callback_count (), 0, 'Destroy binding is removed after execution' );

my $mainDestroyed = 0;
$mw->bind ( '<Destroy>', sub { $mainDestroyed++ } );
$mw->destroy;
is ( $mainDestroyed, 1, 'MainWindow Destroy binding runs' );

$mw     = Tk86::MainWindow->new;
$button = $mw->Button ( -command => sub { $mw->destroy } )->pack;
my $survived = eval { $button->invoke; 1 };
ok ( $survived, 'main window may be destroyed inside callback' );
is ( $button->Exists, 0, 'widget is destroyed after callback' );
$ok = eval { Tk86::eval ('info patchlevel'); 1 };
ok   ( !$ok, 'interpreter is removed after outer Tcl evaluation' );
like ( $@, qr/interpreter is not initialized/, 'deferred destroy completes safely' );

$mw = Tk86::MainWindow->new;
Tk86::after ( 1, sub { $mw->destroy } );
$survived = eval { $mw->mainLoop; 1 };
ok ( $survived, 'main window may be destroyed inside event loop' );
is ( $mw->Exists, 0, 'main loop exits after window destruction' );

$mw = Tk86::MainWindow->new;
my $external_button = $mw->Button->pack;
my $external_hits   = 0;
$external_button->bind ( '<<ExternalBind>>', sub { $external_hits++ }, );
is ( callback_count (), 1, 'widget bind registers a callback before external replacement' );
Tk86::invoke ( 'bind', $external_button->PathName, '<<ExternalBind>>', 'set ::externalBind 1' );
my $external_query = $external_button->bind ('<<ExternalBind>>');
isa_ok ( $external_query, 'Tk86::Callback', 'bind query wraps the external Tcl script' );
is (
    $external_query->as_string,
    'set ::externalBind 1',
    'bind query reports the external Tcl script'
);
is ( callback_count (), 0, 'external bind replacement releases the stale callback command' );
$external_button->bind ( '<<ExternalBind>>', sub { $external_hits++ }, );
is           ( callback_count (), 1, 'widget bind re-registers after external replacement' );
Tk86::invoke ( 'bind', $external_button->PathName, '<<ExternalBind>>', '' );
is           ( $external_button->bind ('<<ExternalBind>>'),
    undef, 'bind query reports an external clear as undef' );
is ( callback_count (), 0, 'external bind clear releases the stale callback command' );

$external_button->bind ( '<<ExternalBind>>', sub { $external_hits++ }, );
Tk86::invoke ( 'bind', $external_button->PathName, '<<ExternalBind>>', 'set ::externalBind 2' );
$external_button->bind ( '<<ExternalBind>>', sub { $external_hits++ }, );
is ( callback_count (), 1, 'new bind replaces a stale external-replaced callback without leaking' );
Tk86::invoke ( 'bind', $external_button->PathName, '<<ExternalBind>>', '' );
$external_button->bind ( '<<ExternalBind>>', sub { } );
is ( callback_count (), 1, 'bind after external clear owns one callback' );
$external_button->unbind ('<<ExternalBind>>');
is ( callback_count (), 0, 'unbind releases the active callback' );

my $external_canvas = $mw->Canvas;
my $canvas_hits     = 0;
$external_canvas->tagBind ( 'marked', '<Button-1>', sub { $canvas_hits++ } );
is ( callback_count (), 1, 'Canvas tagBind registers a callback' );
Tk86::invoke ( $external_canvas->PathName,
    'bind', 'marked', '<Button-1>', 'set ::externalCanvasBind 1' );
is (
    $external_canvas->tagBind ( 'marked', '<Button-1>' ),
    'set ::externalCanvasBind 1',
    'Canvas tagBind query reports the external script'
);
is ( callback_count (), 0, 'external Canvas tagBind replacement releases the stale callback' );

my $external_text = $mw->Text;
my $text_hits     = 0;
$external_text->tagBind ( 'marked', '<Button-1>', sub { $text_hits++ } );
is ( callback_count (), 1, 'Text tagBind registers a callback' );
Tk86::invoke ( $external_text->PathName, 'tag', 'bind', 'marked',
    '<Button-1>', 'set ::externalTextBind 1' );
is (
    $external_text->tagBind ( 'marked', '<Button-1>' ),
    'set ::externalTextBind 1',
    'Text tagBind query reports the external script'
);
is ( callback_count (), 0, 'external Text tagBind replacement releases the stale callback' );
$mw->destroy;

done_testing;
