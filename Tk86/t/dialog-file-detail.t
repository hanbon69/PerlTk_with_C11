use v5.44;
use Test::More;
use File::Temp qw(tempdir);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $dir = tempdir ( CLEANUP => 1 );
for my $file (qw(a.txt b.txt c.log)) {
    open( my $fh, '>', "$dir/$file" ) or die "open $file: $!";
    print {$fh} "test\n";
    close($fh);
}

my $mw     = Tk::Tk86::MainWindow->new;
my $select = $mw->FileSelect (
    -directory => $dir,
    -multiple  => 1,
    -filetypes => [ [ 'Text' => '*.txt' ], [ 'Log' => '*.log' ] ],
    -filter    => '*.txt',
);
is ( $select->cget ('-multiple'),              1, 'FileSelect multiple option' );
is ( scalar @{ $select->cget ('-filetypes') }, 2, 'FileSelect filetypes option' );
my $list = $select->Subwidget ('file_list')->Subwidget ('scrolled');
$list->selection ( 'set', 0, 1 );
$select->Accept;
is_deeply (
    [ $select->Selected ],
    [ "$dir/a.txt", "$dir/b.txt" ],
    'FileSelect accepts multiple selected files'
);
$select->destroy;

my $create = $mw->FileSelect (
    -directory        => $dir,
    -create           => 1,
    -filter           => '*',
    -defaultextension => '.txt',
    -initialfile      => 'new',
);
$create->Accept;
is ( $create->Selected, "$dir/new.txt", 'FileSelect appends its default extension' );
$create->destroy;

my $selected_type;
my $typed = $mw->FileSelect (
    -directory    => $dir,
    -filetypes    => [ [ 'Log' => '*.log' ], [ 'Text' => '*.txt' ] ],
    -typevariable => \$selected_type,
);
is ( $typed->filetype (1),     'Text',  'FileSelect selects a filetype by index' );
is ( $selected_type,           'Text',  'FileSelect updates typevariable' );
is ( $typed->cget ('-filter'), '*.txt', 'FileSelect applies the filetype filter' );
is ( $typed->confirm_overwrite ("$dir/a.txt"),
    1, 'FileSelect skips confirmation when the option is disabled' );
$typed->destroy;

my $fbox = $mw->FBox (
    -initialdir => $dir,
    -multiple   => 1,
    -filetypes  => [ [ 'Text' => '*.txt' ] ],
);
is ( $fbox->cget ('-multiple'),              1, 'FBox forwards multiple option' );
is ( scalar @{ $fbox->cget ('-filetypes') }, 1, 'FBox forwards filetypes option' );
$fbox->destroy;

my $default = $mw->MsgBox (
    -type    => 'okcancel',
    -message => 'Continue?',
    -default => 'ok',
);
$mw->after ( 1, sub { $default->Subwidget ('ok')->invoke } );
is ( $default->Show, 'ok', 'MsgBox default button returns ok' );
ok ( length( Tk::Tk86::invoke ( 'bind', $default->PathName, '<Return>' ) ),
    'MsgBox binds the Return key' );
$default->destroy;

my $cancel = $mw->MsgBox (
    -type    => 'okcancel',
    -message => 'Cancel?',
    -default => 'ok',
);
$mw->after ( 1, sub { $cancel->Subwidget ('cancel')->invoke } );
is ( $cancel->Show, 'cancel', 'MsgBox cancel button returns cancel' );
ok ( length( Tk::Tk86::invoke ( 'bind', $cancel->PathName, '<Escape>' ) ),
    'MsgBox binds the Escape key' );
is ( $cancel->cget ('-icon'), 'info', 'MsgBox icon option' );
$cancel->destroy;

$mw->destroy;
done_testing;
