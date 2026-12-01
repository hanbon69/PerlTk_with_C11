use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk::Tk86::MainWindow->new;
my $target  = $mw->Label ( -text => 'target', -background => 'white' );
my $applied = 0;
my $editor  = $mw->ColorEditor (
    -widgets   => [$target],
    -color     => 'red',
    -highlight => 'background',
    -command   => sub { $applied++ },
);
isa_ok ( $editor, 'Tk::Tk86::ColorEditor' );
isa_ok ( $editor->Subwidget ('colorselect'), 'Tk::Tk86::ColorSelect', 'embedded ColorSelect' );
is     ( $editor->cget ('-color'), 'red',        'initial color' );
is     ( $editor->highlight,       'background', 'highlight attribute' );

$editor->color ('blue');
is ( $editor->color, 'blue', 'color can be changed' );
$editor->Apply;
is ( $target->cget ('-background'), 'blue', 'Apply updates target widgets' );
is ( $applied,                      1,      'Apply invokes the command callback' );

$editor->configure ( -highlight => 'foreground' );
is ( $editor->cget ('-highlight'), 'foreground', 'configure updates highlight' );
$editor->Show;
is ( $editor->state, 'normal', 'Show deiconifies the editor' );
$editor->Close;
is ( $editor->state, 'withdrawn', 'Close withdraws the editor' );

$mw->update;
$mw->destroy;
done_testing ();
