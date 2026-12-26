use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub grid_selection {
    my ($grid) = @_;
    my $unit = $grid->{_options}{-selectunit} // 'row';
    return map { 0 + $_ } sort { $a <=> $b } keys %{ $grid->{_selection} }
        if $unit ne 'cell';
    return map { split /,/ } sort keys %{ $grid->{_selection} };
}

sub size_values {
    my ( $grid, $dim, $index ) = @_;
    return [ Tk86::splitList ( scalar $grid->size ( $dim, $index ) ) ];
}

my $mw   = Tk86::MainWindow->new;
my $grid = $mw->TixGrid;
isa_ok ( $grid, 'Tk86::TixGrid' );
isa_ok ( $grid->Subwidget ('canvas'), 'Tk86::Canvas', 'canvas subwidget' );
is     ( $grid->grid, $grid, 'grid returns the widget' );

$grid->set ( 0, 0, -itemtype => 'text', -text => '(0,0)' );
$grid->set ( 1, 0, -itemtype => 'text', -text => '(1,0)' );
$grid->set ( 0, 1, -itemtype => 'text', -text => '(0,1)' );
is ( $grid->get ( 1, 0, '-text' ),       '(1,0)', 'get text' );
is ( $grid->entrycget ( 0, 1, '-text' ), '(0,1)', 'entrycget text' );
my @cell_option_rows = $grid->entryconfigure ( 0, 0 );
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-text' } @cell_option_rows ),
    'entryconfigure returns cell option rows' );
my $cell_text_row = $grid->entryconfigure ( 0, 0, '-text' );
is ( $cell_text_row->[4],           '(0,0)', 'entryconfigure queries one cell option' );
is ( $grid->_axis_count ('column'), 2,       'column size' );
is ( $grid->_axis_count ('row'),    2,       'row size' );

$grid->configure ( -selectunit => 'column' );
$grid->selection ( 'set', 1, 0 );
ok ( $grid->selection ( 'includes', 1, 0 ), 'column selection includes' );
ok ( $grid->selection ( 'includes', 1, 0, 1, 10 ), 'column range selection' );
$grid->selectionClear ( 1, 0 );
ok ( !$grid->selection ( 'includes', 1, 0 ), 'column selection clear' );

$grid->configure ( -selectunit => 'row' );
$grid->selection ( 'set', 0, 1 );
ok ( $grid->selection ( 'includes', 0, 1, 10, 1 ), 'row range selection' );

$grid->configure ( -selectunit => 'cell' );
$grid->selection ( 'set', 0, 0 );
ok ( $grid->selection ( 'includes', 0, 0 ), 'cell selection includes' );
ok ( !$grid->selection ( 'includes', 1, 1 ), 'cell selection excludes other cell' );
my @nearest = $grid->nearest ( 4, 2 );
is_deeply ( \@nearest, [ 0, 0 ], 'nearest finds populated cell' );
my @none = $grid->nearest ( 4, 200 );
is ( scalar(@none), 0, 'nearest empty outside populated cells' );

my @got = grid_selection ($grid);
is ( scalar(@got), 2, 'selection get returns cell coordinates' );
$grid->selectionToggle ( 1, 1 );
ok ( $grid->selection ( 'includes', 1, 1 ), 'selectionToggle adds a cell' );
$grid->selectionToggle ( 1, 1 );
ok ( !$grid->selection ( 'includes', 1, 1 ), 'selectionToggle removes a cell' );
$grid->selectionAdjust ( 0, 0, 1, 0 );
ok ( $grid->selection ( 'includes', 0, 0 ), 'selectionAdjust adds a range' );
ok ( $grid->selection ( 'includes', 1, 0 ), 'selectionAdjust covers the range end' );
$grid->selection ('clear');

$grid->delete ( 'row', 0 );
is ( $grid->_axis_count ('row'), 2, 'delete row keeps remaining row index' );
$grid->delete ('all');
is ( $grid->_axis_count ('column'), 0, 'delete all' );

$grid->pack ( -fill => 'both', -expand => 1 );
$grid->set  ( 2, 1, -text => 'edit me' );
$mw->update;
$grid->editSet ( 2, 1 );
ok        ( $grid->{_editor}, 'editSet starts an editor' );
is_deeply ( [ $grid->edit ('cell') ], [ 2, 1 ], 'edit cell reports coordinates' );
$grid->{_editor}{entry}->delete ( 0, 'end' );
$grid->{_editor}{entry}->insert ( 0, 'changed' );
my @applied = $grid->editApply;
is_deeply ( \@applied, [ 2, 1 ], 'editApply returns the edited cell' );
is        ( $grid->get ( 2, 1, '-text' ), 'changed', 'editApply updates the cell' );
ok        ( !$grid->{_editor}, 'editApply removes the editor' );

my $denied = 0;
$grid->configure ( -editnotifycmd => sub { $denied++; return 0 } );
$grid->editSet   ( 0, 0 );
is ( $denied, 1, 'editnotifycmd runs' );
ok ( !$grid->{_editor}, 'editnotifycmd can deny editing' );

my ( $done_x, $done_y, $done_text );
$grid->configure (
    -editnotifycmd => sub { 1 },
    -editdonecmd   => sub { $done_x = $_[1]; $done_y = $_[2]; $done_text = $_[3] },
);
$grid->edit ( 'set', 2, 1 );
$grid->{_editor}{entry}->delete ( 0, 'end' );
$grid->{_editor}{entry}->insert ( 0, 'done' );
$grid->edit ('apply');
is ( $done_text, 'done', 'editdonecmd receives the text' );
is ( $done_x,    2,      'editdonecmd receives x' );
is ( $done_y,    1,      'editdonecmd receives y' );

$grid->editSet ( 2, 1 );
$grid->{_editor}{entry}->delete ( 0, 'end' );
$grid->{_editor}{entry}->insert ( 0, 'cancelled' );
$grid->editCancel;
is ( $grid->get ( 2, 1, '-text' ), 'done', 'editCancel keeps the old text' );

my $float_grid = $mw->TixGrid ( -editclass => 'FloatEntry' );
$float_grid->pack;
$float_grid->set ( 0, 0, -text => 'float' );
$mw->update;
$float_grid->editSet ( 0, 0 );
isa_ok ( $float_grid->{_editor}{entry},
    'Tk86::FloatEntry', 'editclass selects the FloatEntry editor' );
$float_grid->editCancel;
$float_grid->destroy;

$grid->selection ( 'set', 1, 1 );
my @selection_items =
    Tk86::splitList ( $grid->Subwidget ('canvas')->find ( 'withtag', 'selection' ) );
ok ( scalar @selection_items, 'selection is drawn on the canvas' );
is ( $grid->cget ('-selectbackground'), '#ececec', 'selectbackground option' );

my ( $browse_x, $browse_y );
$grid->configure ( -browsecmd => sub { $browse_x = $_[1]; $browse_y = $_[2] } );
my $canvas = $grid->Subwidget ('canvas');
$grid->delete ('all');
$grid->set    ( 0, 0, -text => 'click' );
$mw->update;
my $click_x = 40 - $canvas->canvasx (0);
my $click_y = 10 - $canvas->canvasy (0);
$grid->_single_click ( $click_x, $click_y );
is ( $browse_x, 0, 'single click reports the column' );
is ( $browse_y, 0, 'single click reports the row' );
ok ( $grid->selection ( 'includes', 0, 0 ), 'single click selects the cell' );

$grid->delete ('all');
$grid->set    ( $_, 0,  -text => "c$_" ) for 0 .. 2;
$grid->set    ( 0,  $_, -text => "r$_" ) for 1 .. 2;
$mw->update;
$canvas->focusForce;
$grid->anchor          ( 'set', 0, 0 );
$grid->selection       ( 'set', 0, 0 );
$canvas->eventGenerate ('<Right>');
is_deeply ( [ $grid->anchor ], [ 1, 0 ], 'Right moves the active cell' );
ok        ( $grid->selection ( 'includes', 1, 0 ), 'Right updates the selection' );
$canvas->eventGenerate ('<Down>');
is_deeply ( [ $grid->anchor ], [ 1, 1 ], 'Down moves the active cell' );
$canvas->eventGenerate ('<Control-End>');
is_deeply ( [ $grid->anchor ], [ 2, 2 ], 'Control-End moves to the last cell' );
$canvas->eventGenerate ('<Control-Home>');
is_deeply ( [ $grid->anchor ], [ 0, 0 ], 'Control-Home moves to the first cell' );
my $keyboard_command = 0;
$grid->configure       ( -command => sub { $keyboard_command++ } );
$canvas->eventGenerate ('<Return>');
is ( $keyboard_command, 1, 'Return invokes the grid command' );
$canvas->eventGenerate ('<space>');
ok ( $grid->selection ( 'includes', 0, 0 ), 'space selects the active cell' );

$grid->configure ( -selectmode => 'extended' );
my $sel_x0 = 40 - $canvas->canvasx (0);
my $sel_y0 = 10 - $canvas->canvasy (0);
my $sel_x1 = 120 - $canvas->canvasx (0);
my $sel_y1 = 30 - $canvas->canvasy (0);
$grid->_button_press ( $sel_x0, $sel_y0, 0 );
is_deeply ( [ grid_selection ($grid) ], [ 0, 0 ], 'plain click selects a single cell' );
$grid->_button_press ( $sel_x1, $sel_y1, 1 );
is_deeply (
    [ grid_selection ($grid) ],
    [ 0, 0, 0, 1, 1, 0, 1, 1 ],
    'Shift-click extends the cell range'
);
$grid->_button_press ( $sel_x0, $sel_y1, 4 );
ok ( !$grid->selection ( 'includes', 0, 1 ), 'Control-click toggles a cell out of the selection' );
ok ( $grid->selection ( 'includes', 1, 1 ), 'Control-click keeps other selected cells' );
$grid->selection       ('clear');
$grid->_move_active_to ( 0, 0 );
$canvas->eventGenerate ('<Shift-Right>');
is_deeply (
    [ grid_selection ($grid) ],
    [ 0, 0, 1, 0 ],
    'Shift-Right extends the cell range horizontally'
);
$canvas->eventGenerate ('<Shift-Down>');
is_deeply (
    [ grid_selection ($grid) ],
    [ 0, 0, 0, 1, 1, 0, 1, 1 ],
    'Shift-Down extends the cell range vertically'
);
$grid->configure ( -selectmode => 'single' );
$grid->selection ('clear');

$grid->delete  ('all');
$grid->set     ( 0, 0, -text => 'a' );
$grid->set     ( 1, 0, -text => 'b' );
$grid->editSet ( 0, 0 );
$grid->{_editor}{entry}->delete ( 0, 'end' );
$grid->{_editor}{entry}->insert ( 0, 'A' );
my @next_cell = $grid->_edit_next (1);
is_deeply ( \@next_cell, [ 1, 0 ], 'Tab moves the editor to the next column' );
is ( $grid->get ( 0, 0, '-text' ), 'A', 'Tab applies the previous cell' );
is ( $grid->{_editor}{entry}->get, 'b', 'next cell starts with its text' );
$grid->{_editor}{entry}->delete ( 0, 'end' );
$grid->{_editor}{entry}->insert ( 0, 'B' );
my @prev_cell = $grid->_edit_next (-1);
is_deeply ( \@prev_cell, [ 0, 0 ], 'Shift-Tab moves the editor back' );
is        ( $grid->get ( 1, 0, '-text' ), 'B', 'Shift-Tab applies the next cell' );
ok        ( length( Tk86::invoke ( 'bind', $grid->{_editor}{entry}->PathName, '<Tab>' ) ),
    'Tab is bound on the cell editor' );
$grid->editCancel;

$grid->delete   ('all');
$grid->set      ( 0, 0, -text => 'source' );
$grid->set      ( 1, 1, -text => 'target' );
$grid->dragsite ( 'set', 0, 0 );
is_deeply ( [ $grid->dragsite ('get') ], [ 0, 0 ], 'dragsite set and get' );
$grid->dropsite ( 'set', 1, 1 );
is_deeply ( [ $grid->dropsite ('get') ], [ 1, 1 ], 'dropsite set and get' );
$grid->dragsite ('clear');
is_deeply ( [ $grid->dragsite ('get') ], [ -1, -1 ], 'dragsite clear' );

my @drag_args;
my @drop_args;
my $drag_events = 0;
my $drop_events = 0;
$grid->configure (
    -dragcmd => sub { @drag_args = @_ },
    -dropcmd => sub { @drop_args = @_ },
);
$canvas->bind ( '<<TixGridDrag>>', sub { $drag_events++ } );
$canvas->bind ( '<<TixGridDrop>>', sub { $drop_events++ } );
$mw->update;

my $source_x = 40 - $canvas->canvasx (0);
my $source_y = 10 - $canvas->canvasy (0);
my $target_x = 120 - $canvas->canvasx (0);
my $target_y = 30 - $canvas->canvasy (0);
$canvas->eventGenerate ( '<ButtonPress-1>', -x => $source_x, -y => $source_y );
$mw->update;
$canvas->eventGenerate ( '<B1-Motion>', -x => $target_x, -y => $target_y, -state => 256 );
$mw->update;
$canvas->eventGenerate ( '<ButtonRelease-1>', -x => $target_x, -y => $target_y, -state => 256 );
$mw->update;
is_deeply ( [ $grid->dragsite ('get') ], [ 0, 0 ], 'drag start sets dragsite' );
is_deeply ( [ $grid->dropsite ('get') ], [ 1, 1 ], 'drag release sets dropsite' );
is_deeply ( \@drag_args, [ $grid, 0, 0, 1, 1 ], 'dragcmd receives source and target cells' );
is_deeply ( \@drop_args, [ $grid, 0, 0, 1, 1 ], 'dropcmd receives source and target cells' );
is        ( $drag_events, 1, 'drag virtual event fires while dragging' );
is        ( $drop_events, 1, 'drop virtual event fires on release' );
my @drag_feedback =
    Tk86::splitList ( $grid->Subwidget ('canvas')->find ( 'withtag', 'dragfeedback' ) );
is ( scalar(@drag_feedback), 0, 'drag feedback is removed after the drop' );

my ( $command_x, $command_y );
$grid->configure     ( -command => sub { $command_x = $_[1]; $command_y = $_[2] } );
$grid->_double_click ( $source_x, $source_y );
is ( $command_x, 0, 'double click command receives x' );
is ( $command_y, 0, 'double click command receives y' );
$grid->editCancel;

$grid->delete ('all');
my $photo = $mw->Photo ( -width => 4, -height => 4 );
$grid->set ( 0, 0, -image => $photo );
$grid->set ( 1, 1, -text  => 'target' );
$mw->update;
my @image_drag;
my @image_drop;
$grid->configure (
    -dragcmd => sub { @image_drag = @_ },
    -dropcmd => sub { @image_drop = @_ },
);
my $image_source_x = 40 - $canvas->canvasx (0);
my $image_source_y = 10 - $canvas->canvasy (0);
my $image_target_x = 120 - $canvas->canvasx (0);
my $image_target_y = 30 - $canvas->canvasy (0);
$grid->_button_press ( $image_source_x, $image_source_y );
$grid->_drag_motion  ( $image_target_x, $image_target_y );
$grid->_drag_release ( $image_target_x, $image_target_y );
$mw->update;
is_deeply ( \@image_drag, [ $grid, 0, 0, 1, 1 ], 'image cell drag reports source and target' );
is_deeply ( \@image_drop, [ $grid, 0, 0, 1, 1 ], 'image cell drop reports source and target' );
is        ( $grid->get ( 0, 0, '-image' ), $photo, 'image cell survives drag and drop' );
is        ( $grid->get ( 1, 1, '-text' ), 'target', 'drop target keeps its text' );

my $row_grid = $mw->TixGrid ( -selectunit => 'row' );
$row_grid->set ( 0, 0, -text => 'r0' );
$row_grid->set ( 1, 0, -text => 'r1' );
$row_grid->set ( 0, 1, -text => 's0' );
$row_grid->set ( 1, 1, -text => 's1' );
$row_grid->selectionSet ( 0, 0, 0, 1 );
is_deeply ( [ grid_selection ($row_grid) ], [ 0, 1 ], 'row selection stores row keys' );
is        ( $row_grid->selectionIncludes ( 0, 0 ), 1, 'row selection includes first row' );
is        ( $row_grid->selectionIncludes ( 1, 1 ), 1, 'row selection includes second row' );
$row_grid->selectionClear ( 0, 0 );
is ( $row_grid->selectionIncludes ( 0, 0 ), 0, 'row selection clear removes one row' );
is ( $row_grid->selectionIncludes ( 1, 1 ), 1, 'row selection clear keeps other rows' );

my $column_grid = $mw->TixGrid ( -selectunit => 'column' );
$column_grid->set ( 0, 0, -text => 'c0' );
$column_grid->set ( 0, 1, -text => 'c1' );
$column_grid->set ( 1, 0, -text => 'd0' );
$column_grid->set ( 1, 1, -text => 'd1' );
$column_grid->selectionSet ( 0, 0, 1, 0 );
is_deeply ( [ grid_selection ($column_grid) ], [ 0, 1 ], 'column selection stores column keys' );
is        ( $column_grid->selectionIncludes ( 0, 0 ), 1, 'column selection includes first column' );
is ( $column_grid->selectionIncludes ( 1, 1 ), 1, 'column selection includes second column' );
$column_grid->selectionClear ( 1, 0 );
is ( $column_grid->selectionIncludes ( 0, 0 ), 1, 'column selection clear keeps other columns' );
is ( $column_grid->selectionIncludes ( 1, 1 ), 0, 'column selection clear removes one column' );

my $meta = $mw->TixGrid;
$meta->set ( 0, 0, -text => 'zero' );
$meta->set ( 1, 1, -text => 'one' );
$meta->set ( 2, 0, -text => 'two' );
$mw->update;
is_deeply ( [ $meta->index ( 0, 1 ) ], [ 0, 1 ], 'index returns coordinates' );
is_deeply ( [ $meta->index ( 'max', 'max' ) ], [ 2, 1 ], 'index resolves max' );
is_deeply ( [ $meta->index ( 'end', 'end' ) ], [ 3, 2 ], 'index resolves end' );
is_deeply ( [ $meta->index ( -5, -2 ) ], [ 0, 0 ], 'index clamps negative values' );
is        ( $meta->info ( 'exists', 0, 0 ), 1, 'info exists reports a cell' );
is        ( $meta->info ( 'exists', 1, 0 ), 0, 'info exists rejects an empty cell' );
is_deeply (
    [ $meta->info ( 'bbox', 1, 1 ) ],
    [ 80, 20, 80, 20 ],
    'info bbox reports the cell rectangle'
);
is_deeply ( [ $meta->info ( 'bbox', 1, 0 ) ], [], 'info bbox is empty for an empty cell' );
$meta->anchor ( 'set', 2, 1 );
is_deeply ( [ $meta->anchorGet ], [ 2, 1 ], 'anchorGet reports the anchor cell' );
my @xview = $meta->xview;
my @yview = $meta->yview;
is ( scalar(@xview), 2, 'xview delegates to the canvas' );
is ( scalar(@yview), 2, 'yview delegates to the canvas' );
my @geometry = $meta->geometryinfo;
is     ( scalar(@geometry), 4, 'geometryinfo returns four scroll fractions' );
cmp_ok ( $geometry[0], '>=', 0, 'geometryinfo x first fraction' );
cmp_ok ( $geometry[1], '<=', 1, 'geometryinfo x last fraction' );
cmp_ok ( $geometry[2], '>=', 0, 'geometryinfo y first fraction' );
cmp_ok ( $geometry[3], '<=', 1, 'geometryinfo y last fraction' );
my @viewport_geometry = $meta->geometryinfo ( 80, 20 );
is ( scalar(@viewport_geometry), 4, 'geometryinfo accepts a viewport size' );
cmp_ok ( abs( $viewport_geometry[1] - 80 / 240 ),
    '<', 0.01, 'geometryinfo x last fraction uses the requested width' );
cmp_ok ( abs( $viewport_geometry[3] - 20 / 40 ),
    '<', 0.01, 'geometryinfo y last fraction uses the requested height' );
my $bad_geometryinfo = eval { $meta->geometryinfo ('wide'); 1 };
ok   ( !$bad_geometryinfo, 'geometryinfo rejects an invalid size' );
like ( $@, qr/geometryinfo requires width and height/, 'geometryinfo size error' );

my $mover = $mw->TixGrid;
$mover->set  ( 0, $_, -text => "r$_" ) for 0 .. 3;
$mover->move ( 'row', 1, 2, 1 );
is ( $mover->get ( 0, 0, '-text' ), 'r0', 'range move keeps rows above the range' );
is ( $mover->get ( 0, 1, '-text' ), undef, 'range move leaves the vacated row empty' );
is ( $mover->get ( 0, 2, '-text' ), 'r1', 'range move shifts the first row' );
is ( $mover->get ( 0, 3, '-text' ), 'r2', 'range move shifts the second row' );
$mover->move ( 'row', 2, 3, -1 );
is ( $mover->get ( 0, 1, '-text' ), 'r1', 'negative range move shifts rows back' );
is ( $mover->get ( 0, 2, '-text' ), 'r2', 'negative range move keeps row order' );

my $sized = $mw->TixGrid ( -selectunit => 'cell' );
$sized->pack;
$sized->set ( 0, 0, -text => 'w0' );
$sized->set ( 1, 0, -text => 'w1' );
$sized->set ( 0, 1, -text => 'h1' );
$mw->update;
is_deeply (
    size_values ( $sized, 'column', 0 ),
    [ '-size', 'default', '-pad0', 2, '-pad1', 2 ],
    'size reports the default column settings'
);
$sized->size ( 'column', 0, -size => 120, -pad0 => 3, -pad1 => 5 );
is_deeply (
    size_values ( $sized, 'column', 0 ),
    [ '-size', 120, '-pad0', 3, '-pad1', 5 ],
    'size stores column settings'
);
is_deeply (
    [ $sized->info ( 'bbox', 0, 0 ) ],
    [ 0, 0, 128, 20 ],
    'column size changes the cell bbox'
);
is_deeply ( [ $sized->nearest ( 127, 10 ) ], [ 0, 0 ], 'nearest uses the configured column width' );
is_deeply ( [ $sized->nearest ( 129, 10 ) ], [ 1, 0 ], 'nearest crosses into the next column' );
$sized->size ( 'row', 0, -size => 60, -pad0 => 0, -pad1 => 0 );
is_deeply ( [ $sized->info ( 'bbox', 0, 0 ) ],
    [ 0, 0, 128, 60 ], 'row size changes the cell bbox' );
is_deeply ( [ $sized->nearest ( 10, 61 ) ], [ 0, 1 ], 'nearest uses the configured row height' );
$sized->size ( 'column', 3, -size => 100 );
is ( $sized->_axis_count ('column'), 4, 'explicit size extends the column count' );
$sized->size ( 'column', 1, -size => 'auto' );
is ( size_values ( $sized, 'column', 1 )->[1], 'auto', 'size accepts auto' );
$sized->size ( 'column', 1, -size => '5chars' );
is ( size_values ( $sized, 'column', 1 )->[1], '5chars', 'size accepts character widths' );
$sized->size ( 'column', 'default', -size => 90 );
is ( size_values ( $sized, 'column', 2 )->[1], 90, 'default size applies to unset columns' );

$sized->selection ( 'set', 0, 0 );
$mw->update;
my $sized_canvas     = $sized->Subwidget ('canvas');
my @selection_items  = Tk86::splitList ( $sized_canvas->find ( 'withtag', 'selection' ) );
my @selection_coords = Tk86::splitList ( $sized_canvas->coords ( $selection_items[0] ) );
is_deeply (
    [ map { 0 + $_ } @selection_coords ],
    [ 0, 0, 128, 60 ],
    'selection drawing uses the configured cell size'
);

my $bad_size_option = eval { $sized->size ( 'column', 0, -bogus => 1 ); 1 };
ok   ( !$bad_size_option, 'unknown size option is rejected' );
like ( $@, qr/unknown TixGrid size option/, 'unknown size option reports an error' );
my $bad_size_value = eval { $sized->size ( 'column', 0, -size => 'nonsense' ); 1 };
ok   ( !$bad_size_value, 'invalid size value is rejected' );
like ( $@, qr/invalid TixGrid size value/, 'invalid size value reports an error' );
my $bad_size_index = eval { $sized->size ( 'column', -1 ); 1 };
ok   ( !$bad_size_index, 'negative size index is rejected' );
like ( $@, qr/non-negative integer/, 'negative size index reports an error' );

my $fmt = $mw->TixGrid ( -leftmargin => 0, -topmargin => 0, -selectunit => 'cell' );
$fmt->pack;
$fmt->set ( 0, 0, -text => 'f0' );
$fmt->set ( 1, 0, -text => 'f1' );
$fmt->set ( 0, 1, -text => 'f2' );
$fmt->set ( 1, 1, -text => 'f3' );
$mw->update;
my @format_calls;
$fmt->configure (
    -formatcmd => sub {
        my ( $widget, $type, $x1, $y1, $x2, $y2 ) = @_;
        push @format_calls, [ $type, $x1, $y1, $x2, $y2 ];
        $widget->formatGrid (
            0, 0, 1, 0,
            -background       => '#ff0000',
            -selectbackground => '#0000ff',
            -filled           => 1,
            -bordercolor      => '#00ff00',
            -borderwidth      => 1,
        );
        $widget->formatBorder ( 0, 1, 1, 1, -background => '#abcdef', -borderwidth => 2 );
        return;
    }
);
$mw->update;
ok        ( scalar(@format_calls), '-formatcmd is called during drawing' );
is_deeply ( $format_calls[0], [ 'main', 0, 0, 1, 1 ], '-formatcmd receives the main region' );
is        ( ref( $fmt->cget ('-formatcmd') ), 'CODE', '-formatcmd is exposed' );
my $fmt_canvas = $fmt->Subwidget ('canvas');
my @format_bg  = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'formatbg' ) );
is ( scalar(@format_bg), 2, 'format grid fills the requested cells' );
my %format_fill = map { ( $fmt_canvas->itemcget ( $_, '-fill' ) => 1 ) } @format_bg;
ok ( $format_fill{'#ff0000'}, 'format grid uses the background color' );
my @format_lines = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'formatline' ) );
is ( scalar(@format_lines), 5, 'format grid and border draw lines' );
my @format_rects = grep { $fmt_canvas->type ($_) eq 'rectangle' } @format_lines;
is ( scalar(@format_rects), 1, 'format border draws one outline' );
is ( $fmt_canvas->itemcget ( $format_rects[0], '-outline' ),
    '#abcdef', 'format border uses the background as its outline' );
cmp_ok ( $fmt_canvas->itemcget ( $format_rects[0], '-width' ),
    '==', 2, 'format border uses the requested width' );
$fmt->selection ( 'set', 1, 0 );
$mw->update;
my @selected_bg   = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'formatbg' ) );
my %selected_fill = map { ( $fmt_canvas->itemcget ( $_, '-fill' ) => 1 ) } @selected_bg;
ok ( $selected_fill{'#0000ff'}, 'format grid uses selectbackground for selected cells' );

$fmt->configure (
    -formatcmd => sub {
        my ($widget) = @_;
        $widget->formatGrid (
            0, 0, 0, 0,
            -bg          => '#111111',
            -filled      => 1,
            -bd          => 3,
            -bordercolor => '#222222',
        );
        return;
    }
);
$mw->update;
my @alias_bg = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'formatbg' ) );
is ( $fmt_canvas->itemcget ( $alias_bg[0], '-fill' ), '#111111', 'format -bg aliases -background' );
my @alias_lines = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'formatline' ) );
cmp_ok ( $fmt_canvas->itemcget ( $alias_lines[0], '-width' ),
    '==', 3, 'format -bd aliases -borderwidth' );
is ( $fmt_canvas->itemcget ( $alias_lines[0], '-fill' ),
    '#222222', 'format grid uses -bordercolor' );

$fmt->configure (
    -formatcmd => sub {
        my ($widget) = @_;
        $widget->formatBorder (
            0, 0, 0, 0,
            -background  => '#808080',
            -borderwidth => 1,
            -relief      => 'raised',
        );
        return;
    }
);
$mw->update;
my @relief_lines = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'formatline' ) );
is ( scalar(@relief_lines),                  4,      'format border relief draws four edges' );
is ( $fmt_canvas->type ( $relief_lines[0] ), 'line', 'format border relief uses lines' );

$fmt->configure ( -formatcmd => undef );
$mw->update;
my $outside_format = eval { $fmt->format ( 'grid', 0, 0, 0, 0 ); 1 };
ok   ( !$outside_format, 'format is restricted to the -formatcmd handler' );
like ( $@, qr/-formatcmd handler/, 'format restriction reports an error' );
my $bad_format_type = eval {
    local $fmt->{_in_formatcmd} = 1;
    $fmt->format ( 'cell', 0, 0, 0, 0 );
    1;
};
ok   ( !$bad_format_type, 'unknown format type is rejected' );
like ( $@, qr/type must be grid or border/, 'unknown format type reports an error' );
my $bad_format_option = eval {
    local $fmt->{_in_formatcmd} = 1;
    $fmt->format ( 'grid', 0, 0, 0, 0, -bogus => 1 );
    1;
};
ok   ( !$bad_format_option, 'unknown format option is rejected' );
like ( $@, qr/unknown TixGrid format option/, 'unknown format option reports an error' );
my $bad_format_args = eval {
    local $fmt->{_in_formatcmd} = 1;
    $fmt->format ( 'grid', 0, 0, 0, 0, -background => '#ffffff', -filled );
    1;
};
ok   ( !$bad_format_args, 'odd format options are rejected' );
like ( $@, qr/option pairs/, 'odd format options report an error' );

my $legacy_format = eval { $fmt->format ( 'grid', -color => '#ff00ff' ); 1 };
ok   ( !$legacy_format, 'direct format outside -formatcmd is rejected' );
like ( $@, qr/-formatcmd handler/, 'direct format error names the handler' );
$fmt->configure ( -gridded => 1, -bordercolor => '#ff00ff' );
$mw->update;
my @format_grid_lines = Tk86::splitList ( $fmt_canvas->find ( 'withtag', 'grid' ) );
is ( $fmt_canvas->itemcget ( $format_grid_lines[0], '-fill' ),
    '#ff00ff', 'bordercolor controls grid lines' );

my $margins = $mw->TixGrid ( -leftmargin => 1, -topmargin => 1 );
$margins->pack;
$margins->set ( $_, $_, -text => "m$_" ) for 0 .. 2;
$mw->update;
is ( $margins->cget ('-leftmargin'), 1, 'left margin option' );
is ( $margins->cget ('-topmargin'),  1, 'top margin option' );
my @margin_calls;
$margins->configure (
    -formatcmd => sub {
        my ( $widget, $type, $x1, $y1, $x2, $y2 ) = @_;
        push @margin_calls, [ $type, $x1, $y1, $x2, $y2 ];
        $widget->formatGrid (
            $x1, $y1, $x2, $y2,
            -background  => '#ff0000',
            -filled      => 1,
            -borderwidth => 0
        ) if $type eq 's_margin';
        $widget->formatGrid (
            $x1, $y1, $x2, $y2,
            -background  => '#00ff00',
            -filled      => 1,
            -borderwidth => 0
        ) if $type eq 'main';
        return;
    }
);
$mw->update;
is_deeply (
    \@margin_calls,
    [
        [ 'x_margin', 1, 0, 2, 0 ],
        [ 'y_margin', 0, 1, 0, 2 ],
        [ 's_margin', 0, 0, 0, 0 ],
        [ 'main',     1, 1, 2, 2 ],
    ],
    'formatcmd receives margin regions in order'
);
my $margin_canvas = $margins->Subwidget ('canvas');
my @margin_bg     = Tk86::splitList ( $margin_canvas->find ( 'withtag', 'formatbg' ) );
my %margin_fill;
$margin_fill{ $margin_canvas->itemcget ( $_, '-fill' ) }++ for @margin_bg;
is ( $margin_fill{'#ff0000'} // 0, 1, 's_margin formats the corner cell' );
is ( $margin_fill{'#00ff00'} // 0, 4, 'main excludes the margin cells' );
my @margin_lines = Tk86::splitList ( $margin_canvas->find ( 'withtag', 'margin' ) );
is ( scalar(@margin_lines), 2, 'margin boundary lines are drawn' );

my $left_margin_only = $mw->TixGrid ( -leftmargin => 1, -topmargin => 0 );
$left_margin_only->set ( 0, 0, -text => 'l0' );
$left_margin_only->set ( 1, 1, -text => 'l1' );
my @left_calls;
$left_margin_only->configure (
    -formatcmd => sub {
        my ( $widget, $type, $x1, $y1, $x2, $y2 ) = @_;
        push @left_calls, [ $type, $x1, $y1, $x2, $y2 ];
        return;
    }
);
$left_margin_only->update;
is_deeply (
    \@left_calls,
    [ [ 'y_margin', 0, 0, 0, 1 ], [ 'main', 1, 0, 1, 1 ] ],
    'left margin calls y_margin and main only'
);

my $top_margin_only = $mw->TixGrid ( -leftmargin => 0, -topmargin => 1 );
$top_margin_only->set ( 0, 0, -text => 't0' );
$top_margin_only->set ( 1, 1, -text => 't1' );
my @top_calls;
$top_margin_only->configure (
    -formatcmd => sub {
        my ( $widget, $type, $x1, $y1, $x2, $y2 ) = @_;
        push @top_calls, [ $type, $x1, $y1, $x2, $y2 ];
        return;
    }
);
$top_margin_only->update;
is_deeply (
    \@top_calls,
    [ [ 'x_margin', 0, 0, 1, 0 ], [ 'main', 0, 1, 1, 1 ] ],
    'top margin calls x_margin and main only'
);

my $frozen = $mw->TixGrid (
    -leftmargin => 1,
    -topmargin  => 1,
    -selectunit => 'cell',
    -width      => 300,
    -height     => 150
);
$frozen->pack;
$frozen->set ( $_, $_, -text => "z$_" ) for 0 .. 19;
$mw->update;
my $frozen_main = $frozen->Subwidget ('canvas');
my $frozen_left = $frozen->{_left_margin_canvas};
my $frozen_top  = $frozen->{_top_margin_canvas};
is ( $frozen_left->manager, 'place', 'left margin overlay is placed' );
is ( $frozen_top->manager,  'place', 'top margin overlay is placed' );
is ( $frozen_left->Width,   80,      'left margin overlay width' );
is ( $frozen_top->Height,   20,      'top margin overlay height' );
ok ( scalar( Tk86::splitList ( $frozen_left->find ('all') ) ), 'left margin overlay has items' );
ok ( scalar( Tk86::splitList ( $frozen_top->find ('all') ) ),  'top margin overlay has items' );
$frozen->xview ( 'moveto', 0.5 );
$frozen->yview ( 'moveto', 0.5 );
$mw->update;
my @frozen_main_x = Tk86::splitList ( $frozen_main->xview );
my @frozen_main_y = Tk86::splitList ( $frozen_main->yview );
my @frozen_left_x = Tk86::splitList ( $frozen_left->xview );
my @frozen_top_y  = Tk86::splitList ( $frozen_top->yview );
cmp_ok ( $frozen_main_x[0], '>',  0, 'main canvas scrolls horizontally' );
cmp_ok ( $frozen_main_y[0], '>',  0, 'main canvas scrolls vertically' );
cmp_ok ( $frozen_left_x[0], '==', 0, 'left margin does not scroll horizontally' );
cmp_ok ( $frozen_top_y[0],  '==', 0, 'top margin does not scroll vertically' );
cmp_ok (
    $frozen_left->canvasy (0),
    '==',
    $frozen_main->canvasy (0),
    'left margin aligns vertically with the main canvas'
);
cmp_ok (
    $frozen_top->canvasx (0),
    '==',
    $frozen_main->canvasx (0),
    'top margin aligns horizontally with the main canvas'
);

$frozen_left->eventGenerate ( '<Button-1>', -x => 10, -y => 10 );
$mw->update;
my @left_selection = grid_selection ($frozen);
is ( $left_selection[0], 0, 'left margin click selects the margin column' );
$frozen_top->eventGenerate ( '<Button-1>', -x => 100, -y => 5 );
$mw->update;
my @top_selection = grid_selection ($frozen);
is ( $top_selection[1], 0, 'top margin click selects the margin row' );

$frozen->editSet ( 0, 2 );
is ( $frozen->{_editor}{canvas}->PathName,
    $frozen_left->PathName, 'left margin editor uses the overlay canvas' );
$frozen->editCancel;
$frozen->editSet ( 2, 0 );
is ( $frozen->{_editor}{canvas}->PathName,
    $frozen_top->PathName, 'top margin editor uses the overlay canvas' );
$frozen->editCancel;

my $no_margin = $mw->TixGrid ( -leftmargin => 0, -topmargin => 0 );
$no_margin->pack;
$no_margin->set ( 0, 0, -text => 'plain' );
$mw->update;
is ( $no_margin->{_left_margin_canvas}->manager, '', 'left overlay is hidden without margins' );
is ( $no_margin->{_top_margin_canvas}->manager,  '', 'top overlay is hidden without margins' );

my $sort_grid = $mw->TixGrid;
$sort_grid->pack;
my @sort_rows = ( [ 'c', '3' ], [ 'a', '1' ], [ 'b', '2' ] );
for my $row ( 0 .. 2 ) {
    $sort_grid->set ( 0, $row, -text => $sort_rows[$row][0] );
    $sort_grid->set ( 1, $row, -text => $sort_rows[$row][1] );
}
$sort_grid->sort ( 'rows', 0, 2, -key => 1, -type => 'ascii' );
is ( $sort_grid->get ( 0, 0 ), 'a', 'row sort orders the first row' );
is ( $sort_grid->get ( 1, 0 ), '1', 'row sort moves the key column' );
is ( $sort_grid->get ( 0, 2 ), 'c', 'row sort orders the last row' );
$sort_grid->sort ( 'rows', 0, 2, -key => 1, -type => 'integer', -order => 'decreasing' );
is ( $sort_grid->get ( 0, 0 ), 'c', 'integer row sort uses decreasing order' );
is ( $sort_grid->get ( 0, 2 ), 'a', 'integer row sort reverses the range' );
$sort_grid->sort ( 'rows', 0, 2, -key => 'max', -type => 'ascii' );
is ( $sort_grid->get ( 0, 0 ), 'a', 'sort key resolves max' );

my $command_grid = $mw->TixGrid;
$command_grid->pack;
for my $row ( 0 .. 2 ) {
    $command_grid->set ( 0, $row, -text => $sort_rows[$row][0] );
    $command_grid->set ( 1, $row, -text => $sort_rows[$row][1] );
}
$command_grid->sort (
    'rows', 0, 2,
    -key     => 1,
    -command => sub {
        my ( $grid, $a, $b ) = @_;
        return $b cmp $a;
    }
);
is ( $command_grid->get ( 0, 0 ), 'c', 'sort command can reverse the order' );

my $margin_sort = $mw->TixGrid ( -leftmargin => 1 );
$margin_sort->pack;
$margin_sort->set  ( 0, 0, -text => 'k' );
$margin_sort->set  ( 1, 0, -text => 'b' );
$margin_sort->set  ( 0, 1, -text => 'k' );
$margin_sort->set  ( 1, 1, -text => 'a' );
$margin_sort->sort ( 'rows', 0, 1 );
is ( $margin_sort->get ( 1, 0 ), 'a', 'row sort defaults to the first scrollable column' );

my $column_sort = $mw->TixGrid;
$column_sort->pack;
$column_sort->set  ( 0, 0, -text => 'c0' );
$column_sort->set  ( 1, 0, -text => 'c1' );
$column_sort->set  ( 0, 1, -text => 'z' );
$column_sort->set  ( 1, 1, -text => 'a' );
$column_sort->sort ( 'column', 0, 1, -key => 1 );
is ( $column_sort->get ( 0, 0 ), 'c1', 'column sort moves whole columns' );
is ( $column_sort->get ( 1, 0 ), 'c0', 'column sort keeps column contents together' );
is ( $column_sort->get ( 0, 1 ), 'a', 'column sort orders by the key row' );

my $size_sort = $mw->TixGrid;
$size_sort->pack;
$size_sort->set  ( 0, 0, -text => 's0' );
$size_sort->set  ( 1, 0, -text => 's1' );
$size_sort->set  ( 0, 1, -text => 'z' );
$size_sort->set  ( 1, 1, -text => 'a' );
$size_sort->size ( 'column', 0, -size => 100 );
$size_sort->size ( 'column', 1, -size => 50 );
$size_sort->sort ( 'column', 0, 1, -key => 1 );
is ( size_values ( $size_sort, 'column', 0 )->[1], 50, 'column sort moves the first size setting' );
is ( size_values ( $size_sort, 'column', 1 )->[1],
    100, 'column sort moves the second size setting' );

my $bad_sort_type = eval { $sort_grid->sort ( 'rows', 0, 2, -type => 'broken' ); 1 };
ok   ( !$bad_sort_type, 'invalid sort type is rejected' );
like ( $@, qr/sort type must be/, 'invalid sort type reports an error' );
my $bad_sort_order = eval { $sort_grid->sort ( 'rows', 0, 2, -order => 'broken' ); 1 };
ok   ( !$bad_sort_order, 'invalid sort order is rejected' );
like ( $@, qr/sort order must be/, 'invalid sort order reports an error' );
my $bad_sort_option = eval { $sort_grid->sort ( 'rows', 0, 2, -bogus => 1 ); 1 };
ok   ( !$bad_sort_option, 'unknown sort option is rejected' );
like ( $@, qr/unknown TixGrid sort option/, 'unknown sort option reports an error' );
my $bad_sort_args = eval { $sort_grid->sort ( 'rows', 0, 2, -key => 1, -type ); 1 };
ok   ( !$bad_sort_args, 'odd sort options are rejected' );
like ( $@, qr/option pairs/, 'odd sort options report an error' );
my $bad_sort_dimension = eval { $sort_grid->sort ( 'diagonal', 0, 2 ); 1 };
ok   ( !$bad_sort_dimension, 'invalid sort dimension is rejected' );
like ( $@, qr/sort dimension must be/, 'invalid sort dimension reports an error' );

my $export_tl = $mw->Toplevel;
$export_tl->overrideredirect (1);
$export_tl->geometry         ('320x140+50+50');
my $export_grid = $export_tl->TixGrid (
    -leftmargin => 1,
    -topmargin  => 0,
    -xdndexport => 1,
);
$export_grid->pack;
$export_grid->set ( 0, 0, -text => 'margin payload' );
$export_tl->update;
my $sink_tl = $mw->Toplevel;
$sink_tl->overrideredirect (1);
$sink_tl->geometry         ('200x80+700+200');
my $sink = $sink_tl->Frame ( -width => 160, -height => 60 );
$sink->pack;
$sink_tl->update;
my $exported;
Tk86::xdnd_register ( $sink->PathName, sub { $exported = $_[0] } );
my $export_margin = $export_grid->{_left_margin_canvas};
$export_margin->eventGenerate ( '<Button-1>', -x => 10, -y => 10 );
my $export_x = $sink->rootx + 10 - $export_margin->rootx;
my $export_y = $sink->rooty + 10 - $export_margin->rooty;
$export_margin->eventGenerate ( '<B1-Motion>', -x => $export_x, -y => $export_y, -state => 256 );
ok ( $export_grid->{_xdnd_active}, 'margin drag starts an XDND export' );
$export_margin->eventGenerate (
    '<ButtonRelease-1>',
    -x     => $export_x,
    -y     => $export_y,
    -state => 256
);

for ( 1 .. 200 ) {
    last if defined $exported;
    Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
    select undef, undef, undef, 0.005;
}
is ( $exported, 'margin payload', 'margin XDND export uses the correct root coordinates' );

my $colors = $mw->TixGrid ( -selectforeground => '#0000ff' );
$colors->pack;
$colors->set (
    0, 0,
    -text       => 'styled',
    -background => '#ff0000',
    -foreground => '#00ff00',
);
$mw->update;
my $colors_canvas = $colors->Subwidget ('canvas');
my @cell_bg       = Tk86::splitList ( $colors_canvas->find ( 'withtag', 'cellbackground' ) );
is ( scalar(@cell_bg), 1, 'cell background rectangle is drawn' );
is ( $colors_canvas->itemcget ( $cell_bg[0], '-fill' ),
    '#ff0000', 'cell background uses -background' );
my ($cell_text_id) = grep {
           $colors_canvas->type ($_) eq 'text'
        && $colors_canvas->itemcget ( $_, '-text' ) eq 'styled'
} Tk86::splitList ( $colors_canvas->find ('all') );
is ( $colors_canvas->itemcget ( $cell_text_id, '-fill' ), '#00ff00', 'cell text uses -foreground' );
$colors->selection ( 'set', 0, 0 );
$mw->update;
my ($selected_text_id) = grep {
           $colors_canvas->type ($_) eq 'text'
        && $colors_canvas->itemcget ( $_, '-text' ) eq 'styled'
} Tk86::splitList ( $colors_canvas->find ('all') );
is ( $colors_canvas->itemcget ( $selected_text_id, '-fill' ),
    '#0000ff', 'selected cell text uses -selectforeground' );

my $select_background_grid = $mw->TixGrid ( -selectbackground => '#102030' );
$select_background_grid->pack;
$select_background_grid->set       ( 0, 0, -text => 'selected' );
$select_background_grid->selection ( 'set', 0, 0 );
$mw->update;
my $select_canvas   = $select_background_grid->Subwidget ('canvas');
my @selection_items = Tk86::splitList ( $select_canvas->find ( 'withtag', 'selection' ) );
is ( scalar(@selection_items), 1, 'selected cell rectangle is drawn' );
is ( $select_canvas->itemcget ( $selection_items[0], '-fill' ),
    '#102030', 'selection rectangle uses -selectbackground' );

my $background_grid = $mw->TixGrid ( -background => '#abcdef' );
$background_grid->pack;
$mw->update;
my $background_canvas = $background_grid->Subwidget ('canvas');
is ( $background_canvas->cget ('-background'), '#abcdef', 'grid background applies to the canvas' );
is ( $background_grid->{_left_margin_canvas}->cget ('-background'),
    '#abcdef', 'grid background applies to the left margin canvas' );
is ( $background_grid->{_top_margin_canvas}->cget ('-background'),
    '#abcdef', 'grid background applies to the top margin canvas' );
$background_grid->configure ( -background => '#fedcba' );
$mw->update;
is ( $background_canvas->cget ('-background'), '#fedcba', 'grid background can be reconfigured' );
is ( $background_grid->{_left_margin_canvas}->cget ('-background'),
    '#fedcba', 'left margin background follows reconfiguration' );

my $aligned = $mw->TixGrid;
$aligned->pack;
$aligned->set (
    0, 0,
    -text      => 'aligned',
    -anchor    => 'center',
    -justify   => 'right',
    -underline => 1,
    -padx      => 4,
    -pady      => 2,
);
$mw->update;
my $aligned_canvas = $aligned->Subwidget ('canvas');
my ($aligned_text_id) = grep {
           $aligned_canvas->type ($_) eq 'text'
        && $aligned_canvas->itemcget ( $_, '-text' ) eq 'aligned'
} Tk86::splitList ( $aligned_canvas->find ('all') );
is ( $aligned_canvas->itemcget ( $aligned_text_id, '-anchor' ), 'center',
    'cell text uses -anchor' );
is ( $aligned_canvas->itemcget ( $aligned_text_id, '-justify' ),
    'right', 'cell text uses -justify' );
is ( $aligned_canvas->itemcget ( $aligned_text_id, '-underline' ), 1, 'cell text uses -underline' );
is_deeply (
    [ map { 0 + $_ } Tk86::splitList ( $aligned_canvas->coords ($aligned_text_id) ) ],
    [ 40, 10 ],
    'cell text coordinates honor anchor and padding'
);

my $anchored_image = $mw->Photo   ( -width => 4, -height => 4 );
my $font_grid      = $mw->TixGrid ( -font => 'Courier 12' );
$font_grid->pack;
$font_grid->set ( 0, 0, -text => 'base-font' );
$font_grid->set ( 1, 0, -text => 'override-font', -font => 'Courier 18' );
$mw->update;
my $font_canvas = $font_grid->Subwidget ('canvas');
my %text_fonts;

for my $item ( Tk86::splitList ( $font_canvas->find ('all') ) ) {
    next unless $font_canvas->type ($item) eq 'text';
    $text_fonts{ $font_canvas->itemcget ( $item, '-text' ) } =
        $font_canvas->itemcget ( $item, '-font' );
}
is ( $text_fonts{'base-font'},     'Courier 12', 'cell text inherits the widget font' );
is ( $text_fonts{'override-font'}, 'Courier 18', 'cell font overrides the widget font' );

my $fg_grid = $mw->TixGrid ( -foreground => '#112233' );
$fg_grid->pack;
$fg_grid->set ( 0, 0, -text => 'base-fg' );
$fg_grid->set ( 1, 0, -text => 'override-fg', -foreground => '#445566' );
$mw->update;
my $fg_canvas = $fg_grid->Subwidget ('canvas');
my %text_fills;
for my $item ( Tk86::splitList ( $fg_canvas->find ('all') ) ) {
    next unless $fg_canvas->type ($item) eq 'text';
    $text_fills{ $fg_canvas->itemcget ( $item, '-text' ) } =
        $fg_canvas->itemcget ( $item, '-fill' );
}
is ( $text_fills{'base-fg'},     '#112233', 'cell text inherits the widget foreground' );
is ( $text_fills{'override-fg'}, '#445566', 'cell foreground overrides the widget foreground' );

my ( $disabled_browse, $disabled_command ) = ( 0, 0 );
my $disabled = $mw->TixGrid (
    -state     => 'disabled',
    -browsecmd => sub { $disabled_browse++ },
    -command   => sub { $disabled_command++ },
);
$disabled->pack;
$disabled->set ( 0, 0, -text => 'disabled-cell' );
$mw->update;
$disabled->{_anchor} = [ 0, 0 ];
$disabled->{_cursor} = [ 0, 0 ];
$disabled->_keyboard_select;
$disabled->_keyboard_invoke;
$disabled->_double_click ( 10, 10 );
is ( join( '|', grid_selection ($disabled) ), '', 'disabled grid ignores keyboard selection' );
is ( $disabled_browse,                        0,  'disabled grid ignores browse callbacks' );
is ( $disabled_command,                       0,  'disabled grid ignores command callbacks' );
ok ( !$disabled->{_editor}, 'disabled grid does not open an editor' );
is ( $disabled->DropSelection ( 0, 0, 'ignored' ), undef, 'disabled grid ignores external drops' );
is ( $disabled->get ( 0, 0, '-text' ), 'disabled-cell',   'disabled grid keeps its cell text' );

my $image_grid = $mw->TixGrid;
$image_grid->pack;
$image_grid->set (
    0, 0,
    -image  => $anchored_image,
    -anchor => 'center',
    -padx   => 0,
    -pady   => 0,
);
$mw->update;
my $image_canvas = $image_grid->Subwidget ('canvas');
my ($image_item) =
    grep { $image_canvas->type ($_) eq 'image' } Tk86::splitList ( $image_canvas->find ('all') );
is ( $image_canvas->itemcget ( $image_item, '-anchor' ), 'center', 'image cell uses -anchor' );
is_deeply (
    [ map { 0 + $_ } Tk86::splitList ( $image_canvas->coords ($image_item) ) ],
    [ 40, 10 ],
    'image cell coordinates honor anchor and padding'
);

my $drop_text;
my ( $drop_x, $drop_y );
my $drop_tl = $mw->Toplevel;
$drop_tl->overrideredirect (1);
$drop_tl->geometry         ('320x140+50+50');
my $drop_grid = $drop_tl->TixGrid (
    -leftmargin  => 1,
    -topmargin   => 1,
    -xdndcommand => sub {
        my ( $widget, $text, $x, $y ) = @_;
        $drop_text = $text;
        ( $drop_x, $drop_y ) = ( $x, $y );
        return;
    },
);
$drop_grid->pack;
$drop_grid->set ( $_, $_, -text => "d$_" ) for 0 .. 19;
$drop_tl->update;
$mw->update;
my $drop_main = $drop_grid->Subwidget ('canvas');
my $drop_left = $drop_grid->{_left_margin_canvas};
my $drop_top  = $drop_grid->{_top_margin_canvas};
$drop_grid->xview ( 'moveto', 0.5 );
$drop_grid->yview ( 'moveto', 0.5 );
$drop_tl->update;
$mw->update;
my ( $left_mx, $left_my ) = $drop_grid->_translate_event  ( $drop_left, 10, 25 );
my ( $left_cx, $left_cy ) = $drop_grid->_cell_coordinates ( $left_mx, $left_my );
$drop_left->SelectionOwn    ('XdndSelection');
$drop_left->SelectionHandle ( 'XdndSelection', 'UTF8_STRING', sub { return 'left drop' } );
my $left_root_x = $drop_left->rootx + 10;
my $left_root_y = $drop_left->rooty + 25;

for my $message (qw(XdndEnter XdndPosition XdndDrop)) {
    Tk86::xdnd_send_test ( $drop_left->PathName, $message,
        $drop_left->PathName, 0, $left_root_x, $left_root_y );
}
for ( 1 .. 200 ) {
    last if defined $drop_text;
    Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
    select undef, undef, undef, 0.005;
}
is ( $drop_text, 'left drop', 'left margin accepts an XDND drop' );
is_deeply (
    [ $drop_x,  $drop_y ],
    [ $left_cx, $left_cy ],
    'left margin XDND drop maps to the margin cell'
);

$drop_text = undef;
$drop_x    = $drop_y = undef;
my ( $top_mx, $top_my ) = $drop_grid->_translate_event  ( $drop_top, 100, 5 );
my ( $top_cx, $top_cy ) = $drop_grid->_cell_coordinates ( $top_mx, $top_my );
$drop_top->SelectionOwn    ('XdndSelection');
$drop_top->SelectionHandle ( 'XdndSelection', 'UTF8_STRING', sub { return 'top drop' } );
my $top_root_x = $drop_top->rootx + 100;
my $top_root_y = $drop_top->rooty + 5;

for my $message (qw(XdndEnter XdndPosition XdndDrop)) {
    Tk86::xdnd_send_test ( $drop_top->PathName, $message,
        $drop_top->PathName, 0, $top_root_x, $top_root_y );
}
for ( 1 .. 200 ) {
    last if defined $drop_text;
    Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
    select undef, undef, undef, 0.005;
}
is ( $drop_text, 'top drop', 'top margin accepts an XDND drop' );
is_deeply (
    [ $drop_x, $drop_y ],
    [ $top_cx, $top_cy ],
    'top margin XDND drop maps to the margin cell'
);

my $select_calls = 0;
my $api          = $mw->TixGrid (
    -selectunit => 'cell',
    -selectmode => 'multiple',
    -browsecmd  => sub { $select_calls++ },
);
$api->set ( 0, 0, -text => 'a' );
$api->set ( 1, 0, -text => 'b' );
$api->set ( 1, 1, -text => 'c' );
$api->pack;
$mw->update;
$api->SelectSingle ( 0, 0 );
ok ( $api->selection ( 'includes', 0, 0 ), 'SelectSingle selects the cell' );
is ( $select_calls, 1, 'SelectSingle invokes browsecmd' );
$api->Select ( 1, 0, 1, 1 );
ok ( $api->selection ( 'includes', 1, 1 ), 'Select applies a range selection' );
ok ( !$api->selection ( 'includes', 0, 0 ), 'Select clears the previous selection' );
$api->SetAnchor ( 1, 0 );
is_deeply ( [ $api->myanchorGet ], [ 1, 0 ], 'SetAnchor and myanchorGet round-trip' );
is_deeply ( [ $api->mynearest ( 4, 2 ) ], [ 0, 0 ], 'mynearest returns cell coordinates' );
$api->SetEdit ( 0, 0 );
is_deeply ( [ $api->edit ('cell') ], [ 0, 0 ], 'SetEdit starts editing the cell' );
$api->DoneEdit;
ok ( !$api->{_editor}, 'DoneEdit closes the editor' );
$api->CheckEdit;
$api->SetFocus;
ok ( 1, 'CheckEdit and SetFocus complete safely' );
$api->destroy;

my $invoked_cell;
my $keys = $mw->TixGrid ( -command => sub { $invoked_cell = [ $_[1], $_[2] ] }, );
$keys->set ( 0, 0, -text => 'left' );
$keys->set ( 1, 0, -text => 'right' );
$keys->pack;
$mw->update;
$keys->SetAnchor ( 0, 0 );
$keys->Space;
ok ( $keys->selection ( 'includes', 0, 0 ), 'Space selects the active cell' );
$keys->DirKey ('right');
is_deeply ( [ $keys->myanchorGet ], [ 1, 0 ], 'DirKey moves the active cell right' );
ok        ( $keys->selection ( 'includes', 1, 0 ), 'DirKey selects the moved cell' );
$keys->Return;
is_deeply ( $invoked_cell, [ 1, 0 ], 'Return invokes the command for the active cell' );
$keys->destroy;

my $state_grid = $mw->TixGrid;
$state_grid->set ( 0, 0, -text => 'state cell' );
$state_grid->pack;
$mw->update;
is ( $state_grid->GetState, 0, 'TixGrid state defaults to zero' );
$state_grid->SetState (2);
is ( $state_grid->GetState, 2, 'TixGrid SetState stores the state' );
$state_grid->EditCell ( 0, 0 );
ok ( !$state_grid->{_editor}, 'TixGrid EditCell defers while state is nonzero' );
$state_grid->GoState (0);
ok ( $state_grid->{_editor}, 'TixGrid GoState(0) runs the deferred EditCell' );
$state_grid->DoneEdit;
$state_grid->SetState (3);
$state_grid->SetEdit  ( 0, 0 );
$state_grid->EditApply;
ok ( $state_grid->{_editor}, 'TixGrid EditApply defers while state is nonzero' );
$state_grid->GoState (0);
ok ( !$state_grid->{_editor}, 'TixGrid GoState(0) runs the deferred EditApply' );
is_deeply (
    [ $state_grid->split_s2a ( 'mynearest', 4, 2 ) ],
    [ 0, 0 ],
    'TixGrid split_s2a keeps coordinate pairs'
);
$state_grid->destroy;

my $event_grid = $mw->TixGrid ( -selectmode => 'extended' );
$event_grid->pack;
$event_grid->set ( 0, 0, -text => 'a' );
$event_grid->set ( 1, 0, -text => 'b' );
$event_grid->set ( 0, 1, -text => 'c' );
$event_grid->set ( 1, 1, -text => 'd' );
$mw->update;
my $event_canvas = $event_grid->Subwidget ('canvas');
my $event_x0     = 40 - $event_canvas->canvasx (0);
my $event_y0     = 10 - $event_canvas->canvasy (0);
my $event_x1     = 120 - $event_canvas->canvasx (0);
my $event_y1     = 30 - $event_canvas->canvasy (0);
$event_grid->Button_1 ( $event_x0, $event_y0 );
ok ( $event_grid->selection ( 'includes', 0, 0 ), 'TixGrid Button_1 selects the cell' );
is ( $event_grid->GetState, 2, 'TixGrid Button_1 enters state 2' );
$event_grid->ButtonRelease_1 ( $event_x0, $event_y0 );
is ( $event_grid->GetState, 0, 'TixGrid ButtonRelease_1 returns to state 0' );
$event_grid->Shift_Button_1 ( $event_x1, $event_y1 );
ok ( $event_grid->selection ( 'includes', 1, 1 ), 'TixGrid Shift_Button_1 extends the range' );
$event_grid->ButtonRelease_1  ( $event_x1, $event_y1 );
$event_grid->Control_Button_1 ( $event_x0, $event_y1 );
ok ( !$event_grid->selection ( 'includes', 0, 1 ), 'TixGrid Control_Button_1 toggles a cell out' );
$event_grid->ButtonRelease_1 ( $event_x0, $event_y1 );

my $double_clicked = 0;
$event_grid->configure ( -command => sub { $double_clicked++ } );
$event_grid->Double_1  ( $event_x0, $event_y0 );
is ( $double_clicked, 1, 'TixGrid Double_1 invokes the command' );
$event_grid->editCancel;

$event_grid->Button_1  ( $event_x0, $event_y0 );
$event_grid->B1_Motion ( $event_x1, $event_y1 );
is_deeply ( [ $event_grid->dragsite ('get') ], [ 0, 0 ],
    'TixGrid B1_Motion keeps the drag source' );
is_deeply (
    [ $event_grid->dropsite ('get') ],
    [ 1, 1 ],
    'TixGrid B1_Motion updates the drop target'
);
$event_grid->ButtonRelease_1 ( $event_x1, $event_y1 );
$event_grid->Button_1        ( $event_x0, $event_y0 );
$event_grid->Button_Motion   ( $event_x1, $event_y1 );
$event_grid->ButtonRelease_1 ( $event_x1, $event_y1 );
pass ('TixGrid Button_Motion completes a drag');
$event_grid->Control_Button_1      ( $event_x0, $event_y0 );
$event_grid->Control_B1_Motion     ( $event_x1, $event_y1 );
$event_grid->Control_Button_Motion ( $event_x1, $event_y1 );
$event_grid->ButtonRelease_1       ( $event_x1, $event_y1 );
pass ('TixGrid control motion wrappers complete');

$event_grid->AutoScan ( $event_x0, $event_y0 );
ok ( !$event_grid->{_tixgrid_scan}, 'TixGrid AutoScan inside cancels the scan' );
$event_grid->B1_Leave ( -10, $event_canvas->Height + 10 );
ok ( $event_grid->{_tixgrid_scan}, 'TixGrid B1_Leave schedules an AutoScan' );
$event_grid->B1_Enter ( $event_x0, $event_y0 );
ok ( !$event_grid->{_tixgrid_scan}, 'TixGrid B1_Enter cancels the scan' );
$event_grid->Control_Button_Leave ( -10, $event_canvas->Height + 10 );
ok ( $event_grid->{_tixgrid_scan}, 'TixGrid Control_Button_Leave schedules a scan' );
$event_grid->Control_B1_Enter ( $event_x0, $event_y0 );
ok ( !$event_grid->{_tixgrid_scan}, 'TixGrid Control_B1_Enter cancels the scan' );

$event_grid->SetState ('s0');
$event_grid->ChgState ( 'arg', [ 's0' => 's1' ] );
is ( $event_grid->GetState, 's1', 'TixGrid ChgState maps a state transition' );
$event_grid->ChgState ( [ 's1' => 0 ] );
is ( $event_grid->GetState, 0, 'TixGrid ChgState returns to state 0' );
$event_grid->destroy;

# Legacy GoState_* state machine handlers
my @state_handlers = (
    ( map { "GoState_$_" } 0, 1, 2, 3, 4, 5, 12, 13, 14, 16, 18, 20, 21, 22 ),
    ( map { "GoState_s$_" } 5 .. 10 ),
    ( map { "GoState_b$_" } 0 .. 10 ),
    ( map { "GoState_m$_" } 0 .. 9 ),
    'GoState_xm7',
    ( map { "GoState_e$_" } 0 .. 10 ),
    'GoState_xe7',
);
is ( scalar @state_handlers, 54, 'GoState handler inventory has 54 names' );
is_deeply ( [ grep { !Tk86::TixGrid->can ($_) } @state_handlers ],
    [], 'TixGrid exposes every legacy GoState_* handler' );

my ( @state_browse, @state_command, @state_sizecmd );
my $state_api = $mw->TixGrid (
    -selectunit   => 'cell',
    -selectmode   => 'extended',
    -itemtype     => 'text',
    -floatingcols => 2,
    -floatingrows => 1,
    -sizecmd      => sub { push @state_sizecmd, $_[0] },
    -browsecmd    => sub { push @state_browse,  [ @_[ 1, 2 ] ] },
    -command      => sub { push @state_command, [ @_[ 1, 2 ] ] },
);
$state_api->pack;
$state_api->set ( 0, 0, -text => 'a' );
$state_api->set ( 1, 0, -text => 'b' );
$state_api->set ( 0, 1, -text => 'c' );
$state_api->set ( 1, 1, -text => 'd' );
$mw->update;
is ( $state_api->cget ('-itemtype'),          'text', 'TixGrid itemtype option' );
is ( $state_api->cget ('-floatingcols'),      2,      'TixGrid floatingcols option' );
is ( $state_api->cget ('-floatingrows'),      1,      'TixGrid floatingrows option' );
is ( ref( $state_api->cget ('-sizecmd') ),    'CODE', 'TixGrid sizecmd option' );
is ( $state_api->cget ('-selectborderwidth'), 1,      'TixGrid selectborderwidth option' );
ok ( scalar @state_sizecmd, 'TixGrid sizecmd callback runs on redraw' );
$state_api->configure ( -selectborderwidth => 2 );
is ( $state_api->cget ('-selectborderwidth'), 2, 'TixGrid selectborderwidth can be reconfigured' );
$state_api->configure ( -selectborderwidth => 0 );
$state_api->configure ( -itemtype          => 'imagetext', -floatingcols => 1 );
is ( $state_api->cget ('-itemtype'),     'imagetext', 'TixGrid itemtype can be reconfigured' );
is ( $state_api->cget ('-floatingcols'), 1,           'TixGrid floatingcols can be reconfigured' );
$state_api->set ( 2, 2, -text => 'default type' );
is ( $state_api->get ( 2, 2, '-itemtype' ),
    'imagetext', 'TixGrid set records the configured default itemtype' );
$state_api->configure ( -itemtype => 'text', -floatingcols => 2 );

my $state_canvas = $state_api->Subwidget ('canvas');
my $state_x0     = 40 - $state_canvas->canvasx (0);
my $state_y0     = 10 - $state_canvas->canvasy (0);
my $state_x1     = 120 - $state_canvas->canvasx (0);
my $state_y1     = 30 - $state_canvas->canvasy (0);
my $reset_state  = sub {
    $state_api->selection ('clear');
    $state_api->anchor    ('clear');
    $state_api->editCancel;
    $state_api->SetState (0);
    @state_browse                   = ();
    @state_command                  = ();
    $state_api->{_indicator_events} = [];
    return;
};

$reset_state-> ();
$state_api->selection ( 'set', 0, 0 );
$state_api->selection ( 'set', 1, 1 );
$state_api->selection ( 'adjust', 0, 0, 1, 0 );
ok ( $state_api->selection ( 'includes', 0, 0 ), 'selection adjust keeps the range start' );
ok ( $state_api->selection ( 'includes', 1, 0 ), 'selection adjust keeps the range end' );
ok ( !$state_api->selection ( 'includes', 1, 1 ), 'selection adjust replaces the old range' );
$state_api->selection ( 'clear', 0, 0 );
ok ( !$state_api->selection ( 'includes', 0, 0 ), 'selection clear removes one cell' );
ok ( $state_api->selection ( 'includes', 1, 0 ), 'selection clear keeps other cells' );

$reset_state-> ();
$state_api->GoState ( 1, $state_x0, $state_y0 );
is        ( $state_api->GetState, 2, 'GoState 1 enters state 2' );
is_deeply ( [ $state_api->anchor ], [ 0, 0 ], 'GoState 1 sets the anchor' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState 1 selects in extended mode' );
is_deeply ( \@state_browse, [ [ 0, 0 ] ], 'GoState 1 invokes browsecmd' );

$state_api->GoState ( 4, $state_x1, $state_y1 );
is ( $state_api->GetState, 4, 'GoState 4 stays in drag state' );
ok ( $state_api->selection ( 'includes', 0, 0 ), 'GoState 4 drag range includes the anchor' );
ok ( $state_api->selection ( 'includes', 1, 1 ), 'GoState 4 drag range includes the target' );

$state_api->GoState ( 3, $state_x1, $state_y1 );
is ( $state_api->GetState, 0, 'GoState 3 returns to state 0' );
ok ( $state_api->selection ( 'includes', 1, 1 ), 'GoState 3 selects the release cell' );

$reset_state-> ();
$state_api->GoState ( 5, $state_x0, $state_y0 );
is ( $state_api->GetState, 0, 'GoState 5 returns to state 0' );
ok ( $state_api->selection ( 'includes', 0, 0 ), 'GoState 5 selects the click cell' );
ok ( $state_api->{_editor},                      'GoState 5 opens the cell editor' );
$state_api->editCancel;

$reset_state-> ();
$state_api->GoState ( 12, $state_x1, $state_y1 );
is ( $state_api->GetState, 0, 'GoState 12 completes through state 5' );
ok ( $state_api->selection ( 'includes', 1, 1 ), 'GoState 12 selects the cell' );
ok ( $state_api->{_editor},                      'GoState 12 opens the cell editor' );
$state_api->editCancel;

$reset_state-> ();
$state_api->GoState ( 16, 1, 0 );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState 16 selects coordinates' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState 16 invokes browsecmd' );

$reset_state-> ();
$state_api->B1_Leave ( -10, $state_canvas->Height + 10 );
ok ( $state_api->{_tixgrid_scan}, 'B1_Leave creates a scan before GoState 18' );
$state_api->GoState (18);
is ( $state_api->GetState, 6, 'GoState 18 transitions to scan state 6' );
ok ( !$state_api->{_tixgrid_scan}, 'GoState 18 cancels the repeat scan' );

$reset_state-> ();
$state_api->GoState ( 13, 0, 0, 1, 0 );
is_deeply ( $state_api->{_indicator}, [ 0, 0 ], 'GoState 13 stores the indicator' );
is_deeply ( $state_api->{_indicator_old}, [ 1, 0 ], 'GoState 13 stores the old entry' );
is_deeply (
    $mw->privateData ('Tix')->{indicator},
    [ 0, 0 ],
    'GoState 13 mirrors the indicator in MainWindow Tix data'
);
is_deeply (
    $mw->privateData ('Tix')->{oldEntry},
    [ 1, 0 ],
    'GoState 13 mirrors the old entry in MainWindow Tix data'
);
ok (
    $state_api->InsideArmedIndicator ( $state_x0, $state_y0 ),
    'InsideArmedIndicator matches the indicator cell'
);
ok ( !$state_api->InsideArmedIndicator ( $state_x1, $state_y1 ),
    'InsideArmedIndicator rejects another cell' );
is ( $state_api->{_indicator_events}[-1][0], '<Arm>', 'GoState 13 arms the indicator' );
$state_api->GoState ( 20, $state_x0, $state_y0 );
is ( $state_api->{_indicator_events}[-1][0], '<Arm>', 'GoState 20 arms inside the indicator' );
$state_api->GoState ( 20, $state_x1, $state_y1 );
is ( $state_api->{_indicator_events}[-1][0],
    '<Disarm>', 'GoState 20/21 disarms outside the indicator' );
$state_api->GoState ( 14, $state_x0, $state_y0 );
is ( $state_api->GetState, 0, 'GoState 14 returns to state 0' );
ok ( $state_api->selection ( 'includes', 0, 0 ), 'GoState 14 selects the indicator cell' );
is ( $state_api->{_indicator_events}[-1][0], '<Activate>', 'GoState 14 activates the indicator' );
$state_api->GoState ( 13, 0, 0, 1, 0 );
$state_api->GoState (22);
is        ( $state_api->GetState, 0, 'GoState 22 returns to state 0' );
is_deeply ( [ $state_api->anchor ], [ 1, 0 ], 'GoState 22 restores the old anchor' );
$state_api->GoState ( 13, 0,         0 );
$state_api->GoState ( 14, $state_x1, $state_y1 );
is ( $state_api->{_indicator_events}[-1][0],
    '<Disarm>', 'GoState 14 disarms outside the indicator' );

$reset_state-> ();
$state_api->GoState ( 's7', $state_x0, $state_y0 );
is        ( $state_api->GetState, 's0', 'GoState_s7 returns to s0' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_s7 selects the cell' );
is_deeply ( \@state_command, [ [ 0, 0 ] ], 'GoState_s7 invokes command' );

$reset_state-> ();
$state_api->anchor  ( 'set', 0, 0 );
$state_api->GoState ( 's8', 'right' );
is        ( $state_api->GetState, 's0', 'GoState_s8 returns to s0' );
is_deeply ( [ $state_api->anchor ], [ 1, 0 ], 'GoState_s8 moves the anchor' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('s9');
is        ( $state_api->GetState, 's0', 'GoState_s9 returns to s0' );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState_s9 selects the anchor' );
is_deeply ( \@state_command, [ [ 1, 0 ] ], 'GoState_s9 invokes command' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('s10');
is        ( $state_api->GetState, 's0', 'GoState_s10 returns to s0' );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState_s10 selects the anchor' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState_s10 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState_s5;
ok ( $state_api->{_tixgrid_scan}, 'GoState_s5 starts scanning' );
$state_api->GoState_s6;
$state_api->_cancel_scan;

$reset_state-> ();
$state_api->GoState ( 'b1', $state_x0, $state_y0 );
is        ( $state_api->GetState, 'b2', 'GoState_b1 enters b2' );
is_deeply ( [ $state_api->anchor ], [ 0, 0 ], 'GoState_b1 sets the anchor' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_b1 selects the cell' );
is_deeply ( \@state_browse, [ [ 0, 0 ] ], 'GoState_b1 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('b3');
is        ( $state_api->GetState, 'b0', 'GoState_b3 returns to b0' );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState_b3 selects the anchor' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState_b3 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState ( 'b4', $state_x1, $state_y1 );
is_deeply ( [ $state_api->anchor ], [ 1, 1 ], 'GoState_b4 moves the anchor' );
ok        ( $state_api->selection ( 'includes', 1, 1 ), 'GoState_b4 selects the cell' );
is_deeply ( \@state_browse, [ [ 1, 1 ] ], 'GoState_b4 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState ( 'b7', $state_x0, $state_y0 );
is        ( $state_api->GetState, 'b0', 'GoState_b7 returns to b0' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_b7 selects the cell' );
is_deeply ( \@state_command, [ [ 0, 0 ] ], 'GoState_b7 invokes command' );

$reset_state-> ();
$state_api->anchor  ( 'set', 0, 0 );
$state_api->GoState ( 'b8', 'right' );
is        ( $state_api->GetState, 'b0', 'GoState_b8 returns to b0' );
is_deeply ( [ $state_api->anchor ], [ 1, 0 ], 'GoState_b8 moves the anchor' );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState_b8 selects the moved cell' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState_b8 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('b9');
is        ( $state_api->GetState, 'b0', 'GoState_b9 returns to b0' );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState_b9 selects the anchor' );
is_deeply ( \@state_command, [ [ 1, 0 ] ], 'GoState_b9 invokes command' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('b10');
is        ( $state_api->GetState, 'b0', 'GoState_b10 returns to b0' );
ok        ( $state_api->selection ( 'includes', 1, 0 ), 'GoState_b10 selects the anchor' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState_b10 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState_b5;
ok ( $state_api->{_tixgrid_scan}, 'GoState_b5 starts scanning' );
$state_api->GoState_b6;
$state_api->_cancel_scan;

$reset_state-> ();
$state_api->GoState ( 'm1', $state_x0, $state_y0 );
is        ( $state_api->GetState, 'm2', 'GoState_m1 enters m2' );
is_deeply ( [ $state_api->anchor ], [ 0, 0 ], 'GoState_m1 sets the anchor' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_m1 selects the cell' );
is_deeply ( \@state_browse, [ [ 0, 0 ] ], 'GoState_m1 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 0, 0 );
$state_api->GoState ( 'm4', $state_x1, $state_y1 );
is        ( $state_api->GetState, 'm5', 'GoState_m4 enters m5' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_m4 range includes the anchor' );
ok        ( $state_api->selection ( 'includes', 1, 1 ), 'GoState_m4 range includes the target' );
is_deeply ( \@state_browse, [ [ 1, 1 ] ], 'GoState_m4 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState ( 'm7', $state_x0, $state_y0 );
is        ( $state_api->GetState, 'm5', 'GoState_m7 enters m5' );
is_deeply ( [ $state_api->anchor ], [ 0, 0 ], 'GoState_m7 initializes the anchor' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_m7 selects the range' );

$reset_state-> ();
$state_api->GoState ( 'm6', $state_x1, $state_y1 );
is        ( $state_api->GetState, 'm0', 'GoState_m6 returns to m0' );
is_deeply ( \@state_browse, [ [ 1, 1 ] ], 'GoState_m6 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('m3');
is        ( $state_api->GetState, 'm0', 'GoState_m3 returns to m0' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState_m3 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState ( 'xm7', $state_x0, $state_y0 );
is        ( $state_api->GetState, 'm0', 'GoState_xm7 returns to m0' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_xm7 selects the cell' );
is_deeply ( \@state_browse, [ [ 0, 0 ] ], 'GoState_xm7 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState_m8;
ok ( $state_api->{_tixgrid_scan}, 'GoState_m8 starts scanning' );
$state_api->GoState_m9;
$state_api->_cancel_scan;

$reset_state-> ();
$state_api->GoState ( 'e1', $state_x0, $state_y0 );
is        ( $state_api->GetState, 'e2', 'GoState_e1 enters e2' );
is_deeply ( [ $state_api->anchor ], [ 0, 0 ], 'GoState_e1 sets the anchor' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_e1 selects the cell' );
is_deeply ( \@state_browse, [ [ 0, 0 ] ], 'GoState_e1 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 0, 0 );
$state_api->GoState ( 'e4', $state_x1, $state_y1 );
is        ( $state_api->GetState, 'e5', 'GoState_e4 enters e5' );
ok        ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_e4 range includes the anchor' );
ok        ( $state_api->selection ( 'includes', 1, 1 ), 'GoState_e4 range includes the target' );
is_deeply ( \@state_browse, [ [ 1, 1 ] ], 'GoState_e4 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 0, 0 );
$state_api->GoState ( 'e7', $state_x1, $state_y1 );
is ( $state_api->GetState, 'e5', 'GoState_e7 enters e5' );
ok ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_e7 range includes the anchor' );
ok ( $state_api->selection ( 'includes', 1, 1 ), 'GoState_e7 range includes the target' );

$reset_state-> ();
$state_api->GoState ( 'e10', $state_x0, $state_y0 );
is ( $state_api->GetState, 'e2', 'GoState_e10 enters e2' );
ok ( $state_api->selection ( 'includes', 0, 0 ), 'GoState_e10 adds an unselected cell' );
$state_api->GoState ( 'e10', $state_x0, $state_y0 );
ok ( !$state_api->selection ( 'includes', 0, 0 ), 'GoState_e10 toggles a selected cell out' );

$reset_state-> ();
$state_api->GoState ( 'e6', $state_x1, $state_y1 );
is        ( $state_api->GetState, 'e0', 'GoState_e6 returns to e0' );
is_deeply ( \@state_browse, [ [ 1, 1 ] ], 'GoState_e6 invokes browsecmd' );

$reset_state-> ();
$state_api->anchor  ( 'set', 1, 0 );
$state_api->GoState ('e3');
is        ( $state_api->GetState, 'e0', 'GoState_e3 returns to e0' );
is_deeply ( \@state_browse, [ [ 1, 0 ] ], 'GoState_e3 invokes browsecmd' );

$reset_state-> ();
$state_api->GoState ( 'xe7', $state_x1, $state_y1 );
is        ( $state_api->GetState, 'e0', 'GoState_xe7 returns to e0' );
ok        ( $state_api->selection ( 'includes', 1, 1 ), 'GoState_xe7 selects the cell' );
is_deeply ( \@state_command, [ [ 1, 1 ] ], 'GoState_xe7 invokes command' );

$reset_state-> ();
$state_api->GoState_e8;
ok ( $state_api->{_tixgrid_scan}, 'GoState_e8 starts scanning' );
$state_api->GoState_e9;
$state_api->_cancel_scan;
$state_api->destroy;

$mw->destroy;
done_testing ();
