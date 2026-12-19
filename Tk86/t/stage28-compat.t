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

# 1. Pane Tk 8.4 defaults, metadata, ClassInit bindings, and Configure layout.
{
    my $pane = $mw->Pane;
    is ( $pane->cget ('-sticky'),         undef, 'Pane sticky default' );
    is ( $pane->cget ('-gridded'),        undef, 'Pane gridded default' );
    is ( $pane->cget ('-xscrollcommand'), undef, 'Pane xscrollcommand default' );
    is ( $pane->cget ('-yscrollcommand'), undef, 'Pane yscrollcommand default' );
    is ( $pane->cget ('-scrollbars'),     'se',  'Pane scrollbars default' );
    is ( $pane->cget ('-autohidetime'),   0,     'Pane autohidetime default' );

    my $sticky_row = $pane->configure ('-sticky');
    is ( $sticky_row->[0], '-sticky', 'Pane sticky row option' );
    is ( $sticky_row->[1], 'sticky',  'Pane sticky database name' );
    is ( $sticky_row->[2], 'Sticky',  'Pane sticky class name' );
    is ( $sticky_row->[3], undef,     'Pane sticky row default' );
    is ( $sticky_row->[4], undef,     'Pane sticky row current' );

    my $gridded_row = $pane->configure ('-gridded');
    is ( $gridded_row->[1], 'gridded', 'Pane gridded database name' );
    is ( $gridded_row->[2], 'Gridded', 'Pane gridded class name' );
    is ( $gridded_row->[3], undef,     'Pane gridded row default' );
    is ( $gridded_row->[4], undef,     'Pane gridded row current' );

    my $xscroll_row = $pane->configure ('-xscrollcommand');
    is ( $xscroll_row->[1], 'xScrollCommand', 'Pane xscrollcommand database name' );
    is ( $xscroll_row->[2], 'XScrollCommand', 'Pane xscrollcommand class name' );
    is ( $xscroll_row->[3], undef,            'Pane xscrollcommand row default' );

    my $yscroll_row = $pane->configure ('-yscrollcommand');
    is ( $yscroll_row->[1], 'yScrollCommand', 'Pane yscrollcommand database name' );
    is ( $yscroll_row->[2], 'YScrollCommand', 'Pane yscrollcommand class name' );
    is ( $yscroll_row->[3], undef,            'Pane yscrollcommand row default' );

    my $scrollbars_row = $pane->configure ('-scrollbars');
    is ( $scrollbars_row->[1], 'scrollbars', 'Pane scrollbars database name' );
    is ( $scrollbars_row->[2], 'Scrollbars', 'Pane scrollbars class name' );
    is ( $scrollbars_row->[3], 'se',         'Pane scrollbars row default' );
    is ( $scrollbars_row->[4], 'se',         'Pane scrollbars row current' );

    my $autohide_row = $pane->configure ('-autohidetime');
    is ( $autohide_row->[1], 'autoHideTime', 'Pane autohidetime database name' );
    is ( $autohide_row->[2], 'AutoHideTime', 'Pane autohidetime class name' );
    is ( $autohide_row->[3], 0,              'Pane autohidetime row default' );
    is ( $autohide_row->[4], 0,              'Pane autohidetime row current' );

    my @rows      = $pane->configure;
    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    ok ( exists $by_option{'-sticky'},       'Pane configure list exposes sticky' );
    ok ( exists $by_option{'-gridded'},      'Pane configure list exposes gridded' );
    ok ( exists $by_option{'-scrollbars'},   'Pane configure list exposes scrollbars' );
    ok ( exists $by_option{'-autohidetime'}, 'Pane configure list exposes autohidetime' );
    is ( $by_option{'-sticky'}->[3],     undef, 'Pane configure list sticky default' );
    is ( $by_option{'-sticky'}->[4],     undef, 'Pane configure list sticky value' );
    is ( $by_option{'-scrollbars'}->[4], 'se',  'Pane configure list scrollbars value' );

    is ( Tk86::Pane->ClassInit ($mw), 'Tk86::Pane', 'Pane ClassInit returns the class' );
    ok ( length( bind_script ( 'Tk86::Pane', '<Configure>' ) ), 'Pane ClassInit binds Configure' );
    ok ( length( bind_script ( 'Tk86::Pane', '<FocusIn>' ) ),   'Pane ClassInit binds FocusIn' );
    ok (
        ( grep { $_ eq 'Tk86::Pane' } $pane->bindtags ),
        'Pane bindtags include the Pane class tag'
    );

    $pane->pack;
    $mw->update;
    $pane->{LayoutPending} = 0;
    $pane->eventGenerate ( '<Configure>', -width => 220, -height => 120, -when => 'now' );
    ok ( ( $pane->{LayoutPending} // 0 ) & 4,
        'Pane Configure class binding queues layout reason 4' );
    $mw->updateIdletasks;
    is ( $pane->{LayoutPending}, 0, 'Pane Configure layout drains on idle' );
    $pane->destroy;
}

# 2. Pane constructor options, configure propagation, and sticky layout.
{
    my $x_hits = 0;
    my $y_hits = 0;
    my $pane   = $mw->Pane (
        -sticky         => 'nw',
        -gridded        => 'xy',
        -xscrollcommand => sub { $x_hits++ },
        -yscrollcommand => sub { $y_hits++ },
        -scrollbars     => 'oe',
        -autohidetime   => 50,
    );
    is ( $pane->cget ('-sticky'),                'nw',   'Pane constructor sticky' );
    is ( $pane->cget ('-gridded'),               'xy',   'Pane constructor gridded' );
    is ( $pane->cget ('-scrollbars'),            'oe',   'Pane constructor scrollbars' );
    is ( $pane->cget ('-autohidetime'),          50,     'Pane constructor autohidetime' );
    is ( ref( $pane->cget ('-xscrollcommand') ), 'CODE', 'Pane constructor xscrollcommand' );
    is ( ref( $pane->cget ('-yscrollcommand') ), 'CODE', 'Pane constructor yscrollcommand' );
    my $inner  = $pane->Subwidget ('frame');
    my $canvas = $pane->Subwidget ('canvas');
    isa_ok ( $inner, 'Tk86::Frame', 'Pane constructor inner frame' );
    is     ( $pane->slave, $inner, 'Pane slave returns the inner frame' );
    is     ( $canvas->itemCget ( $pane->{_window}, '-anchor' ),
        'nw', 'Pane constructor sticky maps to canvas anchor nw' );

    $pane->configure ( -sticky => 'se', -gridded => 'x' );
    is ( $pane->cget ('-sticky'),  'se', 'Pane configure sticky' );
    is ( $pane->cget ('-gridded'), 'x',  'Pane configure gridded' );
    is ( $canvas->itemCget ( $pane->{_window}, '-anchor' ),
        'se', 'Pane configure sticky updates canvas anchor' );

    $pane->configure ( -sticky => undef, -gridded => undef );
    is ( $pane->cget ('-sticky'),  undef, 'Pane configure sticky can reset to undef' );
    is ( $pane->cget ('-gridded'), undef, 'Pane configure gridded can reset to undef' );
    is ( $canvas->itemCget ( $pane->{_window}, '-anchor' ),
        'center', 'Pane undef sticky centers the inner frame' );

    $pane->configure (
        -xscrollcommand => undef,
        -yscrollcommand => undef,
        -scrollbars     => 'se',
        -autohidetime   => 0,
    );
    is ( $pane->cget ('-xscrollcommand'), undef, 'Pane xscrollcommand resets to undef' );
    is ( $pane->cget ('-yscrollcommand'), undef, 'Pane yscrollcommand resets to undef' );
    is ( $pane->cget ('-scrollbars'),     'se',  'Pane scrollbars reconfigures' );
    is ( $pane->cget ('-autohidetime'),   0,     'Pane autohidetime reconfigures' );
    $pane->destroy;
}

# 3. Tiler Tk 8.4 defaults, metadata, ClassInit bindings, and native options.
{
    my $tiler = $mw->Tiler;
    is ( $tiler->cget ('-rows'),               10,    'Tiler rows default' );
    is ( $tiler->cget ('-columns'),            5,     'Tiler columns default' );
    is ( $tiler->cget ('-takefocus'),          1,     'Tiler takefocus default' );
    is ( $tiler->cget ('-highlightthickness'), 2,     'Tiler highlightthickness default' );
    is ( $tiler->cget ('-yscrollcommand'),     undef, 'Tiler yscrollcommand default' );
    is ( $tiler->cget ('-propagate'),          1,     'Tiler propagate default' );
    is ( native_cget ( $tiler, '-takefocus' ), 1,     'Tiler takefocus reaches the native frame' );
    is ( native_cget ( $tiler, '-highlightthickness' ),
        2, 'Tiler highlightthickness reaches the native frame' );

    my $rows_row = $tiler->configure ('-rows');
    is ( $rows_row->[1], 'rows', 'Tiler rows database name' );
    is ( $rows_row->[2], 'Rows', 'Tiler rows class name' );
    is ( $rows_row->[3], 10,     'Tiler rows row default' );
    is ( $rows_row->[4], 10,     'Tiler rows row current' );

    my $columns_row = $tiler->configure ('-columns');
    is ( $columns_row->[1], 'columns', 'Tiler columns database name' );
    is ( $columns_row->[2], 'Columns', 'Tiler columns class name' );
    is ( $columns_row->[3], 5,         'Tiler columns row default' );
    is ( $columns_row->[4], 5,         'Tiler columns row current' );

    my $takefocus_row = $tiler->configure ('-takefocus');
    is ( $takefocus_row->[1], 'takeFocus', 'Tiler takefocus database name' );
    is ( $takefocus_row->[2], 'TakeFocus', 'Tiler takefocus class name' );
    is ( $takefocus_row->[3], 1,           'Tiler takefocus row default' );
    is ( $takefocus_row->[4], 1,           'Tiler takefocus row current' );

    my $highlight_row = $tiler->configure ('-highlightthickness');
    is ( $highlight_row->[1], 'highlightThickness', 'Tiler highlightthickness database name' );
    is ( $highlight_row->[2], 'HighlightThickness', 'Tiler highlightthickness class name' );
    is ( $highlight_row->[3], 2,                    'Tiler highlightthickness row default' );
    is ( $highlight_row->[4], 2,                    'Tiler highlightthickness row current' );

    my $propagate_row = $tiler->configure ('-propagate');
    is ( $propagate_row->[1], 'propagate', 'Tiler propagate database name' );
    is ( $propagate_row->[2], 'Propagate', 'Tiler propagate class name' );
    is ( $propagate_row->[3], 1,           'Tiler propagate row default' );
    is ( $propagate_row->[4], 1,           'Tiler propagate row current' );

    my @rows      = $tiler->configure;
    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    ok ( exists $by_option{'-rows'},           'Tiler configure list exposes rows' );
    ok ( exists $by_option{'-columns'},        'Tiler configure list exposes columns' );
    ok ( exists $by_option{'-takefocus'},      'Tiler configure list exposes takefocus' );
    ok ( exists $by_option{'-yscrollcommand'}, 'Tiler configure list exposes yscrollcommand' );
    is ( $by_option{'-rows'}->[4],      10, 'Tiler configure list rows value' );
    is ( $by_option{'-takefocus'}->[4], 1,  'Tiler configure list takefocus value' );
    is ( $by_option{'-highlightthickness'}->[4],
        2, 'Tiler configure list highlightthickness value' );

    is ( Tk86::Tiler->ClassInit ($mw), 'Tk86::Tiler', 'Tiler ClassInit returns the class' );
    for my $sequence (qw(<Configure> <FocusIn> <Up> <Down> <Prior> <Next> <4> <5>)) {
        ok ( length( bind_script ( 'Tk86::Tiler', $sequence ) ),
            "Tiler ClassInit binds $sequence" );
    }
    ok (
        ( grep { $_ eq 'Tk86::Tiler' } $tiler->bindtags ),
        'Tiler bindtags include the Tiler class tag'
    );
    $tiler->destroy;
}

# 4. Tiler constructor options, configure propagation, and yscroll reporting.
{
    my ( $first, $last );
    my $tiler = $mw->Tiler (
        -rows               => 2,
        -columns            => 3,
        -takefocus          => 0,
        -highlightthickness => 4,
        -yscrollcommand     => sub { ( $first, $last ) = @_ },
        -propagate          => 0,
    );
    is ( $tiler->cget ('-rows'),                  2,      'Tiler constructor rows' );
    is ( $tiler->cget ('-columns'),               3,      'Tiler constructor columns' );
    is ( $tiler->cget ('-takefocus'),             0,      'Tiler constructor takefocus' );
    is ( $tiler->cget ('-highlightthickness'),    4,      'Tiler constructor highlightthickness' );
    is ( $tiler->cget ('-propagate'),             0,      'Tiler constructor propagate' );
    is ( ref( $tiler->cget ('-yscrollcommand') ), 'CODE', 'Tiler constructor yscrollcommand' );
    is ( native_cget ( $tiler, '-takefocus' ),
        0, 'Tiler constructor takefocus reaches native frame' );
    is ( native_cget ( $tiler, '-highlightthickness' ),
        4, 'Tiler constructor highlightthickness reaches native frame' );
    is ( Tk86::invoke ( 'grid', 'propagate', $tiler->PathName ),
        0, 'Tiler constructor propagate reaches grid' );

    $tiler->configure (
        -rows               => 3,
        -columns            => 4,
        -takefocus          => 1,
        -highlightthickness => 1,
        -propagate          => 1,
    );
    is ( $tiler->cget ('-rows'),               3, 'Tiler configure rows' );
    is ( $tiler->cget ('-columns'),            4, 'Tiler configure columns' );
    is ( $tiler->cget ('-takefocus'),          1, 'Tiler configure takefocus' );
    is ( $tiler->cget ('-highlightthickness'), 1, 'Tiler configure highlightthickness' );
    is ( $tiler->cget ('-propagate'),          1, 'Tiler configure propagate' );
    is ( native_cget ( $tiler, '-takefocus' ), 1,
        'Tiler configure takefocus reaches native frame' );
    is ( native_cget ( $tiler, '-highlightthickness' ),
        1, 'Tiler configure highlightthickness reaches native frame' );
    is ( Tk86::invoke ( 'grid', 'propagate', $tiler->PathName ),
        1, 'Tiler configure propagate reaches grid' );

    my @labels = map { $tiler->Label ( -text => "tile $_" ) } 1 .. 12;
    $tiler->Manage (@labels);
    ok     ( defined($first) && defined($last), 'Tiler yscrollcommand receives fractions' );
    cmp_ok ( $first, '>=', 0, 'Tiler yscrollcommand first fraction is in range' );
    cmp_ok ( $last,  '<=', 1, 'Tiler yscrollcommand last fraction is in range' );
    is     ( $tiler->FocusIn, $tiler, 'Tiler FocusIn returns the tiler' );
    $tiler->destroy;
}

$mw->destroy;
done_testing ();
