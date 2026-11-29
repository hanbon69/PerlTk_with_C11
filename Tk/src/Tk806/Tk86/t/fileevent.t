use v5.44;
use utf8;
use Test::More;
use Fcntl  qw(F_GETFL F_SETFL O_NONBLOCK);
use Socket qw(AF_UNIX SOCK_STREAM sockaddr_un);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Tk86FileTarget;
    sub new ($class)          { return bless { hits => 0 }, $class }
    sub hit ( $self, $value ) { $self->{hits}++; $self->{last} = $value; return }
}

sub nonblocking ($fh) {
    my $flags = fcntl( $fh, F_GETFL, 0 );
    fcntl( $fh, F_SETFL, $flags | O_NONBLOCK );
    return;
}

sub pump ($mw) {
    return $mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
}

sub pump_nowait ($mw) {
    return $mw->doOneEvent ( Tk::Tk86::FILE_EVENTS | Tk::Tk86::DONT_WAIT );
}

my $mw = Tk::Tk86::MainWindow->new;
is ( Tk::Tk86::FILE_EVENTS, 8, 'Tcl file event flag' );
is ( Tk::Tk86::DONT_WAIT,   2, 'Tcl nonblocking event flag' );

pipe( my $reader, my $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);

my $readCount = 0;
my $readData  = '';
my $readable  = sub {
    $readCount++;
    sysread( $reader, $readData, 1024 );
    return;
};
is ( $mw->fileevent ( $reader, 'readable', $readable ), '', 'readable fileevent registered' );
is ( $mw->fileevent ( $reader, 'readable' ), $readable, 'fileevent query returns callback' );
syswrite( $writer, "hello" );
pump ($mw);
is ( $readCount, 1,       'readable callback invoked' );
is ( $readData,  'hello', 'callback can read the Perl filehandle' );

my $replacementCount = 0;
my $replacement      = sub { $replacementCount++; return };
$mw->fileevent ( $reader, 'readable', $replacement );
syswrite( $writer, "again" );
pump ($mw);
is ( $readCount,        1, 'replaced callback no longer runs' );
is ( $replacementCount, 1, 'replacement callback runs' );

$mw->fileevent ( $reader, 'readable', '' );
is ( $mw->fileevent ( $reader, 'readable' ), '', 'empty callback cancels fileevent' );
syswrite( $writer, "ignored" );
pump_nowait ($mw);
is ( $replacementCount, 1, 'cancelled callback does not run' );

my $writableCount = 0;
$mw->fileevent ( $writer, 'writable', sub { $writableCount++ } );
pump ($mw);
cmp_ok ( $writableCount, '>', 0, 'writable callback invoked' );
$mw->fileeventCancel ( $writer, 'writable' );
is ( $mw->fileevent ( $writer, 'writable' ), '', 'writable fileevent cancelled' );

my $exception = sub { };
$mw->fileevent ( $reader, 'exception', $exception );
is ( $mw->fileevent ( $reader, 'exception' ), $exception, 'exception fileevent query' );
my $info = $mw->fileeventInfo ($reader);
ok ( exists $info->{exception}, 'fileeventInfo reports active mode' );
$mw->fileeventCancel ($reader);
is ( $mw->fileevent ( $reader, 'exception' ), '', 'fileeventCancel removes all modes' );

my $target = Tk86FileTarget->new;
$mw->fileevent ( $reader, 'readable', [ $target, 'hit', 'array-callback' ] );
syswrite( $writer, "target" );
pump ($mw);
is ( $target->{hits}, 1,                'array callback invokes object method' );
is ( $target->{last}, 'array-callback', 'array callback receives arguments' );
$mw->fileeventCancel ($reader);

my $socketPath = "/tmp/opencode/tk86-fileevent-$$.sock";
socket( my $listener, AF_UNIX, SOCK_STREAM, 0 ) or die "socket: $!";
bind( $listener, sockaddr_un ($socketPath) )    or die "bind: $!";
listen( $listener, 1 )                          or die "listen: $!";
socket( my $socket1, AF_UNIX, SOCK_STREAM, 0 )  or die "socket: $!";
connect( $socket1, sockaddr_un ($socketPath) )  or die "connect: $!";
accept( my $socket2, $listener )                or die "accept: $!";
close($listener);
unlink($socketPath);
nonblocking ($socket1);
nonblocking ($socket2);
my ( $socketRead, $socketWrite ) = ( 0, 0 );
$mw->fileevent (
    $socket1,
    'readable',
    sub {
        $socketRead++;
        $mw->fileeventCancel ( $socket1, 'readable' );
    }
);
$mw->fileevent (
    $socket1,
    'writable',
    sub {
        $socketWrite++;
        $mw->fileeventCancel ( $socket1, 'writable' );
    }
);
pump ($mw);
cmp_ok ( $socketWrite, '>', 0, 'combined handler dispatches writable' );
syswrite( $socket2, "x" );
pump ($mw);
is ( $socketRead, 1, 'combined handler still dispatches readable' );

Tk::Tk86::eval ('proc ::bgerror {message} {set ::perlBgError $message}');
$mw->fileevent ( $reader, 'readable', sub { die "file boom\n" } );
syswrite( $writer, "bad" );
pump ($mw);
$mw->updateIdletasks;
is   ( $mw->fileevent ( $reader, 'readable' ), '', 'failed file callback is removed' );
like ( Tk::Tk86::eval ('set ::perlBgError'), qr/file boom/, 'file callback error reaches bgerror' );

my $reentrantReplacementHits = 0;
my $reentrantReplacement     = sub { $reentrantReplacementHits++; return };
$mw->fileevent (
    $reader,
    'readable',
    sub {
        $mw->fileevent ( $reader, 'readable', $reentrantReplacement );
        die "replacement boom\n";
    }
);
syswrite( $writer, "replace-error" );
pump ($mw);
$mw->updateIdletasks;
is ( $mw->fileevent ( $reader, 'readable' ),
    $reentrantReplacement, 'failing callback preserves its reentrant replacement' );
syswrite( $writer, "replacement-data" );
for ( 1 .. 3 ) {
    pump_nowait ($mw);
    last if $reentrantReplacementHits;
}
is ( $reentrantReplacementHits, 1, 'reentrant replacement remains callable' );
$mw->fileeventCancel ($reader);

my $fdCount = 0;
$mw->fileevent ( fileno($reader), 'readable', sub { $fdCount++ } );
syswrite( $writer, "fd" );
for ( 1 .. 5 ) {
    pump_nowait ($mw);
    last if $fdCount;
}
is ( $fdCount, 1, 'numeric file descriptor API works' );
$mw->fileeventCancel ($reader);

$mw->fileevent ( $reader, 'readable', sub { } );
$mw->destroy;
my $mw2 = Tk::Tk86::MainWindow->new;
is ( $mw2->fileevent ( $reader, 'readable' ), '', 'new interpreter has no stale fileevent' );
$mw2->destroy;

close($reader);
close($writer);
close($socket1);
close($socket2);
done_testing;
