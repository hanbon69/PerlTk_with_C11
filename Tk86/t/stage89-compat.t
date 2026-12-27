use v5.44;
use Test::More;
use File::Temp qw(tempdir);
use Tk86::MainWindow;
use Tk86::FileSelect ();
use Tk86::FBox       ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $dir = tempdir ( CLEANUP => 1 );
for my $file ( 'a.txt', 'b.log' ) {
    open( my $fh, '>', "$dir/$file" ) or die "open $file: $!";
    print {$fh} "test\n";
    close($fh);
}

# 1. FileSelect and FBox static helper contracts.
{
    is ( Tk86::FileSelect::translate ( '', '*' ), '.*',  'FileSelect translate star' );
    is ( Tk86::FileSelect::translate ( '', '?' ), '.',   'FileSelect translate question' );
    is ( Tk86::FileSelect::translate ( '', '.' ), '\\.', 'FileSelect translate dot' );
    my $match = Tk86::FileSelect::glob_to_re ('*.pl');
    is ( $match-> ('test.pl')  ? 1 : 0, 1, 'FileSelect glob_to_re matches suffix' );
    is ( $match-> ('test.txt') ? 1 : 0, 0, 'FileSelect glob_to_re rejects mismatch' );

    is (
        Tk86::FBox::TclFileJoin ( '/a', 'b', 'c' ),
        '/a/b/c',
        'FBox TclFileJoin joins relative components'
    );
    is (
        Tk86::FBox::TclFileJoin ( '/a', '/x', 'b' ),
        '/x/b',
        'FBox TclFileJoin resets on absolute component'
    );
    is_deeply (
        [ Tk86::FBox::TclFileSplit ('/a/b/c') ],
        [ '/', 'a', 'b', 'c' ],
        'FBox TclFileSplit returns path components'
    );
    is ( Tk86::FBox::JoinFile ( '/a', 'b' ), '/a/b', 'FBox JoinFile joins path' );
    is_deeply (
        [ Tk86::FBox::ResolveFile ( '/tmp', 'foo.txt', '' ) ],
        [ 'FILE', '/tmp', 'foo.txt' ],
        'FBox ResolveFile reports nonexistent file'
    );
    my @types =
        Tk86::FBox::GetFileTypes ( [ [ 'Text files', [ '.txt', '.doc' ] ], [ 'All files', '*' ] ] );
    is        ( scalar(@types), 2,                          'FBox GetFileTypes groups file types' );
    is        ( $types[0][0],   'Text files (*.txt,*.doc)', 'FBox GetFileTypes label format' );
    is_deeply ( $types[0][1], [ '*.txt', '*.doc' ], 'FBox GetFileTypes extension patterns' );
    is        ( $types[1][0], 'All files (*)', 'FBox GetFileTypes all files label' );
}

# 2. FileSelect configure/cget, filter and lifecycle return contracts.
{
    my $mw     = Tk86::MainWindow->new;
    my $select = $mw->FileSelect (
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'a.txt',
    );
    isa_ok ( $select, 'Tk86::FileSelect', 'FileSelect class' );
    is ( $select->cget ('-directory'), $dir,    'FileSelect directory cget' );
    is ( $select->cget ('-filter'),    '*.txt', 'FileSelect filter cget' );
    is ( $select->cget ('-nosuch'),    undef,   'FileSelect cget unknown option returns undef' );
    isa_ok ( $select->Subwidget ('file_entry'), 'Tk86::Entry', 'FileSelect file entry extension' );
    isa_ok ( $select->Subwidget ('file_list'), 'Tk86::Scrolled', 'FileSelect file list extension' );

    is ( ref( $select->configure ( -filter => '*.log' ) ),
        'ARRAY', 'FileSelect configure setter returns arrayref in scalar context' );
    my @configure_result = $select->configure ( -filter => '*.txt' );
    is ( scalar(@configure_result), 0,       'FileSelect configure setter returns empty list' );
    is ( $select->cget ('-filter'), '*.txt', 'FileSelect configure updates filter' );
    my $filter_row = $select->configure ('-filter');
    is ( $filter_row->[0], '-filter', 'FileSelect filter query row option' );
    is ( $filter_row->[4], '*.txt',   'FileSelect filter query row current' );

    is ( $select->filter,             '*.txt',   'FileSelect filter getter' );
    is ( $select->filter ('*.pm'),    '*.pm',    'FileSelect filter setter returns filter' );
    is ( $select->regexp ('\\.txt$'), '\\.txt$', 'FileSelect regexp setter returns pattern' );
    is ( $select->regexp,             '\\.txt$', 'FileSelect regexp getter follows setter' );
    $select->regexp ('.*');

    is ( $select->defaultextension, '.pm', 'FileSelect defaultextension getter' );
    is ( $select->defaultextension ('log'),
        '*.log', 'FileSelect defaultextension setter returns filter pattern' );
    is ( $select->defaultextension, '.log',  'FileSelect defaultextension follows setter' );
    is ( $select->filter ('*.txt'), '*.txt', 'FileSelect restores filter' );

    is ( $select->reread, undef, 'FileSelect reread returns undef' );
    is ( ref( $select->validateDir ($dir) ),
        'ARRAY', 'FileSelect validateDir returns arrayref in scalar context' );
    my @dir_result = $select->validateDir ($dir);
    is ( scalar(@dir_result), 0, 'FileSelect validateDir returns empty list' );
    is ( $select->validateFile ('missing.txt'),
        0, 'FileSelect validateFile returns zero for missing file without create' );
    is ( $select->validateFile ('a.txt'), undef, 'FileSelect validateFile accepts existing file' );
    is ( $select->Selected, "$dir/a.txt", 'FileSelect Selected extension reports existing file' );
    is ( $select->Cancel,   1,            'FileSelect Cancel returns true' );
    is ( $select->Selected, undef,        'FileSelect Cancel clears selection' );
    $select->destroy;
    $mw->destroy;
}

done_testing ();
