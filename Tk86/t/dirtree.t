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

my $link_dir = File::Spec->catdir ( $dir, 'linkdir' );
if ( symlink( 'alpha', $link_dir ) ) {
    my $link_tree = $mw->DirTree (
        -directory    => $dir,
        -showsymlinks => 1,
    );
    my $link_full = File::Spec->catdir ( $link_tree->fullpath ($dir), 'linkdir' );
    is ( $link_tree->entrycget ( $link_full, '-text' ),
        'linkdir@', 'DirTree marks symbolic directory links' );
    is ( $link_tree->cget ('-showsymlinks'), 1, 'DirTree showsymlinks option' );
    $link_tree->configure ( -showsymlinks => 0 );
    is ( $link_tree->entrycget ( $link_full, '-text' ),
        'linkdir', 'DirTree hides the symlink marker when disabled' );
    $link_tree->destroy;
}
else {
    skip 'symlink is not available', 3;
}

my $dialog = $mw->DirTreeDialog (
    -initialdir   => $dir,
    -showhidden   => 1,
    -sort         => 'size',
    -showsymlinks => 1,
);
isa_ok ( $dialog, 'Tk86::DirTreeDialog' );
is     ( $dialog->tree->cget ('-showhidden'),   1,      'DirTreeDialog forwards showhidden' );
is     ( $dialog->tree->cget ('-sort'),         'size', 'DirTreeDialog forwards sort' );
is     ( $dialog->tree->cget ('-showsymlinks'), 1,      'DirTreeDialog forwards showsymlinks' );
$mw->after ( 50, sub { $dialog->{ok} = 1 } );
my $selected = $dialog->Show;
is ( $selected, $dialog->{curr_dir}, 'DirTreeDialog Show returns current directory' );

$mw->destroy;
done_testing ();
