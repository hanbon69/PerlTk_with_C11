use v5.44;
use Test::More;
use Fcntl        qw(F_GETFL F_SETFL O_NONBLOCK);
use File::Temp   qw(tempfile);
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Callback  ();
use Tk86::Event::IO qw(READABLE WRITABLE EXCEPTION);

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub nonblocking ($fh) {
    my $flags = fcntl( $fh, F_GETFL, 0 );
    fcntl( $fh, F_SETFL, $flags | O_NONBLOCK );
    return;
}

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage103' );

sub stage103_print_probe {
    return Tk86::Event::IO::PrintArgs (@_);
}

# 1. Event::IO mask, imode, and PrintArgs contracts.
{
    is ( READABLE,                             2,         'Event::IO READABLE constant' );
    is ( WRITABLE,                             4,         'Event::IO WRITABLE constant' );
    is ( EXCEPTION,                            8,         'Event::IO EXCEPTION constant' );
    is ( Tk86::Event::IO::imode ('readable'),  READABLE,  'imode readable' );
    is ( Tk86::Event::IO::imode ('writable'),  WRITABLE,  'imode writable' );
    is ( Tk86::Event::IO::imode ('exception'), EXCEPTION, 'imode exception extension' );
    my $bad_mode_ok = eval { Tk86::Event::IO::imode ('bogus'); 1 };
    ok   ( !$bad_mode_ok, 'imode rejects invalid mode' );
    like ( $@, qr/invalid Tk86 fileevent mode: bogus/, 'imode invalid mode error' );

    my $out = '';
    my $ret;
    {
        local *STDOUT;
        open STDOUT, '>', \$out or die "cannot capture STDOUT: $!";
        $ret = stage103_print_probe ( 'alpha', 'beta' );
    }
    is ( $ret, 1, 'PrintArgs returns print success' );
    like (
        $out,
        qr/stage103_print_probe\(alpha,beta\)\n\z/,
        'PrintArgs prints caller and arguments'
    );
}

# 2. TIEHANDLE, handle, unwatch, FILENO, EOF, and CLOSE lifecycle.
{
    my ( $tmp, $path ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
    print {$tmp} "alpha\nbeta\ngamma\n";
    close $tmp;

    open my $fh, '<', $path or die "$path: $!";
    my $obj = tie *$fh, 'Tk86::Event::IO', $fh;
    isa_ok ( $obj, 'Tk86::Event::IO', 'tied Event::IO object' );
    is     ( ref( $obj->handle ),    'GLOB',      'handle returns underlying handle' );
    is     ( fileno( $obj->handle ), fileno($fh), 'handle exposes original descriptor' );
    is     ( $obj->FILENO,           fileno($fh), 'FILENO matches original descriptor' );
    ok     ( !$obj->EOF, 'EOF is false before reading' );
    is     ( $obj->unwatch,       undef,  'unwatch returns undef' );
    is     ( ref( $obj->handle ), 'GLOB', 'handle remains available after unwatch' );

    is ( scalar $obj->READLINE, "alpha\n", 'READLINE scalar reads one line' );
    my $buffer = 'x';
    is ( $obj->READ ( $buffer, 5 ), 5,        'READ returns byte count' );
    is ( $buffer,                   "beta\n", 'READ fills buffer from current position' );
    is ( scalar $obj->GETC,         'g',      'GETC reads next character' );
    is ( scalar $obj->READLINE,     "amma\n", 'READLINE continues after GETC' );
    ok ( $obj->EOF, 'EOF is true at end of file' );
    is ( $obj->CLOSE,   1, 'CLOSE returns true for open handle' );
    is ( $obj->FILENO, -1, 'FILENO after close returns -1' );
    is ( $obj->EOF,     1, 'EOF after close returns true' );
    ok ( !$obj->CLOSE,             'second CLOSE returns false' );
    ok ( !defined( $obj->handle ), 'handle is cleared after close' );

    open my $offset_fh, '<', $path or die "$path: $!";
    my $offset_obj    = tie *$offset_fh, 'Tk86::Event::IO', $offset_fh;
    my $offset_buffer = 'xxxxx';
    is ( $offset_obj->READ ( $offset_buffer, 3, 2 ), 3, 'READ with offset returns count' );
    is ( $offset_buffer,             'xxalp', 'READ with offset writes at requested offset' );
    is ( $offset_obj->BINMODE,       1,       'BINMODE returns true for readable handle' );
    is ( $offset_obj->SEEK ( 0, 0 ), 1,       'SEEK returns true' );
    is ( $offset_obj->TELL,          0,       'TELL returns rewound position' );
    my @stat = $offset_obj->STAT;
    cmp_ok ( scalar(@stat), '>=', 13, 'STAT list context returns stat fields' );
    is     ( $offset_obj->CLOSE, 1, 'offset handle closes' );

    open my $closed_fh, '<', $path or die "$path: $!";
    close $closed_fh;
    my $tie_ok = eval { Tk86::Event::IO->TIEHANDLE ($closed_fh); 1 };
    ok   ( !$tie_ok, 'TIEHANDLE rejects closed filehandle' );
    like ( $@, qr/requires an open filehandle/, 'TIEHANDLE closed handle error' );

    open my $ro_fh, '<', $path or die "$path: $!";
    my $ro = tie *$ro_fh, 'Tk86::Event::IO', $ro_fh;
    my $ro_write_ok = eval { $ro->WRITE ( 'x', 1 ); 1 };
    ok   ( !$ro_write_ok, 'read-only wrapper rejects WRITE' );
    like ( $@, qr/not writable/, 'read-only wrapper WRITE error' );
    $ro->CLOSE;

    open my $wo_fh, '>', "$path.out" or die "$!: $path.out";
    my $wo = tie *$wo_fh, 'Tk86::Event::IO', $wo_fh;
    my $wo_read_ok = eval { $wo->READ ( my $buf, 1 ); 1 };
    ok   ( !$wo_read_ok, 'write-only wrapper rejects READ' );
    like ( $@, qr/not readable/, 'write-only wrapper READ error' );
    $wo->CLOSE;
}

# 3. Write method return contracts and descriptor handling.
{
    my ( $tmp, $path ) = tempfile ( SUFFIX => '.out', UNLINK => 1 );
    close $tmp;
    open my $fh, '>', $path or die "$path: $!";
    my $obj = tie *$fh, 'Tk86::Event::IO', $fh;
    is ( ref( $obj->handle ),   'GLOB',           'write handle is exposed' );
    is ( $obj->FILENO,          fileno($fh),      'write FILENO matches original descriptor' );
    is ( $obj->PRINT ("one\n"), 1,                'PRINT returns true' );
    is ( $obj->PRINTF ( "%s=%d\n", 'two', 2 ), 1, 'PRINTF returns true' );
    is ( $obj->CLOSE,                          1, 'write CLOSE returns true' );
    open my $read_back, '<', $path or die "$path: $!";
    local $/;
    my $content = <$read_back>;
    close $read_back;
    is ( $content, "one\ntwo=2\n", 'written content matches PRINT/PRINTF' );

    my ( $write_tmp, $write_path ) = tempfile ( SUFFIX => '.raw', UNLINK => 1 );
    close $write_tmp;
    open my $raw_fh, '>', $write_path or die "$write_path: $!";
    my $raw_obj = tie *$raw_fh, 'Tk86::Event::IO', $raw_fh;
    is ( $raw_obj->WRITE ( "three\n", 6 ), 6, 'WRITE returns byte count' );
    is ( $raw_obj->WRITE ( '', 0 ), 0, 'WRITE zero bytes returns zero' );
    ok ( defined $raw_obj->TELL, 'TELL returns defined value on write handle' );
    is ( $raw_obj->CLOSE, 1, 'raw WRITE CLOSE returns true' );
    open my $raw_back, '<', $write_path or die "$write_path: $!";
    my $raw_content = <$raw_back>;
    close $raw_back;
    is ( $raw_content, "three\n", 'WRITE content matches raw bytes' );
}

# 4. Handler/fileevent query/setter and callback dispatch contracts.
{
    pipe( my $hr, my $hw ) or die "pipe: $!";
    my $handler_obj = tie *$hr, 'Tk86::Event::IO', $hr;
    is ( $handler_obj->handler (READABLE), '', 'handler query empty returns empty string' );
    my $handled    = 0;
    my $handler_cb = sub { $handled++; return };
    is (
        refaddr ( $handler_obj->handler ( READABLE, $handler_cb ) ),
        refaddr ($handler_cb),
        'handler setter returns callback'
    );
    is (
        refaddr ( $handler_obj->handler (READABLE) ),
        refaddr ($handler_cb),
        'handler query returns configured callback'
    );
    is ( $handler_obj->handler ( READABLE, '' ), '', 'handler clear returns empty string' );
    is ( $handler_obj->handler (READABLE),       '', 'handler query empty after clear' );
    my $handler_mask_ok = eval { $handler_obj->handler ( 999, $handler_cb ); 1 };
    ok   ( !$handler_mask_ok, 'handler rejects invalid mask' );
    like ( $@, qr/invalid Tk86 handler mask/, 'handler invalid mask error' );
    my $handler_cb_ok = eval { $handler_obj->handler ( READABLE, 'bogus' ); 1 };
    ok   ( !$handler_cb_ok, 'handler rejects invalid callback' );
    like ( $@, qr/invalid Tk86 fileevent callback/, 'handler invalid callback error' );
    close $hr;
    close $hw;

    pipe( my $r, my $w ) or die "pipe: $!";
    is (
        Tk86::Event::IO::fileevent ( $mw, $r, 'readable' ),
        '',
        'fileevent query without handler returns empty string'
    );
    ok ( !tied(*$r), 'fileevent query does not create tie' );
    nonblocking ($r);
    nonblocking ($w);
    my $hits     = 0;
    my $callback = sub { $hits++; return };
    is ( Tk86::Event::IO::fileevent ( $mw, $r, 'readable', $callback ),
        undef, 'fileevent setter returns undef' );
    isa_ok ( tied(*$r), 'Tk86::Event::IO', 'fileevent setter ties handle' );
    is (
        refaddr ( Tk86::Event::IO::fileevent ( $mw, $r, 'readable' ) ),
        refaddr ($callback),
        'fileevent query returns original callback'
    );
    syswrite( $w, 'x' );
    $mw->doOneEvent (Tk86::FILE_EVENTS);
    is ( $hits, 1, 'fileevent callback dispatches readable event' );
    is ( Tk86::Event::IO::fileevent ( $mw, $r, 'readable', '' ),
        undef, 'fileevent clear returns undef' );
    is (
        Tk86::Event::IO::fileevent ( $mw, $r, 'readable' ),
        '',
        'fileevent query after clear returns empty string'
    );
    ok ( !tied(*$r), 'fileevent clear unties idle handle' );
    close $r;
    close $w;

    pipe( my $cr, my $cw ) or die "pipe: $!";
    nonblocking ($cr);
    nonblocking ($cw);
    my $wrapped_hits = 0;
    my $wrapped      = Tk86::Callback->new ( sub { $wrapped_hits++; return } );
    Tk86::Event::IO::fileevent ( $mw, $cr, 'readable', $wrapped );
    is ( ref( Tk86::Event::IO::fileevent ( $mw, $cr, 'readable' ) ),
        'CODE', 'fileevent wraps Callback object as CODE' );
    syswrite( $cw, 'y' );
    $mw->doOneEvent (Tk86::FILE_EVENTS);
    is                         ( $wrapped_hits, 1, 'fileevent Callback object dispatches event' );
    Tk86::Event::IO::fileevent ( $mw, $cr, 'readable', '' );
    close $cr;
    close $cw;
}

# 5. Readiness/wait, FindByFd, and ResetAll lifecycle contracts.
{
    pipe( my $r, my $w ) or die "pipe: $!";
    nonblocking ($r);
    nonblocking ($w);
    my $obj = tie *$r, 'Tk86::Event::IO', $r;
    ok ( !$obj->is_readable,   'empty pipe is not readable' );
    ok ( !$obj->has_exception, 'empty pipe has no exception' );
    syswrite( $w, "hello\n" );
    ok ( $obj->is_readable, 'pipe becomes readable with data' );
    is ( $obj->wait (READABLE), undef,     'wait readable returns undef' );
    is ( scalar $obj->READLINE, "hello\n", 'wait then READLINE reads line' );
    my $wait_bad = eval { $obj->wait (99); 1 };
    ok   ( !$wait_bad, 'wait rejects invalid mode' );
    like ( $@, qr/invalid Tk86 wait mode/, 'wait invalid mode error' );
    my $readiness_fd = fileno($r);
    isa_ok (
        Tk86::Event::IO->FindByFd ($readiness_fd),
        'Tk86::Event::IO',
        'FindByFd locates tied wrapper'
    );
    is ( Tk86::Event::IO->FindByFd (undef),         undef, 'FindByFd undef returns undef' );
    is ( $obj->CLOSE,                               1,     'readiness wrapper closes' );
    is ( Tk86::Event::IO->FindByFd ($readiness_fd), undef, 'FindByFd returns undef after close' );
    close $w;

    pipe( my $ar, my $aw ) or die "pipe: $!";
    my $first = tie *$ar, 'Tk86::Event::IO', $ar;
    is ( Tk86::Event::IO->ResetAll, undef, 'ResetAll returns undef' );
    ok ( $first->{finished},  'ResetAll finishes tied wrapper' );
    ok ( !tied(*$ar),         'ResetAll detaches tied handle' );
    ok ( defined fileno($ar), 'ResetAll leaves original descriptor open' );
    close $ar;
    close $aw;
}

$mw->destroy;
done_testing ();
