use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Wm       ();
use Tk86::Callback ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new ( -title => 'Tk86 stage101' );
my $top  = $mw->Toplevel;
my $top2 = $mw->Toplevel;
$top->withdraw;
$top2->withdraw;

# 1. Wm class method availability and basic geometry/size/window state contracts.
{
    for my $method (
        qw(wmAspect wmAttributes wmClient wmColormapwindows wmCommand wmDeiconify
        wmFocusmodel wmGeometry wmGrid wmGroup wmIconbitmap wmIconify wmIconmask
        wmIconname wmIconposition wmIconwindow wmMaxsize wmMinsize wmOverrideredirect
        wmPositionfrom wmProtocol wmResizable wmSizefrom wmStackorder wmState
        wmTitle wmTransient wmWithdraw)
        )
    {
        ok ( $top->can ($method), "Toplevel exposes $method" );
    }
    ok ( $top->can ('wmManage'),    'Toplevel exposes wmManage extension' );
    ok ( $top->can ('wmForget'),    'Toplevel exposes wmForget extension' );
    ok ( $top->can ('wmIconphoto'), 'Toplevel exposes wmIconphoto extension' );

    is ( $top->state (),    'withdrawn', 'Toplevel starts withdrawn' );
    is ( $top->deiconify,   undef,       'deiconify returns undef' );
    is ( $top->state (),    'normal',    'deiconify changes state to normal' );
    is ( $top->withdraw,    undef,       'withdraw returns undef' );
    is ( $top->state (),    'withdrawn', 'withdraw changes state to withdrawn' );
    is ( $top->wmWithdraw,  undef,       'wmWithdraw returns undef' );
    is ( $top->wmDeiconify, undef,       'wmDeiconify returns undef' );
    is ( $top->wmWithdraw,  undef,       'wmWithdraw returns undef again' );

    is ( $top->aspect ( 1, 2, 3, 4 ), undef, 'aspect setter returns undef' );
    my $aspect = $top->aspect;
    is_deeply ( $aspect, [ 1, 2, 3, 4 ], 'aspect scalar query arrayref' );

    is   ( $top->geometry ('300x200+10+20'), undef, 'geometry setter returns undef' );
    like ( $top->geometry, qr/\A\d+x\d+\+10\+20\z/, 'geometry query keeps requested position' );
    is   ( $top->wmGeometry ('301x201+11+21'), undef, 'wmGeometry setter returns undef' );
    like ( $top->wmGeometry, qr/\A\d+x\d+\+11\+21\z/, 'wmGeometry query keeps requested position' );

    is ( $top->positionfrom ('user'), undef,    'positionfrom setter returns undef' );
    is ( $top->positionfrom (),       'user',   'positionfrom query' );
    is ( $top->sizefrom ('user'),     undef,    'sizefrom setter returns undef' );
    is ( $top->sizefrom (),           'user',   'sizefrom query' );
    is ( $top->focusmodel ('active'), undef,    'focusmodel setter returns undef' );
    is ( $top->focusmodel (),         'active', 'focusmodel query' );

    is ( $top->resizable ( 1, 0 ), undef, 'resizable setter returns undef' );
    my $resizable = $top->resizable;
    is_deeply ( $resizable, [ 1, 0 ], 'resizable scalar query arrayref' );
    is        ( $top->minsize ( 100, 120 ), undef, 'minsize setter returns undef' );
    my $minsize = $top->minsize;
    is_deeply ( $minsize, [ 100, 120 ], 'minsize query arrayref' );
    is        ( $top->maxsize ( 800, 700 ), undef, 'maxsize setter returns undef' );
    my $maxsize = $top->maxsize;
    is_deeply ( $maxsize, [ 800, 700 ], 'maxsize query arrayref' );

    is ( $top->wmGrid ( 10, 20, 30, 40 ), undef, 'wmGrid setter returns undef' );
    my $grid = $top->wmGrid;
    is_deeply ( $grid, [ 10, 20, 30, 40 ], 'wmGrid scalar query arrayref' );

    is ( $top->overrideredirect (1), undef, 'overrideredirect setter one returns undef' );
    is ( $top->overrideredirect (),  1,     'overrideredirect query one' );
    is ( $top->overrideredirect (0), undef, 'overrideredirect setter zero returns undef' );
    is ( $top->overrideredirect (),  0,     'overrideredirect query zero' );
}

# 2. Title, icon, client, group, transient, and list query contracts.
{
    is ( $top->title ('Stage101 Top'), undef,          'title setter returns undef' );
    is ( $top->title (),               'Stage101 Top', 'title query returns title' );
    is ( $top->title (''),             undef,          'title empty setter returns undef' );
    is ( $top->title (),               '',    'title empty query stays defined empty string' );
    is ( $top->title ('Stage101 Top'), undef, 'title restore setter returns undef' );

    is ( $top->iconname ('Stage101Icon'), undef,          'iconname setter returns undef' );
    is ( $top->iconname (),               'Stage101Icon', 'iconname query returns icon name' );
    is ( $top->iconname (''),             undef,          'iconname empty setter returns undef' );
    is ( $top->iconname (),               '', 'iconname empty query stays defined empty string' );

    is ( $top->iconposition ( 12, 13 ), undef, 'iconposition setter returns undef' );
    my $iconposition = $top->iconposition;
    is_deeply ( $iconposition, [ 12, 13 ], 'iconposition query arrayref' );
    is        ( $top->iconposition ('14,15'), undef, 'iconposition comma form returns undef' );
    $iconposition = $top->iconposition;
    is_deeply ( $iconposition, [ 14, 15 ], 'iconposition comma form updates query' );
    is        ( $top->iconposition ('+16+17'), undef, 'iconposition signed form returns undef' );
    $iconposition = $top->iconposition;
    is_deeply ( $iconposition, [ 16, 17 ], 'iconposition signed form updates query' );

    is ( $top->client ('stage101client'), undef,            'client setter returns undef' );
    is ( $top->client (),                 'stage101client', 'client query returns client name' );
    is ( $top->client (''),               undef,            'client clear returns undef' );
    is ( $top->client (),                 undef,            'client clear query returns undef' );

    is ( $top->colormapwindows ( $top2->PathName ), undef, 'colormapwindows setter returns undef' );
    my $colormapwindows = $top->colormapwindows;
    is_deeply ( $colormapwindows, [ $top2->PathName ], 'colormapwindows query arrayref' );

    is ( $top->transient ($top2),     undef,           'transient setter returns undef' );
    is ( refaddr ( $top->transient ), refaddr ($top2), 'transient query returns master widget' );
    is (
        refaddr ( $top->wm ('transient') ),
        refaddr ($top2),
        'wm transient query returns master widget'
    );
    is ( $top->transient (''), undef, 'transient clear returns undef' );
    is ( $top->transient (),   undef, 'transient clear query returns undef' );

    is ( $top->group ($mw), undef,         'group setter returns undef' );
    is ( $top->group (),    $mw->PathName, 'group query returns leader path' );
    is ( $top->group (''),  undef,         'group clear returns undef' );
    is ( $top->group (),    undef,         'group clear query returns undef' );

    for my $method (qw(iconbitmap iconmask iconwindow)) {
        my $unset = eval { $top->$method };
        is ( $unset,             undef, "unset $method query returns undef" );
        is ( $top->$method (''), undef, "$method empty setter returns undef" );
        is ( $top->$method,      undef, "$method empty query returns undef" );
    }
}

# 3. Attributes, stackorder, protocol, and command return/query contracts.
{
    my $attrs = $top->attributes;
    is ( ref($attrs), 'ARRAY', 'attributes query returns arrayref' );
    ok (
        scalar(@$attrs) >= 2 && scalar(@$attrs) % 2 == 0,
        'attributes query returns option/value pairs'
    );
    my %attr = @$attrs;
    is ( $attr{'-topmost'}, 0, 'attributes query includes topmost' );
    my $alpha = $top->attributes ('-alpha');
    ok     ( defined($alpha) && $alpha == 1, 'attributes single alpha query' );
    is     ( $top->attributes ( '-alpha', 0.8 ), undef, 'attributes alpha setter returns undef' );
    cmp_ok ( abs( $top->attributes ('-alpha') - 0.8 ),
        '<', 0.01, 'attributes alpha query reflects setter' );
    is ( $top->attributes ( '-alpha', 1.0 ), undef, 'attributes alpha restore returns undef' );

    my $withdrawn_stackorder = $top->stackorder;
    is ( $withdrawn_stackorder, undef, 'withdrawn stackorder scalar returns undef' );
    my @withdrawn_order = $top->stackorder;
    is ( scalar(@withdrawn_order), 0, 'withdrawn stackorder list is empty' );
    my $wm_withdrawn_stackorder = $top->wm ('stackorder');
    is ( $wm_withdrawn_stackorder, undef, 'wm stackorder withdrawn scalar returns undef' );

    $top->deiconify;
    $top->update;
    my $order = $top->stackorder;
    is ( ref($order), 'ARRAY', 'mapped stackorder scalar returns arrayref' );
    ok ( ( grep { $_ eq $top->PathName } @{$order} ), 'mapped stackorder contains the toplevel' );
    my @order_list = $top->stackorder;
    is_deeply ( \@order_list, $order, 'mapped stackorder list matches scalar' );
    $top->withdraw;

    my $empty_protocol = $top->protocol;
    is ( $empty_protocol, undef, 'empty protocol scalar query returns undef' );
    my @empty_protocols = $top->protocol;
    is ( scalar(@empty_protocols), 0, 'empty protocol list query is empty' );
    my $wm_empty_protocol = $top->wm ('protocol');
    is ( $wm_empty_protocol, undef, 'wm empty protocol query returns undef' );

    is ( $top->protocol ( 'WM_DELETE_WINDOW', 'puts del' ),
        undef, 'protocol raw script setter returns undef' );
    my $raw_protocol = $top->protocol ('WM_DELETE_WINDOW');
    isa_ok ( $raw_protocol, 'Tk86::Callback', 'protocol raw script getter wraps callback' );
    is     ( "$raw_protocol", 'puts del', 'protocol raw script callback stringifies to script' );
    my $protocols = $top->protocol;
    is        ( ref($protocols), 'ARRAY', 'protocol scalar query returns arrayref when populated' );
    is_deeply ( $protocols, ['WM_DELETE_WINDOW'], 'protocol query lists registered name' );
    my $wm_protocols = $top->wm ('protocol');
    is_deeply ( $wm_protocols, $protocols, 'wm protocol query matches protocol query' );

    is ( $top->protocol ( 'WM_TAKE_FOCUS', 'puts focus' ),
        undef, 'protocol second raw script setter returns undef' );
    my $both_protocols = $top->protocol;
    is_deeply (
        [ sort @{$both_protocols} ],
        [ 'WM_DELETE_WINDOW', 'WM_TAKE_FOCUS' ],
        'protocol scalar query includes both names'
    );
    my @protocol_list = $top->protocol;
    is_deeply (
        [ sort @protocol_list ],
        [ 'WM_DELETE_WINDOW', 'WM_TAKE_FOCUS' ],
        'protocol list context includes both names'
    );
    is ( $top->protocol ( 'WM_DELETE_WINDOW', '' ), undef, 'protocol clear first returns undef' );
    is ( $top->protocol ( 'WM_TAKE_FOCUS',    '' ), undef, 'protocol clear second returns undef' );
    is ( $top->protocol (), undef, 'protocol query returns undef after all clears' );

    is ( $top->command (), undef, 'unset command scalar query returns undef' );
    my @unset_command = $top->command ();
    is ( scalar(@unset_command), 1,     'unset command list query returns one undef slot' );
    is ( $unset_command[0],      undef, 'unset command list slot is undef' );
    is ( $top->wm ('command'),   undef, 'wm unset command query returns undef' );
    is ( $top->command ('puts stage101'), undef, 'command setter returns undef' );
    is ( $top->command (), 'puts stage101',      'command scalar query returns raw string' );
    is_deeply ( [ $top->command ],
        ['puts stage101'], 'command list context returns single raw string' );
    is ( $top->wm ('command'),             'puts stage101', 'wm command query returns raw string' );
    is ( $top->command ('set stage101 1'), undef, 'multiword command setter returns undef' );
    is ( $top->command (),   'set stage101 1',    'multiword command query stays one string' );
    is ( $top->command (''), undef,               'command clear returns undef' );
    is ( $top->command (),   undef,               'command query returns undef after clear' );
}

# 4. MainWindow delegate and 8.6 manage/forget extension return contracts.
{
    my $saved_title = $mw->title;
    is ( $mw->wmTitle ('Stage101 Main Wm'), undef, 'MainWindow wmTitle setter returns undef' );
    is ( $mw->wmTitle,                      'Stage101 Main Wm', 'MainWindow wmTitle query' );
    is ( $mw->wmTitle ($saved_title), undef,        'MainWindow wmTitle restore returns undef' );
    is ( $mw->title,                  $saved_title, 'MainWindow title follows wmTitle restore' );
    is ( $mw->wmIconname (''), undef, 'MainWindow wmIconname empty setter returns undef' );
    is ( $mw->wmIconname,      '',    'MainWindow wmIconname empty query returns empty string' );

    is ( $top->wmManage, undef, 'wmManage on toplevel returns undef' );
    is ( $top->wmForget, undef, 'wmForget on toplevel returns undef' );
}

$top2->destroy;
$top->destroy;
$mw->destroy;
done_testing ();
