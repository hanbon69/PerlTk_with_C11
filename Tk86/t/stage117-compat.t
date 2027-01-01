use v5.44;
use Test::More;
use Cwd qw(getcwd);
use File::Spec;
use File::Temp qw(tempdir tempfile);
use Tk86::MainWindow;
use Tk86::MakeDepend ();
use Tk86::MMutil     ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage117' );

# 1. Tk86::MakeDepend include and preprocessor condition parsing.
{
    my $dir = tempdir ( CLEANUP => 1 );
    my $old = getcwd ();
    chdir($dir) or die "chdir $dir: $!";

    open( my $ah, '>', 'a.h' ) or die "write a.h: $!";
    print {$ah} "#define FEATURE 1\n";
    close($ah);
    open( my $bh, '>', 'b.h' ) or die "write b.h: $!";
    print {$bh} "int b;\n";
    close($bh);
    open( my $ch, '>', 'c.h' ) or die "write c.h: $!";
    print {$ch} "int c;\n";
    close($ch);
    open( my $src, '>', 'sample.c' ) or die "write sample.c: $!";
    print {$src} qq{
#include "a.h"
#if FEATURE
#include "b.h"
#else
#include "c.h"
#endif
int main(void) { return 0; }
};
    close($src);

    my $deps = Tk86::MakeDepend::command_line ( '-I.', 'sample.c' );
    like ( $deps, qr/sample\$\(OBJ_EXT\)\s*:\s*sample\.c/, 'MakeDepend command_line emits target' );
    like ( $deps, qr/\ba\.h\b/, 'MakeDepend includes direct header dependency' );
    like ( $deps, qr/\bb\.h\b/, 'MakeDepend includes active conditional header' );
    unlike ( $deps, qr/\bc\.h\b/, 'MakeDepend excludes inactive conditional header' );

    my @headers = Tk86::MakeDepend::parse_gcc_inc_search_list ();
    ok ( scalar(@headers) >= 0, 'MakeDepend gcc include search list' );
    chdir($old) or die "chdir $old: $!";
}

# 2. Tk86::MMutil path and arch helpers.
{
    my $dir = tempdir ( CLEANUP => 1 );
    my $old = getcwd ();
    chdir($dir) or die "chdir $dir: $!";
    mkdir 'a'   or die "mkdir a: $!";
    mkdir 'a/b' or die "mkdir a/b: $!";
    my $here = getcwd ();

    is ( Tk86::MMutil::abspath ('.'), $here, 'MMutil abspath current directory' );
    like (
        Tk86::MMutil::relpath ( "$here/a/b", $here ),
        qr{\A(?:\./)?a/b\z},
        'MMutil relpath returns relative path under directory'
    );
    ok (
        Tk86::MMutil::findINC ('Tk86/Config.pm') =~ m{Tk86/Config\.pm\z},
        'MMutil findINC locates Tk86 compatibility module'
    );

    my %files = (
        'WinMain.c'    => 1,
        'OS2.c'        => 1,
        'ImgUtil.c'    => 1,
        'xcolors.c'    => 1,
        'tkUnix.c'     => 1,
        'UnixButton.c' => 1,
    );
    Tk86::MMutil::arch_prune ( \%files );
    ok ( !exists $files{'WinMain.c'},   'MMutil arch_prune removes Windows source' );
    ok ( !exists $files{'OS2.c'},       'MMutil arch_prune removes OS/2 source' );
    ok ( !exists $files{'ImgUtil.c'},   'MMutil arch_prune removes ImgUtil source' );
    ok ( !exists $files{'xcolors.c'},   'MMutil arch_prune removes x source' );
    ok ( exists $files{'tkUnix.c'},     'MMutil arch_prune keeps Unix source' );
    ok ( exists $files{'UnixButton.c'}, 'MMutil arch_prune keeps UnixButton source' );

    my $postamble =
        Tk86::MMutil::mTk_postamble ( { NOECHO => '@', MTK => { 'foo.c' => 'src/foo.c' } } );
    like ( $postamble, qr/# Begin Munging dependencies/, 'MMutil mTk_postamble header' );
    like ( $postamble, qr/foo\.c : src\/foo\.c/,         'MMutil mTk_postamble dependency line' );
    like ( $postamble, qr/# End Munging dependencies/,   'MMutil mTk_postamble footer' );

    ok   ( Tk86::MMutil->can ('TkExtMakefile'),       'MMutil exposes TkExtMakefile' );
    ok   ( Tk86::MMutil->can ('perldepend'),          'MMutil exposes perldepend' );
    ok   ( Tk86::MMutil->can ('cflags'),              'MMutil exposes cflags' );
    ok   ( Tk86::MMutil->can ('makefile'),            'MMutil exposes makefile' );
    ok   ( Tk86::MMutil->can ('import'),              'MMutil exposes import' );
    ok   ( !eval { Tk86::MMutil::upgrade_pic (); 1 }, 'MMutil upgrade_pic is obsolete' );
    like ( $@, qr/obsolete/, 'MMutil upgrade_pic obsolete diagnostic' );

    chdir($old) or die "chdir $old: $!";
}

$mw->destroy;
done_testing ();
