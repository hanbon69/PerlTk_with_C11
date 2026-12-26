use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TList;
isa_ok ( $list, 'Tk86::TList' );
isa_ok ( $list->Subwidget ('listbox'), 'Tk86::Listbox', 'inner listbox' );
$list->pack ( -fill => 'both', -expand => 1 );

$list->insert ( 'end', 'one', 'two', 'three' );
is ( $list->size,                     3,     'insert adds entries' );
is ( $list->entrycget ( 0, '-text' ), 'one', 'entrycget text' );
my @entry_option_rows = $list->entryconfigure (0);
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-text' } @entry_option_rows ),
    'TList entryconfigure returns option rows' );
my $entry_text_row = $list->entryconfigure ( 0, '-text' );
is ( $entry_text_row->[4], 'one', 'TList entryconfigure queries one option' );
$list->selection ( 'set', 0 );
is ( ( $list->info ('selection') )[0], 0, 'selection info' );
$list->anchor ( 'set', 1 );
is ( $list->info ('anchor'),     1, 'anchor follows the anchor set' );
is ( $list->info ('size'),       3, 'info size reports the entry count' );
is ( $list->info ( 'down', 1 ),  2, 'info down returns the next entry' );
is ( $list->info ( 'up', 1 ),    0, 'info up returns the previous entry' );
is ( $list->info ( 'up', 0 ),    0, 'info up clamps at the first entry' );
is ( $list->info ( 'down', 2 ),  2, 'info down clamps at the last entry' );
is ( $list->info ( 'left', 1 ),  1, 'info left stays in a single column' );
is ( $list->info ( 'right', 1 ), 1, 'info right stays in a single column' );
$list->DirKey ('down');
is ( $list->info ('anchor'), 2, 'DirKey down moves the anchor' );
$list->DirKey ('up');
is ( $list->info ('anchor'), 1, 'DirKey up moves the anchor' );

$list->entryconfigure ( 0, -text => 'first' );
is ( $list->entrycget ( 0, '-text' ), 'first', 'entryconfigure updates text' );
$list->delete ( 'entry', 1 );
is ( $list->size,                     2,       'delete entry' );
is ( $list->entrycget ( 1, '-text' ), 'three', 'entries shift after delete' );
$list->delete ('all');
is ( $list->size, 0, 'delete all' );

$list->insert ( 'end', 'root', 'root.a', 'root.b', 'other' );
is ( $list->size, 4, 'hierarchy insert keeps all entries' );
my $listbox = $list->Subwidget ('listbox');
is ( $listbox->Size,           2,       'closed children are not displayed' );
is ( ( $listbox->get (0) )[0], '+root', 'closed parent shows a plus indicator' );
$list->open (0);
is ( $listbox->Size,    4,          'open parent displays its children' );
is ( $listbox->get (1), '  root.a', 'child entry is indented' );
is ( $listbox->get (0), '-root',    'open parent shows a minus indicator' );

$mw->update;
my @row_one_bbox = $listbox->bbox (1);
my $row_one_y    = $row_one_bbox[1] + int( $row_one_bbox[3] / 2 );
$list->selection ( 'set', 1 );
is_deeply ( [ $list->info ('selection') ],
    [1], 'selection maps visible rows back to entry indices' );
is ( $list->nearest ( 0, $row_one_y ), 1, 'nearest maps a row back to an entry index' );
$list->close (0);
is ( $listbox->Size, 2, 'close hides children again' );
$list->open (0);

my ( $browse_index, $browse_text, $command_index );
$list->configure (
    -browsecmd => sub { $browse_index  = $_[1] },
    -command   => sub { $command_index = $_[1] },
);
$list->selection ( 'set', 1 );
$list->anchor    ( 'set', 1 );
$list->_browse_selection;
is ( $browse_index, 1, 'browsecmd receives the entry index' );
$list->_invoke_selection;
is ( $command_index,                 1, 'command receives the selected entry index' );
is ( $list->GetNearest ($row_one_y), 1, 'GetNearest maps a y coordinate to an entry' );
ok ( $list->can ('Next'),  'Next page helper is available' );
ok ( $list->can ('Prior'), 'Prior page helper is available' );
$list->KeyboardBrowse;
is ( $browse_index, 1, 'KeyboardBrowse sends browsecmd for the anchor' );
$list->KeyboardActivate;
is ( $command_index, 1, 'KeyboardActivate invokes the selection' );
$list->Double1;
is ( $command_index, 1, 'Double1 invokes the selection' );

$list->selection ( 'set', 1 );
$listbox->focusForce;
$mw->update;
$listbox->eventGenerate ('<Down>');
is ( $list->info ('anchor'), 2, 'Down updates the TList anchor' );
is ( $browse_index,          2, 'Down invokes browsecmd' );
$listbox->eventGenerate ('<Control-Home>');
is ( $list->info ('anchor'), 0, 'Control-Home moves to the first visible row' );
$listbox->eventGenerate ('<Control-End>');
my @last_row_bbox = $listbox->bbox ( $listbox->Size - 1 );
my $last_row_y    = $last_row_bbox[1] + int( $last_row_bbox[3] / 2 );
is (
    $list->info ('anchor'),
    $list->nearest ( 0, $last_row_y ),
    'Control-End moves to the last visible row'
);
$listbox->eventGenerate ('<Return>');
is ( $command_index, $list->info ('anchor'), 'Return invokes the active TList entry' );
$list->anchor ( 'set', 2 );
is ( $listbox->index ('anchor'), 2, 'TList anchor updates the native selection anchor' );
$listbox->eventGenerate ('<Control-End>');
is (
    $listbox->index ('anchor'),
    $listbox->Size - 1,
    'Control-End updates the native selection anchor'
);

$list->addchild ( 'root', 'c' );
is ( $list->size,                     5,   'addchild appends a child entry' );
is ( $list->entrycget ( 4, '-text' ), 'c', 'addchild text' );

$list->delete ( 'entry', 0 );
is_deeply ( [ $list->info ('selection') ], [], 'deleting a parent clears its selection' );
ok ( ( grep { $_->{text} eq 'root.a' } @{ $list->{_entries} } ),
    'deleting a parent keeps its children' );
ok ( scalar( grep { $_->{text} eq 'root.a' && $_->{parent} eq '' } @{ $list->{_entries} } ),
    'orphaned children are reparented' );

my $events = $mw->TList ( -selectmode => 'extended' );
$events->pack   ( -fill => 'both', -expand => 1 );
$events->insert ( 'end', 'one', 'two', 'three' );
$mw->update;
my $events_list = $events->Subwidget ('listbox');
my @event_rows;
for my $index ( 0 .. 2 ) {
    my @bbox = Tk86::splitList ( $events_list->bbox ($index) );
    if ( @bbox >= 4 && $bbox[3] > 0 ) {
        $event_rows[$index] = int( $bbox[1] + $bbox[3] / 2 );
        next;
    }
    $event_rows[$index] = 10 + $index * 20;
    for my $y ( 0 .. 2000 ) {
        my $row = eval { $events_list->nearest ( 0, $y ) };
        if ( defined($row) && $row == $index ) {
            $event_rows[$index] = $y;
            last;
        }
    }
}
my ( $event_browse, $event_command ) = ( 0, 0 );
$events->configure (
    -browsecmd => sub { $event_browse++ },
    -command   => sub { $event_command++ },
);
$events->Button1 ( 5, $event_rows[0] );
is_deeply ( [ $events->info ('selection') ], [0], 'public TList Button1 selects an entry' );
$events->ShiftButton1 ( 5, $event_rows[1] );
is_deeply (
    [ $events->info ('selection') ],
    [ 0, 1 ],
    'public TList ShiftButton1 extends the range'
);
$events->CtrlButton1 ( 5, $event_rows[2] );
ok ( $events->selection ( 'includes', 2 ), 'public TList CtrlButton1 adds an entry' );
$events->CtrlButton1 ( 5, $event_rows[2] );
ok ( !$events->selection ( 'includes', 2 ), 'public TList CtrlButton1 removes an entry' );
$events->Button1       ( 5, $event_rows[0] );
$events->Button1Motion ( 5, $event_rows[1] );
is ( $events->_index_of_entry ( $events->{_dragsite} ),
    0, 'public TList Button1Motion starts a drag' );
is ( $events->_index_of_entry ( $events->{_dropsite} ),
    1, 'public TList Button1Motion tracks the target' );
$events->ButtonRelease1  ( 5, $event_rows[1] );
$events->ButtonRelease_1 ( 5, $event_rows[1] );
pass ('public TList ButtonRelease1 and ButtonRelease_1 complete');
$events->Double1 ( 5, $event_rows[1] );
cmp_ok ( $event_command, '>=', 1, 'public TList Double1 invokes the command' );
$events->KeyboardBrowse;
$events->KeyboardActivate;
cmp_ok ( $event_browse, '>=', 1, 'TList KeyboardBrowse invokes browsecmd' );
$events->destroy;

my $tall_tlist = $mw->TList ( -height => 2 );
$tall_tlist->pack   ( -fill => 'both', -expand => 1 );
$tall_tlist->insert ( 'end', map { "item$_" } 0 .. 19 );
$mw->update;
my $tall_viewport     = $tall_tlist->Subwidget ('listbox');
my @tlist_scan_before = Tk86::splitList ( $tall_tlist->yview );
$tall_tlist->AutoScan ( 10, $tall_viewport->Height + 20 );
my @tlist_scan_after = Tk86::splitList ( $tall_tlist->yview );
cmp_ok ( $tlist_scan_after[0], '>', $tlist_scan_before[0],
    'TList AutoScan scrolls outside the viewport' );
ok ( $tall_tlist->{_autoscan}, 'TList AutoScan schedules a repeat' );
$tall_tlist->B1_Enter;
ok ( !$tall_tlist->{_autoscan}, 'TList B1_Enter cancels AutoScan' );
$tall_tlist->destroy;

$mw->destroy;
done_testing ();
