use v5.44;
use utf8;
use Cwd        qw(getcwd);
use File::Temp qw(tempdir);
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $dir = tempdir ( CLEANUP => 1 );
mkdir "$dir/alpha"                   or die $!;
mkdir "$dir/beta"                    or die $!;
open( my $fh, '>', "$dir/file.txt" ) or die $!;
print {$fh} "hello\n";
close($fh);

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. Dirlist Tk 8.4 defaults and option metadata.
{
    my $list = $mw->Dirlist ( -directory => $dir );
    is (
        $list->cget ('-directory'),
        $list->fullpath ($dir),
        'Dirlist directory resolves the configured directory'
    );
    is ( $list->cget ('-sort'),         'name', 'Dirlist sort default' );
    is ( $list->cget ('-showsymlinks'), 0,      'Dirlist showsymlinks default' );
    is ( $list->cget ('-lazyload'),     0,      'Dirlist lazyload default' );
    is ( $list->cget ('-batchsize'),    200,    'Dirlist batchsize default' );

    my $dir_row = $list->configure ('-directory');
    is ( $dir_row->[0], '-directory',           'Dirlist directory row option' );
    is ( $dir_row->[1], 'directory',            'Dirlist directory database name' );
    is ( $dir_row->[2], 'Directory',            'Dirlist directory class name' );
    is ( $dir_row->[3], '.',                    'Dirlist directory row default' );
    is ( $dir_row->[4], $list->fullpath ($dir), 'Dirlist directory row current' );

    my $sort_row = $list->configure ('-sort');
    is ( $sort_row->[1], 'sort', 'Dirlist sort database name' );
    is ( $sort_row->[2], 'Sort', 'Dirlist sort class name' );
    is ( $sort_row->[3], 'name', 'Dirlist sort row default' );
    is ( $sort_row->[4], 'name', 'Dirlist sort row current' );

    my $symlink_row = $list->configure ('-showsymlinks');
    is ( $symlink_row->[1], 'showsymlinks', 'Dirlist showsymlinks database name' );
    is ( $symlink_row->[2], 'Showsymlinks', 'Dirlist showsymlinks class name' );
    is ( $symlink_row->[3], 0,              'Dirlist showsymlinks row default' );
    is ( $symlink_row->[4], 0,              'Dirlist showsymlinks row current' );

    my $lazy_row = $list->configure ('-lazyload');
    is ( $lazy_row->[1], 'lazyload', 'Dirlist lazyload database name' );
    is ( $lazy_row->[2], 'Lazyload', 'Dirlist lazyload class name' );
    is ( $lazy_row->[3], 0,          'Dirlist lazyload row default' );
    is ( $lazy_row->[4], 0,          'Dirlist lazyload row current' );

    my $batch_row = $list->configure ('-batchsize');
    is ( $batch_row->[1], 'batchsize', 'Dirlist batchsize database name' );
    is ( $batch_row->[2], 'Batchsize', 'Dirlist batchsize class name' );
    is ( $batch_row->[3], 200,         'Dirlist batchsize row default' );
    is ( $batch_row->[4], 200,         'Dirlist batchsize row current' );

    my $map = row_map ($list);
    for my $option (qw(-directory -sort -showsymlinks -lazyload -batchsize)) {
        ok ( exists $map->{$option}, "Dirlist configure exposes $option" );
    }
    is ( $map->{'-directory'}->[3], '.',    'Dirlist configure list directory default' );
    is ( $map->{'-sort'}->[4],      'name', 'Dirlist configure list sort value' );
    is ( $map->{'-batchsize'}->[4], 200,    'Dirlist configure list batchsize value' );
    ok ( ( grep { $_ eq 'folder' } map { $list->getimage ('folder') ? 'folder' : () } 1 ),
        'Dirlist exposes folder icon helper' );
    $list->destroy;
}

# 2. Dirlist constructor options and configure propagation.
{
    my $list = $mw->Dirlist (
        -directory    => $dir,
        -sort         => 'none',
        -showsymlinks => 1,
        -lazyload     => 1,
        -batchsize    => 5,
    );
    is ( $list->cget ('-sort'),         'none', 'Dirlist constructor sort' );
    is ( $list->cget ('-showsymlinks'), 1,      'Dirlist constructor showsymlinks' );
    is ( $list->cget ('-lazyload'),     1,      'Dirlist constructor lazyload' );
    is ( $list->cget ('-batchsize'),    5,      'Dirlist constructor batchsize' );

    $list->configure (
        -sort         => 'size',
        -showsymlinks => 0,
        -lazyload     => 0,
        -batchsize    => 25,
    );
    is ( $list->cget ('-sort'),                'size', 'Dirlist configure sort' );
    is ( $list->cget ('-showsymlinks'),        0,      'Dirlist configure showsymlinks' );
    is ( $list->cget ('-lazyload'),            0,      'Dirlist configure lazyload' );
    is ( $list->cget ('-batchsize'),           25,     'Dirlist configure batchsize' );
    is ( $list->configure ('-sort')->[4],      'size', 'Dirlist configure row reflects sort' );
    is ( $list->configure ('-batchsize')->[4], 25,     'Dirlist configure row reflects batchsize' );

    my $other = tempdir ( CLEANUP => 1 );
    mkdir "$other/gamma" or die $!;
    $list->configure ( -directory => $other );
    is (
        $list->cget ('-directory'),
        $list->fullpath ($other),
        'Dirlist configure directory updates current directory'
    );
    is (
        $list->configure ('-directory')->[4],
        $list->fullpath ($other),
        'Dirlist configure row reflects directory'
    );
    $list->destroy;
}

# 3. DirTree Tk 8.4 defaults and option metadata.
{
    my $tree = $mw->DirTree ( -directory => $dir );
    my $full = $tree->fullpath ($dir);
    is ( $tree->cget ('-directory'),    $full,    'DirTree directory resolves current path' );
    is ( $tree->cget ('-value'),        $full,    'DirTree value aliases directory' );
    is ( $tree->cget ('-showhidden'),   0,        'DirTree showhidden default' );
    is ( $tree->cget ('-dircmd'),       undef,    'DirTree dircmd default' );
    is ( $tree->cget ('-image'),        'folder', 'DirTree image default' );
    is ( $tree->cget ('-sort'),         'name',   'DirTree sort default' );
    is ( $tree->cget ('-showsymlinks'), 0,        'DirTree showsymlinks default' );

    my $dir_row = $tree->configure ('-directory');
    is ( $dir_row->[0], '-directory', 'DirTree directory row option' );
    is ( $dir_row->[1], 'directory',  'DirTree directory database name' );
    is ( $dir_row->[2], 'Directory',  'DirTree directory class name' );
    is ( $dir_row->[3], '.',          'DirTree directory row default' );
    is ( $dir_row->[4], $full,        'DirTree directory row current' );

    my $value_row = $tree->configure ('-value');
    is ( $value_row->[0], '-value',     'DirTree value row option' );
    is ( $value_row->[1], '-directory', 'DirTree value row alias target' );
    is ( $value_row->[2], 'Directory',  'DirTree value row class' );
    is ( $value_row->[3], '.',          'DirTree value row default' );
    is ( $value_row->[4], $full,        'DirTree value row current' );

    my $showhidden_row = $tree->configure ('-showhidden');
    is ( $showhidden_row->[1], 'showHidden', 'DirTree showhidden database name' );
    is ( $showhidden_row->[2], 'ShowHidden', 'DirTree showhidden class name' );
    is ( $showhidden_row->[3], 0,            'DirTree showhidden row default' );
    is ( $showhidden_row->[4], 0,            'DirTree showhidden row current' );

    my $dircmd_row = $tree->configure ('-dircmd');
    is ( $dircmd_row->[1], 'dirCmd', 'DirTree dircmd database name' );
    is ( $dircmd_row->[2], 'DirCmd', 'DirTree dircmd class name' );
    is ( $dircmd_row->[3], undef,    'DirTree dircmd row default' );

    my $image_row = $tree->configure ('-image');
    is ( $image_row->[1], 'image',  'DirTree image database name' );
    is ( $image_row->[2], 'Image',  'DirTree image class name' );
    is ( $image_row->[3], 'folder', 'DirTree image row default' );
    is ( $image_row->[4], 'folder', 'DirTree image row current' );

    my $sort_row = $tree->configure ('-sort');
    is ( $sort_row->[1], 'sort', 'DirTree sort database name' );
    is ( $sort_row->[2], 'Sort', 'DirTree sort class name' );
    is ( $sort_row->[3], 'name', 'DirTree sort row default' );

    my $symlink_row = $tree->configure ('-showsymlinks');
    is ( $symlink_row->[1], 'showsymlinks', 'DirTree showsymlinks database name' );
    is ( $symlink_row->[2], 'Showsymlinks', 'DirTree showsymlinks class name' );
    is ( $symlink_row->[3], 0,              'DirTree showsymlinks row default' );

    my $map = row_map ($tree);
    for my $option (qw(-directory -value -showhidden -dircmd -image -sort -showsymlinks)) {
        ok ( exists $map->{$option}, "DirTree configure exposes $option" );
    }
    is ( $map->{'-directory'}->[3], '.',      'DirTree configure list directory default' );
    is ( $map->{'-image'}->[3],     'folder', 'DirTree configure list image default' );
    is ( $map->{'-sort'}->[4],      'name',   'DirTree configure list sort value' );
    $tree->destroy;
}

# 4. DirTree constructor options and configure propagation.
{
    my $callback = sub { return @_ };
    my $tree     = $mw->DirTree (
        -directory    => $dir,
        -showhidden   => 1,
        -dircmd       => $callback,
        -image        => 'folder',
        -sort         => 'none',
        -showsymlinks => 1,
    );
    is ( $tree->cget ('-showhidden'),       1,         'DirTree constructor showhidden' );
    is ( $tree->cget ('-dircmd'),           $callback, 'DirTree constructor dircmd' );
    is ( $tree->cget ('-image'),            'folder',  'DirTree constructor image' );
    is ( $tree->cget ('-sort'),             'none',    'DirTree constructor sort' );
    is ( $tree->cget ('-showsymlinks'),     1,         'DirTree constructor showsymlinks' );
    is ( $tree->configure ('-dircmd')->[4], $callback, 'DirTree configure row reflects dircmd' );

    $tree->configure (
        -showhidden   => 0,
        -dircmd       => undef,
        -image        => 'folder',
        -sort         => 'date',
        -showsymlinks => 0,
    );
    is ( $tree->cget ('-showhidden'),     0,        'DirTree configure showhidden' );
    is ( $tree->cget ('-dircmd'),         undef,    'DirTree configure clears dircmd' );
    is ( $tree->cget ('-image'),          'folder', 'DirTree configure image' );
    is ( $tree->cget ('-sort'),           'date',   'DirTree configure sort' );
    is ( $tree->cget ('-showsymlinks'),   0,        'DirTree configure showsymlinks' );
    is ( $tree->configure ('-sort')->[4], 'date',   'DirTree configure row reflects sort' );

    my $other = tempdir ( CLEANUP => 1 );
    mkdir "$other/gamma" or die $!;
    $tree->configure ( -value => $other );
    is (
        $tree->cget ('-directory'),
        $tree->fullpath ($other),
        'DirTree configure value updates directory'
    );
    is (
        $tree->cget ('-value'),
        $tree->fullpath ($other),
        'DirTree configure value updates value alias'
    );
    is (
        $tree->configure ('-value')->[4],
        $tree->fullpath ($other),
        'DirTree configure value row reflects directory'
    );
    $tree->destroy;
}

$mw->destroy;
done_testing ();
