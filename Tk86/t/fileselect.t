use v5.44;
use utf8;
use Test::More;
use File::Temp qw(tempdir);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $dir = tempdir ( CLEANUP => 1 );
mkdir "$dir/sub" or die "mkdir: $!";
for my $file ( 'a.txt', 'b.log' ) {
    open( my $fh, '>', "$dir/$file" ) or die "open $file: $!";
    print {$fh} "test\n";
    close($fh);
}

my $mw     = Tk86::MainWindow->new;
my $select = $mw->FileSelect (
    -directory   => $dir,
    -filter      => '*.txt',
    -initialfile => 'a.txt'
);
isa_ok ( $select, 'Tk86::FileSelect' );
is     ( $select->cget ('-directory'), $dir,    'FileSelect opens its initial directory' );
is     ( $select->cget ('-filter'),    '*.txt', 'FileSelect stores its glob filter' );
is     ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->size,
    1, 'FileSelect filters the file list' );
is ( $select->Subwidget ('dir_list')->Subwidget ('scrolled')->size,
    1, 'FileSelect lists child directories' );

$select->validateFile ('a.txt');
is ( $select->Selected, "$dir/a.txt", 'FileSelect accepts an existing file' );

my $acceptWatchdog = $mw->after ( 100, sub { return $select->Accept } );
$mw->after ( 1, sub { return $select->Accept } );
is ( $select->Show, "$dir/a.txt", 'FileSelect Show returns the selected path' );
$mw->afterCancel ($acceptWatchdog);

my $cancelWatchdog = $mw->after ( 100, sub { return $select->Cancel } );
$mw->after ( 1, sub { return $select->Cancel } );
is ( $select->Show, undef, 'FileSelect Cancel returns undef' );
$mw->afterCancel ($cancelWatchdog);
$select->destroy;

my $type_value = '';
my $typed      = $mw->FileSelect (
    -directory    => $dir,
    -filetypes    => [ [ 'Text files' => '*.txt' ], [ 'Log files' => '*.log' ], ],
    -typevariable => \$type_value,
);
my $type_menu = $typed->Subwidget ('filetype_menu');
isa_ok ( $type_menu, 'Tk86::Optionmenu', 'FileSelect advertises a filetype menu' );
is     ( scalar @{ $type_menu->cget ('-options') }, 2, 'filetype menu lists the types' );
is     ( $type_value,                    'Text files', 'typevariable starts with the first type' );
is     ( $typed->filetype ('Log files'), 'Log files',  'filetype selects a type' );
is     ( $type_value,                    'Log files',  'filetype updates the typevariable' );
is     ( $typed->Subwidget ('file_list')->Subwidget ('scrolled')->size,
    1, 'filetype selection re-filters the file list' );
$typed->destroy;

my $commandPath;
my $create = $mw->FileSelect (
    -directory   => $dir,
    -create      => 1,
    -filter      => '*.txt',
    -initialfile => 'new.txt',
    -command     => sub { $commandPath = shift }
);
$mw->after ( 1, sub { return $create->Accept } );
is ( $create->Show, "$dir/new.txt", 'FileSelect create mode accepts a new filename' );
is ( $commandPath,  "$dir/new.txt", 'FileSelect command receives the selected path' );
$create->destroy;
my $regexp_select = $mw->FileSelect ( -directory => $dir, -regexp => '.*\.txt' );
is ( $regexp_select->Subwidget ('file_list')->Subwidget ('scrolled')->size,
    1, 'FileSelect regexp filters the file list' );
is ( $regexp_select->cget ('-regexp'), '.*\.txt', 'regexp option is exposed' );
$regexp_select->destroy;

my $multi = $mw->FileSelect (
    -directory => $dir,
    -filter    => '*',
    -multiple  => 1,
);
is ( $multi->cget ('-multiple'), 1, 'multiple option is exposed' );
my $multi_list = $multi->Subwidget ('file_list')->Subwidget ('scrolled');
my @entries    = $multi_list->get ( 0, 'end' );
my %entry_index;
$entry_index{ $entries[$_] } = $_ for 0 .. $#entries;
$multi_list->selectionClear ( 0, 'end' );
$multi_list->selectionSet   ( $entry_index{'a.txt'} );
$multi_list->selectionSet   ( $entry_index{'b.log'} );
$mw->after                  ( 1, sub { return $multi->Accept } );
my @picked = $multi->Show;
is_deeply (
    [ sort @picked ],
    [ sort map { "$dir/$_" } qw(a.txt b.log) ],
    'FileSelect multiple selection returns every selected path'
);
$multi->destroy;

my $dir_box = $mw->FBox (
    -directory   => $dir,
    -filter      => '*.txt',
    -initialfile => 'a.txt',
);
$mw->after ( 1, sub { $dir_box->Accept } );
is ( $dir_box->getOpenFile, "$dir/a.txt", 'FBox getOpenFile returns the file' );
$dir_box->configure ( -initialfile => 'saved.txt' );
$mw->after          ( 1, sub { $dir_box->Accept } );
is ( $dir_box->getSaveFile, "$dir/saved.txt", 'FBox getSaveFile returns the created path' );
$mw->after (
    1,
    sub {
        $dir_box->Accept_dir ('sub');
        $dir_box->Accept;
        return;
    }
);
is ( $dir_box->getExistingDirectory,
    "$dir/sub", 'FBox getExistingDirectory returns the current directory' );
is ( $dir_box->cget ('-directoryonly'),
    1, 'directoryonly option is exposed after directory selection' );
my $dialog_box = $mw->FDialog ( -directory => $dir );
isa_ok ( $dialog_box, 'Tk86::FBox', 'FDialog creates an FBox' );
$dialog_box->destroy;
my $file_bg = $dir_box->configure ('-background');
is ( ref($file_bg), 'ARRAY',       'FileSelect configure single native option' );
is ( $file_bg->[0], '-background', 'FileSelect option row name' );
$dir_box->destroy;

is ( callback_count (), 0, 'FileSelect releases widget and dialog callbacks' );
$mw->destroy;
done_testing;
