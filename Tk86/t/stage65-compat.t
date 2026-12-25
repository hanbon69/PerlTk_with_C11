use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(refaddr blessed);
use Tk86::MainWindow;
use Tk86           ();
use Tk86::Callback ();
use Tk86::Wm       ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub pump () {
    for ( 1 .. 80 ) {
        Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
        select undef, undef, undef, 0.005;
    }
    return;
}

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw       = Tk86::MainWindow->new;
my $baseline = callback_count ();
pump ();

# 1. Post uses user position origin and moves overrideredirect toplevel.
{
    my $top = $mw->Toplevel;
    $top->overrideredirect (1);
    $top->geometry         ('200x100+60+60');
    $top->update;
    pump ();
    my $result = $top->Post ( 40, 50 );
    is ( refaddr ($result),  refaddr ($top), 'Wm Post returns self' );
    is ( $top->positionfrom, 'user',         'Wm Post sets positionfrom to user' );
    $top->update;
    pump ();
    like ( $top->geometry, qr/^200x100\+40\+50\z/, 'Wm Post moves to requested position' );
    $top->Post ( 12.9, 23.9 );
    $top->update;
    pump ();
    like ( $top->geometry, qr/^200x100\+12\+23\z/, 'Wm Post truncates coordinates like Tk 8.4' );
    $top->destroy;
}

# 2. FullScreen honors over flags, origin, and screen dimensions.
{
    my $sw = $mw->winfo ('screenwidth');
    my $sh = $mw->winfo ('screenheight');

    my $top = $mw->Toplevel;
    $top->overrideredirect (1);
    $top->geometry         ('100x80+10+10');
    $top->update;
    pump ();
    $top->FullScreen;
    $top->update;
    pump ();
    is ( $top->geometry,         "${sw}x${sh}+0+0", 'Wm FullScreen sizes to screen at origin' );
    is ( $top->overrideredirect, 1,      'Wm FullScreen without over keeps existing override' );
    is ( $top->positionfrom,     'user', 'Wm FullScreen sets user position origin' );
    $top->destroy;

    my $flags2 = $mw->Toplevel;
    $flags2->overrideredirect (1);
    $flags2->geometry         ('100x80+10+10');
    $flags2->update;
    pump ();
    my $ok = eval { $flags2->FullScreen (2); 1 };
    ok ( $ok, 'Wm FullScreen over=2 completes' );
    $flags2->update;
    pump ();
    is   ( $flags2->overrideredirect, 0, 'Wm FullScreen over=2 clears override' );
    like ( $flags2->geometry, qr/\+0\+0\z/, 'Wm FullScreen over=2 moves to origin' );
    $flags2->destroy;

    my $flags1 = $mw->Toplevel;
    $flags1->overrideredirect (0);
    $flags1->geometry         ('120x90+20+20');
    $flags1->update;
    pump ();
    $flags1->FullScreen (1);
    $flags1->update;
    pump ();
    is ( $flags1->overrideredirect, 1, 'Wm FullScreen over=1 sets override' );
    is ( $flags1->geometry, "${sw}x${sh}+0+0",
        'Wm FullScreen over=1 uses screen dimensions at origin' );
    $flags1->destroy;
}

# 3. Code protocol callback invocation, replacement, child delegation, and cleanup.
{
    my $top    = $mw->Toplevel;
    my $hits   = 0;
    my $argc   = -1;
    my @args   = ('unset');
    my $before = callback_count ();
    my $code   = sub {
        $hits++;
        $argc = scalar @_;
        @args = @_;
        return;
    };
    $top->protocol ( 'WM_DELETE_WINDOW', $code );
    is ( callback_count (), $before + 1, 'Wm protocol CODE registers one callback token' );
    my $getter = $top->protocol ('WM_DELETE_WINDOW');
    is ( ref($getter),      'CODE',          'Wm protocol CODE getter returns CODE' );
    is ( refaddr ($getter), refaddr ($code), 'Wm protocol CODE getter preserves callback' );
    $top->WmDeleteWindow;
    is        ( $hits, 1, 'Wm WmDeleteWindow invokes CODE protocol' );
    is        ( $argc, 0, 'Wm WmDeleteWindow invokes protocol callback without arguments' );
    is_deeply ( \@args, [], 'Wm WmDeleteWindow protocol callback receives no arguments' );
    ok        ( $top->Exists, 'Wm WmDeleteWindow keeps window with protocol callback' );

    my $child = $top->Frame;
    $child->WmDeleteWindow;
    is ( $hits, 2, 'Wm WmDeleteWindow delegates child protocol callback' );
    is ( $argc, 0, 'Wm child WmDeleteWindow keeps zero callback arguments' );
    ok ( $top->Exists, 'Wm child WmDeleteWindow keeps toplevel' );

    my $new_hits = 0;
    my $new_code = sub { $new_hits++; return };
    $top->protocol ( 'WM_DELETE_WINDOW', $new_code );
    is ( callback_count (), $before + 1, 'Wm protocol CODE replacement keeps one token' );
    is (
        refaddr ( $top->protocol ('WM_DELETE_WINDOW') ),
        refaddr ($new_code),
        'Wm protocol replacement updates getter'
    );
    $top->WmDeleteWindow;
    is ( $new_hits, 1, 'Wm protocol replacement callback runs' );
    is ( $hits,     2, 'Wm protocol old callback does not run after replacement' );
    ok ( $top->Exists, 'Wm replacement protocol keeps window' );
    $top->destroy;
    is ( callback_count (), $before, 'Wm protocol CODE callbacks release at destroy' );
}

# 4. Array and Tk86::Callback protocol callbacks support extras and lifetime.
{
    my $top    = $mw->Toplevel;
    my $before = callback_count ();
    my ( $tag, $argc ) = ( 'unset', -1 );
    my $array_code = sub {
        $tag  = $_[0];
        $argc = scalar @_;
        return;
    };
    $top->protocol ( 'WM_DELETE_WINDOW', [ $array_code, 'extra' ] );
    is ( ref( $top->protocol ('WM_DELETE_WINDOW') ),
        'ARRAY', 'Wm protocol ARRAY getter preserves array' );
    is ( callback_count (), $before + 1, 'Wm protocol ARRAY registers one token' );
    $top->WmDeleteWindow;
    is ( $tag,  'extra', 'Wm protocol ARRAY passes extra argument' );
    is ( $argc, 1,       'Wm protocol ARRAY receives only extra argument' );
    ok ( $top->Exists, 'Wm protocol ARRAY keeps window' );
    is ( callback_count (), $before + 1, 'Wm protocol ARRAY remains registered' );

    my @got;
    my $wrapped = Tk86::Callback->new ( sub { push @got, @_; return }, 'prefix' );
    $top->protocol ( 'WM_DELETE_WINDOW', $wrapped );
    is ( callback_count (), $before + 1, 'Wm protocol Callback replacement keeps one token' );
    is (
        refaddr ( $top->protocol ('WM_DELETE_WINDOW') ),
        refaddr ($wrapped),
        'Wm protocol Callback getter returns object'
    );
    $top->WmDeleteWindow;
    is_deeply ( \@got, ['prefix'], 'Wm protocol Callback passes stored arguments' );
    ok        ( $top->Exists, 'Wm protocol Callback keeps window' );

    Tk86::invoke ( 'set', '::stage65_clear', 0 );
    $top->protocol ( 'WM_DELETE_WINDOW', 'incr ::stage65_clear' );
    is ( callback_count (), $before, 'Wm protocol raw script releases old Perl token' );
    is (
        $top->protocol ('WM_DELETE_WINDOW'),
        'incr ::stage65_clear',
        'Wm protocol raw script getter'
    );
    $top->WmDeleteWindow;
    is ( Tk86::invoke ( 'set', '::stage65_clear' ), 1, 'Wm protocol raw script runs' );
    ok ( $top->Exists, 'Wm protocol raw script keeps window' );
    $top->destroy;
    is ( callback_count (), $before, 'Wm protocol mixed callbacks release at destroy' );
}

# 5. Protocol raw script, external replacement stale cleanup, and missing protocol destroy.
{
    my $top = $mw->Toplevel;
    Tk86::invoke ( 'set', '::stage65_raw', 0 );
    $top->protocol ( 'WM_DELETE_WINDOW', 'incr ::stage65_raw' );
    is (
        $top->protocol ('WM_DELETE_WINDOW'),
        'incr ::stage65_raw',
        'Wm protocol raw script stored by method'
    );
    $top->WmDeleteWindow;
    is ( Tk86::invoke ( 'set', '::stage65_raw' ), 1, 'Wm raw script first invocation' );
    $top->WmDeleteWindow;
    is ( Tk86::invoke ( 'set', '::stage65_raw' ), 2, 'Wm raw script second invocation' );
    ok ( $top->Exists, 'Wm raw script protocol keeps window' );

    my $top2 = $mw->Toplevel;
    Tk86::invoke ( 'set', '::stage65_direct', 0 );
    Tk86::invoke ( 'wm', 'protocol', $top2->PathName, 'WM_DELETE_WINDOW', 'incr ::stage65_direct' );
    is (
        $top2->protocol ('WM_DELETE_WINDOW'),
        'incr ::stage65_direct',
        'Wm protocol getter observes direct Tcl script'
    );
    $top2->WmDeleteWindow;
    is ( Tk86::invoke ( 'set', '::stage65_direct' ), 1, 'Wm direct Tcl script runs' );
    ok ( $top2->Exists, 'Wm direct Tcl protocol keeps window' );

    my $top3   = $mw->Toplevel;
    my $before = callback_count ();
    $top3->protocol ( 'WM_DELETE_WINDOW', sub { return } );
    is           ( callback_count (), $before + 1, 'Wm stale protocol fixture registers token' );
    Tk86::invoke ( 'set', '::stage65_external', 0 );
    Tk86::invoke ( 'wm', 'protocol', $top3->PathName, 'WM_DELETE_WINDOW',
        'incr ::stage65_external' );
    is (
        $top3->protocol ('WM_DELETE_WINDOW'),
        'incr ::stage65_external',
        'Wm protocol getter observes external Tcl replacement'
    );
    is ( callback_count (), $before, 'Wm external protocol replacement prunes stale token' );
    $top3->WmDeleteWindow;
    is ( Tk86::invoke ( 'set', '::stage65_external' ),
        1, 'Wm external protocol script runs after stale cleanup' );
    ok ( $top3->Exists, 'Wm external protocol keeps window' );

    my $plain = $mw->Toplevel;
    $plain->WmDeleteWindow;
    ok ( !$plain->Exists, 'Wm WmDeleteWindow destroys window without protocol' );

    $top->destroy;
    $top2->destroy;
    $top3->destroy;
}

is ( callback_count (), $baseline, 'Wm protocol tests release all callback tokens' );
$mw->destroy;
done_testing ();
