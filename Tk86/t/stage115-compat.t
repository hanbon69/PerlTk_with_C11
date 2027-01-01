use v5.44;
use Test::More;
use Cwd qw(getcwd);
use File::Spec;
use File::Temp qw(tempdir tempfile);
use Tk86::MainWindow;
use Tk86::Config  qw($VERSION $inc $define $xlib $xinc $gccopt $win_arch);
use Tk86::MMtry   qw(try_compile try_run);
use Tk86::install qw(installbin);
use Tk86::CmdLine ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage115' );

# 1. Tk86::Config build compatibility exports.
{
    is ( ref( \$VERSION ),             'SCALAR',           'Config VERSION is exported scalar' );
    is ( ref( \$inc ),                 'SCALAR',           'Config inc is exported scalar' );
    is ( ref( \$define ),              'SCALAR',           'Config define is exported scalar' );
    is ( ref( \$xlib ),                'SCALAR',           'Config xlib is exported scalar' );
    is ( ref( \$xinc ),                'SCALAR',           'Config xinc is exported scalar' );
    is ( ref( \$gccopt ),              'SCALAR',           'Config gccopt is exported scalar' );
    is ( ref( \$win_arch ),            'SCALAR',           'Config win_arch is exported scalar' );
    is ( $win_arch,                    'x',                'Config win_arch reports Unix X11' );
    is ( Tk86::Config->can ('import'), \&Exporter::import, 'Config imports through Exporter' );
}

# 2. Tk86::MMtry compile/run helpers.
{
    my $dir = tempdir ( CLEANUP => 1 );
    my $old = getcwd ();
    chdir($dir)                 or die "chdir $dir: $!";
    open( my $ok, '>', 'ok.c' ) or die "write ok.c: $!";
    print {$ok} "int main(void) { return 0; }\n";
    close($ok);
    open( my $bad, '>', 'bad.c' ) or die "write bad.c: $!";
    print {$bad} "int main(void) { return ;\n";
    close($bad);

    is ( try_compile ('ok.c'), 1, 'MMtry try_compile accepts valid C source' );
    ok ( !try_compile ('bad.c'), 'MMtry try_compile rejects invalid C source' );
    is ( try_run ('ok.c'), 1, 'MMtry try_run runs valid C program' );
    ok ( !try_run ('bad.c'), 'MMtry try_run rejects invalid C source' );
    chdir($old) or die "chdir $old: $!";
}

# 3. Tk86::install installbin helper.
{
    my $dir = tempdir ( CLEANUP => 1 );
    my ( $src_fh, $src ) = tempfile ( DIR => $dir, UNLINK => 1 );
    print {$src_fh} "#!/usr/bin/perl -w\nprint qq{Installed\\n};\n";
    close($src_fh);
    my $dst = File::Spec->catfile ( $dir, 'installed.pl' );
    local @ARGV = ( 'stage115perl', $src, $dst );
    is ( installbin (), undef, 'installbin returns undef' );
    ok ( -f $dst, 'installbin creates destination' );
    open( my $out, '<', $dst ) or die "read installed: $!";
    my $first = <$out>;
    my $rest  = do { local $/; <$out> };
    close($out);
    like ( $first, qr/stage115perl/, 'installbin rewrites shebang startperl' );
    like ( $rest,  qr/Installed/,    'installbin preserves body' );
    is   ( sprintf( '%04o', ( stat($dst) )[2] & 0777 ),
        '0555', 'installbin marks destination executable read-only' );

    my $missing_dst = File::Spec->catfile ( $dir, 'missing.pl' );
    local @ARGV = ( 'stage115perl', File::Spec->catfile ( $dir, 'no-such-source' ), $missing_dst );
    ok   ( !eval { installbin (); 1 }, 'installbin invalid source dies' );
    like ( $@, qr/Cannot open/, 'installbin invalid source diagnostic' );
}

# 4. MainWindow CmdLine CreateArgs integration in isolated processes.
{
    my @inc =
        map { "-I" . File::Spec->rel2abs ($_) } grep { defined($_) && length($_) && -d $_ } @INC;
    my $code = q{
        use Tk86::CmdLine ();
        use Tk86::MainWindow;
        my $cmd = Tk86::CmdLine->new;
        $cmd->SetArguments('-name', 'stage115app', '-class', 'Stage115Widget', '-title', 'Stage115Title');
        my $mw = Tk86::MainWindow->new;
        print join('|', $mw->appname, $mw->class, $mw->title), "\n";
        $mw->destroy;
        1;
    };
    my $output = '';
    my $pid    = open( my $pipe, '-|', $^X, @inc, '-e', $code );
    ok ( $pid, 'MainWindow CmdLine integration child starts' );
    if ($pid) {
        local $/;
        $output = <$pipe>;
        close($pipe);
    }
    is ( $?, 0, 'MainWindow CmdLine integration child exits cleanly' );
    my @fields = split /\|/, $output // '';
    s/\s+\z// for @fields;
    is ( $fields[0], 'stage115app',    'MainWindow applies CmdLine -name' );
    is ( $fields[1], 'Stage115Widget', 'MainWindow applies CmdLine -class' );
    is ( $fields[2], 'Stage115Title',  'MainWindow applies CmdLine -title' );

    my $override = q{
        use Tk86::CmdLine ();
        use Tk86::MainWindow;
        my $cmd = Tk86::CmdLine->new;
        $cmd->SetArguments('-name', 'fromcmd', '-class', 'FromCmdClass', '-title', 'FromCmdTitle');
        my $mw = Tk86::MainWindow->new(
            '-name'  => 'explicit',
            '-class' => 'ExplicitClass',
            '-title' => 'ExplicitTitle',
        );
        print join('|', $mw->appname, $mw->class, $mw->title), "\n";
        $mw->destroy;
        1;
    };
    my $out2 = '';
    my $pid2 = open( my $pipe2, '-|', $^X, @inc, '-e', $override );
    ok ( $pid2, 'MainWindow CmdLine override child starts' );
    if ($pid2) {
        local $/;
        $out2 = <$pipe2>;
        close($pipe2);
    }
    is ( $?, 0, 'MainWindow CmdLine override child exits cleanly' );
    my @override_fields = split /\|/, $out2 // '';
    s/\s+\z// for @override_fields;
    is ( $override_fields[0], 'explicit',      'MainWindow explicit -name overrides CmdLine' );
    is ( $override_fields[1], 'ExplicitClass', 'MainWindow explicit -class overrides CmdLine' );
    is ( $override_fields[2], 'ExplicitTitle', 'MainWindow explicit -title overrides CmdLine' );
}

$mw->destroy;
done_testing ();
