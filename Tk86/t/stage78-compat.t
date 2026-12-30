use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::After ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw     = Tk86::MainWindow->new ( -title => 'Stage78' );
my $frame  = $mw->Frame     ( -width => 120, -height => 80 )->pack;
my $button = $frame->Button ( -text => 'child' )->pack;
my $entry  = $mw->Entry->pack;
$mw->update;

# 1. Widget winfo, cells, and containing query contracts.
{
    is ( $button->winfo ('parent'),   $frame, 'winfo parent returns widget object' );
    is ( $button->winfo ('toplevel'), $mw,    'winfo toplevel returns widget object' );
    is_deeply ( [ $frame->winfo ('children') ], [$button],
        'winfo children returns widget objects' );
    is ( $button->winfo ('class'),   'Button', 'winfo class returns class name' );
    is ( $button->winfo ('manager'), 'pack',   'winfo manager returns geometry manager' );
    is ( $button->winfo ('exists'),  1,        'winfo exists reports widget existence' );

    my $cells = $button->cells;
    is   ( ref($cells), '', 'cells returns a scalar' );
    like ( $cells, qr/\A\d+\z/, 'cells returns a numeric cell count' );
    is   ( $button->winfo ('cells'),        $cells, 'winfo cells matches cells method' );
    is   ( ref( $button->winfo ('cells') ), '',     'winfo cells stays scalar' );

    my $pointerxy = $button->winfo ('pointerxy');
    is ( ref($pointerxy), 'ARRAY', 'winfo pointerxy scalar returns arrayref' );
    my $rgb = $button->winfo ( 'rgb', 'red' );
    is ( ref($rgb), 'ARRAY', 'winfo rgb scalar returns arrayref' );

    my $x    = $button->rootx + 1;
    my $y    = $button->rooty + 1;
    my $over = $mw->containing ( $x, $y );
    is ( $over,                      $button, 'containing returns widget object' );
    is ( $mw->Containing ( $x, $y ), $over,   'Containing matches containing' );
}

# 2. update, updateIdletasks, idletasks, and updateWidgets contracts.
{
    is ( $button->update,           undef, 'Widget update returns undef' );
    is ( $button->idletasks,        undef, 'Widget idletasks returns undef' );
    is ( $button->updateIdletasks,  undef, 'Widget updateIdletasks returns undef' );
    is ( $mw->update,               undef, 'MainWindow update returns undef' );
    is ( $mw->updateIdletasks,      undef, 'MainWindow updateIdletasks returns undef' );
    is ( Tk86::idletasks ($mw),     undef, 'Tk idletasks returns undef' );
    is ( Tk86::updateWidgets ($mw), $mw,   'Tk updateWidgets returns the widget' );

    my $top = $mw->Toplevel;
    is ( $top->update,          undef, 'Toplevel update returns undef' );
    is ( $top->updateIdletasks, undef, 'Toplevel updateIdletasks returns undef' );
    $top->destroy;

    my $idle = 0;
    $mw->afterIdle ( sub { $idle++; return } );
    $mw->updateIdletasks;
    is ( $idle, 1, 'updateIdletasks runs pending idle callback' );
}

# 3. Widget after/afterIdle objects, afterInfo, and Receive rejection.
{
    my $hits  = 0;
    my $after = $mw->after ( 1000, sub { $hits++; return } );
    isa_ok ( $after, 'Tk86::After', 'Widget after returns After object' );
    is ( $after->time,            1000,   'After time query' );
    is ( $after->time (40),       40,     'After time setter updates interval and returns time' );
    is ( $mw->afterInfo ($after), 'once', 'afterInfo object scalar returns once mode' );
    my @info = $mw->afterInfo ($after);
    is     ( scalar(@info), 3, 'afterInfo object list has three fields' );
    isa_ok ( $info[0], 'Tk86::Callback', 'afterInfo callback field is Callback object' );
    is     ( $info[1], 40,     'afterInfo time field matches' );
    is     ( $info[2], 'once', 'afterInfo mode field matches' );

    my @ids = $mw->afterInfo;
    ok (
        ( grep { defined($_) && $_ eq $after->{id} } @ids ),
        'afterInfo no-arg list includes pending timer id'
    );
    is ( scalar $mw->afterInfo, undef, 'afterInfo no-arg scalar returns undef' );

    my $cancel_result = $mw->afterCancel ($after);
    is ( $cancel_result, $after, 'afterCancel object returns the After object' );
    for ( 1 .. 4 ) {
        $mw->update;
        select undef, undef, undef, 0.005;
    }
    is ( $hits, 0, 'cancelled After timer does not fire' );

    my $fired    = $mw->after ( 10, sub { $hits++; return } );
    my $deadline = time + 2;
    while ( !$hits && time < $deadline ) {
        $mw->update;
        select undef, undef, undef, 0.005;
    }
    is ( $hits,                   1,      'Widget after object fires its callback' );
    is ( $mw->afterInfo ($fired), 'once', 'afterInfo retains once mode after firing' );

    my $idle_hits = 0;
    my $idle_obj  = $mw->afterIdle ( sub { $idle_hits++; return } );
    isa_ok ( $idle_obj, 'Tk86::After', 'Widget afterIdle returns After object' );
    is     ( $mw->afterInfo ($idle_obj), 'once', 'afterIdle object reports once mode' );
    $mw->updateIdletasks;
    is ( $idle_hits,                 1,      'afterIdle object runs callback' );
    is ( $mw->afterInfo ($idle_obj), 'once', 'afterIdle mode remains once after firing' );

    my $repeat_hits = 0;
    my $repeat_obj  = $mw->repeat ( 1000, sub { $repeat_hits++; return } );
    isa_ok ( $repeat_obj, 'Tk86::After', 'Widget repeat returns After object' );
    is     ( $mw->afterInfo ($repeat_obj), 'repeat', 'repeat After reports repeat mode' );
    $repeat_obj->cancel;

    my $cancel_hits = 0;
    my $cancel_obj  = $mw->after ( 1000, sub { $cancel_hits++; return } );
    is ( $mw->after ( 'cancel', $cancel_obj ), undef, 'after cancel list form returns undef' );
    $mw->update;
    is ( $cancel_hits, 0, 'after cancel list form cancels timer' );

    my $receive_ok;
    {
        local $SIG{__WARN__} = sub { return };
        $receive_ok = eval { $button->Receive ('probe'); 1 };
    }
    ok   ( !$receive_ok, 'Widget Receive rejects send' );
    like ( $@, qr/Tk86 rejects send/, 'Widget Receive error reports rejected send' );
}

# 4. MainWindow wm query/setter returns and protocol list contracts.
{
    my $saved_title = $mw->title;
    is ( $mw->title ('Stage78 Renamed'), undef, 'MainWindow title setter returns undef' );
    is ( $mw->title,      'Stage78 Renamed',    'MainWindow title query returns new title' );
    is ( $mw->title (''), undef,                'MainWindow empty title setter returns undef' );
    is ( $mw->title,      '', 'MainWindow empty title query stays defined empty string' );
    $mw->title ($saved_title);

    is   ( $mw->geometry ('300x200+20+20'), undef, 'MainWindow geometry setter returns undef' );
    like ( $mw->geometry, qr/^\d+x\d+[+-]-?\d+[+-]-?\d+$/, 'MainWindow geometry query' );

    is ( $mw->attributes ( '-alpha', 1.0 ), undef, 'MainWindow attributes setter returns undef' );
    is ( ref( $mw->attributes ),    'ARRAY', 'MainWindow attributes query returns arrayref' );
    is ( $mw->overrideredirect (0), undef,   'MainWindow overrideredirect setter returns undef' );
    is ( $mw->overrideredirect,     0,       'MainWindow overrideredirect query' );
    is ( $mw->resizable ( 1, 1 ),   undef,   'MainWindow resizable setter returns undef' );
    is_deeply ( $mw->resizable, [ 1, 1 ], 'MainWindow resizable query' );
    is        ( $mw->minsize ( 120, 100 ), undef, 'MainWindow minsize setter returns undef' );
    is_deeply ( $mw->minsize, [ 120, 100 ], 'MainWindow minsize query' );
    is        ( $mw->maxsize ( 800, 600 ), undef, 'MainWindow maxsize setter returns undef' );
    is_deeply ( $mw->maxsize, [ 800, 600 ], 'MainWindow maxsize query' );
    is ( $mw->positionfrom ('user'),    undef,  'MainWindow positionfrom setter returns undef' );
    is ( $mw->positionfrom,             'user', 'MainWindow positionfrom query' );
    is ( $mw->sizefrom ('user'),        undef,  'MainWindow sizefrom setter returns undef' );
    is ( $mw->sizefrom,                 'user', 'MainWindow sizefrom query' );
    is ( $mw->iconname,                 '', 'MainWindow iconname default is defined empty string' );
    is ( $mw->iconname ('Stage78Icon'), undef,         'MainWindow iconname setter returns undef' );
    is ( $mw->iconname,                 'Stage78Icon', 'MainWindow iconname query' );
    is ( $mw->iconname (''), undef, 'MainWindow empty iconname setter returns undef' );
    is ( $mw->iconname,      '',    'MainWindow empty iconname query stays defined empty string' );

    is ( $mw->withdraw,  undef,       'MainWindow withdraw returns undef' );
    is ( $mw->state,     'withdrawn', 'MainWindow state after withdraw' );
    is ( $mw->deiconify, undef,       'MainWindow deiconify returns undef' );
    is ( $mw->state,     'normal',    'MainWindow state after deiconify' );

    is ( $mw->iconbitmap,      undef, 'MainWindow unset iconbitmap returns undef' );
    is ( $mw->iconmask,        undef, 'MainWindow unset iconmask returns undef' );
    is ( $mw->iconwindow,      undef, 'MainWindow unset iconwindow returns undef' );
    is ( $mw->client,          undef, 'MainWindow unset client returns undef' );
    is ( $mw->colormapwindows, undef, 'MainWindow unset colormapwindows returns undef' );
    is ( $mw->iconposition,    undef, 'MainWindow unset iconposition returns undef' );
    is ( $mw->wm ( 'title', 'Stage78 Wm' ), undef,        'wm title setter returns undef' );
    is ( $mw->wm ('title'),                 'Stage78 Wm', 'wm title query returns title' );
    is ( $mw->wm ('command'),               undef,   'wm command query returns undef when unset' );
    is ( ref( $mw->wmStackorder ),          'ARRAY', 'MainWindow wmStackorder returns arrayref' );
    is ( ref( $mw->wm ('stackorder') ),     'ARRAY', 'wm stackorder query returns arrayref' );

    my $hits = 0;
    is ( $mw->protocol ( 'WM_DELETE_WINDOW', sub { $hits++; return } ),
        undef, 'protocol setter returns undef' );
    is ( ref( $mw->protocol ('WM_DELETE_WINDOW') ), 'CODE', 'protocol getter returns callback' );
    my $names = $mw->protocol;
    is ( ref($names), 'ARRAY', 'protocol no-arg scalar returns arrayref' );
    ok (
        ( grep { $_ eq 'WM_DELETE_WINDOW' } @{$names} ),
        'protocol name list includes registered protocol'
    );
    my @list_names = $mw->protocol;
    ok (
        ( grep { $_ eq 'WM_DELETE_WINDOW' } @list_names ),
        'protocol no-arg list includes registered protocol'
    );
    my $wm_names = $mw->wm ('protocol');
    is ( ref($wm_names), 'ARRAY', 'wm protocol query returns arrayref' );
    ok (
        ( grep { $_ eq 'WM_DELETE_WINDOW' } @{$wm_names} ),
        'wm protocol query includes registered protocol'
    );
    is ( $mw->protocol ( 'WM_DELETE_WINDOW', '' ), undef, 'protocol clear returns undef' );
    is ( $mw->protocol ('WM_DELETE_WINDOW'), undef, 'protocol getter returns undef after clear' );
    my @cleared_names = $mw->protocol;
    ok ( !( grep { $_ eq 'WM_DELETE_WINDOW' } @cleared_names ),
        'protocol list omits cleared protocol' );
}

# 5. Toplevel wm query/setter return contracts and dispatch.
{
    my $top  = $mw->Toplevel;
    my $top2 = $mw->Toplevel;

    for my $method (
        qw(iconbitmap iconmask iconwindow client colormapwindows group transient
        positionfrom sizefrom aspect)
        )
    {
        is ( $top->$method, undef, "Toplevel unset $method returns undef" );
    }
    is ( $top->iconname,       '',    'Toplevel iconname default is defined empty string' );
    is ( $top->protocol,       undef, 'Toplevel empty protocol query returns undef' );
    is ( $top->wm ('command'), undef, 'Toplevel unset wm command returns undef' );

    is ( $top->transient ($top2), undef,         'Toplevel transient setter returns undef' );
    is ( $top->transient,         $top2,         'Toplevel transient query returns master widget' );
    is ( $top->group ($mw),       undef,         'Toplevel group setter returns undef' );
    is ( $top->group,             $mw->PathName, 'Toplevel group query returns leader path' );
    is ( $top->aspect ( 1, 1, 1, 1 ), undef,     'Toplevel aspect setter returns undef' );
    is_deeply ( $top->aspect, [ 1, 1, 1, 1 ], 'Toplevel aspect query' );
    is ( $top->positionfrom ('user'), undef,         'Toplevel positionfrom setter returns undef' );
    is ( $top->positionfrom,          'user',        'Toplevel positionfrom query' );
    is ( $top->sizefrom ('user'),     undef,         'Toplevel sizefrom setter returns undef' );
    is ( $top->sizefrom,              'user',        'Toplevel sizefrom query' );
    is ( $top->title ('Stage78 Top'), undef,         'Toplevel title setter returns undef' );
    is ( $top->title,                 'Stage78 Top', 'Toplevel title query' );
    is ( $top->wm ( 'title', 'Stage78 Top Wm' ), undef, 'Toplevel wm title setter returns undef' );
    is ( $top->wm ('title'),                     'Stage78 Top Wm', 'Toplevel wm title query' );
    is ( $top->iconname ('Stage78TopIcon'),      undef, 'Toplevel iconname setter returns undef' );
    is ( $top->iconname,      'Stage78TopIcon', 'Toplevel iconname query' );
    is ( $top->iconname (''), undef,            'Toplevel empty iconname setter returns undef' );
    is ( $top->iconname,  '',          'Toplevel empty iconname query stays defined empty string' );
    is ( $top->withdraw,  undef,       'Toplevel withdraw returns undef' );
    is ( $top->state,     'withdrawn', 'Toplevel state after withdraw' );
    is ( $top->deiconify, undef,       'Toplevel deiconify returns undef' );
    is ( $top->state,     'normal',    'Toplevel state after deiconify' );

    is ( $top->protocol ( 'WM_DELETE_WINDOW', sub { return } ),
        undef, 'Toplevel protocol setter returns undef' );
    is ( ref( $top->protocol ('WM_DELETE_WINDOW') ),
        'CODE', 'Toplevel protocol getter returns callback' );
    is ( $top->protocol ( 'WM_DELETE_WINDOW', '' ),
        undef, 'Toplevel protocol clear returns undef' );
    is ( $top->protocol ('WM_DELETE_WINDOW'),
        undef, 'Toplevel protocol getter returns undef after clear' );

    $top->destroy;
    $top2->destroy;
}

$mw->destroy;
done_testing ();
