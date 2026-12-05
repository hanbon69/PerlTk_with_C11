use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $grid = $mw->TixGrid;
isa_ok ( $grid, 'Tk::Tk86::TixGrid' );
isa_ok ( $grid->Subwidget ('canvas'), 'Tk::Tk86::Canvas', 'canvas subwidget' );
is     ( $grid->grid, $grid, 'grid returns the widget' );

$grid->set ( 0, 0, -itemtype => 'text', -text => '(0,0)' );
$grid->set ( 1, 0, -itemtype => 'text', -text => '(1,0)' );
$grid->set ( 0, 1, -itemtype => 'text', -text => '(0,1)' );
is ( $grid->get ( 1, 0, '-text' ),       '(1,0)', 'get text' );
is ( $grid->entrycget ( 0, 1, '-text' ), '(0,1)', 'entrycget text' );
is ( $grid->size ('column'),             2,       'column size' );
is ( $grid->size ('row'),                2,       'row size' );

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

my @got = $grid->selection ('get');
is ( scalar(@got), 2, 'selection get returns cell coordinates' );

$grid->delete ( 'row', 0 );
is ( $grid->size ('row'), 2, 'delete row keeps remaining row index' );
$grid->delete ('all');
is ( $grid->size ('column'), 0, 'delete all' );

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

$grid->selection ( 'set', 1, 1 );
my @selection_items =
    Tk::Tk86::splitList ( $grid->Subwidget ('canvas')->find ( 'withtag', 'selection' ) );
ok ( scalar @selection_items, 'selection is drawn on the canvas' );
is ( $grid->cget ('-selectbackground'), '#a0a0ff', 'selectbackground option' );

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
ok        ( length( Tk::Tk86::invoke ( 'bind', $grid->{_editor}{entry}->PathName, '<Tab>' ) ),
    'Tab is bound on the cell editor' );

$mw->destroy;
done_testing ();
