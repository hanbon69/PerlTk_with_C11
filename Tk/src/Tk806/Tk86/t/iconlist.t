use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $list = $mw->IconList;
isa_ok ( $list,                       'Tk::Tk86::IconList' );
isa_ok ( $list->Subwidget ('canvas'), 'Tk::Tk86::Canvas',    'canvas subwidget' );
isa_ok ( $list->Subwidget ('sbar'),   'Tk::Tk86::Scrollbar', 'scrollbar subwidget' );

$list->Add ( undef, 'one', 'two', 'three' );
is ( $list->Size,    3,     'Add creates items' );
is ( $list->Get (0), 'one', 'Get returns item text' );
$list->Selection ( 'set', 1 );
is_deeply ( [ $list->Curselection ], [1], 'Selection sets the current item' );
is ( $list->Selection ( 'includes', 1 ), 1, 'Selection includes checks index' );
is ( $list->Index ('end'),               3, 'end index is supported' );

$list->Delete (0);
is ( $list->Size,    1 + 1, 'Delete removes one item' );
is ( $list->Get (0), 'two', 'remaining item shifts' );
$list->See (0);
$list->DeleteAll;
is ( $list->Size, 0, 'DeleteAll clears the list' );

$mw->update;
$mw->destroy;
done_testing ();
