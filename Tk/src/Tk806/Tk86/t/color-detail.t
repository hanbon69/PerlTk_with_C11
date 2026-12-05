use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 color detail' );

my $select  = $mw->ColorSelect ( -initialcolor => 'red' );
my @palette = $select->palette;
ok ( scalar @palette,                   'ColorSelect loads a palette' );
ok ( ( grep { $_ eq 'red' } @palette ), 'ColorSelect palette contains red' );
is ( $select->hex ( 65535, 0, 0 ), '#ffff00000000', 'ColorSelect lowercase hex alias' );
$select->color_space ('cmy');
is ( $select->color_space, 'cmy', 'ColorSelect cmy color space' );
$select->destroy;

my $dialog = $mw->ColorDialog ( -initialcolor => 'red', -color_space => 'rgb' );
is ( $dialog->color_space, 'rgb', 'ColorDialog color space option' );
$dialog->color_space ('hsb');
is ( $dialog->color_space, 'hsb', 'ColorDialog changes color space' );
$dialog->color ('blue');
is ( $dialog->color, 'blue', 'ColorDialog color accessor' );

my $target = $mw->Label ( -background => 'white' );
my $editor = $mw->ColorEditor (
    -widgets     => [$target],
    -color       => 'red',
    -highlight   => 'background',
    -color_space => 'rgb',
);
is ( $editor->cget ('-color_space'), 'rgb', 'ColorEditor color space option' );
$editor->color ('blue');
$editor->Apply;
is ( $target->cget ('-background'), 'blue', 'ColorEditor Apply updates target' );
$editor->ApplyDefault;
is ( $target->cget ('-background'), 'white', 'ColorEditor ApplyDefault restores target' );
ok ( length( Tk::Tk86::invoke ( 'bind', $editor->PathName, '<Return>' ) ),
    'ColorEditor binds Return' );
ok ( length( Tk::Tk86::invoke ( 'bind', $editor->PathName, '<Escape>' ) ),
    'ColorEditor binds Escape' );
$editor->destroy;

$dialog->destroy;
$mw->destroy;
done_testing;
