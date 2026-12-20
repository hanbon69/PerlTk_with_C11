use v5.44;
use utf8;
use Cwd        qw(abs_path);
use File::Temp qw(tempdir);
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $dir = tempdir ( CLEANUP => 1 );
mkdir "$dir/alpha"                or die $!;
open( my $fh, '>', "$dir/a.txt" ) or die $!;
print {$fh} "a\n";
close($fh);
my $other = tempdir ( CLEANUP => 1 );
mkdir "$other/beta" or die $!;

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. FileSelect Tk 8.4 defaults and option metadata.
{
    my $select = $mw->FileSelect ( -directory => $dir );
    my $full   = $select->cget ('-directory');
    is ( $select->cget ('-width'),  14, 'FileSelect width default' );
    is ( $select->cget ('-height'), 14, 'FileSelect height default' );
    is ( $full, abs_path ($dir),        'FileSelect directory resolves the initial directory' );
    is ( $select->cget ('-initialdir'),       $full,   'FileSelect initialdir aliases directory' );
    is ( $select->cget ('-filelabel'),        'File',  'FileSelect filelabel default' );
    is ( $select->cget ('-initialfile'),      '',      'FileSelect initialfile default' );
    is ( $select->cget ('-filelistlabel'),    'Files', 'FileSelect filelistlabel default' );
    is ( $select->cget ('-filter'),           '*',     'FileSelect filter default' );
    is ( $select->cget ('-defaultextension'), undef,   'FileSelect defaultextension default' );
    is ( $select->cget ('-regexp'),           undef,   'FileSelect regexp default' );
    is ( $select->cget ('-dirlistlabel'),     'Directories', 'FileSelect dirlistlabel default' );
    is ( $select->cget ('-dirlabel'),         'Directory',   'FileSelect dirlabel default' );
    is ( $select->cget ('-accept'),           undef,         'FileSelect accept default' );
    is ( $select->cget ('-command'),          undef,         'FileSelect command default' );
    is ( $select->cget ('-transient'),        1,             'FileSelect transient default' );
    is_deeply ( $select->cget ('-verify'), ['!-d'], 'FileSelect verify default' );
    is ( $select->cget ('-create'),           0,            'FileSelect create default' );
    is ( $select->cget ('-acceptlabel'),      'Accept',     'FileSelect acceptlabel default' );
    is ( $select->cget ('-cancellabel'),      'Cancel',     'FileSelect cancellabel default' );
    is ( $select->cget ('-resetlabel'),       'Reset',      'FileSelect resetlabel default' );
    is ( $select->cget ('-homelabel'),        'Home',       'FileSelect homelabel default' );
    is ( $select->cget ('-scrollbars'),       'se',         'FileSelect scrollbars default' );
    is ( $select->cget ('-selectmode'),       'browse',     'FileSelect selectmode default' );
    is ( $select->cget ('-multiple'),         0,            'FileSelect multiple default' );
    is ( $select->cget ('-confirmoverwrite'), 0,            'FileSelect confirmoverwrite default' );
    is ( $select->cget ('-directoryonly'),    0,            'FileSelect directoryonly default' );
    is ( $select->cget ('-typevariable'),     undef,        'FileSelect typevariable default' );
    is ( $select->cget ('-title'),            'FileSelect', 'FileSelect title default' );
    is ( ref( $select->cget ('-filetypes') ), 'ARRAY', 'FileSelect filetypes default is arrayref' );

    my $width_row = $select->configure ('-width');
    is ( $width_row->[1], 'width', 'FileSelect width database name' );
    is ( $width_row->[2], 'Width', 'FileSelect width class name' );
    is ( $width_row->[3], 14,      'FileSelect width row default' );
    is ( $width_row->[4], 14,      'FileSelect width row current' );

    my $height_row = $select->configure ('-height');
    is ( $height_row->[1], 'height', 'FileSelect height database name' );
    is ( $height_row->[2], 'Height', 'FileSelect height class name' );
    is ( $height_row->[3], 14,       'FileSelect height row default' );

    my $directory_row = $select->configure ('-directory');
    is ( $directory_row->[1], 'directory', 'FileSelect directory database name' );
    is ( $directory_row->[2], 'Directory', 'FileSelect directory class name' );
    is ( $directory_row->[3], '.',         'FileSelect directory row default' );
    is ( $directory_row->[4], $full,       'FileSelect directory row current' );

    my $initialdir_row = $select->configure ('-initialdir');
    is ( $initialdir_row->[0], '-initialdir', 'FileSelect initialdir row option' );
    is ( $initialdir_row->[1], '-directory',  'FileSelect initialdir row alias target' );
    is ( $initialdir_row->[2], 'Directory',   'FileSelect initialdir row class' );
    is ( $initialdir_row->[3], '.',           'FileSelect initialdir row default' );
    is ( $initialdir_row->[4], $full,         'FileSelect initialdir row current' );

    my $filelabel_row = $select->configure ('-filelabel');
    is ( $filelabel_row->[1], 'fileLabel', 'FileSelect filelabel database name' );
    is ( $filelabel_row->[2], 'FileLabel', 'FileSelect filelabel class name' );
    is ( $filelabel_row->[3], 'File',      'FileSelect filelabel row default' );
    is ( $filelabel_row->[4], 'File',      'FileSelect filelabel row current' );

    my $filelist_row = $select->configure ('-filelistlabel');
    is ( $filelist_row->[1], 'filelistlabel', 'FileSelect filelistlabel database name' );
    is ( $filelist_row->[2], 'Filelistlabel', 'FileSelect filelistlabel class name' );
    is ( $filelist_row->[3], 'Files',         'FileSelect filelistlabel row default' );

    my $filter_row = $select->configure ('-filter');
    is ( $filter_row->[1], 'filter', 'FileSelect filter database name' );
    is ( $filter_row->[2], 'Filter', 'FileSelect filter class name' );
    is ( $filter_row->[3], undef,    'FileSelect filter row default' );
    is ( $filter_row->[4], '*',      'FileSelect filter row current' );

    my $transient_row = $select->configure ('-transient');
    is ( $transient_row->[1], 'transient', 'FileSelect transient database name' );
    is ( $transient_row->[2], 'Transient', 'FileSelect transient class name' );
    is ( $transient_row->[3], 1,           'FileSelect transient row default' );

    my $verify_row = $select->configure ('-verify');
    is        ( $verify_row->[1], 'verify', 'FileSelect verify database name' );
    is        ( $verify_row->[2], 'Verify', 'FileSelect verify class name' );
    is_deeply ( $verify_row->[3], ['!-d'], 'FileSelect verify row default' );
    is_deeply ( $verify_row->[4], ['!-d'], 'FileSelect verify row current' );

    my $scrollbars_row = $select->configure ('-scrollbars');
    is ( $scrollbars_row->[1], 'scrollbars', 'FileSelect scrollbars database name' );
    is ( $scrollbars_row->[2], 'Scrollbars', 'FileSelect scrollbars class name' );
    is ( $scrollbars_row->[3], 'se',         'FileSelect scrollbars row default' );
    is ( $scrollbars_row->[4], 'se',         'FileSelect scrollbars row current' );

    my $selectmode_row = $select->configure ('-selectmode');
    is ( $selectmode_row->[1], 'selectMode', 'FileSelect selectmode database name' );
    is ( $selectmode_row->[2], 'SelectMode', 'FileSelect selectmode class name' );
    is ( $selectmode_row->[3], 'browse',     'FileSelect selectmode row default' );

    my $multiple_row = $select->configure ('-multiple');
    is ( $multiple_row->[1], 'multiple', 'FileSelect multiple database name' );
    is ( $multiple_row->[2], 'Multiple', 'FileSelect multiple class name' );
    is ( $multiple_row->[3], 0,          'FileSelect multiple row default' );

    my $title_row = $select->configure ('-title');
    is ( $title_row->[1], 'title',      'FileSelect title database name' );
    is ( $title_row->[2], 'Title',      'FileSelect title class name' );
    is ( $title_row->[3], 'FileSelect', 'FileSelect title row default' );
    is ( $title_row->[4], 'FileSelect', 'FileSelect title row current' );

    my $map = row_map ($select);
    for my $option (
        qw(-width -height -directory -initialdir -filelabel -initialfile
        -filelistlabel -filter -defaultextension -regexp -dirlistlabel
        -dirlabel -accept -command -transient -verify -create -acceptlabel
        -cancellabel -resetlabel -homelabel -scrollbars -filetypes
        -selectmode -multiple -confirmoverwrite -directoryonly
        -typevariable -title)
        )
    {
        ok ( exists $map->{$option}, "FileSelect configure exposes $option" );
    }
    is ( $map->{'-width'}->[4],    14,           'FileSelect configure list width value' );
    is ( $map->{'-filter'}->[4],   '*',          'FileSelect configure list filter value' );
    is ( $map->{'-title'}->[4],    'FileSelect', 'FileSelect configure list title value' );
    is ( $map->{'-multiple'}->[4], 0,            'FileSelect configure list multiple value' );
    $select->destroy;
}

# 2. FileSelect constructor options and configure propagation.
{
    my $accept_cb  = sub { return };
    my $command_cb = sub { return };
    my $select     = $mw->FileSelect (
        -directory        => $dir,
        -width            => 20,
        -height           => 8,
        -filelabel        => 'Document',
        -initialfile      => 'a.txt',
        -filelistlabel    => 'Entries',
        -filter           => '*.txt',
        -defaultextension => '.txt',
        -regexp           => '.*\\.txt',
        -dirlistlabel     => 'Folders',
        -dirlabel         => 'Folder',
        -accept           => $accept_cb,
        -command          => $command_cb,
        -transient        => 0,
        -verify           => ['-f'],
        -create           => 1,
        -acceptlabel      => 'Go',
        -cancellabel      => 'Stop',
        -resetlabel       => 'Clear',
        -homelabel        => 'Root',
        -scrollbars       => 'nw',
        -multiple         => 1,
        -confirmoverwrite => 1,
        -title            => 'Picker',
    );
    is ( $select->cget ('-width'),            20,         'FileSelect constructor width' );
    is ( $select->cget ('-height'),           8,          'FileSelect constructor height' );
    is ( $select->cget ('-filelabel'),        'Document', 'FileSelect constructor filelabel' );
    is ( $select->cget ('-initialfile'),      'a.txt',    'FileSelect constructor initialfile' );
    is ( $select->cget ('-filelistlabel'),    'Entries',  'FileSelect constructor filelistlabel' );
    is ( $select->cget ('-filter'),           '*.txt',    'FileSelect constructor filter' );
    is ( $select->cget ('-defaultextension'), '.txt', 'FileSelect constructor defaultextension' );
    is ( $select->cget ('-regexp'),           '.*\\.txt',  'FileSelect constructor regexp' );
    is ( $select->cget ('-dirlistlabel'),     'Folders',   'FileSelect constructor dirlistlabel' );
    is ( $select->cget ('-dirlabel'),         'Folder',    'FileSelect constructor dirlabel' );
    is ( $select->cget ('-accept'),           $accept_cb,  'FileSelect constructor accept' );
    is ( $select->cget ('-command'),          $command_cb, 'FileSelect constructor command' );
    is ( $select->cget ('-transient'),        0,           'FileSelect constructor transient' );
    is_deeply ( $select->cget ('-verify'), ['-f'], 'FileSelect constructor verify' );
    is ( $select->cget ('-create'),           1,        'FileSelect constructor create' );
    is ( $select->cget ('-acceptlabel'),      'Go',     'FileSelect constructor acceptlabel' );
    is ( $select->cget ('-cancellabel'),      'Stop',   'FileSelect constructor cancellabel' );
    is ( $select->cget ('-resetlabel'),       'Clear',  'FileSelect constructor resetlabel' );
    is ( $select->cget ('-homelabel'),        'Root',   'FileSelect constructor homelabel' );
    is ( $select->cget ('-scrollbars'),       'nw',     'FileSelect constructor scrollbars' );
    is ( $select->cget ('-multiple'),         1,        'FileSelect constructor multiple' );
    is ( $select->cget ('-confirmoverwrite'), 1,        'FileSelect constructor confirmoverwrite' );
    is ( $select->cget ('-title'),            'Picker', 'FileSelect constructor title' );
    is ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->cget ('-width'),
        20, 'FileSelect constructor width reaches file list' );
    is ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->cget ('-height'),
        8, 'FileSelect constructor height reaches file list' );
    is ( $select->Subwidget ('dir_list')->Subwidget ('scrolled')->cget ('-width'),
        20, 'FileSelect constructor width reaches directory list' );
    is ( $select->{_buttons}{Accept}->cget ('-text'),
        'Go', 'FileSelect constructor acceptlabel reaches button' );
    is ( $select->{_buttons}{Cancel}->cget ('-text'),
        'Stop', 'FileSelect constructor cancellabel reaches button' );
    is ( $select->{_dir_label}->cget ('-text'),
        'Folder:', 'FileSelect constructor dirlabel reaches label' );
    is ( $select->{_file_label}->cget ('-text'),
        'Document:', 'FileSelect constructor filelabel reaches label' );
    is ( $select->configure ('-width')->[4],       20,      'FileSelect row reflects width' );
    is ( $select->configure ('-filter')->[4],      '*.txt', 'FileSelect row reflects filter' );
    is ( $select->configure ('-acceptlabel')->[4], 'Go',    'FileSelect row reflects acceptlabel' );
    is ( $select->configure ('-scrollbars')->[4],  'nw',    'FileSelect row reflects scrollbars' );
    is ( $select->configure ('-multiple')->[4],    1,       'FileSelect row reflects multiple' );
    is ( $select->configure ('-title')->[4],       'Picker', 'FileSelect row reflects title' );

    my $new_accept  = sub { return };
    my $new_command = sub { return };
    $select->configure (
        -width            => 24,
        -height           => 6,
        -directory        => $other,
        -filelabel        => 'Chosen',
        -initialfile      => 'b.txt',
        -filelistlabel    => 'Items',
        -filter           => '*.log',
        -defaultextension => '.log',
        -regexp           => '.*\\.log',
        -dirlistlabel     => 'Dirs',
        -dirlabel         => 'Path',
        -accept           => $new_accept,
        -command          => $new_command,
        -transient        => 1,
        -verify           => ['-d'],
        -create           => 0,
        -acceptlabel      => 'Open',
        -cancellabel      => 'Close',
        -resetlabel       => 'Fresh',
        -homelabel        => 'Start',
        -scrollbars       => 'se',
        -multiple         => 0,
        -confirmoverwrite => 0,
        -title            => 'Renamed',
    );
    is ( $select->cget ('-width'),  24, 'FileSelect configure width' );
    is ( $select->cget ('-height'), 6,  'FileSelect configure height' );
    is (
        $select->cget ('-directory'),
        abs_path ($other),
        'FileSelect configure directory updates current directory'
    );
    is (
        $select->cget ('-initialdir'),
        abs_path ($other),
        'FileSelect configure directory updates initialdir alias'
    );
    is ( $select->cget ('-filelabel'),        'Chosen',   'FileSelect configure filelabel' );
    is ( $select->cget ('-initialfile'),      'b.txt',    'FileSelect configure initialfile' );
    is ( $select->cget ('-filelistlabel'),    'Items',    'FileSelect configure filelistlabel' );
    is ( $select->cget ('-filter'),           '*.log',    'FileSelect configure filter' );
    is ( $select->cget ('-defaultextension'), '.log',     'FileSelect configure defaultextension' );
    is ( $select->cget ('-regexp'),           '.*\\.log', 'FileSelect configure regexp' );
    is ( $select->cget ('-dirlistlabel'),     'Dirs',     'FileSelect configure dirlistlabel' );
    is ( $select->cget ('-dirlabel'),         'Path',     'FileSelect configure dirlabel' );
    is ( $select->cget ('-accept'),           $new_accept,  'FileSelect configure accept' );
    is ( $select->cget ('-command'),          $new_command, 'FileSelect configure command' );
    is ( $select->cget ('-transient'),        1,            'FileSelect configure transient' );
    is_deeply ( $select->cget ('-verify'), ['-d'], 'FileSelect configure verify' );
    is ( $select->cget ('-create'),           0,         'FileSelect configure create' );
    is ( $select->cget ('-acceptlabel'),      'Open',    'FileSelect configure acceptlabel' );
    is ( $select->cget ('-cancellabel'),      'Close',   'FileSelect configure cancellabel' );
    is ( $select->cget ('-resetlabel'),       'Fresh',   'FileSelect configure resetlabel' );
    is ( $select->cget ('-homelabel'),        'Start',   'FileSelect configure homelabel' );
    is ( $select->cget ('-scrollbars'),       'se',      'FileSelect configure scrollbars' );
    is ( $select->cget ('-multiple'),         0,         'FileSelect configure multiple' );
    is ( $select->cget ('-confirmoverwrite'), 0,         'FileSelect configure confirmoverwrite' );
    is ( $select->cget ('-title'),            'Renamed', 'FileSelect configure title' );
    is ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->cget ('-width'),
        24, 'FileSelect configure width reaches file list' );
    is ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->cget ('-height'),
        6, 'FileSelect configure height reaches file list' );
    is ( $select->{_buttons}{Accept}->cget ('-text'),
        'Open', 'FileSelect configure acceptlabel reaches button' );
    is ( $select->{_dir_label}->cget ('-text'),
        'Path:', 'FileSelect configure dirlabel reaches label' );
    is ( $select->configure ('-width')->[4], 24, 'FileSelect row reflects configured width' );
    is (
        $select->configure ('-directory')->[4],
        abs_path ($other),
        'FileSelect row reflects configured directory'
    );
    is (
        $select->configure ('-initialdir')->[4],
        abs_path ($other),
        'FileSelect row reflects configured initialdir'
    );
    is ( $select->configure ('-title')->[4], 'Renamed',
        'FileSelect row reflects configured title' );
    $select->destroy;
}

# 3. FBox Tk 8.4 defaults and option metadata.
{
    my $box = $mw->FBox;
    is ( $box->cget ('-title'),          'Open',         'FBox title default' );
    is ( $box->cget ('-type'),           'open',         'FBox type default' );
    is ( $box->cget ('-force'),          0,              'FBox force default' );
    is ( ref( $box->cget ('-sortcmd') ), 'CODE',         'FBox sortcmd default' );
    is ( $box->cget ('-initialdir'),     abs_path ('.'), 'FBox initialdir default' );
    is ( $box->cget ('-multiple'),       0,              'FBox multiple default' );
    is ( $box->cget ('-directoryonly'),  0,              'FBox directoryonly default' );
    is ( $box->cget ('-transient'),      1,              'FBox transient default' );
    is ( $box->cget ('-create'),         0,              'FBox create default' );
    is_deeply ( $box->cget ('-verify'), ['!-d'], 'FBox verify default' );

    my $title_row = $box->configure ('-title');
    is ( $title_row->[1], 'title', 'FBox title database name' );
    is ( $title_row->[2], 'Title', 'FBox title class name' );
    is ( $title_row->[3], 'Open',  'FBox title row default' );
    is ( $title_row->[4], 'Open',  'FBox title row current' );

    my $type_row = $box->configure ('-type');
    is ( $type_row->[1], 'type', 'FBox type database name' );
    is ( $type_row->[2], 'Type', 'FBox type class name' );
    is ( $type_row->[3], 'open', 'FBox type row default' );
    is ( $type_row->[4], 'open', 'FBox type row current' );

    my $force_row = $box->configure ('-force');
    is ( $force_row->[1], 'force', 'FBox force database name' );
    is ( $force_row->[2], 'Force', 'FBox force class name' );
    is ( $force_row->[3], 0,       'FBox force row default' );
    is ( $force_row->[4], 0,       'FBox force row current' );

    my $sort_row = $box->configure ('-sortcmd');
    is ( $sort_row->[1],        'sortcmd', 'FBox sortcmd database name' );
    is ( $sort_row->[2],        'Sortcmd', 'FBox sortcmd class name' );
    is ( $sort_row->[3],        undef,     'FBox sortcmd row default' );
    is ( ref( $sort_row->[4] ), 'CODE',    'FBox sortcmd row current' );

    my $initialdir_row = $box->configure ('-initialdir');
    is ( $initialdir_row->[1], '-directory', 'FBox initialdir row alias target' );
    is ( $initialdir_row->[2], 'Directory',  'FBox initialdir row class' );
    is ( $initialdir_row->[3], '.',          'FBox initialdir row default' );

    my $map = row_map ($box);
    for my $option (
        qw(-title -type -force -sortcmd -initialdir -initialfile -filetypes
        -multiple -directoryonly -transient -create -verify -filter -directory)
        )
    {
        ok ( exists $map->{$option}, "FBox configure exposes $option" );
    }
    is ( $map->{'-title'}->[4], 'Open', 'FBox configure list title value' );
    is ( $map->{'-type'}->[4],  'open', 'FBox configure list type value' );
    is ( $map->{'-force'}->[4], 0,      'FBox configure list force value' );
    $box->destroy;
}

# 4. FBox constructor options, type defaults, and configure propagation.
{
    my $sort_a = sub { return $_[0] cmp $_[1] };
    my $box    = $mw->FBox (
        -title      => 'Custom',
        -type       => 'open',
        -force      => 1,
        -sortcmd    => $sort_a,
        -initialdir => $dir,
        -multiple   => 1,
        -filetypes  => [ [ 'Text files', '*.txt' ] ],
    );
    is ( $box->cget ('-title'),      'Custom',        'FBox constructor title' );
    is ( $box->cget ('-type'),       'open',          'FBox constructor type' );
    is ( $box->cget ('-force'),      1,               'FBox constructor force' );
    is ( $box->cget ('-sortcmd'),    $sort_a,         'FBox constructor sortcmd' );
    is ( $box->cget ('-initialdir'), abs_path ($dir), 'FBox constructor initialdir' );
    is ( $box->cget ('-multiple'),   1,               'FBox constructor multiple' );
    is_deeply (
        $box->cget ('-filetypes'),
        [ [ 'Text files', '*.txt' ] ],
        'FBox constructor filetypes'
    );
    is ( $box->configure ('-title')->[4],      'Custom',        'FBox row reflects title' );
    is ( $box->configure ('-type')->[4],       'open',          'FBox row reflects type' );
    is ( $box->configure ('-force')->[4],      1,               'FBox row reflects force' );
    is ( $box->configure ('-sortcmd')->[4],    $sort_a,         'FBox row reflects sortcmd' );
    is ( $box->configure ('-initialdir')->[4], abs_path ($dir), 'FBox row reflects initialdir' );

    my $sort_b = sub { return $_[1] cmp $_[0] };
    $box->configure (
        -title      => 'Renamed',
        -type       => 'dir',
        -force      => 0,
        -sortcmd    => $sort_b,
        -initialdir => $other,
        -multiple   => 0,
        -filetypes  => [ [ 'All files', '*' ] ],
    );
    is ( $box->cget ('-title'),         'Renamed',         'FBox configure title' );
    is ( $box->cget ('-type'),          'dir',             'FBox configure type' );
    is ( $box->cget ('-force'),         0,                 'FBox configure force' );
    is ( $box->cget ('-sortcmd'),       $sort_b,           'FBox configure sortcmd' );
    is ( $box->cget ('-initialdir'),    abs_path ($other), 'FBox configure initialdir' );
    is ( $box->cget ('-multiple'),      0,                 'FBox configure multiple' );
    is ( $box->cget ('-directoryonly'), 1,                 'FBox dir type enables directoryonly' );
    is_deeply ( $box->cget ('-filetypes'), [ [ 'All files', '*' ] ], 'FBox configure filetypes' );
    is ( $box->configure ('-title')->[4],   'Renamed', 'FBox row reflects renamed title' );
    is ( $box->configure ('-type')->[4],    'dir',     'FBox row reflects configured type' );
    is ( $box->configure ('-sortcmd')->[4], $sort_b,   'FBox row reflects configured sortcmd' );
    is (
        $box->configure ('-initialdir')->[4],
        abs_path ($other),
        'FBox row reflects configured initialdir'
    );
    $box->destroy;

    my $save = $mw->FBox ( -type => 'save' );
    is ( $save->cget ('-title'),         'Save As', 'FBox save type default title' );
    is ( $save->cget ('-create'),        1,         'FBox save type sets create' );
    is ( $save->cget ('-directoryonly'), 0,         'FBox save type clears directoryonly' );
    $save->destroy;

    my $choose = $mw->FBox ( -type => 'dir' );
    is ( $choose->cget ('-title'),         'Choose Directory', 'FBox dir type default title' );
    is ( $choose->cget ('-directoryonly'), 1,                  'FBox dir type sets directoryonly' );
    $choose->destroy;
}

$mw->destroy;
done_testing ();
