use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Pane        ();
use Tk86::Tiler       ();
use Tk86::ProgressBar ();
use Tk86::Table       ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('640x480+10+10');

# 1. Pane return, query, scalar/list view and layout queue contracts.
{
    my $pane = $mw->Pane ( -width => 200, -height => 120 );
    $pane->pack;
    $mw->update;

    is ( ref( $pane->configure ( -sticky => 'nw' ) ),
        'ARRAY', 'Pane configure setter returns arrayref in scalar context' );
    my @configure_result = $pane->configure ( -sticky => 'se' );
    is ( scalar(@configure_result), 0,     'Pane configure setter returns empty list' );
    is ( $pane->cget ('-sticky'),   'se',  'Pane configure updates sticky' );
    is ( $pane->cget ('-nosuch'),   undef, 'Pane cget unknown option returns undef' );
    my $row = $pane->configure ('-sticky');
    is ( $row->[0], '-sticky', 'Pane single configure row option' );
    is ( $row->[4], 'se',      'Pane single configure row current' );

    my $inner = $pane->Subwidget ('frame');
    is ( $pane->slave, $inner, 'Pane slave returns inner frame' );
    $inner->Label ( -text => 'content' )->pack;
    $mw->update;

    $pane->Layout;
    my @xview = $pane->xview;
    my @yview = $pane->yview;
    is ( scalar(@xview),               2,     'Pane xview list returns two fractions' );
    is ( scalar(@yview),               2,     'Pane yview list returns two fractions' );
    is ( $xview[0],                    0,     'Pane xview list start is numeric zero' );
    is ( $xview[1],                    1,     'Pane xview list end is numeric one' );
    is ( scalar $pane->xview,          1,     'Pane xview scalar returns final fraction' );
    is ( scalar $pane->yview,          1,     'Pane yview scalar returns final fraction' );
    is ( $pane->xview ( 'moveto', 0 ), undef, 'Pane xview setter returns undef' );
    is ( $pane->yview ( 'moveto', 0 ), undef, 'Pane yview setter returns undef' );

    $pane->{LayoutPending} = 0;
    is ( $pane->QueueLayout (1), 1, 'Pane QueueLayout returns pending bit value' );
    is ( $pane->QueueLayout (2), 3, 'Pane QueueLayout accumulates pending bits' );
    is ( $pane->{LayoutPending}, 3, 'Pane QueueLayout records combined bits' );
    $mw->updateIdletasks;
    is ( $pane->{LayoutPending}, 0, 'Pane QueueLayout drains on idle' );

    is ( $pane->Layout,                        undef, 'Pane Layout returns undef' );
    is ( $pane->SlaveGeometryRequest ($inner), 1, 'Pane SlaveGeometryRequest returns queued bit' );
    $mw->updateIdletasks;
    is ( $pane->Manage ($inner), 3, 'Pane Manage returns combined pending bits' );
    $mw->updateIdletasks;
    is ( $pane->LostSlave ($inner), undef, 'Pane LostSlave returns undef' );
    is ( $pane->pack,               $pane, 'Pane pack returns the pane' );
    $pane->destroy;
}

# 2. Tiler return contracts and Configure/layout stability under update.
{
    my $tiler = $mw->Tiler ( -rows => 2, -columns => 3 );
    $tiler->pack;
    $mw->update;

    is ( ref( $tiler->configure ( -columns => 4 ) ),
        'ARRAY', 'Tiler configure setter returns arrayref in scalar context' );
    my @configure_result = $tiler->configure ( -columns => 3 );
    is ( scalar(@configure_result), 0,     'Tiler configure setter returns empty list' );
    is ( $tiler->cget ('-columns'), 3,     'Tiler configure updates columns' );
    is ( $tiler->cget ('-nosuch'),  undef, 'Tiler cget unknown option returns undef' );
    is ( $tiler->FocusIn,           1,     'Tiler FocusIn returns true' );
    is ( $tiler->FocusChildren,     0,     'Tiler FocusChildren scalar returns zero' );
    my @children = $tiler->FocusChildren;
    is ( scalar(@children),   0,     'Tiler FocusChildren list is empty' );
    is ( $tiler->change_size, undef, 'Tiler change_size returns undef' );

    my @labels        = map { $tiler->Label ( -text => "tile $_" ) } 1 .. 9;
    my $manage_result = $tiler->Manage (@labels);
    ok ( defined($manage_result) && $manage_result =~ /\A\d+\z/,
        'Tiler Manage returns pending bit value' );
    $mw->update;
    is ( $labels[0]->manager, 'grid', 'Tiler first cell is gridded after update' );
    is ( $labels[5]->manager, 'grid', 'Tiler sixth cell is gridded after update' );
    is ( $labels[8]->manager, '',     'Tiler overflow cell stays unmanaged' );
    is ( Tk86::invoke ( 'grid', 'rowconfigure', $tiler->PathName, 0, '-weight' ),
        1, 'Tiler update keeps first row weight' );
    is ( Tk86::invoke ( 'grid', 'columnconfigure', $tiler->PathName, 2, '-weight' ),
        1, 'Tiler update keeps third column weight' );

    my $moveto_result = $tiler->moveto (1);
    ok ( defined($moveto_result) && $moveto_result =~ /\A\d+\z/,
        'Tiler moveto returns pending bit value' );
    $mw->update;
    is ( $labels[0]->manager, '',     'Tiler moveto hides earlier rows' );
    is ( $labels[8]->manager, 'grid', 'Tiler moveto exposes later rows' );
    my $scroll_result = $tiler->scroll (-1);
    ok ( defined($scroll_result) && $scroll_result =~ /\A\d+\z/,
        'Tiler scroll returns pending bit value' );
    $mw->update;
    is ( $labels[0]->manager, 'grid', 'Tiler scroll returns to first rows' );

    my @yview = $tiler->yview;
    is     ( scalar(@yview), 2, 'Tiler yview list returns two fractions' );
    cmp_ok ( $yview[0], '>=', 0, 'Tiler yview start is in range' );
    cmp_ok ( $yview[1], '<=', 1, 'Tiler yview end is in range' );

    my $lost_result = $tiler->LostSlave ( $labels[8] );
    ok (
        defined($lost_result) && $lost_result =~ /\A\d+\z/,
        'Tiler LostSlave returns pending bit value'
    );
    $mw->update;
    $tiler->rows    (1);
    $tiler->columns (2);
    $mw->update;
    is ( Tk86::invoke ( 'grid', 'rowconfigure', $tiler->PathName, 1, '-weight' ),
        0, 'Tiler rows shrink clears removed row weight' );
    is ( Tk86::invoke ( 'grid', 'columnconfigure', $tiler->PathName, 2, '-weight' ),
        0, 'Tiler columns shrink clears removed column weight' );
    is ( $tiler->rows,    1, 'Tiler rows getter reports shrunk value' );
    is ( $tiler->columns, 2, 'Tiler columns getter reports shrunk value' );
    $tiler->destroy;
}

# 3. ProgressBar configure/cget, callback and variable contracts.
{
    my $bar = $mw->ProgressBar ( -width => 20, -length => 100, -from => 0, -to => 100 );
    $bar->pack;
    $mw->update;

    is ( ref( $bar->configure ( -value => 25 ) ),
        'ARRAY', 'ProgressBar configure setter returns arrayref in scalar context' );
    my @configure_result = $bar->configure ( -value => 30 );
    is ( scalar(@configure_result), 0,     'ProgressBar configure setter returns empty list' );
    is ( $bar->cget ('-value'),     30,    'ProgressBar configure setter updates value' );
    is ( $bar->cget ('-nosuch'),    undef, 'ProgressBar cget unknown option returns undef' );
    is ( $bar->value,               30,    'ProgressBar value getter' );
    is ( $bar->value (50),          30,    'ProgressBar value setter returns previous value' );
    is ( $bar->value,               50,    'ProgressBar value setter updates value' );
    is ( $bar->anchor ('e'),        'w',   'ProgressBar anchor setter returns previous anchor' );
    is ( $bar->anchor,              'e',   'ProgressBar anchor updates' );
    is ( $bar->ConfigChanged ( { -from => 0 } ),
        '', 'ProgressBar ConfigChanged returns empty string' );
    my $bad_anchor = eval { $bar->anchor ('x'); 1 };
    ok ( !$bad_anchor, 'ProgressBar anchor rejects invalid direction' );
    like (
        $@,
        qr/bad anchor position "x": must be n, s, w or e/,
        'ProgressBar invalid anchor error text'
    );

    my $no_var    = $mw->ProgressBar ( -from => 0, -to => 100, -value => 15 )->pack;
    my $new_value = 30;
    my $old_value = $no_var->variable ( \$new_value );
    is ( $old_value, undef, 'ProgressBar variable returns undef without old variable' );
    is ( $new_value, undef, 'ProgressBar variable clears new variable without old value' );

    my $old_bound = 10;
    my $linked    = $mw->ProgressBar ( -from => 0, -to => 100, -variable => \$old_bound );
    $old_bound = 10;
    $mw->update;
    my $next_bound = 25;
    is ( $linked->variable ( \$next_bound ), 10, 'ProgressBar variable returns old bound value' );
    is ( $next_bound, 10, 'ProgressBar variable copies old value into new variable' );
    $linked->value (40);
    is ( $next_bound,               40, 'ProgressBar value writes to swapped variable' );
    is ( $linked->variable,         40, 'ProgressBar variable getter returns current bound value' );
    is ( ref( $linked->Destroyed ), 'ARRAY', 'ProgressBar Destroyed returns arrayref' );
    $linked->destroy;

    $no_var->destroy;
    $bar->destroy;
}

# 4. Table configure/cget/clear return contracts while preserving lazy extensions.
{
    my $table = $mw->Table ( -rows => 3, -columns => 3, -scrollbars => 'nw' );
    $table->pack;
    $mw->update;

    is ( ref( $table->configure ( -rows => 4 ) ),
        'ARRAY', 'Table configure setter returns arrayref in scalar context' );
    my @configure_result = $table->configure ( -rows => 3 );
    is ( scalar(@configure_result), 0,     'Table configure setter returns empty list' );
    is ( $table->cget ('-rows'),    3,     'Table configure setter updates rows' );
    is ( $table->cget ('-nosuch'),  undef, 'Table cget unknown option returns undef' );
    is ( $table->rows,              3,     'Table rows getter' );
    is ( $table->columns,           3,     'Table columns getter' );
    is ( $table->fixedrows (1),     1,     'Table fixedrows setter returns new value' );
    is ( $table->fixedcolumns (1),  1,     'Table fixedcolumns setter returns new value' );
    is ( $table->scrollbars ('e'),  'e',   'Table scrollbars setter returns new value' );
    is ( $table->scrollbars,        'e',   'Table scrollbars getter' );

    my $label = $table->put ( 0, 0, 'Alpha' );
    isa_ok ( $label, 'Tk86::Label', 'Table put creates a widget extension' );
    is     ( $table->totalRows,    1, 'Table totalRows extension counts cells' );
    is     ( $table->totalColumns, 1, 'Table totalColumns extension counts cells' );
    is     ( $table->clear,        1, 'Table clear returns true' );
    is     ( $table->totalRows,    0, 'Table clear resets rows extension' );
    $table->destroy;
}

$mw->destroy;
done_testing ();
