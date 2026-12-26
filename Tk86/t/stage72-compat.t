use v5.44;
use Test::More;
use File::Spec;
use File::Temp qw(tempdir);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. HList entry insertion order, parent validation, and duplicates.
{
    my $list = $mw->HList ( -itemtype => 'text' );
    $list->add ( 'a', -text => 'A' );
    $list->add ( 'b', -text => 'B' );
    $list->add ( 'c', -text => 'C' );
    is_deeply ( [ $list->infoChildren ('') ], [ 'a', 'b', 'c' ], 'HList initial top-level order' );

    $list->add ( 'd', -text => 'D', -before => 'b' );
    is_deeply (
        [ $list->infoChildren ('') ],
        [ 'a', 'd', 'b', 'c' ],
        'HList -before inserts before sibling'
    );
    ok (
        !eval { $list->entrycget ( 'd', '-before' ); 1 },
        'HList -before is a creation-only insertion option'
    );
    like ( $@, qr/unknown option "-before"/, 'HList -before is not queryable' );

    $list->add ( 'e', -text => 'E', -after => 'a' );
    $list->add ( 'f', -text => 'F', -at    => 0 );
    $list->add ( 'g', -text => 'G', -at    => 99 );
    $list->add ( 'h', -text => 'H', -at    => -1 );
    $list->add ( 'i', -text => 'I', -after => 'e' );
    is_deeply (
        [ $list->infoChildren ('') ],
        [ 'f', 'a', 'e', 'i', 'd', 'b', 'c', 'g', 'h' ],
        'HList -after/-at/-before ordering and out-of-range append'
    );

    my $duplicate = eval { $list->add ( 'b', -text => 'again' ); 1 };
    ok   ( !$duplicate, 'HList duplicate add fails' );
    like ( $@, qr/already exists/, 'HList duplicate add error' );
    is_deeply (
        [ $list->infoChildren ('') ],
        [ 'f', 'a', 'e', 'i', 'd', 'b', 'c', 'g', 'h' ],
        'HList duplicate add does not mutate entries'
    );

    my $missing_parent = eval { $list->add ( 'missing.child', -text => 'x' ); 1 };
    ok   ( !$missing_parent, 'HList add rejects a missing parent' );
    like ( $@, qr/parent element "missing" does not exist/, 'HList missing parent error' );

    my $missing_before = eval { $list->add ( 'z', -text => 'Z', -before => 'nope' ); 1 };
    ok   ( !$missing_before, 'HList -before rejects a missing target' );
    like ( $@, qr/Entry "nope" not found/, 'HList missing -before target error' );
    ok   ( !$list->infoExists ('z'), 'HList failed -before does not add entry' );

    my $wrong_parent_before = eval { $list->add ( 'a.child', -text => 'x', -before => 'b' ); 1 };
    ok   ( !$wrong_parent_before, 'HList -before enforces the same parent' );
    like ( $@, qr/cannot add entry before "b"/, 'HList cross-parent -before error' );

    my $wrong_parent_after = eval { $list->add ( 'a.child', -text => 'x', -after => 'b' ); 1 };
    ok   ( !$wrong_parent_after, 'HList -after enforces the same parent' );
    like ( $@, qr/cannot add entry after "b"/, 'HList cross-parent -after error' );

    my $bad_at = eval { $list->add ( 'z', -text => 'Z', -at => 'bad' ); 1 };
    ok   ( !$bad_at, 'HList -at rejects non-numeric positions' );
    like ( $@, qr/'bad' isn't numeric/, 'HList -at numeric error' );

    my $p0 = $list->addchild ( 'a', -text => 'first' );
    is ( $p0,                                 'a.0',   'HList addchild creates parent.0' );
    is ( $list->entrycget ( 'a.0', '-text' ), 'first', 'HList addchild stores initial text' );
    my $p1 = $list->addchild ( 'a', -text => 'second' );
    is ( $p1, 'a.1', 'HList addchild increments numeric child name' );
    my $p2 = $list->addchild ( 'a', -at => 0, -text => 'zero' );
    is ( $p2, 'a.2', 'HList addchild accepts -at and keeps generated name' );
    my $p3 = $list->addchild ( 'a', -before => 'a.1', -text => 'middle' );
    is ( $p3, 'a.3', 'HList addchild accepts -before' );
    is_deeply (
        [ $list->infoChildren ('a') ],
        [ 'a.2', 'a.0', 'a.3', 'a.1' ],
        'HList addchild insertion options reorder children'
    );
    is ( $list->entrycget ( 'a.2', '-text' ), 'zero', 'HList addchild applies -text option' );

    my $bad_child = eval { $list->addchild ( 'nope', -text => 'x' ); 1 };
    ok   ( !$bad_child, 'HList addchild rejects a missing parent' );
    like ( $@, qr/parent element "nope" does not exist/, 'HList addchild missing parent error' );

    my $collision_list = $mw->HList ( -itemtype => 'text' );
    $collision_list->add ( 'p',   -text => 'P' );
    $collision_list->add ( 'p.1', -text => 'one' );
    my $collision = eval { $collision_list->addchild ( 'p', -text => 'auto' ); 1 };
    ok        ( !$collision, 'HList addchild reports generated-name collision' );
    like      ( $@, qr/element "p\.1" already exists/, 'HList addchild collision error' );
    is_deeply ( [ $collision_list->infoChildren ('p') ],
        ['p.1'], 'HList addchild collision leaves children unchanged' );

    my $sequence   = $mw->HList ( -itemtype => 'text' );
    my $first_top  = $sequence->addchild ('');
    my $second_top = $sequence->addchild ( undef, -text => 'top' );
    is ( $first_top,                            '0', 'HList top-level addchild starts at 0' );
    is ( $second_top,                           '1', 'HList top-level addchild increments' );
    is ( $sequence->entrycget ( '0', '-text' ), '',  'HList addchild default text is empty' );
    is ( $sequence->entrycget ( '1', '-text' ),
        'top', 'HList addchild passes -text with undef parent' );

    my $deleted = $mw->HList ( -itemtype => 'text' );
    $deleted->add ( 'p', -text => 'P' );
    my $child = $deleted->addchild ( 'p', -text => 'one' );
    $deleted->delete ( 'entry', $child );
    is ( $deleted->addchild ( 'p', -text => 'two' ),
        'p.1', 'HList addchild sequence does not reuse deleted child name' );
}

# 2. HList slash separator root path contract.
{
    my $slash = $mw->HList ( -itemtype => 'text', -separator => '/' );
    $slash->add ( '/',        -text => '/' );
    $slash->add ( '/tmp',     -text => 'tmp' );
    $slash->add ( '/tmp/foo', -text => 'foo' );
    is_deeply ( [ $slash->infoChildren ('') ],
        ['/'], 'HList slash separator exposes root as the only top-level entry' );
    is_deeply ( [ $slash->infoChildren ('/') ],
        ['/tmp'], 'HList slash separator attaches /tmp under root' );
    is_deeply ( [ $slash->infoChildren ('/tmp') ],
        ['/tmp/foo'], 'HList slash separator attaches nested path correctly' );
    is ( $slash->info ( 'parent', '/' ),        '',     'HList root parent is empty' );
    is ( $slash->info ( 'parent', '/tmp' ),     '/',    'HList /tmp parent is root' );
    is ( $slash->info ( 'parent', '/tmp/foo' ), '/tmp', 'HList nested parent path' );

    my $missing = eval { $slash->add ( '/nope/child', -text => 'child' ); 1 };
    ok ( !$missing, 'HList slash separator validates parent' );
    like (
        $@,
        qr/parent element "\/nope" does not exist/,
        'HList slash separator missing parent error'
    );
}

# 3. Dirlist file classification and root path chain.
{
    my $dir = tempdir ( CLEANUP => 1 );
    mkdir "$dir/sub" or die $!;
    for my $spec (
        [ 'readme.txt', "text\n" ],
        [ 'code.c',     "int main(void) { return 0; }\n" ],
        [ 'data.bin',   "\x00\x01\x02" ],
        )
    {
        my ( $name, $data ) = @{$spec};
        open( my $fh, '>', "$dir/$name" ) or die $!;
        print {$fh} $data;
        close($fh);
    }

    my $list = $mw->Dirlist ( -directory => $dir );
    my $full = $list->fullpath ($dir);
    ok ( $list->infoExists ('/'), 'Dirlist adds root / entry' );
    is_deeply ( [ $list->infoChildren ('') ],
        ['/'], 'Dirlist root path chain has a single top-level root' );
    ok ( $list->infoExists ('/tmp'), 'Dirlist path chain includes /tmp' );
    is ( $list->info ( 'parent', '/tmp' ), '/', 'Dirlist /tmp parent is root' );
    my $parent = $full =~ s{/[^/]+\z}{}r;
    is ( $list->info ( 'parent', $full ),
        $parent, 'Dirlist target directory parent follows the path chain' );

    my $active = $list->getimage ('act_fold');
    is ( $list->entrycget ( $full, '-image' )->Name,
        $active->Name, 'Dirlist selected directory keeps active folder icon' );

    for my $spec (
        [ 'sub',        'folder' ],
        [ 'readme.txt', 'textfile' ],
        [ 'code.c',     'srcfile' ],
        [ 'data.bin',   'file' ],
        )
    {
        my ( $name, $icon ) = @{$spec};
        my $path  = File::Spec->catfile ( $full, $name );
        my $image = $list->entrycget ( $path, '-image' );
        isa_ok ( $image, 'Tk86::Image', "Dirlist $name entry image" );
        is     ( $image->Name, $list->getimage ($icon)->Name, "Dirlist $name uses $icon image" );
        is     ( $list->choose_image ($path), $icon, "Dirlist choose_image classifies $name" );
    }
    my $folder_name = $list->getimage ('folder')->Name;
    my $text_name   = $list->getimage ('textfile')->Name;
    my $source_name = $list->getimage ('srcfile')->Name;
    my $file_name   = $list->getimage ('file')->Name;
    isnt ( $folder_name, $text_name,   'Dirlist folder and textfile icons differ' );
    isnt ( $text_name,   $source_name, 'Dirlist textfile and srcfile icons differ' );
    isnt ( $source_name, $file_name,   'Dirlist srcfile and file icons differ' );
}

# 4. DirTree root path, modes, and sorted insertion contract.
{
    my $dir = tempdir ( CLEANUP => 1 );
    mkdir "$dir/alpha" or die $!;
    mkdir "$dir/beta"  or die $!;

    my $tree = $mw->DirTree ( -directory => $dir );
    my $full = $tree->fullpath ($dir);
    ok        ( $tree->infoExists ('/'), 'DirTree includes root / entry' );
    is        ( $tree->entrycget ( '/', '-text' ), '/', 'DirTree root text' );
    is        ( $tree->info ( 'parent', '/' ),     '',  'DirTree root parent is empty' );
    is_deeply ( [ $tree->infoChildren ('') ],  ['/'], 'DirTree root is the only top-level entry' );
    is_deeply ( [ $tree->infoChildren ('/') ], ['/tmp'], 'DirTree /tmp is a child of root' );
    is        ( $tree->info ( 'parent', '/tmp' ), '/', 'DirTree /tmp parent is root' );
    my $parent = $full =~ s{/[^/]+\z}{}r;
    is ( $tree->info ( 'parent', $full ),
        $parent, 'DirTree target directory parent follows the path chain' );
    is (
        $tree->entrycget ( $full, '-text' ),
        ( split m{/}, $full )[-1],
        'DirTree target directory text is its basename'
    );

    is ( $tree->getmode ('/'),    'open',  'DirTree root mode is open' );
    is ( $tree->getmode ('/tmp'), 'open',  'DirTree /tmp mode is open' );
    is ( $tree->getmode ($full),  'close', 'DirTree target directory starts closed' );
    ok ( $tree->indicatorExists ($full), 'DirTree target directory has an indicator' );
    is ( $tree->infoHidden ("$full/alpha"), 0,
        'DirTree closed target keeps child entries visible' );
    is ( $tree->getmode ("$full/alpha"), 'none', 'DirTree leaf directory has no mode' );
    ok ( !$tree->indicatorExists ("$full/alpha"), 'DirTree leaf directory has no indicator' );
    is_deeply (
        [ $tree->infoChildren ($full) ],
        [ "$full/alpha", "$full/beta" ],
        'DirTree directory children are sorted by name'
    );

    my $root_indicator = $tree->indicatorCget ( '/', '-text' );
    is ( $root_indicator, '+', 'DirTree openable root indicator uses plus text' );
    my $closed_indicator = $tree->indicatorCget ( $full, '-text' );
    is ( $closed_indicator, '-', 'DirTree expanded target indicator uses minus text' );

    mkdir "$dir/zeta"       or die $!;
    mkdir "$dir/zeta/child" or die $!;
    mkdir "$dir/aaa"        or die $!;
    $tree->add_to_tree ( "$full/zeta", 'zeta', $full );
    $tree->add_to_tree ( "$full/aaa",  'aaa',  $full );
    is_deeply (
        [ $tree->infoChildren ($full) ],
        [ "$full/aaa", "$full/alpha", "$full/beta", "$full/zeta" ],
        'DirTree add_to_tree inserts siblings in sorted order'
    );
    is ( $tree->getmode ("$full/zeta"),
        'open', 'DirTree add_to_tree opens a directory with subdirectories' );
    ok ( $tree->indicatorExists ("$full/zeta"),
        'DirTree add_to_tree creates indicator for non-empty directory' );
    is ( $tree->add_to_tree ( "$full/aaa", 'ignored', $full ),
        "$full/aaa", 'DirTree add_to_tree returns existing entry unchanged' );
    is_deeply (
        [ $tree->infoChildren ($full) ],
        [ "$full/aaa", "$full/alpha", "$full/beta", "$full/zeta" ],
        'DirTree duplicate add_to_tree does not add an entry'
    );

    $tree->close ($full);
    is ( $tree->getmode ($full), 'open',       'DirTree close changes target mode to openable' );
    is ( $tree->infoHidden ("$full/alpha"), 1, 'DirTree close hides target children' );
    $tree->open ($full);
    is ( $tree->getmode ($full), 'close',      'DirTree open changes target mode to expanded' );
    is ( $tree->infoHidden ("$full/alpha"), 0, 'DirTree open shows target children' );
}

$mw->destroy;
done_testing ();
