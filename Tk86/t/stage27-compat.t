use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub bind_script {
    my ( $tag, $sequence ) = @_;
    my $script = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    return defined($script) ? $script : '';
}

sub native_cget {
    my ( $widget, $option ) = @_;
    return Tk86::invoke ( $widget->PathName, 'cget', $option );
}

sub pack_side {
    my ($widget) = @_;
    my $info = eval { Tk86::invoke ( 'pack', 'info', $widget->PathName ) } // '';
    return $info =~ /(?:^|\s)-side\s+(\S+)/ ? $1 : '';
}

# 1. Table Tk 8.4 defaults, metadata, and ClassInit bindings.
{
    my $table = $mw->Table;
    is ( $table->cget ('-rows'),               10,   'Table rows default' );
    is ( $table->cget ('-columns'),            10,   'Table columns default' );
    is ( $table->cget ('-scrollbars'),         'nw', 'Table scrollbars default' );
    is ( $table->cget ('-fixedrows'),          0,    'Table fixedrows default' );
    is ( $table->cget ('-fixedcolumns'),       0,    'Table fixedcolumns default' );
    is ( $table->cget ('-takefocus'),          1,    'Table takefocus default' );
    is ( $table->cget ('-highlightthickness'), 2,    'Table highlightthickness default' );
    is ( $table->cget ('-lazycells'),          0,    'Table lazycells default' );
    is ( native_cget ( $table, '-highlightthickness' ),
        2, 'Table highlightthickness reaches the native frame' );
    is ( native_cget ( $table, '-takefocus' ), 1, 'Table takefocus reaches the native frame' );

    my $rows_row = $table->configure ('-rows');
    is ( $rows_row->[0], '-rows', 'Table rows row option' );
    is ( $rows_row->[1], 'rows',  'Table rows database name' );
    is ( $rows_row->[2], 'Rows',  'Table rows class name' );
    is ( $rows_row->[3], 10,      'Table rows row default' );
    is ( $rows_row->[4], 10,      'Table rows row current' );

    my $columns_row = $table->configure ('-columns');
    is ( $columns_row->[1], 'columns', 'Table columns database name' );
    is ( $columns_row->[2], 'Columns', 'Table columns class name' );
    is ( $columns_row->[3], 10,        'Table columns row default' );
    is ( $columns_row->[4], 10,        'Table columns row current' );

    my $scrollbars_row = $table->configure ('-scrollbars');
    is ( $scrollbars_row->[1], 'scrollbars', 'Table scrollbars database name' );
    is ( $scrollbars_row->[2], 'Scrollbars', 'Table scrollbars class name' );
    is ( $scrollbars_row->[3], 'nw',         'Table scrollbars row default' );
    is ( $scrollbars_row->[4], 'nw',         'Table scrollbars row current' );

    my $fixedrows_row = $table->configure ('-fixedrows');
    is ( $fixedrows_row->[1], 'fixedRows', 'Table fixedrows database name' );
    is ( $fixedrows_row->[2], 'FixedRows', 'Table fixedrows class name' );
    is ( $fixedrows_row->[3], 0,           'Table fixedrows row default' );

    my $fixedcolumns_row = $table->configure ('-fixedcolumns');
    is ( $fixedcolumns_row->[1], 'fixedColumn',  'Table fixedcolumns database name' );
    is ( $fixedcolumns_row->[2], 'FixedColumns', 'Table fixedcolumns class name' );
    is ( $fixedcolumns_row->[3], 0,              'Table fixedcolumns row default' );

    my $takefocus_row = $table->configure ('-takefocus');
    is ( $takefocus_row->[1], 'takeFocus', 'Table takefocus database name' );
    is ( $takefocus_row->[2], 'TakeFocus', 'Table takefocus class name' );
    is ( $takefocus_row->[3], 1,           'Table takefocus row default' );
    is ( $takefocus_row->[4], 1,           'Table takefocus row current' );

    my $highlight_row = $table->configure ('-highlightthickness');
    is ( $highlight_row->[1], 'highlightThickness', 'Table highlightthickness database name' );
    is ( $highlight_row->[2], 'HighlightThickness', 'Table highlightthickness class name' );
    is ( $highlight_row->[3], 2,                    'Table highlightthickness row default' );
    is ( $highlight_row->[4], 2,                    'Table highlightthickness row current' );

    my $lazycells_row = $table->configure ('-lazycells');
    is ( $lazycells_row->[1], 'lazycells', 'Table lazycells database name' );
    is ( $lazycells_row->[2], 'Lazycells', 'Table lazycells class name' );
    is ( $lazycells_row->[3], 0,           'Table lazycells row default' );
    is ( $lazycells_row->[4], 0,           'Table lazycells row current' );

    my @rows      = $table->configure;
    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    ok ( exists $by_option{'-rows'},       'Table configure list exposes rows' );
    ok ( exists $by_option{'-columns'},    'Table configure list exposes columns' );
    ok ( exists $by_option{'-scrollbars'}, 'Table configure list exposes scrollbars' );
    ok ( exists $by_option{'-lazycells'},  'Table configure list exposes lazycells' );
    is ( $by_option{'-rows'}->[3],       10,   'Table configure list rows default' );
    is ( $by_option{'-rows'}->[4],       10,   'Table configure list rows value' );
    is ( $by_option{'-scrollbars'}->[3], 'nw', 'Table configure list scrollbars default' );
    is ( $by_option{'-scrollbars'}->[4], 'nw', 'Table configure list scrollbars value' );
    is ( $by_option{'-takefocus'}->[4],  1,    'Table configure list takefocus value' );
    is ( $by_option{'-highlightthickness'}->[4],
        2, 'Table configure list highlightthickness value' );

    is ( Tk86::Table->ClassInit ($mw), 'Tk86::Table', 'Table ClassInit returns the class' );
    for my $sequence (
        qw(<Configure> <FocusIn> <Up> <Down> <Left> <Right> <Prior> <Next>
        <Home> <End> <4> <5> <Shift-Button-4> <Shift-Button-5>)
        )
    {
        ok ( length( bind_script ( 'Tk86::Table', $sequence ) ),
            "Table ClassInit binds $sequence" );
    }
    ok (
        ( grep { $_ eq 'Tk86::Table' } $table->bindtags ),
        'Table bindtags include the Table class tag'
    );

    $table->pack;
    $mw->update;
    my $xsb = $table->Subwidget ('xscrollbar');
    my $ysb = $table->Subwidget ('yscrollbar');
    isa_ok ( $xsb, 'Tk86::Scrollbar', 'Table default x scrollbar' );
    isa_ok ( $ysb, 'Tk86::Scrollbar', 'Table default y scrollbar' );
    is     ( pack_side ($xsb), 'top',  'Table nw scrollbars place x bar on top' );
    is     ( pack_side ($ysb), 'left', 'Table nw scrollbars place y bar on left' );

    $table->{LayoutPending} = 0;
    $table->eventGenerate ( '<Configure>', -width => 160, -height => 100, -when => 'now' );
    ok (
        ( $table->{LayoutPending} // 0 ) & Tk86::Table::_ConfigEvent (),
        'Table Configure class binding queues config layout'
    );
    $mw->updateIdletasks;
    is ( $table->{LayoutPending}, 0, 'Table Configure layout drains on idle' );
    $table->destroy;
}

# 2. Constructor options, configure propagation, and scrollbar sides.
{
    my $table = $mw->Table (
        -rows               => 20,
        -columns            => 15,
        -scrollbars         => 'se',
        -fixedrows          => 1,
        -fixedcolumns       => 2,
        -takefocus          => 0,
        -highlightthickness => 3,
        -lazycells          => 1,
    );
    is ( $table->cget ('-rows'),               20,   'Table constructor rows' );
    is ( $table->cget ('-columns'),            15,   'Table constructor columns' );
    is ( $table->cget ('-scrollbars'),         'se', 'Table constructor scrollbars' );
    is ( $table->cget ('-fixedrows'),          1,    'Table constructor fixedrows' );
    is ( $table->cget ('-fixedcolumns'),       2,    'Table constructor fixedcolumns' );
    is ( $table->cget ('-takefocus'),          0,    'Table constructor takefocus' );
    is ( $table->cget ('-highlightthickness'), 3,    'Table constructor highlightthickness' );
    is ( $table->cget ('-lazycells'),          1,    'Table constructor lazycells' );
    is ( native_cget ( $table, '-highlightthickness' ),
        3, 'Table constructor highlightthickness reaches native frame' );
    is ( native_cget ( $table, '-takefocus' ),
        0, 'Table constructor takefocus reaches native frame' );

    $table->pack;
    $mw->update;
    my $xsb = $table->Subwidget ('xscrollbar');
    my $ysb = $table->Subwidget ('yscrollbar');
    is ( pack_side ($xsb), 'bottom', 'Table se scrollbars place x bar on bottom' );
    is ( pack_side ($ysb), 'right',  'Table se scrollbars place y bar on right' );

    $table->configure ( -scrollbars => 'nw' );
    $mw->update;
    is ( $table->cget ('-scrollbars'), 'nw',   'Table scrollbars reconfigures to nw' );
    is ( pack_side ($xsb),             'top',  'Table scrollbars reconfigure moves x bar to top' );
    is ( pack_side ($ysb),             'left', 'Table scrollbars reconfigure moves y bar to left' );

    $table->configure (
        -rows               => 12,
        -columns            => 8,
        -fixedrows          => 2,
        -fixedcolumns       => 1,
        -takefocus          => 1,
        -highlightthickness => 4,
        -lazycells          => 0,
    );
    is ( $table->cget ('-rows'),               12, 'Table configure rows' );
    is ( $table->cget ('-columns'),            8,  'Table configure columns' );
    is ( $table->cget ('-fixedrows'),          2,  'Table configure fixedrows' );
    is ( $table->cget ('-fixedcolumns'),       1,  'Table configure fixedcolumns' );
    is ( $table->cget ('-takefocus'),          1,  'Table configure takefocus' );
    is ( $table->cget ('-highlightthickness'), 4,  'Table configure highlightthickness' );
    is ( $table->cget ('-lazycells'),          0,  'Table configure lazycells' );
    is ( native_cget ( $table, '-highlightthickness' ),
        4, 'Table configure highlightthickness reaches native frame' );
    is ( native_cget ( $table, '-takefocus' ), 1,
        'Table configure takefocus reaches native frame' );

    is ( scalar( $table->FocusChildren ),
        undef, 'Table FocusChildren hides children when takefocus is on' );
    $table->configure ( -takefocus => 0 );
    is ( native_cget ( $table, '-takefocus' ), 0, 'Table takefocus off reaches native frame' );
    ok ( scalar( $table->FocusChildren ) > 0,
        'Table FocusChildren exposes children when takefocus is off' );

    $table->configure ( -scrollbars => '' );
    $mw->update;
    ok ( !defined( $table->Subwidget ('xscrollbar') ), 'Table empty scrollbars removes x bar' );
    ok ( !defined( $table->Subwidget ('yscrollbar') ), 'Table empty scrollbars removes y bar' );
    $table->destroy;
}

# 3. Class keyboard bindings are installed on Table instances.
{
    my $table = $mw->Table ( -rows => 10, -columns => 10, -scrollbars => '' );
    $table->pack;
    $mw->update;
    ok ( length( bind_script ( 'Tk86::Table', '<Up>' ) ),   'Table Up binding installed' );
    ok ( length( bind_script ( 'Tk86::Table', '<Down>' ) ), 'Table Down binding installed' );
    ok ( length( bind_script ( 'Tk86::Table', '<Home>' ) ), 'Table Home binding installed' );
    ok ( length( bind_script ( 'Tk86::Table', '<End>' ) ),  'Table End binding installed' );
    $table->destroy;
}

$mw->destroy;
done_testing ();
