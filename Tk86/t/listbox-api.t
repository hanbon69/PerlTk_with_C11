use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->Listbox ( -selectmode => 'extended' );
$list->pack;
$mw->update;

$list->SetList ( 'one', 'two', 'three' );
is ( $list->size,    3,     'SetList replaces contents' );
is ( $list->get (0), 'one', 'SetList inserts items' );

$list->selectAll;
is_deeply ( [ $list->getSelected ], [ 'one', 'two', 'three' ], 'selectAll selects every item' );
$list->unselectAll;
my @none = $list->curselection;
is ( scalar(@none), 0, 'unselectAll clears the selection' );

$list->selectionSet ( 0, 1 );
is_deeply ( [ $list->getSelected ], [ 'one', 'two' ], 'getSelected returns selected items' );
is        ( $list->getSelected, 'one', 'getSelected returns the first item in scalar context' );
$list->deleteSelected;
is ( $list->get (0), 'three', 'deleteSelected removes selected items' );

$list->activate     (0);
$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
is ( $list->get (0), 'alpha', 'clipboardPaste inserts the first clipboard line' );
is ( $list->get (1), 'beta',  'clipboardPaste inserts subsequent clipboard lines' );

$list->selectionSet ( 0, 1 );
$list->clipboardCopy;
like ( $list->clipboardGet, qr/alpha/, 'clipboardCopy captures selected items' );
$list->clipboardCut;
is ( $list->size, 1, 'clipboardCut removes selected items' );

$list->SetList       ( 'x', 'y' );
$list->selectionSet  (0);
$list->eventGenerate ('<<Cut>>');
is ( $list->get (0), 'y', '<<Cut>> removes the selected listbox item' );
$list->eventGenerate ('<<Paste>>');
ok ( $list->size >= 2, '<<Paste>> inserts clipboard items' );
$list->selectionSet  ( 0, 'end' );
$list->eventGenerate ('<<Clear>>');
is ( $list->size, 0, '<<Clear>> removes selected listbox items' );

my $balloon = $mw->Balloon;
$list->SetList ( 'zero', 'one', 'two' );
$mw->update;
$balloon->attach (
    $list,
    -balloonmsg => [ 'zero hint', 'one hint', 'two hint' ],
    -statusmsg  => [ 's0',        's1',       's2' ],
);
my @balloon_bbox = Tk86::splitList ( $list->bbox (1) );
my $balloon_x    = ( $balloon_bbox[0] // 0 ) + 2;
my $balloon_y    = ( $balloon_bbox[1] // 20 ) + 2;
is ( $list->BalloonInfo ( $balloon, $balloon_x, $balloon_y, '-balloonmsg' ),
    'one hint', 'Listbox BalloonInfo returns the item balloon message' );
is ( $list->BalloonInfo ( $balloon, $balloon_x, $balloon_y, '-statusmsg' ),
    's1', 'Listbox BalloonInfo indexes status arrays' );
is ( $list->BalloonInfo ( $balloon, $balloon_x, $balloon_y, '-missing' ),
    undef, 'Listbox BalloonInfo ignores unknown options' );

is_deeply ( [ $list->clipEvents ], ['Copy'], 'Listbox clipEvents allows copy only' );
$list->SetList ( 'zero', 'one', 'two' );
$mw->update;
my @xy_bbox = Tk86::splitList ( $list->bbox (1) );
is ( $list->xyIndex ( $xy_bbox[0] + 2, $xy_bbox[1] + 2 ),
    1, 'Listbox xyIndex maps coordinates to an item index' );
$list->configure ( -selectmode => 'extended' );
$list->activate  (0);
$list->UpDown    (2);
is ( $list->index ('active'), 2,     'Listbox UpDown moves the active item' );
is ( $list->getSelected,      'two', 'Listbox UpDown selects the active item' );
$list->SelectAll;
is_deeply (
    [ $list->getSelected ],
    [ 'zero', 'one', 'two' ],
    'Listbox SelectAll selects every item in extended mode'
);
$list->configure ( -selectmode => 'browse' );
$list->SelectAll;
is_deeply ( [ $list->getSelected ],
    ['two'], 'Listbox SelectAll selects the active item in browse mode' );

$list->SetList     ( 'a', 'b', 'c', 'd' );
$list->configure   ( -selectmode => 'extended' );
$list->activate    (1);
$list->BeginSelect (1);
is ( $list->getSelected, 'b', 'BeginSelect selects the clicked item' );
$list->BeginExtend (3);
is_deeply (
    [ $list->getSelected ],
    [ 'b', 'c', 'd' ],
    'BeginExtend extends the selection to the target'
);
$list->activate     (2);
$list->ExtendUpDown (1);
is ( $list->index ('active'), 3, 'ExtendUpDown moves the active item' );
$list->BeginToggle (2);
ok ( !$list->selectionIncludes (2), 'BeginToggle removes an included item' );
$list->BeginToggle (2);
ok ( $list->selectionIncludes (2), 'BeginToggle restores a toggled item' );
$list->configure ( -selectmode => 'browse' );
$list->Motion    (0);
is ( $list->getSelected, 'a', 'Motion selects the item in browse mode' );
$list->configure      ( -selectmode => 'multiple' );
$list->selectionClear ( 0, 'end' );
$list->BeginSelect    (0);
$list->BeginSelect    (1);
is_deeply ( [ $list->getSelected ], [ 'a', 'b' ], 'BeginSelect toggles items in multiple mode' );
$list->BeginSelect (0);
ok ( !$list->selectionIncludes (0), 'BeginSelect toggles off an included item' );

$list->SetList     ( 'a', 'b', 'c', 'd' );
$list->configure   ( -selectmode => 'extended' );
$list->activate    (0);
$list->BeginSelect (0);
$list->DataExtend  (2);
is        ( $list->index ('active'), 2, 'Listbox DataExtend activates the target' );
is_deeply ( [ $list->getSelected ], [ 'a', 'b', 'c' ], 'Listbox DataExtend extends the selection' );
$list->Cntrl_Home;
is        ( $list->index ('active'), 0, 'Listbox Cntrl_Home activates the first item' );
is_deeply ( [ $list->getSelected ], ['a'], 'Listbox Cntrl_Home selects the first item' );
$list->Cntrl_End;
is_deeply ( [ $list->getSelected ], ['d'], 'Listbox Cntrl_End selects the last item' );
$list->selectionClear ( 0, 'end' );
$list->selectionSet   ( 0, 1 );
$list->BeginSelect    (2);
$list->Motion         (3);
$list->Cancel;
is_deeply ( [ $list->getSelected ], [ 'a', 'b' ],
    'Listbox Cancel restores the previous selection' );
$list->Cntrl_backslash;
is_deeply ( [ $list->getSelected ], [], 'Listbox Cntrl_backslash clears extended selection' );

$list->SetList   ( map { "item$_" } 0 .. 39 );
$list->configure ( -height => 4, -selectmode => 'browse' );
$mw->update;
my @list_view_before = Tk86::splitList ( $list->yview );
$list->AutoScan ( 0, 1000 );
$mw->update;
my @list_view_after = Tk86::splitList ( $list->yview );
cmp_ok ( $list_view_after[0], '>', $list_view_before[0], 'Listbox AutoScan scrolls down' );
$list->AutoScan        ( 0, 0 );
$list->ButtonRelease_1 (1);
is ( $list->index ('active'), 1, 'Listbox ButtonRelease_1 activates the item' );

my $tied_list = $mw->Listbox;
$tied_list->SetList ( 'one', 'two' );
tie my @tied_array, 'Tk86::Listbox', $tied_list;
is ( scalar(@tied_array), 2,     'Listbox tie array reports its size' );
is ( $tied_array[0],      'one', 'Listbox tie array reads an item' );
push @tied_array, 'three';
is ( $tied_list->size,  3,       'Listbox tie PUSH appends items' );
is ( pop @tied_array,   'three', 'Listbox tie POP removes the last item' );
is ( shift @tied_array, 'one',   'Listbox tie SHIFT removes the first item' );
unshift @tied_array, 'zero';
is ( $tied_list->get (0), 'zero', 'Listbox tie UNSHIFT prepends items' );
$tied_array[1] = 'TWO';
is ( $tied_list->get (1), 'TWO', 'Listbox tie STORE replaces an item' );
$tied_list->SetList ( 'a', 'b', 'c' );
my @spliced = splice( @tied_array, 1, 1, 'B' );
is_deeply ( \@spliced, ['b'], 'Listbox tie SPLICE returns removed items' );
is_deeply (
    [ map { $tied_list->get ($_) } 0 .. $tied_list->size - 1 ],
    [ 'a', 'B', 'c' ],
    'Listbox tie SPLICE inserts replacement items'
);
ok ( exists $tied_array[1],  'Listbox tie EXISTS finds an item' );
ok ( !exists $tied_array[9], 'Listbox tie EXISTS rejects a missing index' );
untie @tied_array;

my $scalar_list = $mw->Listbox;
$scalar_list->SetList ( 'x', 'y', 'z' );
my $selected_items;
tie $selected_items, 'Tk86::Listbox', $scalar_list;
$scalar_list->selectionClear ( 0, 'end' );
$scalar_list->selectionSet   (1);
is_deeply ( $selected_items, ['y'], 'Listbox tie scalar returns selected items' );
$selected_items = ['z'];
is_deeply ( [ $scalar_list->getSelected ],
    ['z'], 'Listbox tie scalar STORE selects matching items' );
untie $selected_items;

$mw->destroy;
done_testing ();
