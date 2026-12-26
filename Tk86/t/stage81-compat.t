use v5.44;
use Test::More;
use Cwd              qw(abs_path);
use File::Temp       qw(tempdir);
use Tk86::MainWindow ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Stage81' );

# 1. Tree Tk 8.4 mode, indicator, callback, and autosetmode contracts.
{
    my $tree = $mw->Tree;
    $tree->pack;
    $mw->update;
    $tree->add ( 'root',     -text => 'root' );
    $tree->add ( 'root.a',   -text => 'a' );
    $tree->add ( 'root.b',   -text => 'b' );
    $tree->add ( 'root.b.c', -text => 'c' );

    is ( $tree->getmode ('root'), 'none', 'Tree initial mode is none' );
    ok ( !$tree->indicatorExists ('root'), 'Tree has no indicator before setmode' );

    is ( $tree->setmode ( 'root', 'open' ),        undef,  'Tree setmode open returns undef' );
    is ( $tree->getmode ('root'),                  'open', 'Tree setmode open sets open mode' );
    is ( $tree->indicatorCget ( 'root', '-text' ), '+',    'Tree open mode indicator is plus' );
    is ( $tree->infoHidden ('root.a'),             0, 'Tree setmode open leaves children visible' );

    is ( $tree->setmode ( 'root', 'close' ),       undef,   'Tree setmode close returns undef' );
    is ( $tree->getmode ('root'),                  'close', 'Tree setmode close sets close mode' );
    is ( $tree->indicatorCget ( 'root', '-text' ), '-',     'Tree close mode indicator is minus' );
    is ( $tree->infoHidden ('root.a'), 0, 'Tree setmode close leaves children visible' );

    $tree->hide ( 'entry', 'root.a' );
    is ( $tree->open ('root'),         undef, 'Tree open when already expanded returns undef' );
    is ( $tree->infoHidden ('root.a'), 1,     'Tree open on close mode does nothing' );

    $tree->setmode ( 'root', 'open' );
    is ( $tree->open ('root'),    undef,   'Tree open returns undef' );
    is ( $tree->getmode ('root'), 'close', 'Tree open switches openable entry to expanded mode' );
    is ( $tree->indicatorCget ( 'root', '-text' ), '-', 'Tree open shows minus indicator' );
    is ( $tree->infoHidden ('root.a'), 0, 'Tree default opencmd shows hidden children' );

    is ( $tree->close ('root'),   undef,  'Tree close returns undef' );
    is ( $tree->getmode ('root'), 'open', 'Tree close switches expanded entry to openable mode' );
    is ( $tree->indicatorCget ( 'root', '-text' ), '+', 'Tree close shows plus indicator' );
    is ( $tree->infoHidden ('root.a'),             1,   'Tree default closecmd hides children' );
    ok ( $tree->infoExists ('root.a'), 'Tree close keeps hidden entries' );

    is ( $tree->OpenCmd ('root'),      undef,  'Tree OpenCmd returns undef' );
    is ( $tree->getmode ('root'),      'open', 'Tree OpenCmd keeps mode' );
    is ( $tree->infoHidden ('root.a'), 0,      'Tree OpenCmd shows direct children' );

    is ( $tree->CloseCmd ('root'),     undef,  'Tree CloseCmd returns undef' );
    is ( $tree->getmode ('root'),      'open', 'Tree CloseCmd keeps mode' );
    is ( $tree->infoHidden ('root.a'), 1,      'Tree CloseCmd hides direct children' );

    is ( $tree->setmode ( 'root', 'none' ), undef,  'Tree setmode none returns undef' );
    is ( $tree->getmode ('root'),           'none', 'Tree setmode none clears mode' );
    ok ( !$tree->indicatorExists ('root'), 'Tree setmode none deletes indicator' );

    is ( $tree->_open ('root'),                    undef,   'Tree _open returns undef' );
    is ( $tree->getmode ('root'),                  'open',  'Tree _open updates mode' );
    is ( $tree->indicatorCget ( 'root', '-text' ), '+',     'Tree _open uses plus indicator' );
    is ( $tree->_close ('root'),                   undef,   'Tree _close returns undef' );
    is ( $tree->getmode ('root'),                  'close', 'Tree _close updates mode' );
    is ( $tree->indicatorCget ( 'root', '-text' ), '-',     'Tree _close uses minus indicator' );

    # autosetmode: hidden children imply openable, visible children imply expanded.
    $tree->setmode ( 'root',   'none' );
    $tree->setmode ( 'root.b', 'none' );
    $tree->show    ( 'entry', 'root.a', 'root.b', 'root.b.c' );
    is ( $tree->autosetmode,      undef,   'Tree autosetmode returns undef' );
    is ( $tree->getmode ('root'), 'close', 'Tree autosetmode marks visible children close' );
    is ( $tree->getmode ('root.b'),
        'close', 'Tree autosetmode marks nested visible children close' );
    is ( $tree->getmode ('root.a'), 'none', 'Tree autosetmode marks leaf none' );

    is ( $tree->setmode ( 'root.b', 'none' ), undef, 'Tree nested none returns undef' );
    $tree->hide ( 'entry', 'root.b.c' );
    is ( $tree->setmode ('root.b'), undef,  'Tree setmode entry autoset returns undef' );
    is ( $tree->getmode ('root.b'), 'open', 'Tree setmode entry with hidden child is openable' );
    is ( $tree->infoHidden ('root.b.c'), 1, 'Tree setmode entry keeps hidden child' );

    # Custom open/close callbacks own show/hide behavior.
    my ( $open_hits, $close_hits ) = ( 0, 0 );
    my $custom = $mw->Tree (
        -opencmd  => sub { $open_hits++ },
        -closecmd => sub { $close_hits++ },
    );
    $custom->add     ('r');
    $custom->add     ( 'r.c', -text => 'child' );
    $custom->setmode ( 'r', 'open' );
    $custom->hide    ( 'entry', 'r.c' );
    is ( $custom->open ('r'),         undef,   'Tree custom open returns undef' );
    is ( $open_hits,                  1,       'Tree custom opencmd runs' );
    is ( $custom->getmode ('r'),      'close', 'Tree custom open sets expanded mode' );
    is ( $custom->infoHidden ('r.c'), 1,       'Tree custom opencmd controls show itself' );
    $custom->setmode ( 'r', 'close' );
    $custom->show    ( 'entry', 'r.c' );
    is ( $custom->close ('r'),        undef,  'Tree custom close returns undef' );
    is ( $close_hits,                 1,      'Tree custom closecmd runs' );
    is ( $custom->getmode ('r'),      'open', 'Tree custom close sets openable mode' );
    is ( $custom->infoHidden ('r.c'), 0,      'Tree custom closecmd controls hide itself' );

    # IndicatorCmd events preserve logical mode; Activate invokes browsecmd.
    my $browse_entry;
    $custom->configure ( -browsecmd => sub { $browse_entry = $_[1] } );
    $custom->setmode   ( 'r', 'open' );
    is ( $custom->IndicatorCmd ( 'r', '<Arm>' ),  undef,  'Tree IndicatorCmd Arm returns undef' );
    is ( $custom->getmode ('r'),                  'open', 'Tree IndicatorCmd Arm keeps open mode' );
    is ( $custom->indicatorCget ( 'r', '-text' ), '+',    'Tree IndicatorCmd Arm keeps plus text' );
    is ( $custom->IndicatorCmd ( 'r', '<Disarm>' ),
        undef, 'Tree IndicatorCmd Disarm returns undef' );
    is ( $custom->getmode ('r'), 'open', 'Tree IndicatorCmd Disarm keeps open mode' );
    is ( $custom->IndicatorCmd ( 'r', '<Activate>' ),
        undef, 'Tree IndicatorCmd Activate returns undef' );
    is ( $custom->getmode ('r'), 'close', 'Tree IndicatorCmd Activate opens entry' );
    is ( $browse_entry,          'r',     'Tree IndicatorCmd Activate invokes browsecmd' );

    # Left/Right navigation follows Tk 8.4 open/close modes with default callbacks.
    $tree->setmode   ( 'root', 'close' );
    $tree->show      ( 'entry', 'root.a', 'root.b' );
    $tree->selection ( 'set', 'root' );
    is ( $tree->LeftRight (-1),        'root',  'Tree Left collapses expanded parent' );
    is ( $tree->getmode ('root'),      'open',  'Tree Left collapse sets openable mode' );
    is ( $tree->infoHidden ('root.a'), 1,       'Tree Left collapse hides children' );
    is ( $tree->LeftRight (1),         'root',  'Tree Right expands collapsed parent' );
    is ( $tree->getmode ('root'),      'close', 'Tree Right expand sets expanded mode' );
    is ( $tree->infoHidden ('root.a'), 0,       'Tree Right expand shows children' );

    is ( $custom->add_pathimage ( '^r$', 'openImg', 'closeImg' ),
        1, 'Tree add_pathimage returns new image spec count' );
    is ( $custom->add_pathimage ( '^r.c$', 'openImg2', 'closeImg2' ),
        2, 'Tree add_pathimage returns incremented image spec count' );

    $tree->destroy;
    $custom->destroy;
}

# 2. DirTree Tk 8.4 directory ordering, modes, and indicators.
{
    my $dir  = tempdir ( CLEANUP => 1 );
    my $full = abs_path ($dir);
    mkdir "$dir/beta"                    or die $!;
    mkdir "$dir/alpha"                   or die $!;
    mkdir "$dir/alpha/sub"               or die $!;
    mkdir "$dir/Gamma"                   or die $!;
    mkdir "$dir/Aardvark"                or die $!;
    open( my $fh, '>', "$dir/file.txt" ) or die $!;
    print {$fh} "data\n";
    close($fh);

    my $tree = $mw->DirTree ( -directory => $dir );
    $tree->pack;
    $mw->update;

    ok ( $tree->infoExists ($full), 'DirTree target directory entry exists' );
    is ( $tree->getmode ('/'),                    'open',  'DirTree root mode is openable' );
    is ( $tree->getmode ($full),                  'close', 'DirTree target starts expanded' );
    is ( $tree->getmode ("$full/alpha"),          'open',  'DirTree non-empty child is openable' );
    is ( $tree->getmode ("$full/beta"),           'none',  'DirTree leaf child has no mode' );
    is ( $tree->indicatorCget ( '/', '-text' ),   '+',     'DirTree root indicator is plus' );
    is ( $tree->indicatorCget ( $full, '-text' ), '-',     'DirTree target indicator is minus' );
    is ( $tree->indicatorCget ( "$full/alpha", '-text' ),
        '+', 'DirTree non-empty child indicator is plus' );
    ok ( !$tree->indicatorExists ("$full/beta"), 'DirTree leaf child has no indicator' );
    is ( $tree->infoHidden ("$full/alpha"), 0, 'DirTree target starts with visible children' );

    is_deeply (
        [ $tree->infoChildren ($full) ],
        [ "$full/Aardvark", "$full/Gamma", "$full/alpha", "$full/beta" ],
        'DirTree children sort by Tk 8.4 codepoint order'
    );
    is_deeply (
        [ $tree->dirnames ($full) ],
        [ 'Aardvark', 'Gamma', 'alpha', 'beta', 'file.txt' ],
        'DirTree dirnames sorts like Tk 8.4'
    );
    is ( scalar $tree->dirnames ($full), 5, 'DirTree dirnames scalar returns entry count' );
    is ( $tree->DirCmd ( $full, 0 ),     5, 'DirTree DirCmd scalar returns entry count' );

    is ( $tree->close ($full),                    undef,   'DirTree close returns undef' );
    is ( $tree->getmode ($full),                  'open',  'DirTree close sets openable mode' );
    is ( $tree->indicatorCget ( $full, '-text' ), '+',     'DirTree close sets plus indicator' );
    is ( $tree->infoHidden ("$full/alpha"),       1,       'DirTree close hides target children' );
    is ( $tree->open ($full),                     undef,   'DirTree open returns undef' );
    is ( $tree->getmode ($full),                  'close', 'DirTree open restores expanded mode' );
    is ( $tree->indicatorCget ( $full, '-text' ), '-', 'DirTree open restores minus indicator' );
    is ( $tree->infoHidden ("$full/alpha"),       0,   'DirTree open shows target children' );

    is ( $tree->OpenCmd ($full),            undef,   'DirTree OpenCmd returns undef' );
    is ( $tree->getmode ($full),            'close', 'DirTree OpenCmd keeps target mode' );
    is ( $tree->infoHidden ("$full/alpha"), 0,       'DirTree OpenCmd keeps children visible' );

    mkdir "$full/zeta" or die $!;
    my $inserted = $tree->add_to_tree ( "$full/zeta", 'zeta', $full );
    is ( $inserted, "$full/zeta", 'DirTree add_to_tree returns inserted path' );
    is_deeply (
        [ $tree->infoChildren ($full) ],
        [ "$full/Aardvark", "$full/Gamma", "$full/alpha", "$full/beta", "$full/zeta" ],
        'DirTree add_to_tree inserts in codepoint order'
    );
    is ( $tree->getmode ("$full/zeta"), 'none', 'DirTree new leaf directory has no mode' );
    ok ( !$tree->indicatorExists ("$full/zeta"), 'DirTree new leaf directory has no indicator' );

    $tree->destroy;
}

# 3. Dirlist Tk 8.4 codepoint ordering and path/query contracts.
{
    my $dir  = tempdir ( CLEANUP => 1 );
    my $full = abs_path ($dir);
    mkdir "$dir/beta"  or die $!;
    mkdir "$dir/alpha" or die $!;
    mkdir "$dir/Gamma" or die $!;
    for my $spec ( [ 'a.txt', "text\n" ], [ 'B.txt', "text\n" ], [ 'b.bin', "\0\1" ] ) {
        open( my $fh, '>', "$dir/$spec->[0]" ) or die $!;
        print {$fh} $spec->[1];
        close($fh);
    }

    my $list = $mw->Dirlist ( -directory => $dir );
    $list->pack;
    $mw->update;
    is ( $list->fullpath ($dir), $full, 'Dirlist fullpath resolves directory' );
    ok ( $list->infoExists ($full), 'Dirlist target directory exists' );
    is_deeply (
        [ $list->infoChildren ($full) ],
        [ "$full/B.txt", "$full/Gamma", "$full/a.txt", "$full/alpha", "$full/b.bin", "$full/beta" ],
        'Dirlist default name sort uses Tk 8.4 codepoint order'
    );
    is ( $list->choose_image ("$full/a.txt"), 'textfile', 'Dirlist text file icon' );
    is ( $list->choose_image ("$full/alpha"), 'folder',   'Dirlist directory icon' );

    $list->sortmode ('none');
    is ( $list->sortmode, 'none', 'Dirlist sortmode still accepts explicit modes' );
    $list->destroy;
}

$mw->destroy;
done_testing ();
