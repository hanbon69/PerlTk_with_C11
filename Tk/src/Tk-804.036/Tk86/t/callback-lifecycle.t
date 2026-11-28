use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk::Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk::Tk86::MainWindow->new;
for ( 1 .. 3 ) {
    is ( Tk::Tk86::call ( sub { return 'ok' } ), 'ok', 'temporary call completes' );
}
is ( callback_count (), 0, 'call removes temporary callbacks' );

my $ok = eval {
    Tk::Tk86::call ( sub { die "call boom\n" } );
    1;
};
ok ( !$ok, 'call propagates callback exception' );
is ( callback_count (), 0, 'failed call removes temporary callback' );
$mw->destroy;

$mw = Tk::Tk86::MainWindow->new;
my $fired = 0;
Tk::Tk86::after ( 1, sub { $fired++ } );
$mw->update;
is ( $fired,            1, 'one-shot after fires' );
is ( callback_count (), 0, 'fired after removes callback' );

my $cancelled = Tk::Tk86::after ( 60000, sub { } );
Tk::Tk86::afterCancel ($cancelled);
is ( Tk::Tk86::afterInfo ($cancelled), '', 'cancelled after is removed' );
is ( callback_count (),                0,  'cancelled after removes callback' );
$mw->destroy;

$mw = Tk::Tk86::MainWindow->new;
my $button = $mw->Button ( -command => sub { } )->pack;
is ( callback_count (), 1, 'widget option callback registered' );
$button->configure ( -command => sub { } );
is ( callback_count (), 1, 'configure replaces option callback' );
$button->bind ( '<Button-1>', sub { } );
$button->bind ( '<Button-1>', sub { } );
is ( callback_count (), 2, 'bind replaces previous callback' );
$button->destroy;
is ( callback_count (), 0, 'widget destroy removes callbacks' );
$mw->destroy;

$mw     = Tk::Tk86::MainWindow->new;
$button = $mw->Button ( -command => sub { $mw->destroy } )->pack;
my $survived = eval { $button->invoke; 1 };
ok ( $survived, 'main window may be destroyed inside callback' );
is ( $button->Exists, 0, 'widget is destroyed after callback' );
$ok = eval { Tk::Tk86::eval ('info patchlevel'); 1 };
ok   ( !$ok, 'interpreter is removed after outer Tcl evaluation' );
like ( $@, qr/interpreter is not initialized/, 'deferred destroy completes safely' );

$mw = Tk::Tk86::MainWindow->new;
Tk::Tk86::after ( 1, sub { $mw->destroy } );
$survived = eval { $mw->mainLoop; 1 };
ok ( $survived, 'main window may be destroyed inside event loop' );
is ( $mw->Exists, 0, 'main loop exits after window destruction' );

done_testing;
