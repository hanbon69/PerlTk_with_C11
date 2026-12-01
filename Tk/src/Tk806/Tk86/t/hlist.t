use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $list = $mw->HList ( -header => 1 );
isa_ok ( $list, 'Tk::Tk86::HList' );
isa_ok ( $list->Subwidget ('canvas'), 'Tk::Tk86::Canvas', 'canvas subwidget' );

$list->add ( 'top',       -text => 'top' );
$list->add ( 'top.item1', -text => 'item1' );
$list->add ( 'top.item2', -text => 'item2' );
my @bbox = $list->info ( 'bbox', 'top.item1' );
is ( scalar(@bbox),                                4,           'info bbox returns four values' );
is ( ( $list->info ( 'item', @bbox[ 0, 1 ] ) )[0], 'top.item1', 'info item finds entry' );
is ( $list->entrycget ( 'top.item1', '-text' ),    'item1',     'entrycget text' );

$list->hide ( 'entry', 'top.item1' );
is ( $list->info ( 'hidden', 'top.item1' ), 1, 'hide entry' );
$list->show ( 'entry', 'top.item1' );
is ( $list->info ( 'hidden', 'top.item1' ), 0, 'show entry' );

$list->selection ( 'set', 'top.item2' );
is ( ( $list->info ('selection') )[0],             'top.item2', 'selection set' );
is ( $list->selection ( 'includes', 'top.item2' ), 1,           'selection includes' );
$list->anchor ( 'set', 'top.item1' );
is ( $list->anchor ('set'), 'top.item1', 'anchor set' );

$list->headerCreate ( 0, -text => 'heading' );
my @header_size = $list->headerSize (0);
is ( scalar(@header_size), 2, 'headerSize returns two values' );
my $header_error = eval { $list->header ( 'size', 1 ); 1 };
ok ( !$header_error, 'missing header is rejected' );

$list->delete ( 'entry', 'top.item2' );
my @selection = $list->info ('selection');
is ( scalar(@selection), 0, 'delete clears selection' );

$mw->destroy;
done_testing ();
