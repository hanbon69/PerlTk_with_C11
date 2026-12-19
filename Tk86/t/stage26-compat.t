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

# 1. ProgressBar Tk 8.4 defaults, metadata, and ClassInit bindings.
{
    my $bar = $mw->ProgressBar;
    is ( $bar->cget ('-width'),              0,        'ProgressBar width default' );
    is ( $bar->cget ('-length'),             0,        'ProgressBar length default' );
    is ( $bar->cget ('-from'),               0,        'ProgressBar from default' );
    is ( $bar->cget ('-to'),                 100,      'ProgressBar to default' );
    is ( $bar->cget ('-blocks'),             10,       'ProgressBar blocks default' );
    is ( $bar->cget ('-padx'),               0,        'ProgressBar padx default' );
    is ( $bar->cget ('-pady'),               0,        'ProgressBar pady default' );
    is ( $bar->cget ('-gap'),                1,        'ProgressBar gap default' );
    is ( $bar->cget ('-colors'),             undef,    'ProgressBar colors default' );
    is ( $bar->cget ('-relief'),             'sunken', 'ProgressBar relief default' );
    is ( $bar->cget ('-value'),              0,        'ProgressBar value default' );
    is ( $bar->cget ('-variable'),           undef,    'ProgressBar variable default' );
    is ( $bar->cget ('-anchor'),             'w',      'ProgressBar anchor default' );
    is ( $bar->cget ('-resolution'),         1,        'ProgressBar resolution default' );
    is ( $bar->cget ('-highlightthickness'), 0,        'ProgressBar highlightthickness default' );
    is ( $bar->cget ('-troughcolor'),        'grey55', 'ProgressBar troughcolor default' );
    is ( $bar->cget ('-foreground'),         'Black',  'ProgressBar foreground default' );
    is ( $bar->cget ('-fg'),                 'Black',  'ProgressBar fg alias default' );
    is ( native_cget ( $bar, '-relief' ),    'sunken', 'ProgressBar relief reaches Canvas' );
    is ( native_cget ( $bar, '-highlightthickness' ),
        0, 'ProgressBar highlightthickness reaches Canvas' );
    is ( native_cget ( $bar, '-borderwidth' ), 0,   'ProgressBar borderwidth default' );
    is ( native_cget ( $bar, '-width' ),       101, 'ProgressBar default length geometry' );
    is ( native_cget ( $bar, '-height' ),      10,  'ProgressBar default width geometry' );

    my $width_row = $bar->configure ('-width');
    is ( $width_row->[0], '-width', 'ProgressBar width row option' );
    is ( $width_row->[1], 'width',  'ProgressBar width row database name' );
    is ( $width_row->[2], 'Width',  'ProgressBar width row class name' );
    is ( $width_row->[3], 0,        'ProgressBar width row default' );
    is ( $width_row->[4], 0,        'ProgressBar width row current' );

    my $length_row = $bar->configure ('-length');
    is ( $length_row->[1], 'length', 'ProgressBar length row database name' );
    is ( $length_row->[2], 'Length', 'ProgressBar length row class name' );
    is ( $length_row->[3], 0,        'ProgressBar length row default' );
    is ( $length_row->[4], 0,        'ProgressBar length row current' );

    my $padx_row = $bar->configure ('-padx');
    is ( $padx_row->[1], 'padX', 'ProgressBar padx database name' );
    is ( $padx_row->[2], 'Pad',  'ProgressBar padx class name' );
    my $pady_row = $bar->configure ('-pady');
    is ( $pady_row->[1], 'padY', 'ProgressBar pady database name' );
    is ( $pady_row->[2], 'Pad',  'ProgressBar pady class name' );

    my $relief_row = $bar->configure ('-relief');
    is ( $relief_row->[1], 'relief', 'ProgressBar relief database name' );
    is ( $relief_row->[2], 'Relief', 'ProgressBar relief class name' );
    is ( $relief_row->[3], 'sunken', 'ProgressBar relief row default' );
    is ( $relief_row->[4], 'sunken', 'ProgressBar relief row current' );

    my $anchor_row = $bar->configure ('-anchor');
    is ( $anchor_row->[1], 'anchor', 'ProgressBar anchor database name' );
    is ( $anchor_row->[2], 'Anchor', 'ProgressBar anchor class name' );
    is ( $anchor_row->[3], 'w',      'ProgressBar anchor row default' );
    is ( $anchor_row->[4], 'w',      'ProgressBar anchor row current' );

    my $highlight_row = $bar->configure ('-highlightthickness');
    is ( $highlight_row->[1], 'highlightThickness',
        'ProgressBar highlightthickness database name' );
    is ( $highlight_row->[2], 'HighlightThickness', 'ProgressBar highlightthickness class name' );
    is ( $highlight_row->[3], 0,                    'ProgressBar highlightthickness row default' );
    is ( $highlight_row->[4], 0,                    'ProgressBar highlightthickness row current' );

    my $trough_row = $bar->configure ('-troughcolor');
    is ( $trough_row->[1], 'troughColor', 'ProgressBar troughcolor database name' );
    is ( $trough_row->[2], 'Background',  'ProgressBar troughcolor class name' );
    is ( $trough_row->[3], 'grey55',      'ProgressBar troughcolor row default' );
    is ( $trough_row->[4], 'grey55',      'ProgressBar troughcolor row current' );

    my $foreground_row = $bar->configure ('-foreground');
    is ( $foreground_row->[1], 'foreground', 'ProgressBar foreground database name' );
    is ( $foreground_row->[2], 'Foreground', 'ProgressBar foreground class name' );
    is ( $foreground_row->[3], 'Black',      'ProgressBar foreground row default' );
    is ( $foreground_row->[4], 'Black',      'ProgressBar foreground row current' );
    my $fg_row = $bar->configure ('-fg');
    is ( $fg_row->[0], '-fg',   'ProgressBar fg alias row option' );
    is ( $fg_row->[3], 'Black', 'ProgressBar fg alias row default' );
    is ( $fg_row->[4], 'Black', 'ProgressBar fg alias row current' );

    my @rows      = $bar->configure;
    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    ok ( exists $by_option{'-width'},       'ProgressBar configure list exposes width' );
    ok ( exists $by_option{'-length'},      'ProgressBar configure list exposes length' );
    ok ( exists $by_option{'-padx'},        'ProgressBar configure list exposes padx' );
    ok ( exists $by_option{'-pady'},        'ProgressBar configure list exposes pady' );
    ok ( exists $by_option{'-troughcolor'}, 'ProgressBar configure list exposes troughcolor' );
    is ( $by_option{'-width'}->[3],      0,        'ProgressBar configure list width default' );
    is ( $by_option{'-width'}->[4],      0,        'ProgressBar configure list width value' );
    is ( $by_option{'-relief'}->[3],     'sunken', 'ProgressBar configure list relief default' );
    is ( $by_option{'-relief'}->[4],     'sunken', 'ProgressBar configure list relief value' );
    is ( $by_option{'-foreground'}->[4], 'Black',  'ProgressBar configure list foreground value' );

    is (
        Tk86::ProgressBar->ClassInit ($mw),
        'Tk86::ProgressBar',
        'ProgressBar ClassInit returns the class'
    );
    for my $sequence (
        qw(<Configure> <Up> <Down> <Left> <Right> <Prior> <Next>
        <Home> <End> <4> <5> <Shift-Button-4> <Shift-Button-5>)
        )
    {
        ok ( length( bind_script ( 'Tk86::ProgressBar', $sequence ) ),
            "ProgressBar ClassInit binds $sequence" );
    }
    ok (
        ( grep { $_ eq 'Tk86::ProgressBar' } $bar->bindtags ),
        'ProgressBar bindtags include the ProgressBar class tag'
    );

    $bar->pack;
    $mw->update;
    $bar->{layout_pending} = 0;
    $bar->eventGenerate ( '<Configure>', -width => 120, -height => 30, -when => 'now' );
    ok ( ( $bar->{layout_pending} // 0 ) & 1,
        'ProgressBar Configure class binding queues color layout' );
    $mw->updateIdletasks;
    is ( $bar->{layout_pending}, undef, 'ProgressBar Configure layout drains on idle' );
    $bar->destroy;
}

# 2. Constructor options, configure propagation, and native geometry.
{
    my $bar = $mw->ProgressBar (
        -width              => 20,
        -length             => 200,
        -from               => 10,
        -to                 => 110,
        -blocks             => 5,
        -padx               => 3,
        -pady               => 2,
        -gap                => 2,
        -colors             => [ 0, 'red', 50, 'blue' ],
        -relief             => 'raised',
        -anchor             => 'e',
        -resolution         => 5,
        -highlightthickness => 2,
        -troughcolor        => '#123456',
        -foreground         => '#abcdef',
        -value              => 60,
        -borderwidth        => 3,
    );
    is ( $bar->cget ('-width'),  20,  'ProgressBar constructor width' );
    is ( $bar->cget ('-length'), 200, 'ProgressBar constructor length' );
    is ( $bar->cget ('-from'),   10,  'ProgressBar constructor from' );
    is ( $bar->cget ('-to'),     110, 'ProgressBar constructor to' );
    is ( $bar->cget ('-blocks'), 5,   'ProgressBar constructor blocks' );
    is ( $bar->cget ('-padx'),   3,   'ProgressBar constructor padx' );
    is ( $bar->cget ('-pady'),   2,   'ProgressBar constructor pady' );
    is ( $bar->cget ('-gap'),    2,   'ProgressBar constructor gap' );
    is_deeply ( $bar->cget ('-colors'), [ 0, 'red', 50, 'blue' ],
        'ProgressBar constructor colors' );
    is ( $bar->cget ('-relief'),             'raised', 'ProgressBar constructor relief' );
    is ( $bar->cget ('-anchor'),             'e',      'ProgressBar constructor anchor' );
    is ( $bar->cget ('-resolution'),         5,        'ProgressBar constructor resolution' );
    is ( $bar->cget ('-highlightthickness'), 2, 'ProgressBar constructor highlightthickness' );
    is ( $bar->cget ('-troughcolor'),        '#123456', 'ProgressBar constructor troughcolor' );
    is ( $bar->cget ('-foreground'),         '#abcdef', 'ProgressBar constructor foreground' );
    is ( $bar->cget ('-value'),              60,        'ProgressBar constructor value' );
    is ( native_cget ( $bar, '-relief' ),
        'raised', 'ProgressBar constructor relief reaches Canvas' );
    is ( native_cget ( $bar, '-highlightthickness' ),
        2, 'ProgressBar constructor highlight reaches Canvas' );
    is ( native_cget ( $bar, '-borderwidth' ),
        3, 'ProgressBar constructor borderwidth reaches Canvas' );
    is ( native_cget ( $bar, '-width' ),  200, 'ProgressBar horizontal constructor width' );
    is ( native_cget ( $bar, '-height' ), 20,  'ProgressBar horizontal constructor height' );

    $bar->configure (
        -width              => 30,
        -length             => 150,
        -from               => 20,
        -to                 => 220,
        -blocks             => 4,
        -padx               => 1,
        -pady               => 4,
        -gap                => 3,
        -colors             => [ 0, 'green', 100, 'yellow' ],
        -relief             => 'sunken',
        -anchor             => 's',
        -resolution         => 10,
        -highlightthickness => 1,
        -troughcolor        => '#654321',
        -foreground         => '#112233',
        -borderwidth        => 2,
    );
    is ( $bar->cget ('-width'),  30,  'ProgressBar configure width' );
    is ( $bar->cget ('-length'), 150, 'ProgressBar configure length' );
    is ( $bar->cget ('-from'),   20,  'ProgressBar configure from' );
    is ( $bar->cget ('-to'),     220, 'ProgressBar configure to' );
    is ( $bar->cget ('-blocks'), 4,   'ProgressBar configure blocks' );
    is ( $bar->cget ('-padx'),   1,   'ProgressBar configure padx' );
    is ( $bar->cget ('-pady'),   4,   'ProgressBar configure pady' );
    is ( $bar->cget ('-gap'),    3,   'ProgressBar configure gap' );
    is_deeply (
        $bar->cget ('-colors'),
        [ 0, 'green', 100, 'yellow' ],
        'ProgressBar configure colors'
    );
    is ( $bar->cget ('-relief'),             'sunken', 'ProgressBar configure relief' );
    is ( $bar->cget ('-anchor'),             's',      'ProgressBar configure anchor' );
    is ( $bar->cget ('-resolution'),         10,       'ProgressBar configure resolution' );
    is ( $bar->cget ('-highlightthickness'), 1,        'ProgressBar configure highlightthickness' );
    is ( $bar->cget ('-troughcolor'),     '#654321', 'ProgressBar configure troughcolor' );
    is ( $bar->cget ('-foreground'),      '#112233', 'ProgressBar configure foreground' );
    is ( $bar->cget ('-value'),           60,        'ProgressBar configure keeps explicit value' );
    is ( native_cget ( $bar, '-relief' ), 'sunken', 'ProgressBar configure relief reaches Canvas' );
    is ( native_cget ( $bar, '-highlightthickness' ),
        1, 'ProgressBar configure highlight reaches Canvas' );
    is ( native_cget ( $bar, '-borderwidth' ),
        2, 'ProgressBar configure borderwidth reaches Canvas' );
    is ( native_cget ( $bar, '-width' ),  30,  'ProgressBar vertical configure width' );
    is ( native_cget ( $bar, '-height' ), 150, 'ProgressBar vertical configure height' );

    $bar->configure ( -fg => '#445566' );
    is ( $bar->cget ('-foreground'), '#445566', 'ProgressBar -fg configures foreground' );
    is ( $bar->cget ('-fg'),         '#445566', 'ProgressBar -fg reflects in alias' );
    $bar->configure ( -foreground => '#778899' );
    is ( $bar->cget ('-fg'),         '#778899', 'ProgressBar foreground configures alias' );
    is ( $bar->cget ('-foreground'), '#778899', 'ProgressBar foreground reconfigures' );

    my $before_highlight = $bar->ReqWidth;
    $bar->configure ( -highlightthickness => 4 );
    $mw->updateIdletasks;
    cmp_ok ( $bar->ReqWidth, '>', $before_highlight,
        'ProgressBar highlightthickness change recomputes geometry' );
    is ( $bar->cget ('-highlightthickness'), 4, 'ProgressBar highlightthickness reconfigures' );
    $bar->destroy;
}

# 3. Default value follows from when no explicit value is set.
{
    my $bar = $mw->ProgressBar ( -from => 10, -to => 50 );
    is ( $bar->cget ('-value'), 10, 'ProgressBar unset value starts at from' );
    is ( $bar->value,           10, 'ProgressBar value getter starts at from' );
    $bar->configure ( -from => 20 );
    is ( $bar->cget ('-value'), 20, 'ProgressBar unset value follows configured from' );
    $bar->configure ( -to => 80 );
    is ( $bar->cget ('-value'), 20, 'ProgressBar unset value keeps from after to change' );
    $bar->value (35);
    is ( $bar->cget ('-value'), 35, 'ProgressBar explicit value overrides from' );
    $bar->configure ( -from => 30 );
    is ( $bar->cget ('-value'), 35, 'ProgressBar explicit value survives from change' );
    $bar->destroy;

    my $variable_value = 0;
    my $linked         = $mw->ProgressBar ( -from => 5, -to => 95, -variable => \$variable_value );
    ok ( defined( tied($variable_value) ), 'ProgressBar linked variable is tied' );
    is ( $linked->cget ('-variable'),
        \$variable_value, 'ProgressBar cget variable returns the scalar reference' );
    $variable_value = 42;
    is ( $linked->cget ('-value'), 42, 'ProgressBar linked variable updates value' );
    $linked->destroy;
    ok ( !defined( tied($variable_value) ), 'ProgressBar destroy releases linked variable' );
}

# 4. Default drawing uses the configured foreground and colors.
{
    my $bar = $mw->ProgressBar (
        -from   => 0,
        -to     => 100,
        -value  => 25,
        -blocks => 1,
        -gap    => 0,
        -length => 100,
        -width  => 20,
    );
    $bar->pack;
    $mw->update;
    my @items = Tk86::splitList ( $bar->find ('all') );
    is ( scalar @items, 2, 'ProgressBar draws trough and one filled block' );
    is ( $bar->itemCget ( $items[-1], '-fill' ),
        'Black', 'ProgressBar filled block uses default foreground' );
    $bar->configure ( -fg => 'red' );
    @items = Tk86::splitList ( $bar->find ('all') );
    is ( $bar->itemCget ( $items[-1], '-fill' ), 'red', 'ProgressBar filled block follows -fg' );
    $bar->configure ( -colors => [ 0, 'green', 50, 'blue' ] );
    @items = Tk86::splitList ( $bar->find ('all') );
    is ( $bar->itemCget ( $items[-1], '-fill' ),
        'green', 'ProgressBar filled block uses color stops' );
    is ( $bar->cget ('-troughcolor'), 'grey55', 'ProgressBar troughcolor remains default' );
    $bar->destroy;
}

$mw->destroy;
done_testing ();
