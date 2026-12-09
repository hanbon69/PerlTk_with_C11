use v5.44;
use Test::More;
use Cwd        qw(getcwd);
use File::Temp qw(tempdir);
use File::Spec;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $dir = tempdir ( CLEANUP => 1 );
mkdir File::Spec->catdir ( $dir, 'alpha' );
mkdir File::Spec->catdir ( $dir, 'beta' );
mkdir File::Spec->catdir ( $dir, 'Aardvark' );

my $mw   = Tk86::MainWindow->new;
my $tree = $mw->DirTree ( -directory => $dir );
isa_ok ( $tree, 'Tk86::DirTree' );
is     ( $tree->cget ('-directory'), $tree->fullpath ($dir), 'directory option' );
ok     ( $tree->infoExists ( $tree->fullpath ($dir) ), 'root directory entry' );
my @names = $tree->dirnames ($dir);
ok ( ( grep { $_ eq 'alpha' } @names ), 'dirnames lists alpha' );
ok ( $tree->has_subdir ($dir),          'has_subdir' );
is ( $tree->sortmode, 'name', 'default DirTree sort is by name' );
my @sorted = $tree->dirnames ($dir);
is_deeply (
    [@sorted],
    [ 'Aardvark', 'alpha', 'beta' ],
    'DirTree dirnames sorts case-insensitively'
);
$tree->configure ( -sort => 'type' );
is ( $tree->cget ('-sort'), 'type', 'DirTree sort option follows configure' );
$tree->sortmode ('name');

$tree->directory ($dir);
is ( $tree->directory, $tree->fullpath ($dir), 'directory accessor' );

my $dialog = $mw->DirTreeDialog ( -initialdir => $dir );
isa_ok ( $dialog, 'Tk86::DirTreeDialog' );
$mw->after ( 50, sub { $dialog->{ok} = 1 } );
my $selected = $dialog->Show;
is ( $selected, $dialog->{curr_dir}, 'DirTreeDialog Show returns current directory' );

$mw->destroy;
done_testing ();
