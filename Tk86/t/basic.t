use v5.44;
use utf8;
use Test::More;
use Cwd qw(abs_path);
use Config;
use POSIX ();
use Tk86;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

Tk86::new ();
my $version = Tk86::eval ('info patchlevel');
like       ( $version, qr/^8\.6\.\d+$/, 'upstream Tcl 8.6.x version' );
Tk86::eval ('label .label -text {한글 Tk 8.6}; pack .label; update');
cmp_ok     ( Tk86::eval ('winfo width .label'), '>', 0, 'Tk label realized' );
my $reply =
    Tk86::call ( sub ( $command, @args ) { return join( ':', @args ) }, 'one', 'two', '한글', );
is ( $reply, 'one:two:한글', 'Perl callback argument and result conversion' );
my $nulPayload = "A\0B";
my $nulReply   = Tk86::call ( sub { return $_[1] }, $nulPayload );
is ( $nulReply, $nulPayload, 'callback preserves embedded NUL bytes' );
my $nonBmpPayload = "\x{1F600}";
my $nonBmpReply   = Tk86::call ( sub { return $_[1] }, $nonBmpPayload );
is ( $nonBmpReply, $nonBmpPayload, 'callback preserves non-BMP characters' );

my $invalidUtf8 = "bad\xFF\x80";
my $invalidArgHex;
my $invalidReply = Tk86::call (
    sub {
        $invalidArgHex = unpack( 'H*', $_[1] );
        return $_[1];
    },
    $invalidUtf8,
);
is ( $invalidArgHex, '626164ff80', 'invalid UTF-8 reaches callback as raw bytes' );
is ( $invalidReply,  $invalidUtf8, 'invalid UTF-8 callback result preserves bytes' );
is (
    Tk86::invoke ( 'binary', 'encode', 'hex', $invalidReply ),
    '626164ff80',
    'invalid UTF-8 callback result round-trips through Tcl'
);

my $binaryResult = Tk86::invoke ( 'binary', 'format', 'H*', '00FF80' );
ok ( !utf8::is_utf8 ($binaryResult), 'binary format returns unflagged raw bytes' );
is ( unpack( 'H*', $binaryResult ), '00ff80', 'binary format preserves byte values' );
is (
    Tk86::invoke ( 'binary', 'encode', 'hex', $binaryResult ),
    '00ff80',
    'bytearray result round-trips through Tcl'
);
my $byteArgHex;
my $binaryEcho = Tk86::call (
    sub {
        $byteArgHex = unpack( 'H*', $_[1] );
        return $_[1];
    },
    Tk86::binary ("\x00\xFF\x80"),
);
is ( $byteArgHex, '00ff80', 'binary wrapper reaches callback as raw bytearray bytes' );
is (
    Tk86::invoke ( 'binary', 'encode', 'hex', $binaryEcho ),
    '00ff80',
    'bytearray callback result preserves raw bytes'
);

is ( Tk86::invoke ( 'string', 'length', "a\0b" ),
    3, 'Tcl string length includes embedded NUL bytes' );

my $lib_dir = abs_path ( $INC{'Tk86.pm'} );
$lib_dir =~ s{/Tk86\.pm\z}{};
my ($arch_dir) = grep { -f "$_/auto/Tk86/Tk86.so" } @INC;
$arch_dir = abs_path ($arch_dir);
my $taint_script = <<'PERL';
use v5.44;
use Tk86::MainWindow;
my $mw = Tk86::MainWindow->new;
my $source = $ENV{HOME};
my $clean  = '';
if ( $source =~ /\A(.*)\z/s ) { $clean = $1 }
$clean = "taint\0A\x{1F600}";
my $value = "signal\0B\x{1F600}";
my $var   = Tk86::variable (\$value);
Tk86::variableSet ( $var->Name, "tcl\0C\x{1F600}" );
die "taint variable tcl-to-perl\n" unless $value eq "tcl\0C\x{1F600}";
$value = "perl\0D\x{1F600}";
die "taint variable perl-to-tcl\n" unless Tk86::variableGet ( $var->Name ) eq $value;
my $reply = Tk86::call ( sub { return $_[1] }, "callback\0E\x{1F600}" );
die "taint callback\n" unless $reply eq "callback\0E\x{1F600}";
my $tainted = $ENV{PATH};
my $taint_reply = Tk86::call ( sub { return $_[1] }, $tainted );
die "tainted callback argument\n" unless defined $taint_reply;
$var->Release;
$mw->destroy;
print "TAINT_OK\n";
PERL
open( my $taint_pipe, '-|', $^X, '-T', "-I$lib_dir", "-I$arch_dir", '-e', $taint_script )
    or die "cannot spawn taint child: $!";
my $taint_output = do { local $/; <$taint_pipe> // '' };
close($taint_pipe);
my $taint_status = $?;
is   ( $taint_status, 0, 'taint-mode callback and variable trace child exits cleanly' );
like ( $taint_output, qr/TAINT_OK/, 'taint-mode boundary probe reports success' );

SKIP: {
    skip 'fork is unavailable on this platform', 4 unless $Config{d_fork};
    my $child = fork();
    die "cannot fork: $!" unless defined $child;
    if ( !$child ) {
        POSIX::_exit (0);
    }
    my $waited = waitpid( $child, 0 );
    is ( $waited, $child, 'fork child is reaped by the parent' );
    is ( $?,      0,      'fork child exits cleanly without touching Tcl/Tk' );
    is ( Tk86::eval ('info patchlevel'),
        $version, 'parent Tcl interpreter remains usable after fork' );
    my $after_fork_reply =
        Tk86::call ( sub { return $_[1] }, "fork\x0A\x{1F600}" );
    is ( $after_fork_reply, "fork\x0A\x{1F600}", 'parent callback remains usable after fork' );
}

Tk86::destroy ();
done_testing  ();
