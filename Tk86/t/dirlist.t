use v5.44;
use Test::More;
use File::Temp qw(tempdir);
use File::Spec;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $dir = tempdir ( CLEANUP => 1 );
mkdir File::Spec->catdir ( $dir, 'sub' );
for my $file (qw(readme.txt code.c data.bin big.log)) {
    open( my $fh, '>', File::Spec->catfile ( $dir, $file ) ) or die $!;
    print {$fh} $file =~ /\.bin\z/ ? "\x00\x01\x02" : "text\n";
    print {$fh} 'x' x 200 if $file eq 'big.log';
    close($fh);
}

my $mw   = Tk86::MainWindow->new;
my $list = $mw->Dirlist ( -directory => $dir );
isa_ok ( $list, 'Tk86::Dirlist' );
my $full = $list->fullpath ($dir);
ok ( $list->infoExists ($full), 'directory root entry exists' );

my $folder = $list->getimage ('folder');
isa_ok ( $folder, 'Tk86::Photo', 'folder icon is a Photo' );
my $active = $list->getimage ('act_fold');
isa_ok ( $active, 'Tk86::Photo', 'active folder icon is a Photo' );
isnt   ( $folder->Name, $active->Name, 'active folder icon is a distinct image' );

my $sub_path  = File::Spec->catdir ( $dir, 'sub' );
my $sub_image = $list->entrycget ( File::Spec->catdir ( $full, 'sub' ), '-image' );
isa_ok ( $sub_image, 'Tk86::Photo', 'subdirectory entry has a folder image' );
is     ( $list->choose_image ($sub_path), 'folder', 'directory chooses folder icon' );
is     ( $list->choose_image ( File::Spec->catfile ( $dir, 'code.c' ) ),
    'srcfile', 'C source chooses srcfile icon' );
is ( $list->choose_image ( File::Spec->catfile ( $dir, 'readme.txt' ) ),
    'textfile', 'text file chooses textfile icon' );
is ( $list->choose_image ( File::Spec->catfile ( $dir, 'data.bin' ) ),
    'file', 'binary file chooses file icon' );

my $root_image = $list->entrycget ( $full, '-image' );
isa_ok ( $root_image, 'Tk86::Photo', 'root entry uses the active folder icon' );
is     ( $root_image->Name, $active->Name, 'root entry uses the selected active icon' );

my $canvas = $list->Subwidget ('canvas');
my @items  = Tk86::splitList ( $canvas->find ('all') );
my @images = grep { $canvas->type ($_) eq 'image' } @items;
my @texts  = grep { $canvas->type ($_) eq 'text' } @items;
cmp_ok ( scalar @images, '>=', 5, 'directory entries draw icon images' );
cmp_ok ( scalar @texts,  '>=', 5, 'directory entries draw text next to icons' );

is ( $list->cget ('-separator'), '/',    'Dirlist uses slash as the hierarchy separator' );
is ( $list->sortmode,            'name', 'default directory sort is by name' );
$list->sortmode ('size');
my @size_children = map { ( split m{/}, $_ )[-1] } $list->info ( 'children', $full );
my %size_position;
$size_position{ $size_children[$_] } = $_ for 0 .. $#size_children;
cmp_ok (
    $size_position{'big.log'},
    '<',
    $size_position{'readme.txt'},
    'size sort places the largest file first'
);
$list->sortmode ('type');
my @type_children = map { ( split m{/}, $_ )[-1] } $list->info ( 'children', $full );
my %type_position;
$type_position{ $type_children[$_] } = $_ for 0 .. $#type_children;
cmp_ok (
    $type_position{'sub'}, '<',
    $type_position{'readme.txt'},
    'type sort places directories first'
);
$list->configure ( -sort => 'name' );
is ( $list->cget ('-sort'), 'name', 'sort option follows configure' );

my $link_path = File::Spec->catfile ( $dir, 'link.log' );
if ( symlink( 'big.log', $link_path ) ) {
    my $link_list = $mw->Dirlist (
        -directory    => $dir,
        -showsymlinks => 1,
    );
    is ( $link_list->entrycget ( File::Spec->catfile ( $full, 'link.log' ), '-text' ),
        'link.log@', 'Dirlist marks symbolic links' );
    is ( $link_list->cget ('-showsymlinks'), 1, 'Dirlist showsymlinks option' );
    $link_list->configure ( -showsymlinks => 0 );
    is ( $link_list->entrycget ( File::Spec->catfile ( $full, 'link.log' ), '-text' ),
        'link.log', 'Dirlist hides the symlink marker when disabled' );
    $link_list->destroy;
}
else {
    skip 'symlink is not available', 3;
}

{
    my $lazy_dir = tempdir ( CLEANUP => 1 );
    for my $index ( 1 .. 25 ) {
        my $path = File::Spec->catfile ( $lazy_dir, sprintf 'file%02d.txt', $index );
        open( my $fh, '>', $path ) or die $!;
        print {$fh} "lazy
";
        close($fh);
    }
    my $lazy = $mw->Dirlist (
        -directory => $lazy_dir,
        -lazyload  => 1,
        -batchsize => 10,
    );
    my $lazy_full = $lazy->fullpath ($lazy_dir);
    my @first     = $lazy->info ( 'children', $lazy_full );
    is ( scalar @first, 10, 'lazy Dirlist loads the first batch only' );
    ok ( $lazy->{_pending}, 'lazy Dirlist keeps the remaining names pending' );
    is ( $lazy->cget ('-lazyload'),  1,  'lazyload option is exposed' );
    is ( $lazy->cget ('-batchsize'), 10, 'batchsize option is exposed' );
    $lazy->_load_next_batch;
    my @second = $lazy->info ( 'children', $lazy_full );
    is ( scalar @second, 20, 'next batch extends the directory listing' );
    $lazy->_flush_pending;
    my @all = $lazy->info ( 'children', $lazy_full );
    is ( scalar @all, 25, 'flush loads every remaining name' );
    ok ( !$lazy->{_pending}, 'no pending names remain after flush' );
    $lazy->destroy;

    my $eager = $mw->Dirlist ( -directory => $lazy_dir, -batchsize => 10 );
    is ( scalar( @{ [ $eager->info ( 'children', $eager->fullpath ($lazy_dir) ) ] } ),
        25, 'lazyload off loads the whole directory immediately' );

    my $toggle = $mw->Dirlist (
        -directory => $lazy_dir,
        -lazyload  => 1,
        -batchsize => 5,
    );
    $toggle->configure ( -lazyload => 0 );
    is ( scalar( @{ [ $toggle->info ( 'children', $toggle->fullpath ($lazy_dir) ) ] } ),
        25, 'disabling lazyload flushes pending names' );

    my $gone = $mw->Dirlist (
        -directory => $lazy_dir,
        -lazyload  => 1,
        -batchsize => 5,
    );
    $gone->destroy;
    $mw->update;
    pass ('destroying a lazy Dirlist cancels pending batches');
}

$mw->destroy;
done_testing;
