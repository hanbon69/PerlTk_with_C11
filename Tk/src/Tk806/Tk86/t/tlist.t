use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $list = $mw->TList;
isa_ok ( $list, 'Tk::Tk86::TList' );
isa_ok ( $list->Subwidget ('listbox'), 'Tk::Tk86::Listbox', 'inner listbox' );

$list->insert ( 'end', 'one', 'two', 'three' );
is ( $list->size,                     3,     'insert adds entries' );
is ( $list->entrycget ( 0, '-text' ), 'one', 'entrycget text' );
$list->selection ( 'set', 0 );
is ( ( $list->info ('selection') )[0], 0, 'selection info' );
$list->anchor ( 'set', 1 );
is ( $list->info ('anchor'), 0, 'anchor follows selection' );

$list->entryconfigure ( 0, -text => 'first' );
is ( $list->entrycget ( 0, '-text' ), 'first', 'entryconfigure updates text' );
$list->delete ( 'entry', 1 );
is ( $list->size,                     2,       'delete entry' );
is ( $list->entrycget ( 1, '-text' ), 'three', 'entries shift after delete' );
$list->delete ('all');
is ( $list->size, 0, 'delete all' );

$mw->destroy;
done_testing ();
