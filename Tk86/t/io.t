use v5.44;
use utf8;
use Test::More;
use Fcntl               qw(F_GETFL F_SETFL O_NONBLOCK);
use Tk::Tk86::Event::IO qw(READABLE WRITABLE);
use Tk::Tk86::IO;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub nonblocking ($fh) {
    my $flags = fcntl( $fh, F_GETFL, 0 );
    fcntl( $fh, F_SETFL, $flags | O_NONBLOCK );
    return;
}

sub callback_count () {
    return Tk::Tk86::eval ('llength [info commands ::perlCallback*]');
}

is ( READABLE, 2, 'Tcl readable mask' );
is ( WRITABLE, 4, 'Tcl writable mask' );

my $mw = Tk::Tk86::MainWindow->new;

pipe( my $reader, my $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);
my $closeHits = 0;
$mw->fileevent ( $reader, 'readable', sub { $closeHits++ } );
my $wrapper = tied(*$reader);
isa_ok ( $wrapper, 'Tk::Tk86::Event::IO' );
my $eventFd = $wrapper->_tk86_fd;
syswrite( $writer, 'x' );
$mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
is ( $closeHits, 1, 'tied filehandle dispatches readable callback' );
ok ( close($reader),           'tied filehandle closes' );
ok ( !defined fileno($reader), 'closed tied filehandle has no descriptor' );
is ( Tk::Tk86::fileeventGet ( $eventFd, 0 ),
    undef, 'closing filehandle removes its native file event' );
is ( callback_count (), 0, 'closing filehandle releases callback command' );
$mw->doOneEvent ( Tk::Tk86::FILE_EVENTS | Tk::Tk86::DONT_WAIT );
is ( $closeHits, 1, 'closed descriptor cannot dispatch a stale callback' );
close($writer);

pipe( $reader, $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);
my $line = '';
$mw->fileevent (
    $reader,
    'readable',
    sub {
        $line = <$reader>;
        $mw->fileeventCancel ($reader);
    }
);
syswrite( $writer, "hello\n" );
$mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
is ( $line, "hello\n", 'tied readline uses the underlying PerlIO handle' );
ok ( !tied(*$reader), 'cancelling the last handler unties the filehandle' );
syswrite( $writer, 'raw' );
my $raw = '';
is ( sysread( $reader, $raw, 3 ), 3,     'untied filehandle supports normal sysread' );
is ( $raw,                        'raw', 'untied filehandle returns original data' );
close($reader);
close($writer);

pipe( $reader, $writer ) or die "pipe: $!";
is ( Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'readable' ),
    '', 'Event::IO query reports no handler' );
ok ( !tied(*$reader), 'Event::IO query does not leave an idle tie' );
my $modeReadCallback  = sub { return };
my $modeWriteCallback = sub { return };
Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'readable', $modeReadCallback );
Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'writable', $modeWriteCallback );
Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'readable', '' );
isa_ok ( tied(*$reader), 'Tk::Tk86::Event::IO' );
is ( Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'writable' ),
    $modeWriteCallback, 'cancelling one mode preserves another mode' );
Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'writable', '' );
ok                             ( !tied(*$reader), 'cancelling the last Event::IO mode unties' );
close($reader);
close($writer);

pipe( $reader, $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);
my $compatHits     = 0;
my $compatCallback = sub { $compatHits++ };
Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'readable', $compatCallback );
isa_ok                         ( tied(*$reader), 'Tk::Tk86::Event::IO' );
is                             ( Tk::Tk86::Event::IO::fileevent ( $mw, $reader, 'readable' ),
    $compatCallback, 'Event::IO query returns the original callback' );
syswrite( $writer, 'compat' );
$mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
is ( $compatHits, 1, 'Event::IO callback is dispatched' );
my $compatFd = tied(*$reader)->_tk86_fd;
close($reader);
is ( Tk::Tk86::fileeventGet ( $compatFd, 0 ), undef, 'Event::IO close cancels its handler' );
close($writer);

pipe( $reader, $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);
my ( $bufferedLine, $bufferedRest );
$mw->fileevent (
    $reader,
    'readable',
    sub {
        $bufferedLine = <$reader>;
        read( $reader, $bufferedRest, 100 );
        $mw->fileeventCancel ($reader);
    }
);
syswrite( $writer, "first\nsecond\n" );
$mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
is ( $bufferedLine, "first\n",  'readline then read preserves the first line' );
is ( $bufferedRest, "second\n", 'readline then read preserves buffered data' );
close($reader);
close($writer);

pipe( $reader, $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);
my ( $rawPrefix, $lineAfterRead );
$mw->fileevent (
    $reader,
    'readable',
    sub {
        read( $reader, $rawPrefix, 4 );
        $lineAfterRead = <$reader>;
        $mw->fileeventCancel ($reader);
    }
);
syswrite( $writer, "abc\ndef\n" );
$mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
is ( $rawPrefix,     "abc\n", 'read before readline reads exact bytes' );
is ( $lineAfterRead, "def\n", 'readline after read sees the following line' );
close($reader);
close($writer);

pipe( $reader, $writer ) or die "pipe: $!";
nonblocking ($reader);
nonblocking ($writer);
my ( $firstChar, $secondChar );
$mw->fileevent (
    $reader,
    'readable',
    sub {
        $firstChar  = getc($reader);
        $secondChar = getc($reader);
        $mw->fileeventCancel ($reader);
    }
);
syswrite( $writer, 'xy' );
$mw->doOneEvent (Tk::Tk86::FILE_EVENTS);
is ( $firstChar,  'x', 'getc reads the first buffered character' );
is ( $secondChar, 'y', 'getc reads the second buffered character' );
close($reader);
close($writer);

my @childLines;
my $childStatus;
my $childCommandHits = 0;
my $io               = Tk::Tk86::IO->new (
    -linecommand  => sub { push @childLines, shift },
    -childcommand => sub { $childStatus = shift; $childCommandHits++; }
);
my $pid = $io->exec ( $^X, '-E', 'say "alpha"; say "beta";' );
cmp_ok ( $pid, '>', 0, 'Tk::IO exec starts a child process' );
my $channelName = $io->channel;
like      ( $channelName, qr/^file\d+\z/, 'Tk::IO exposes its Tcl channel' );
is        ( $io->channelCget ('-blocking'), 0, 'Tk::IO channel is nonblocking' );
ok        ( !tied(*$io), 'Tk::IO channel mode does not tie the Perl handle' );
is        ( $io->wait,    0, 'Tk::IO wait returns child status' );
is        ( $childStatus, 0, 'Tk::IO childcommand receives child status' );
is_deeply ( \@childLines, [ "alpha\n", "beta\n" ], 'Tk::IO assembles complete lines' );
ok        ( !defined fileno($io),  'Tk::IO closes its pipe at end of file' );
ok        ( !defined $io->channel, 'Tk::IO closes its Tcl channel at end of file' );
ok        ( !defined $io->pid,     'Tk::IO clears a reaped child pid' );
is        ( $io->wait,         0, 'Tk::IO wait is repeatable after completion' );
is        ( $childCommandHits, 1, 'repeat wait does not repeat childcommand' );
is        ( callback_count (), 0, 'Tk::IO EOF releases its fileevent callback' );

my $invalidIO   = Tk::Tk86::IO->new;
my $execError   = eval { $invalidIO->exec ( $^X, '-E', '1' ); 1 };
my $execMessage = $@;
ok        ( !$execError, 'Tk::IO rejects a missing linecommand before forking' );
like      ( $execMessage, qr/requires -linecommand/, 'Tk::IO reports a missing linecommand' );
ok        ( !defined $invalidIO->pid,    'failed Tk::IO exec has no child pid' );
ok        ( !defined fileno($invalidIO), 'failed Tk::IO exec has no pipe' );
is_deeply ( [ $invalidIO->command ], [], 'Tk::IO command is empty before exec' );
my $waitError   = eval { $invalidIO->wait; 1 };
my $waitMessage = $@;
ok   ( !$waitError, 'Tk::IO wait rejects a missing child' );
like ( $waitMessage, qr/No child/, 'Tk::IO reports a missing child' );

my $failureIO = Tk::Tk86::IO->new ( -linecommand => sub { return } );
$failureIO->exec ( $^X, '-E', 'exit 3' );
is ( $failureIO->wait, 3 << 8, 'Tk::IO returns a nonzero child status' );
ok ( !defined $failureIO->pid, 'Tk::IO clears a nonzero child pid' );
is ( $failureIO->wait, 3 << 8, 'Tk::IO repeats a nonzero child status' );

my @binaryLines;
my $binaryIO = Tk::Tk86::IO->new ( -linecommand => sub { push @binaryLines, shift } );
$binaryIO->exec ( $^X, '-E', 'print pack("C*", 255, 10)' );
is ( $binaryIO->wait,                        0,   'Tk::IO reads a binary child line' );
is ( length( $binaryLines[0] ),              2,   'Tk::IO preserves binary line length' );
is ( ord( substr( $binaryLines[0], 0, 1 ) ), 255, 'Tk::IO preserves a non-UTF-8 byte' );
ok ( !utf8::is_utf8 ( $binaryLines[0] ), 'Tk::IO returns binary lines without UTF-8 flag' );

pipe( my $resetReader, my $resetWriter ) or die "pipe: $!";
$mw->fileevent ( $resetReader, 'readable', sub { return } );
my $resetWrapper = tied(*$resetReader);
my $resetFd      = fileno($resetReader);
$mw->destroy;
ok ( !tied(*$resetReader),      'backend destroy unties watched filehandles' );
ok ( $resetWrapper->{finished}, 'backend destroy finishes Event::IO wrappers' );
is ( fileno($resetReader), $resetFd, 'backend destroy leaves the original descriptor open' );
ok ( close($resetReader), 'untied descriptor closes after backend destroy' );
close($resetWriter);

my $nextWindow = Tk::Tk86::MainWindow->new;
pipe( $resetReader, $resetWriter ) or die "pipe: $!";
$nextWindow->fileevent ( $resetReader, 'readable', sub { return } );
isa_ok ( tied(*$resetReader), 'Tk::Tk86::Event::IO' );
ok     ( close($resetReader), 'new backend watches a fresh descriptor' );
close($resetWriter);
$nextWindow->destroy;

my $channelWindow = Tk::Tk86::MainWindow->new;
my $destroyIO     = Tk::Tk86::IO->new ( -linecommand => sub { return } );
$destroyIO->exec ( $^X, '-E', '$SIG{TERM}=sub{exit 0}; sleep 5' );
$channelWindow->destroy;
ok ( defined $destroyIO->pid,      'Tk::IO retains child pid after backend destroy' );
ok ( !defined $destroyIO->channel, 'Tk::IO releases channel state on backend destroy' );

my $reuseWindow = Tk::Tk86::MainWindow->new;
pipe( my $reuseReader, my $reuseWriter ) or die "pipe: $!";
my $reuseHits = 0;
$reuseWindow->fileevent ( $reuseReader, 'readable', sub { $reuseHits++ } );
is ( callback_count (), 1, 'new backend registers a fresh callback' );
$destroyIO->kill ('TERM');
ok ( $destroyIO->close, 'Tk::IO closes after its Tcl backend is destroyed' );
is ( $destroyIO->wait,  0, 'Tk::IO retains child status after backend destroy' );
is ( callback_count (), 1, 'old Tk::IO close does not delete a new backend callback' );
syswrite( $reuseWriter, 'x' );

for ( 1 .. 5 ) {
    $reuseWindow->doOneEvent ( Tk::Tk86::FILE_EVENTS | Tk::Tk86::DONT_WAIT );
    last if $reuseHits;
}
is ( $reuseHits, 1, 'new backend callback remains callable' );
$reuseWindow->fileeventCancel ($reuseReader);
close($reuseReader);
close($reuseWriter);
$reuseWindow->destroy;
done_testing;
