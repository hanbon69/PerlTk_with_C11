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

my $photo = $mw->Photo ( -width => 16, -height => 16 );
$list->Add ( $photo, 'alpha', 'beta', 'gamma' );
is ( $list->Size, 3, 'Add accepts an icon image' );
my $canvas = $list->Subwidget ('canvas');
is ( scalar @{ [ Tk::Tk86::splitList ( $canvas->find ( 'withtag', 'icon' ) ) ] },
    3, 'icon image items are created' );
is ( scalar @{ [ Tk::Tk86::splitList ( $canvas->find ( 'withtag', 'iconText' ) ) ] },
    3, 'icon text items are created' );
$list->Arrange;
ok ( $list->{_items_per_column} >= 1, 'Arrange computes items per column' );
my @rect = Tk::Tk86::splitList ( $canvas->bbox ( $list->{_items}[0]{rect_id} ) );
ok ( $rect[2] - $rect[0] > 0, 'item rect has a width' );
ok ( $rect[3] - $rect[1] > 0, 'item rect has a height' );

$list->configure ( -multiple => 1 );
$list->Selection ('clear');
$list->Selection ( 'set', 0 );
$list->Selection ( 'set', 2 );
is ( $list->Selection ( 'includes', 0 ), 1, 'multiple selection includes 0' );
is ( $list->Selection ( 'includes', 2 ), 1, 'multiple selection includes 2' );
$list->Selection ( 'clear', 0, 1 );
is ( $list->Selection ( 'includes', 0 ), 0, 'selection clear range removes 0' );
is ( $list->Selection ( 'includes', 2 ), 1, 'selection clear range keeps 2' );
$list->Selection ( 'anchor', 1 );
is ( $list->Selection ('anchor'), 1, 'selection anchor getter/setter' );

$mw->update;
my @first   = Tk::Tk86::splitList ( $canvas->bbox ( $list->{_items}[0]{rect_id} ) );
my $click_x = $first[0] + 2 - $canvas->canvasx (0);
my $click_y = $first[1] + 2 - $canvas->canvasy (0);
$list->Btn1 ( $click_x, $click_y );
is ( $list->Selection ( 'includes', 0 ), 1, 'Btn1 selects the clicked item' );
$list->UpDown (1);
is ( $list->Selection ( 'includes', 1 ), 1, 'UpDown moves the selection' );
$list->LeftRight (1);
ok ( $list->{_anchor} >= 0, 'LeftRight keeps a valid anchor' );
ok ( $list->Goto ('gamma'), 'Goto finds a prefix' );
is ( $list->Selection ( 'includes', 2 ), 1, 'Goto selects the matching item' );

my ( $command_value, $browse_value );
$list->configure ( -command   => sub { $command_value = $_[1] } );
$list->configure ( -browsecmd => sub { $browse_value  = $_[1] } );
is ( $list->Invoke (1), 'beta', 'Invoke returns the selected text' );
is ( $command_value,    'beta', 'Invoke calls the command callback' );
$list->Selection ( 'set', 2 );
is ( $browse_value, 'gamma', 'selection calls the browse callback' );
$list->See ('end');
pass 'See end does not fail';

$mw->update;
$mw->destroy;
done_testing ();
