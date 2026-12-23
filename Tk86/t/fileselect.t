use v5.44;
use utf8;
use Test::More;
use Cwd        ();
use File::Temp qw(tempdir);
use Tk86::MainWindow;
use Tk86::FileSelect;
use Tk86::FBox;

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

# FBox/FDialog public compatibility API
my @fbox_methods = qw(
    ActivateEnt CancelCmd Done EntFocusIn EntFocusOut GetFileTypes InvokeBtn
    JoinFile ListBrowse ListInvoke OkCmd ResolveFile SetFilter SetPath
    SetPathSilently TclFileJoin TclFileSplit UpDirCmd Update UpdateWhenIdle
    VerifyFileName _cwd _encode_filename _get_from_icons _get_homedir
    _get_select_path _rx_to_glob _untaint ext_chdir
);
my @missing_fbox = grep { !Tk86::FBox->can ($_) } @fbox_methods;
is_deeply ( \@missing_fbox, [], 'FBox exposes the complete legacy method surface' );
ok ( Tk86::FileSelect->can ('FDialog'), 'FileSelect exposes the FDialog legacy entry point' );

is_deeply (
    [ Tk86::FBox::TclFileSplit ('/a//b/c') ],
    [ '/', 'a', 'b', 'c' ],
    'TclFileSplit splits paths into components'
);
is ( Tk86::FBox::TclFileJoin ( '/a', 'b', 'c' ), '/a/b/c',
    'TclFileJoin joins relative components' );
is (
    Tk86::FBox::TclFileJoin ( '/a', '/b', 'c' ),
    '/b/c',
    'TclFileJoin resets at an absolute component'
);
is ( Tk86::FBox::JoinFile ( $dir, 'a.txt' ), "$dir/a.txt", 'JoinFile joins a file to a path' );
is (
    Tk86::FBox::_encode_filename ( undef, 'a.txt' ),
    'a.txt',
    '_encode_filename accepts a filename'
);
is ( Tk86::FBox::_untaint ('plain.txt'), 'plain.txt', '_untaint returns the matched string' );
my $fbox_cwd = Tk86::FBox::_cwd ();
ok ( defined($fbox_cwd) && length($fbox_cwd), '_cwd returns the current directory' );
ok ( defined( Tk86::FBox::_get_homedir () ),  '_get_homedir returns the current home directory' );
my $saved_cwd = Cwd::getcwd ();
ok ( Tk86::FBox::ext_chdir ($dir), 'ext_chdir enters the target directory' );
is ( Cwd::getcwd (), $dir, 'ext_chdir changes the process directory' );
chdir $saved_cwd or die "chdir back: $!";

my @filetypes = Tk86::FBox::GetFileTypes (
    [ [ 'Text', [ '*.txt', '*.log' ] ], [ 'Text', ['*.md'] ], [ 'All', ['*'] ] ] );
is_deeply (
    \@filetypes,
    [ [ 'Text (*.txt,*.log,*.md)', [ '*.txt', '*.log', '*.md' ] ], [ 'All (*)', ['*'] ] ],
    'GetFileTypes builds display labels and extension lists'
);
my $bad_filetypes = eval { Tk86::FBox::GetFileTypes ( [ ['Broken'] ] ); 1 };
ok ( !$bad_filetypes, 'GetFileTypes rejects malformed file type entries' );
my $glob_re = Tk86::FBox::_rx_to_glob ('*.txt *.log');
ok ( 'notes.txt' =~ $glob_re, '_rx_to_glob matches a txt pattern' );
ok ( 'notes.log' =~ $glob_re, '_rx_to_glob matches a log pattern' );
ok ( 'notes.c'   !~ $glob_re, '_rx_to_glob rejects an unmatched extension' );

is_deeply (
    [ Tk86::FBox::ResolveFile ( $dir, 'a.txt', '' ) ],
    [ 'OK', $dir, 'a.txt' ],
    'ResolveFile resolves an existing file'
);
is_deeply (
    [ Tk86::FBox::ResolveFile ( $dir, 'sub', '' ) ],
    [ 'OK', "$dir/sub", '' ],
    'ResolveFile resolves an existing directory'
);
is_deeply (
    [ Tk86::FBox::ResolveFile ( $dir, '*.txt', '' ) ],
    [ 'PATTERN', $dir, '*.txt' ],
    'ResolveFile reports a glob pattern'
);
is_deeply (
    [ Tk86::FBox::ResolveFile ( $dir, 'missing.txt', '' ) ],
    [ 'FILE', $dir, 'missing.txt' ],
    'ResolveFile reports a missing leaf file'
);
is_deeply (
    [ Tk86::FBox::ResolveFile ( $dir, 'no/such/file', '' ) ],
    [ 'PATH', "$dir/no/such", 'file' ],
    'ResolveFile reports a missing directory'
);

my $api_box = $mw->FBox (
    -directory   => $dir,
    -filter      => '*.txt',
    -initialfile => 'a.txt',
    -force       => 1,
);
is ( $api_box->cget ('-type'),           'open', 'FBox defaults to open type' );
is ( $api_box->cget ('-force'),          1,      'FBox exposes force option' );
is ( ref( $api_box->cget ('-sortcmd') ), 'CODE', 'FBox exposes sortcmd option' );
is ( $api_box->cget ('-title'),          'Open', 'FBox derives the default title from type' );
is ( $api_box->_get_select_path, $dir, 'FBox _get_select_path returns the selected directory' );
$api_box->configure ( -type => 'save', -title => 'Export' );
is ( $api_box->cget ('-type'),   'save',   'FBox type can be reconfigured' );
is ( $api_box->cget ('-create'), 1,        'FBox save type enables create mode' );
is ( $api_box->title,            'Export', 'FBox title can be reconfigured' );
$api_box->configure ( -type => 'open', -title => undef );
is ( $api_box->cget ('-title'), 'Open', 'FBox restores its derived title' );
$api_box->configure ( -sortcmd => sub { return $_[1] cmp $_[0] } );
is ( ref( $api_box->cget ('-sortcmd') ), 'CODE', 'FBox sortcmd callback round-trips' );
$api_box->configure ( -title => 'Custom', -force => 0 );
is ( $api_box->cget ('-force'), 0, 'FBox force can be disabled' );
$api_box->configure ( -title => 'Open' );

my $api_list = $api_box->{_file_list}->Subwidget ('scrolled');
$api_list->selection ( 'set', 0 );
$api_box->ListBrowse;
is ( $api_box->{_file_entry}->get, 'a.txt',
    'ListBrowse copies the selected filename to the entry' );
$api_box->EntFocusIn;
ok ( $api_box->{_file_entry}->selectionPresent, 'EntFocusIn selects the entry text' );
$api_box->EntFocusOut;
ok ( !$api_box->{_file_entry}->selectionPresent, 'EntFocusOut clears the entry selection' );
is ( $api_box->_get_from_icons (0), 'a.txt', '_get_from_icons resolves a list index' );

$api_box->SetPathSilently ("$dir/sub");
is ( $api_box->cget ('-directory'), "$dir/sub", 'SetPathSilently updates the directory' );
is ( $api_box->{selectPath},        "$dir/sub", 'SetPathSilently updates selectPath' );
$api_box->Update;
is ( $api_box->{selectPath}, "$dir/sub", 'Update keeps the selected path synchronized' );
$api_box->SetPath ($dir);
is ( $api_box->cget ('-directory'), $dir, 'SetPath changes the directory' );
ok ( defined( $api_box->{updateId} ), 'SetPath schedules an idle update' );
$mw->updateIdletasks;
ok ( !defined( $api_box->{updateId} ), 'UpdateWhenIdle clears its idle id' );
$api_box->SetPath ("$dir/sub");
$api_box->UpDirCmd;
$mw->updateIdletasks;
is ( $api_box->cget ('-directory'), $dir, 'UpDirCmd navigates to the parent directory' );
$api_box->SetFilter ( 'Text files', '*.txt' );
$mw->updateIdletasks;
is ( $api_box->cget ('-filter'), '*.txt', 'SetFilter applies the filter' );

$api_box->{_file_entry}->delete ( 0, 'end' );
$api_box->{_file_entry}->insert ( 0, 'a.txt' );
$api_box->ActivateEnt;
is ( $api_box->Selected,         "$dir/a.txt", 'ActivateEnt accepts the entry filename' );
is ( $api_box->{selectFilePath}, "$dir/a.txt", 'Done records selectFilePath' );
ok ( $api_box->{_done}, 'Done marks the dialog complete' );
$api_box->destroy;

my $browse_box = $mw->FBox ( -directory => $dir, -filter => '*.txt', -initialfile => 'a.txt' );
$browse_box->ListInvoke ('a.txt');
is ( $browse_box->Selected, "$dir/a.txt", 'ListInvoke completes a file selection' );
$browse_box->destroy;

my $multi_box      = $mw->FBox ( -directory => $dir, -filter => '*', -multiple => 1 );
my $multi_box_list = $multi_box->{_file_list}->Subwidget ('scrolled');
$multi_box_list->selection ( 'set', 0, 1 );
$multi_box->ActivateEnt;
is_deeply (
    [ sort $multi_box->Selected ],
    [ sort map { "$dir/$_" } qw(a.txt b.log) ],
    'ActivateEnt accepts multiple selected files'
);
is ( ref( $multi_box->{selectFilePath} ), 'ARRAY', 'multiple Done records an array reference' );
$multi_box->destroy;

my $save_box = $mw->FBox (
    -directory   => $dir,
    -type        => 'save',
    -initialfile => 'created.txt',
    -filter      => '*',
);
$save_box->InvokeBtn ('Save');
is ( $save_box->Selected, "$dir/created.txt", 'InvokeBtn Save accepts the save filename' );
$save_box->destroy;

my $open_button_box = $mw->FBox (
    -directory   => $dir,
    -initialfile => 'a.txt',
    -filter      => '*',
);
$open_button_box->InvokeBtn ('Open');
is ( $open_button_box->Selected, "$dir/a.txt", 'InvokeBtn Open accepts the open filename' );
$open_button_box->destroy;

my $dir_box_api = $mw->FBox ( -directory => $dir, -type => 'dir' );
$dir_box_api->OkCmd;
is ( $dir_box_api->Selected, $dir, 'OkCmd completes directory mode' );
$dir_box_api->destroy;

my $done_box = $mw->FBox ( -directory => $dir, -filter => '*' );
$done_box->Done ("$dir/a.txt");
is ( $done_box->Selected,         "$dir/a.txt", 'Done accepts an explicit path' );
is ( $done_box->{selectFilePath}, "$dir/a.txt", 'Done stores an explicit scalar path' );
$done_box->CancelCmd;
ok ( !defined( $done_box->Selected ), 'CancelCmd clears the selection' );
ok ( $done_box->{_done},              'CancelCmd completes the dialog' );
$done_box->destroy;

my $fd_mw = $mw;
$fd_mw->after (
    1,
    sub {
        my $fs = $fd_mw->{'tk_getOpenFile'};
        $fs->Accept if $fs;
        return;
    }
);
is (
    Tk86::FileSelect::FDialog (
        'tk_getOpenFile',
        -parent      => $fd_mw,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'a.txt',
    ),
    "$dir/a.txt",
    'FileSelect::FDialog open wrapper returns the selection'
);
$fd_mw->after (
    1,
    sub {
        my $fs = $fd_mw->{'tk_getSaveFile'};
        $fs->Accept if $fs;
        return;
    }
);
is (
    Tk86::FileSelect::FDialog (
        'tk_getSaveFile',
        -parent      => $fd_mw,
        -directory   => $dir,
        -filter      => '*',
        -initialfile => 'fd-saved.txt',
    ),
    "$dir/fd-saved.txt",
    'FileSelect::FDialog save wrapper creates a new path'
);
for my $kind (qw(tk_getOpenFile tk_getSaveFile)) {
    my $dialog = delete $fd_mw->{$kind};
    $dialog->destroy if $dialog && eval { $dialog->Exists };
}
$fd_mw->after (
    1,
    sub {
        my $fs = $fd_mw->{'tk_getOpenFile'};
        $fs->Accept if $fs;
        return;
    }
);
is (
    Tk86::FBox::FDialog (
        'tk_getOpenFile',
        -parent      => $fd_mw,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'a.txt',
    ),
    "$dir/a.txt",
    'FBox::FDialog open wrapper returns the selection'
);
$fd_mw->after (
    1,
    sub {
        my $fs = $fd_mw->{'tk_chooseDirectory'};
        $fs->OkCmd if $fs;
        return;
    }
);
is ( Tk86::FBox::FDialog ( 'tk_chooseDirectory', -parent => $fd_mw, -directory => $dir ),
    $dir, 'FBox::FDialog directory wrapper returns the directory' );
my $class_fbox = Tk86::FBox->FDialog ( $fd_mw, -directory => $dir );
isa_ok ( $class_fbox, 'Tk86::FBox', 'FBox::FDialog keeps class-method construction' );
$class_fbox->destroy;
for my $kind (qw(tk_getOpenFile tk_chooseDirectory)) {
    my $dialog = delete $fd_mw->{$kind};
    $dialog->destroy if $dialog && eval { $dialog->Exists };
}
is ( callback_count (), 0, 'FileSelect releases widget and dialog callbacks' );
$mw->destroy;
done_testing;
