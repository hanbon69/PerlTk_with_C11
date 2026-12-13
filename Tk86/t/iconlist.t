use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->IconList;
isa_ok ( $list,                       'Tk86::IconList' );
isa_ok ( $list->Subwidget ('canvas'), 'Tk86::Canvas',    'canvas subwidget' );
isa_ok ( $list->Subwidget ('sbar'),   'Tk86::Scrollbar', 'scrollbar subwidget' );

$list->Add ( undef, 'one', 'two', 'three' );
is ( $list->Size,    3,     'Add creates items' );
is ( $list->Get (0), 'one', 'Get returns item text' );
$list->Selection ( 'set', 1 );
is_deeply ( [ $list->Curselection ], [1], 'Selection sets the current item' );
is ( $list->Selection ( 'includes', 1 ), 1, 'Selection includes checks index' );
is ( $list->Index ('end'),               3, 'end index is supported' );

my $double_hits = 0;
$list->configure ( -command => sub { $double_hits++ } );
$list->Selection ( 'set', 1 );
$list->Double1;
is ( $double_hits, 1, 'Double1 invokes a selected item' );
$list->FocusIn;
is ( $list->Selection ( 'includes', 1 ), 1, 'FocusIn keeps the selection' );
$list->FocusOut;
is ( $list->Selection ( 'includes', 1 ), 0, 'FocusOut clears the selection' );

my $scan_list = $mw->IconList ( -width => 80, -height => 50 );
$scan_list->pack;
$scan_list->Add ( undef, 'scan1', 'scan2' );
$mw->update;
$scan_list->Leave1 ( 120, 30 );
is_deeply ( $scan_list->{_last_pointer}, [ 120, 30 ], 'Leave1 stores the pointer position' );
is        ( $scan_list->AutoScan, $scan_list, 'AutoScan returns the widget' );

my $browse_value;
$list->browsecmd ( sub { $browse_value = $_[1] } );
is ( ref( $list->browsecmd ), 'CODE', 'browsecmd stores and returns its callback' );
my $invoke_hits = 0;
$list->configure ( -command => sub { $invoke_hits++ } );
$list->Selection ( 'set', 0 );
$list->ReturnKey;
is ( $invoke_hits, 1, 'ReturnKey invokes the selected item' );
$list->{_accel} = 'ab';
$list->Reset;
is ( $list->{_accel}, '', 'Reset clears the prefix accelerator' );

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
is ( scalar @{ [ Tk86::splitList ( $canvas->find ( 'withtag', 'icon' ) ) ] },
    3, 'icon image items are created' );
is ( scalar @{ [ Tk86::splitList ( $canvas->find ( 'withtag', 'iconText' ) ) ] },
    3, 'icon text items are created' );
$list->Arrange;
ok ( $list->{_items_per_column} >= 1, 'Arrange computes items per column' );
my @rect = Tk86::splitList ( $canvas->bbox ( $list->{_items}[0]{rect_id} ) );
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
my @first   = Tk86::splitList ( $canvas->bbox ( $list->{_items}[0]{rect_id} ) );
my $click_x = $first[0] + 2 - $canvas->canvasx (0);
my $click_y = $first[1] + 2 - $canvas->canvasy (0);
$list->Btn1 ( $click_x, $click_y );
is ( $list->Selection ( 'includes', 0 ), 1, 'Btn1 selects the clicked item' );
my @third  = Tk86::splitList ( $canvas->bbox ( $list->{_items}[2]{rect_id} ) );
my $move_x = $third[0] + 2 - $canvas->canvasx (0);
my $move_y = $third[1] + 2 - $canvas->canvasy (0);
$list->Motion1 ( $move_x, $move_y );
is ( scalar( @{ [ $list->Curselection ] } ), 3, 'drag selects an item range' );
ok ( $list->Selection ( 'includes', 0 ), 'drag range includes the anchor' );
ok ( $list->Selection ( 'includes', 1 ), 'drag range includes the middle item' );
ok ( $list->Selection ( 'includes', 2 ), 'drag range includes the drag target' );
$list->BtnRelease;
ok ( !$list->{_dragging}, 'button release ends dragging' );
$list->Motion1 ( -5, $click_y );
ok ( $list->{_drag_after}, 'dragging outside the canvas schedules autoscan' );
$list->BtnRelease;
ok ( !$list->{_drag_after}, 'button release cancels autoscan' );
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

my $sized = $mw->IconList ( -itemwidth => 120, -itemheight => 30 );
$sized->Add ( undef, 'fixed one', 'fixed two' );
$sized->Arrange;
is ( $sized->cget ('-itemwidth'),  120, 'itemwidth option' );
is ( $sized->cget ('-itemheight'), 30,  'itemheight option' );
my $sized_canvas = $sized->Subwidget ('canvas');
my @fixed_box    = Tk86::splitList ( $sized_canvas->bbox ( $sized->{_items}[0]{rect_id} ) );
is ( $fixed_box[2] - $fixed_box[0], 120, 'itemwidth sets the cell width' );
is ( $fixed_box[3] - $fixed_box[1], 30,  'itemheight sets the cell height' );
$sized->configure ( -itemwidth => 80, -itemheight => 24 );
$sized->Arrange;
my @resized_box = Tk86::splitList ( $sized_canvas->bbox ( $sized->{_items}[0]{rect_id} ) );
is ( $resized_box[2] - $resized_box[0], 80, 'configured itemwidth is applied' );
is ( $resized_box[3] - $resized_box[1], 24, 'configured itemheight is applied' );

my $centered = $mw->IconList ( -itemwidth => 80, -itemheight => 24, -autocenter => 1 );
$centered->Add ( undef, 'centered' );
my $centered_canvas = $centered->Subwidget ('canvas');
$centered_canvas->configure ( -width => 400 );
$mw->updateIdletasks;
$centered->Arrange;
my @center_box =
    Tk86::splitList ( $centered_canvas->bbox ( $centered->{_items}[0]{rect_id} ) );
cmp_ok ( $center_box[0], '>', 10, 'autocenter offsets the item grid' );
is     ( $centered->cget ('-autocenter'), 1, 'autocenter option' );

my $left = $mw->IconList ( -itemwidth => 80, -itemheight => 24, -autocenter => 0 );
$left->Add ( undef, 'left' );
my $left_canvas = $left->Subwidget ('canvas');
$left_canvas->configure ( -width => 400 );
$mw->updateIdletasks;
$left->Arrange;
my @left_box = Tk86::splitList ( $left_canvas->bbox ( $left->{_items}[0]{rect_id} ) );
cmp_ok ( $left_box[0], '<', $center_box[0], 'autocenter 0 keeps the grid left' );

my $aligned = $mw->IconList ( -itemwidth => 120, -itemheight => 30, -anchor => 'e' );
$aligned->Add ( undef, 'right' );
my $aligned_canvas = $aligned->Subwidget ('canvas');
$aligned_canvas->configure ( -width => 300 );
$mw->updateIdletasks;
$aligned->Arrange;
my @right_box =
    Tk86::splitList ( $aligned_canvas->bbox ( $aligned->{_items}[0]{text_id} ) );
cmp_ok ( $right_box[2], '>=', 100, 'east anchor aligns text to the right' );
is     ( $aligned->cget ('-anchor'), 'e', 'anchor option' );
$aligned->configure ( -anchor => 'w' );
$aligned->Arrange;
my @west_box =
    Tk86::splitList ( $aligned_canvas->bbox ( $aligned->{_items}[0]{text_id} ) );
cmp_ok ( $west_box[0], '<', $right_box[0], 'west anchor moves text left' );

my $top_aligned = $mw->IconList ( -itemwidth => 120, -itemheight => 40, -anchor => 'n' );
$top_aligned->Add ( undef, 'top' );
my $top_canvas = $top_aligned->Subwidget ('canvas');
$top_canvas->configure ( -width => 300 );
$mw->updateIdletasks;
$top_aligned->Arrange;
my @top_box =
    Tk86::splitList ( $top_canvas->bbox ( $top_aligned->{_items}[0]{text_id} ) );
cmp_ok ( $top_box[1], '<', 10, 'north anchor aligns text to the top' );

$mw->update;
$mw->destroy;
done_testing ();
