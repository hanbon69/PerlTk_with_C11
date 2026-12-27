use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Table ();
use Tk86::Label ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('320x220+0+0');

# 1. Table Posn list/scalar query and missing widget contracts.
{
    my $table = $mw->Table ( -rows => 4, -columns => 4, -scrollbars => '' );
    $table->pack;
    $mw->update;
    my $first  = $table->put ( 0, 0, 'First' );
    my $second = $table->put ( 2, 3, 'Second' );
    my @first  = $table->Posn ($first);
    is_deeply ( \@first, [ 0, 0 ], 'Posn list returns cell row and column' );
    my $first_ref = $table->Posn ($first);
    is        ( ref($first_ref), 'ARRAY', 'Posn scalar returns arrayref' );
    is_deeply ( $first_ref, [ 0, 0 ], 'Posn scalar arrayref matches list result' );
    is_deeply ( [ $table->Posn ($second) ], [ 2, 3 ], 'Posn finds later cell' );
    is        ( $table->Posn ($mw), undef, 'Posn missing widget returns undef in scalar' );
    my @missing = $table->Posn ($mw);
    is ( scalar(@missing),     0,     'Posn missing widget returns empty list' );
    is ( $table->Posn (undef), undef, 'Posn undef widget returns undef' );
    $table->destroy;

    my $lazy = $mw->Table (
        -lazycells  => 1,
        -rows       => 3,
        -columns    => 3,
        -scrollbars => '',
    );
    $lazy->pack;
    $mw->update;
    $lazy->put ( 1, 1, 'Lazy cell' );
    my $proxy = $lazy->get ( 1, 1 );
    is ( $proxy->cget ('-text'), 'Lazy cell', 'lazy proxy realizes backing widget' );
    my $position = $lazy->Posn ( $proxy->{widget} );
    is        ( ref($position), 'ARRAY', 'Posn lazy backing widget returns arrayref in scalar' );
    is_deeply ( $position, [ 1, 1 ], 'Posn lazy backing widget coordinates' );
    is_deeply (
        [ $lazy->Posn ( $proxy->{widget} ) ],
        [ 1, 1 ],
        'Posn lazy backing widget list coordinates'
    );
    $lazy->destroy;
}

# 2. Layout, QueueLayout, and update return contracts.
{
    my $table = $mw->Table ( -rows => 3, -columns => 3, -scrollbars => '' );
    $table->pack;
    $mw->update;

    is ( $table->Layout,          undef, 'Layout returns undef' );
    is ( $table->{LayoutPending}, 0,     'Layout clears pending flags' );
    is ( $table->QueueLayout ( Tk86::Table::_SlaveSize () ),
        1, 'QueueLayout first call returns pending bit' );
    is ( $table->{LayoutPending}, 1, 'QueueLayout records first pending bit' );
    is ( $table->QueueLayout ( Tk86::Table::_SlaveChange () ),
        3, 'QueueLayout second call returns combined pending bits' );
    is ( $table->{LayoutPending}, 3, 'QueueLayout accumulates pending bits' );
    is ( $table->QueueLayout ( Tk86::Table::_ViewChange () ),
        7, 'QueueLayout third call returns all accumulated bits' );
    is ( $table->{LayoutPending}, 7,     'QueueLayout accumulates third pending bit' );
    is ( $table->Layout,          undef, 'Layout after queued work returns undef' );
    is ( $table->{LayoutPending}, 0,     'Layout after queued work clears flags' );
    is ( $table->QueueLayout (0), 0,     'QueueLayout zero reason returns zero' );
    is ( $table->{LayoutPending}, 0,     'QueueLayout zero reason leaves pending zero' );
    $table->updateIdletasks;
    is ( $table->{LayoutPending}, 0,     'queued zero-reason layout drains on idle' );
    is ( $table->update,          undef, 'Table update returns undef' );
    $table->destroy;
}

# 3. Internal table reset _init returns Tk 8.4 compatibility value zero.
{
    my $table = $mw->Table ( -rows => 3, -columns => 3, -scrollbars => '' );
    $table->pack;
    $mw->update;
    $table->put ( 0, 0, 'A' );
    $table->put ( 1, 1, 'B' );
    $table->QueueLayout (3);
    is        ( $table->_init,           0, '_init returns zero' );
    is        ( $table->{LayoutPending}, 0, '_init resets LayoutPending' );
    is_deeply ( $table->{Row},    [], '_init clears compatibility Row' );
    is_deeply ( $table->{Width},  [], '_init clears compatibility Width' );
    is_deeply ( $table->{Height}, [], '_init clears compatibility Height' );
    is_deeply ( $table->{Slave},  {}, '_init clears compatibility Slave' );
    is        ( $table->{Top},    0, '_init resets Top' );
    is        ( $table->{Left},   0, '_init resets Left' );
    is        ( $table->{Bottom}, 0, '_init resets Bottom' );
    is        ( $table->{Right},  0, '_init resets Right' );
    $table->destroy;
}

# 4. SlaveGeometryRequest and LostSlave return contracts.
{
    my $table = $mw->Table ( -rows => 4, -columns => 4, -scrollbars => '' );
    $table->pack;
    $mw->update;
    my $cell = $table->put ( 1, 1, 'Cell' );
    $table->Layout;
    is ( $table->SlaveGeometryRequest ($cell), undef, 'SlaveGeometryRequest returns undef' );
    is (
        $table->{LayoutPending},
        Tk86::Table::_SlaveSize (),
        'SlaveGeometryRequest queues slave size bit'
    );
    $table->Layout;
    my $lost = $table->LostSlave ($cell);
    is ( $lost, Tk86::Table::_SlaveChange (), 'LostSlave returns queued slave-change bit' );
    is (
        $table->{LayoutPending},
        Tk86::Table::_SlaveChange (),
        'LostSlave queues slave-change pending bit'
    );
    is ( $table->get ( 1, 1 ), undef, 'LostSlave removes the cell' );
    $table->Layout;
    is ( $table->LostSlave (undef), undef, 'LostSlave undef safely returns undef' );
    is ( $table->{LayoutPending},   0,     'LostSlave undef does not queue layout' );
    is ( $table->SlaveGeometryRequest (undef),
        undef, 'SlaveGeometryRequest undef safely returns undef' );
    $table->Layout;
    $table->destroy;
}

# 5. see return contracts for visible, offscreen, widget, and invalid targets.
{
    my $table = $mw->Table (
        -rows       => 20,
        -columns    => 20,
        -scrollbars => 'se',
    );
    $table->pack ( -fill => 'both', -expand => 1 );
    for my $row ( 0 .. 19 ) {
        for my $column ( 0 .. 19 ) {
            $table->put ( $row, $column, "cell-${row}-${column}-long" );
        }
    }
    $mw->update;

    my ( $x0, $x1 ) = $table->xview;
    my ( $y0, $y1 ) = $table->yview;
    is ( $table->see ( 0, 0 ), 1, 'see already-visible cell returns 1' );
    my ( $x0_after, $x1_after ) = $table->xview;
    my ( $y0_after, $y1_after ) = $table->yview;
    is ( $x0_after, $x0, 'see visible cell leaves horizontal view unchanged' );
    is ( $y0_after, $y0, 'see visible cell leaves vertical view unchanged' );

    is ( $table->see ( 19, 19 ), 0, 'see offscreen cell returns 0' );
    my ( $x2, $x2end ) = $table->xview;
    my ( $y2, $y2end ) = $table->yview;
    cmp_ok ( $x2, '>', $x0, 'see offscreen cell scrolls horizontally' );
    cmp_ok ( $y2, '>', $y0, 'see offscreen cell scrolls vertically' );
    is     ( $table->see ( 19, 19 ), 1, 'see already-scrolled cell returns 1' );
    my ( $x3, $x3end ) = $table->xview;
    my ( $y3, $y3end ) = $table->yview;
    is ( $x3, $x2, 'repeated see leaves horizontal view unchanged' );
    is ( $y3, $y2, 'repeated see leaves vertical view unchanged' );

    is ( $table->see ( 0, 0 ), 0, 'see scrolls back to first cell and returns 0' );
    is ( $table->see ( 0, 0 ), 1, 'see first cell after scroll returns 1' );
    my $cell = $table->get ( 19, 19 );
    is ( $table->see ($cell), 0, 'see widget form scrolls offscreen cell and returns 0' );
    is ( $table->see ($cell), 1, 'see widget form repeated returns 1' );
    $mw->update;
    is ( $table->see,                  undef, 'see no arguments returns undef' );
    is ( $table->see ( 99, 99 ),       undef, 'see out-of-range coordinates return undef' );
    is ( $table->see ('not-a-widget'), undef, 'see invalid scalar returns undef' );
    $table->destroy;
}

# 6. FocusChildren and Tk 8.4 static helper contracts.
{
    my $table = $mw->Table ( -rows => 3, -columns => 3, -scrollbars => '' );
    $table->pack;
    $mw->update;
    is ( scalar( $table->FocusChildren ),
        undef, 'FocusChildren scalar is undef when takefocus is enabled' );
    my @hidden = $table->FocusChildren;
    is ( scalar(@hidden), 0, 'FocusChildren list is empty when takefocus is enabled' );
    $table->configure ( -takefocus => 0 );
    my @children = $table->FocusChildren;
    ok ( scalar(@children) > 0, 'FocusChildren exposes children when takefocus is off' );
    $table->configure ( -takefocus => 1 );
    $table->destroy;

    is ( Tk86::Table::_SlaveSize (),               1,  'Table _SlaveSize constant' );
    is ( Tk86::Table::_SlaveChange (),             2,  'Table _SlaveChange constant' );
    is ( Tk86::Table::_ViewChange (),              4,  'Table _ViewChange constant' );
    is ( Tk86::Table::_ConfigEvent (),             8,  'Table _ConfigEvent constant' );
    is ( Tk86::Table::_ScrollBars (),              32, 'Table _ScrollBars constant' );
    is ( Tk86::Table::_RowColCount (),             16, 'Table _RowColCount constant' );
    is ( Tk86::Table::sizeN ( 2, [ 1, 2, 3, 4 ] ), 7,  'Table sizeN static helper' );
    is ( Tk86::Table::total ( [ 1, 2, 3 ] ),       6,  'Table total static helper' );
    my $scroll      = 0;
    my $constrained = Tk86::Table::constrain ( \$scroll, [ 10, 20, 30 ], 35, 0 );
    is ( $constrained, $scroll, 'Table constrain returns resulting offset' );
    is ( $scroll,      0,       'Table constrain keeps offset at start' );
}

# 7. Tk86 Table extension contracts preserved alongside Tk 8.4 returns.
{
    my $table = $mw->Table ( -rows => 3, -columns => 3, -scrollbars => '' );
    $table->pack;
    $mw->update;
    my $label = $table->put ( 0, 0, 'Extension cell' );
    isa_ok ( $label, 'Tk86::Label', 'put returns created widget extension' );
    is     ( $table->get ( 0, 0 ), $label, 'put cell is queryable' );
    my $created = $table->Create ( 0, 1, 'Label', -text => 'Created' );
    isa_ok ( $created, 'Tk86::Label', 'Create returns created widget extension' );
    is     ( $table->get ( 0, 1 ), $created, 'Create cell is queryable' );
    is     ( $table->clear,        1,        'clear returns true' );
    is     ( $table->totalRows,    0,        'clear resets occupied rows' );
    $table->destroy;
}

$mw->destroy;
done_testing ();
