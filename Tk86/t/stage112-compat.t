use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Panedwindow ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage112' );

sub build_paned {
    my %args  = @_;
    my $paned = $mw->Panedwindow (
        -orient => 'horizontal',
        -width  => 220,
        -height => 100,
        %args,
    )->pack;
    my $left  = $mw->Frame ( -width => 50, -height => 50 );
    my $right = $mw->Frame ( -width => 50, -height => 50 );
    $paned->add ($left);
    $paned->add ( $right, -minsize => 10 );
    $mw->update;
    return ( $paned, $left, $right );
}

# 1. Panedwindow ClassInit installs Tk 8.4 mouse bindings and they dispatch methods.
{
    my ( $paned, $left, $right ) = build_paned ();
    isa_ok ( $paned, 'Tk86::Panedwindow', 'Panedwindow instance' );

    for my $sequence (
        '<Button-1>',        '<Button-2>',        '<B1-Motion>', '<B2-Motion>',
        '<ButtonRelease-1>', '<ButtonRelease-2>', '<Motion>',    '<Leave>'
        )
    {
        ok ( length( Tk86::invoke ( 'bind', 'Tk86::Panedwindow', $sequence ) ),
            "Panedwindow ClassInit binds $sequence" );
    }

    my @sash = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );
    is ( scalar(@sash), 2, 'Panedwindow event test sash coordinates' );
    $paned->eventGenerate ( '<Button-1>', -x => $sash[0], -y => $sash[1] );
    $mw->update;
    is ( $paned->{_sash}, 0, 'Panedwindow ButtonPress event marks sash' );

    $paned->eventGenerate ( '<B1-Motion>', -x => $sash[0] + 12, -y => $sash[1] );
    $mw->update;
    my @proxy = Tk86::splitList ( $paned->proxy ('coord') );
    cmp_ok ( $proxy[0], '>', $sash[0], 'Panedwindow B1-Motion drags proxy sash' );

    $paned->eventGenerate ( '<ButtonRelease-1>', -x => $sash[0] + 12, -y => $sash[1] );
    $mw->update;
    ok ( !exists $paned->{_sash}, 'Panedwindow ButtonRelease releases marked sash' );

    @sash = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );
    $paned->eventGenerate ( '<Button-2>', -x => $sash[0], -y => $sash[1] );
    $mw->update;
    is ( $paned->{_sash}, 0, 'Panedwindow Button-2 event marks sash' );
    $paned->eventGenerate ( '<B2-Motion>', -x => $sash[0] + 8, -y => $sash[1] );
    $mw->update;
    my @moved = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );
    cmp_ok ( $moved[0], '>', $sash[0], 'Panedwindow B2-Motion moves sash directly' );
    $paned->eventGenerate ( '<ButtonRelease-2>', -x => $sash[0] + 8, -y => $sash[1] );
    $mw->update;
    ok ( !exists $paned->{_sash}, 'Panedwindow ButtonRelease-2 releases sash' );

    @sash = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );
    $paned->eventGenerate ( '<Motion>', -x => $sash[0], -y => $sash[1] );
    $mw->update;
    ok ( exists $paned->{_panecursor}, 'Panedwindow Motion event caches cursor' );
    ok ( defined $paned->{_pwAfterId}, 'Panedwindow Motion event schedules cursor check' );
    $paned->eventGenerate ('<Leave>');
    $mw->update;
    ok ( !exists $paned->{_panecursor}, 'Panedwindow Leave event restores cursor' );
    ok ( !defined $paned->{_pwAfterId}, 'Panedwindow Leave event cancels cursor check' );

    $paned->destroy;
}

# 2. Panedwindow sash handler return contracts.
{
    my ( $paned, $left, $right ) = build_paned ();
    my @sash = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );

    is ( $paned->MarkSash ( 0, 0, 1 ), undef, 'Panedwindow MarkSash no-hit returns undef' );
    is ( $paned->DragSash ( 0, 0, 1 ), undef, 'Panedwindow DragSash no-hit returns undef' );
    is ( $paned->ReleaseSash (1),      undef, 'Panedwindow ReleaseSash no-hit returns undef' );
    is ( $paned->Motion ( 0, 0 ),      undef, 'Panedwindow Motion no-hit returns undef' );
    is ( $paned->Cursor,               undef, 'Panedwindow Cursor returns undef' );
    is ( $paned->Leave,                undef, 'Panedwindow Leave returns undef' );

    is ( $paned->MarkSash ( $sash[0], $sash[1], 1 ),
        undef, 'Panedwindow MarkSash hit returns undef' );
    is ( $paned->{_sash}, 0, 'Panedwindow MarkSash records sash index' );
    is ( $paned->DragSash ( $sash[0] + 10, $sash[1], 1 ),
        undef, 'Panedwindow DragSash hit returns undef' );
    my @proxy = Tk86::splitList ( $paned->proxy ('coord') );
    cmp_ok ( $proxy[0], '>', $sash[0], 'Panedwindow DragSash moves proxy' );
    is     ( $paned->ReleaseSash (1), undef, 'Panedwindow ReleaseSash hit returns undef' );
    ok     ( !exists $paned->{_sash}, 'Panedwindow ReleaseSash clears sash state' );

    is ( $paned->MarkSash ( $sash[0], $sash[1], 0 ),
        undef, 'Panedwindow direct MarkSash returns undef' );
    is ( $paned->DragSash ( $sash[0] + 15, $sash[1], 0 ),
        undef, 'Panedwindow direct DragSash returns undef' );
    my @direct = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );
    cmp_ok ( $direct[0], '>', $sash[0], 'Panedwindow direct DragSash moves sash' );
    is     ( $paned->ReleaseSash (0), undef, 'Panedwindow direct ReleaseSash returns undef' );

    is ( $paned->Motion ( $direct[0], $direct[1] ), undef, 'Panedwindow Motion hit returns undef' );
    ok ( exists $paned->{_panecursor}, 'Panedwindow Motion hit caches cursor' );
    ok ( defined $paned->{_pwAfterId}, 'Panedwindow Motion hit schedules after' );
    is ( $paned->Leave, undef, 'Panedwindow Leave after hit returns undef' );
    ok ( !exists $paned->{_panecursor}, 'Panedwindow Leave after hit clears cursor' );
    ok ( !defined $paned->{_pwAfterId}, 'Panedwindow Leave after hit cancels after' );

    $paned->destroy;
}

# 3. Panedwindow Tcl panes/sash/proxy/identify list-scalar and void contracts.
{
    my ( $paned, $left, $right ) = build_paned ();

    my @panes = $paned->panes;
    is_deeply ( \@panes, [ $left->PathName, $right->PathName ], 'Panedwindow panes list context' );
    my $panes_ref = scalar $paned->panes;
    is        ( ref($panes_ref), 'ARRAY', 'Panedwindow panes scalar arrayref' );
    is_deeply ( $panes_ref, \@panes, 'Panedwindow panes scalar matches list' );

    my @sash_coord = $paned->sash ( 'coord', 0 );
    is ( scalar(@sash_coord), 2, 'Panedwindow sash coord list two coordinates' );
    my $sash_scalar = scalar $paned->sash ( 'coord', 0 );
    is        ( ref($sash_scalar), 'ARRAY', 'Panedwindow sash coord scalar arrayref' );
    is_deeply ( $sash_scalar, \@sash_coord, 'Panedwindow sash coord scalar matches list' );

    is ( $paned->sash ( 'mark', 0, $sash_coord[0], $sash_coord[1] ),
        undef, 'Panedwindow sash mark returns undef' );
    is ( $paned->sash ( 'place', 0, $sash_coord[0] + 5, $sash_coord[1] ),
        undef, 'Panedwindow sash place returns undef' );
    my @placed = Tk86::splitList ( $paned->sashCoord (0) );
    cmp_ok ( $placed[0], '>', $sash_coord[0], 'Panedwindow sashPlace moved sash' );
    is ( $paned->sashMark ( 0, $placed[0], $placed[1] ),
        undef, 'Panedwindow sashMark wrapper returns undef' );
    is ( $paned->sashPlace ( 0, $placed[0] + 3, $placed[1] ),
        undef, 'Panedwindow sashPlace wrapper returns undef' );

    is ( $paned->proxy ( 'place', 15, 15 ), undef, 'Panedwindow proxy place returns undef' );
    my @proxy_coord = $paned->proxy ('coord');
    is ( scalar(@proxy_coord), 2, 'Panedwindow proxy coord list two coordinates' );
    my $proxy_scalar = scalar $paned->proxy ('coord');
    is        ( ref($proxy_scalar), 'ARRAY', 'Panedwindow proxy coord scalar arrayref' );
    is_deeply ( $proxy_scalar, \@proxy_coord, 'Panedwindow proxy coord scalar matches list' );
    is ( $paned->proxy ('forget'),      undef, 'Panedwindow proxy forget returns undef' );
    is ( $paned->proxyPlace ( 20, 25 ), undef, 'Panedwindow proxyPlace wrapper returns undef' );
    my @placed_proxy = Tk86::splitList ( $paned->proxyCoord );
    is ( scalar(@placed_proxy), 2,     'Panedwindow proxyCoord returns two coordinates' );
    is ( $paned->proxyForget,   undef, 'Panedwindow proxyForget wrapper returns undef' );

    my @sash     = Tk86::splitList ( $paned->sash ( 'coord', 0 ) );
    my @identify = $paned->identify ( $sash[0], $sash[1] );
    is ( scalar(@identify), 2, 'Panedwindow identify sash returns two values' );
    my $identify_scalar = scalar $paned->identify ( $sash[0], $sash[1] );
    is        ( ref($identify_scalar), 'ARRAY', 'Panedwindow identify sash scalar arrayref' );
    is_deeply ( $identify_scalar, \@identify, 'Panedwindow identify sash scalar matches list' );
    is        ( scalar $paned->identify ( 0, 0 ), undef, 'Panedwindow identify miss scalar undef' );
    is_deeply ( [ $paned->identify ( 0, 0 ) ], [], 'Panedwindow identify miss list empty' );

    is ( $paned->add ( $mw->Frame ), undef, 'Panedwindow add returns undef' );
    my @add_empty = $paned->add ( $mw->Frame );
    is ( scalar(@add_empty), 0, 'Panedwindow add returns empty list' );
    my @three = $paned->panes;
    is ( scalar(@three),                4,     'Panedwindow add appends panes' );
    is ( $paned->forget ( $three[-1] ), undef, 'Panedwindow forget returns undef' );
    my @forget_empty = $paned->forget ( $three[-2] );
    is ( scalar(@forget_empty), 0, 'Panedwindow forget returns empty list' );
    is_deeply (
        [ $paned->panes ],
        [ $left->PathName, $right->PathName ],
        'Panedwindow forget restores original panes'
    );

    ok ( !eval { $paned->sash ('bogus');  1 }, 'Panedwindow sash unknown subcommand dies' );
    ok ( !eval { $paned->proxy;           1 }, 'Panedwindow proxy without subcommand dies' );
    ok ( !eval { $paned->proxy ('bogus'); 1 }, 'Panedwindow proxy unknown subcommand dies' );

    $paned->destroy;
}

# 4. Direct constructor and empty panedwindow contracts.
{
    my $paned = Tk86::Panedwindow->new ( $mw, -orient => 'vertical' );
    isa_ok    ( $paned, 'Tk86::Panedwindow', 'Panedwindow direct class constructor' );
    is_deeply ( [ $paned->panes ], [], 'Panedwindow empty panes list' );
    is        ( scalar $paned->panes,     undef,      'Panedwindow empty panes scalar undef' );
    is        ( $paned->cget ('-orient'), 'vertical', 'Panedwindow orient follows constructor' );
    $paned->destroy;
}

$mw->destroy;
done_testing ();
