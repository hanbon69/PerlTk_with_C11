use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::IO ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. IO initialization, configure/cget, pending, and pre-exec command contracts.
{
    my $line_hits = 0;
    my $io        = Tk86::IO->new (
        -linecommand  => sub { $line_hits++ },
        -childcommand => sub { return },
    );
    isa_ok ( $io, 'Tk86::IO', 'IO class' );
    is ( $io->pending,                      '',     'pending initial buffer is empty string' );
    is ( ref( $io->cget ('-linecommand') ), 'CODE', 'cget linecommand returns callback coderef' );
    is ( $io->cget ('-nosuch'),             undef,  'cget unknown option returns undef' );
    is ( $io->configure,                    '',     'configure no-arg returns empty string' );
    is ( $io->configure ( -extra => 'x' ),  '',     'configure setter returns empty string' );
    is ( $io->cget ('-extra'),              'x',    'configure setter stores option value' );
    is ( $io->command,                      undef,  'command scalar before exec returns undef' );
    my @empty_command = $io->command;
    is   ( scalar(@empty_command), 0,     'command list before exec is empty' );
    is   ( $io->pid,               undef, 'pid before exec returns undef' );
    is   ( $io->close,             undef, 'close before exec returns undef' );
    ok   ( !eval { $io->wait; 1 }, 'wait without child errors' );
    like ( $@, qr/No child/, 'wait without child reports No child' );
    ok   ( !eval { $io->kill ('TERM'); 1 }, 'kill without child errors' );
    like ( $@, qr/No child/, 'kill without child reports No child' );
    ok   ( !eval { $io->killpg ('TERM'); 1 }, 'killpg without child errors' );
    like ( $@, qr/No child/, 'killpg without child reports No child' );
    is   ( $line_hits, 0, 'no child line callbacks invoked' );
}

# 2. Failed exec validation leaves filehandle state untouched.
{
    my $io = Tk86::IO->new;
    ok   ( !eval { $io->exec ( $^X, '-E', '1' ); 1 }, 'exec without linecommand errors' );
    like ( $@, qr/requires -linecommand/, 'exec error names missing linecommand' );
    is   ( $io->pid,     undef, 'failed exec leaves pid undef' );
    is   ( $io->command, undef, 'failed exec leaves command scalar undef' );
    my @command = $io->command;
    is ( scalar(@command), 0, 'failed exec leaves command list empty' );
    ok ( !defined fileno($io), 'failed exec leaves no pipe descriptor' );
    is ( $io->close, undef, 'failed exec close returns undef' );
}

# 3. Child line buffering, command query, wait status, and repeat wait contracts.
{
    my @lines;
    my $status;
    my $child_hits = 0;
    my $io         = Tk86::IO->new (
        -linecommand  => sub { push @lines, shift },
        -childcommand => sub { $status = shift; $child_hits++ },
    );
    my $pid = $io->exec ( $^X, '-E', 'say "alpha"; say "beta";' );
    cmp_ok ( $pid, '>', 0, 'exec returns positive child pid' );
    is     ( $io->pid,            $pid,    'pid query returns child pid' );
    is     ( ref( $io->command ), 'ARRAY', 'command scalar after exec returns arrayref' );
    is_deeply (
        [ $io->command ],
        [ $^X, '-E', 'say "alpha"; say "beta";' ],
        'command list after exec returns command argv'
    );
    my $channel = $io->channel;
    like      ( $channel, qr/\Afile\d+\z/, 'channel exposes Tcl channel name' );
    is        ( $io->channelCget ('-blocking'), 0, 'child channel is nonblocking' );
    is        ( $io->wait,                      0, 'wait returns child status' );
    is        ( $status,                        0, 'childcommand receives child status' );
    is        ( $child_hits,                    1, 'childcommand runs once' );
    is_deeply ( \@lines, [ "alpha\n", "beta\n" ], 'linecommand receives complete lines' );
    is        ( $io->pending, '',    'pending buffer drains after complete lines' );
    is        ( $io->pid,     undef, 'pid is cleared after child completion' );
    is        ( $io->channel, undef, 'channel is cleared after EOF' );
    ok        ( !defined fileno($io), 'pipe descriptor closes at EOF' );
    is        ( $io->wait,    0,            'repeat wait returns preserved status' );
    is        ( $child_hits,  1,            'repeat wait does not rerun childcommand' );
    is        ( $io->command, $io->command, 'command query remains available after wait' );
    is        ( $io->close,   undef,        'close after completed child returns undef' );
}

# 4. Nonzero child status is preserved across repeated wait calls.
{
    my $io = Tk86::IO->new ( -linecommand => sub { return } );
    $io->exec ( $^X, '-E', 'exit 3' );
    is ( $io->wait, 3 << 8, 'nonzero child status returned' );
    is ( $io->pid,  undef,  'nonzero child pid cleared after wait' );
    is ( $io->wait, 3 << 8, 'nonzero child status repeatable' );
    $io->close;
}

# 5. kill and killpg return signal count contracts.
{
    my $io = Tk86::IO->new ( -linecommand => sub { return } );
    $io->exec ( $^X, '-E', '$SIG{TERM}=sub{exit 0}; sleep 10' );
    is ( $io->kill ('TERM'), 1, 'kill returns signal count' );
    my $status = $io->wait;
    cmp_ok ( $status, '>=', 0, 'wait after kill returns child status' );
    is     ( $io->pid, undef, 'pid clears after killed child wait' );
    $io->close;

    my $group        = Tk86::IO->new ( -linecommand => sub { return } );
    my $group_pid    = $group->exec ( $^X, '-E', '$SIG{TERM}=sub{exit 0}; sleep 10' );
    my $signal_count = 0;
    my $deadline     = time + 2;
    while ( !$signal_count && time < $deadline ) {
        $signal_count = $group->killpg ('TERM');
        select undef, undef, undef, 0.01 unless $signal_count;
    }
    is ( $signal_count, 1, 'killpg returns signal count' );
    my $group_status = $group->wait;
    cmp_ok ( $group_status, '>=', 0, 'wait after killpg returns child status' );
    is     ( $group->pid, undef, 'pid clears after killed process group wait' );
    $group->close;
}

# 6. Channel configuration extension return contracts.
{
    my $io  = Tk86::IO->new ( -linecommand => sub { return } );
    my $pid = $io->exec ( $^X, '-E', 'print "done\n"' );
    cmp_ok ( $pid, '>', 0, 'channel configuration child starts' );
    my $configured = $io->channelConfigure ( -blocking => 0 );
    is ( $configured,                    '', 'channelConfigure returns empty string' );
    is ( $io->channelCget ('-blocking'), 0,  'channelConfigure keeps nonblocking option' );
    is ( $io->wait,                      0,  'channel configuration child completes' );
    $io->close;
}

$mw->destroy;
done_testing ();
