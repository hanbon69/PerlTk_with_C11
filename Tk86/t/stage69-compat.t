use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage69 after tk' );
require Tk86::Tk;
require Tk86::After;
require Tk86::Callback;

sub pump {
    for ( 1 .. 40 ) {
        Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
        select undef, undef, undef, 0.002;
    }
    return;
}

sub wait_until ($condition) {
    for ( 1 .. 250 ) {
        return 1 if $condition-> ();
        Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
        select undef, undef, undef, 0.002;
    }
    return 0;
}

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

{

    package Local::Stage69Target;
    sub new { return bless { log => [] }, shift }

    sub record {
        my ( $self, @args ) = @_;
        push @{ $self->{log} }, [@args];
        return 'recorded';
    }
}

# 1. tk appname keeps the Perl wrapper and Tcl interpreter synchronized.
{
    my $initial = $mw->appname;
    is ( Tk86::invoke ( 'tk', 'appname' ),
        $initial, 'initial Tcl tk appname matches wrapper appname' );
    is ( Tk86::Tk->appname, $initial, 'Tk86::Tk class appname matches wrapper' );

    is ( $mw->appname ('Stage69Wrapper'),
        'Stage69Wrapper', 'MainWindow appname setter returns name' );
    is (
        Tk86::invoke ( 'tk', 'appname' ),
        'Stage69Wrapper',
        'MainWindow appname setter updates Tcl tk appname'
    );
    is ( $mw->name,         'Stage69Wrapper', 'MainWindow name follows updated appname' );
    is ( Tk86::Tk->appname, 'Stage69Wrapper', 'Tk86::Tk getter sees setter value' );

    Tk86::invoke ( 'tk', 'appname', 'Stage69External' );
    is ( $mw->appname, 'Stage69External',
        'MainWindow appname getter sees external Tcl appname change' );
    is ( Tk86::Tk->appname, 'Stage69External', 'Tk86::Tk getter sees external Tcl appname change' );

    is (
        Tk86::Tk->appname ('Stage69ClassSetter'),
        'Stage69ClassSetter',
        'Tk86::Tk appname setter returns name'
    );
    is (
        Tk86::invoke ( 'tk', 'appname' ),
        'Stage69ClassSetter',
        'Tk86::Tk appname setter updates Tcl tk appname'
    );
    is ( $mw->appname, 'Stage69ClassSetter', 'MainWindow appname sees class setter value' );

    my $frame = $mw->Frame->pack;
    is ( $frame->appname, 'Stage69ClassSetter',
        'Widget appname delegates to synchronized appname' );

    Tk86::invoke ( 'tk', 'appname', $initial );
    is           ( $mw->appname, $initial, 'tk appname restored through Tcl' );
    $frame->destroy;
}

# 2. After callback forms and extra arguments.
{
    my $target       = Local::Stage69Target->new;
    my $object_first = Tk86::After->new ( $mw, 5, [ $target, 'record', 'extra' ], 'arg1' );
    ok ( wait_until ( sub { @{ $target->{log} } >= 1 } ),
        'After object-first array callback runs' );
    is_deeply (
        $target->{log},
        [ [ 'extra', 'arg1' ] ],
        'After object-first callback receives extra and callback arguments'
    );
    is ( $object_first->cancel, $object_first, 'After cancel returns object' );

    my $method_target = Local::Stage69Target->new;
    Tk86::After->new ( $mw, 5, [ 'record', $method_target, 'extra2' ], 'arg2' );
    ok ( wait_until ( sub { @{ $method_target->{log} } >= 1 } ),
        'After method-first array callback runs' );
    is_deeply (
        $method_target->{log},
        [ [ 'extra2', 'arg2' ] ],
        'After method-first callback receives extra and callback arguments'
    );

    my $button  = $mw->Button ( -text => 'invoke' )->pack;
    my $invoked = 0;
    $button->configure ( -command => sub { $invoked++; return } );
    Tk86::After->new ( $button, 5, 'invoke' );
    ok ( wait_until ( sub { $invoked >= 1 } ), 'After string widget method runs' );
    is ( $invoked, 1, 'After string widget method invokes widget method' );

    my @code_args;
    Tk86::After->new ( $mw, 5, sub { @code_args = @_; return }, 'code-arg' );
    ok ( wait_until ( sub { @code_args >= 2 } ), 'After code callback runs' );
    is ( refaddr ( $code_args[0] ), refaddr ($mw), 'After code callback receives widget first' );
    is ( $code_args[1],             'code-arg',    'After code callback keeps extra argument' );

    my @callback_args;
    my $wrapped = Tk86::Callback->new ( sub { @callback_args = @_; return 'wrapped' }, 'prefix', );
    Tk86::After->new ( $mw, 5, $wrapped, 'suffix' );
    ok ( wait_until ( sub { @callback_args >= 2 } ), 'After Callback object runs' );
    is_deeply (
        \@callback_args,
        [ 'prefix', 'suffix' ],
        'After Callback object prepends stored arguments without widget'
    );

    $button->destroy;
}

# 3. Widget repeat array forms and cancellation stop repeating.
{
    my $object_target = Local::Stage69Target->new;
    my $repeat_object = $mw->repeat ( 5, [ $object_target, 'record', 'repeat-extra' ] );
    ok (
        wait_until ( sub { @{ $object_target->{log} } >= 2 } ),
        'Widget repeat object-first array callback repeats'
    );
    is_deeply ( $object_target->{log}[0],
        ['repeat-extra'], 'Widget repeat object-first callback arguments' );
    $repeat_object->cancel;
    my $frozen = scalar @{ $object_target->{log} };
    pump ();
    is ( scalar @{ $object_target->{log} },
        $frozen, 'Widget repeat cancel stops object-first repeats' );

    my $method_target = Local::Stage69Target->new;
    my $repeat_method = $mw->repeat ( 5, [ 'record', $method_target, 'method-repeat' ] );
    ok (
        wait_until ( sub { @{ $method_target->{log} } >= 2 } ),
        'Widget repeat method-first array callback repeats'
    );
    is_deeply ( $method_target->{log}[0],
        ['method-repeat'], 'Widget repeat method-first callback arguments' );
    $repeat_method->cancel;
    $frozen = scalar @{ $method_target->{log} };
    pump ();
    is ( scalar @{ $method_target->{log} },
        $frozen, 'Widget repeat cancel stops method-first repeats' );

    my @callback_log;
    my $repeat_callback =
        Tk86::Callback->new ( sub { push @callback_log, [@_]; return }, 'repeat-prefix', );
    my $repeat_object_callback = $mw->repeat ( 5, $repeat_callback );
    ok ( wait_until ( sub { @callback_log >= 2 } ), 'Widget repeat Callback object repeats' );
    is_deeply ( $callback_log[0], ['repeat-prefix'],
        'Widget repeat Callback object receives stored arguments' );
    $repeat_object_callback->cancel;
}

# 4. After state, time rescheduling, and destruction lifecycle.
{
    my $calls = 0;
    my $after = Tk86::After->new ( $mw, 60000, sub { $calls++ } );
    is        ( $after->time,     60000,  'After time query returns interval' );
    is        ( $after->repeat,   $after, 'After repeat returns object' );
    is        ( $after->once,     $after, 'After once returns object' );
    is        ( $after->time (5), 5,      'After time setter updates interval' );
    ok        ( wait_until ( sub { $calls >= 1 } ), 'After time setter resubmits live timer' );
    is        ( $calls, 1, 'After resubmitted timer fires once' );
    is_deeply ( [ keys %{ $mw->{_after_objects} // {} } ],
        [], 'After one-shot clears widget timer registry' );
    $after->cancel;

    my $before_callbacks = callback_count ();
    my $token_hits       = 0;
    my $token_after      = Tk86::After->new ( $mw, 5, sub { $token_hits++ } );
    ok ( wait_until ( sub { $token_hits >= 1 } ), 'After callback token test fires' );
    is ( callback_count (), $before_callbacks, 'After one-shot releases callback token' );

    my $repeat_hits  = 0;
    my $repeat_after = $mw->repeat ( 5, sub { $repeat_hits++ } );
    ok ( wait_until ( sub { $repeat_hits >= 2 } ), 'After repeat token test repeats' );
    $repeat_after->cancel;
    is ( callback_count (), $before_callbacks, 'After repeat cancel releases callback token' );

    my $destroyed       = $mw->Toplevel;
    my $destroyed_hits  = 0;
    my $destroyed_after = Tk86::After->new ( $destroyed, 60000, sub { $destroyed_hits++ } );
    $destroyed->destroy;
    is ( $destroyed_after->time (5),
        5, 'After time still updates interval after widget destruction' );
    is ( $destroyed_after->submit, $destroyed_after,
        'After submit after widget destruction returns object' );
    pump ();
    is ( $destroyed_hits, 0, 'After destroyed widget does not resubmit from time or submit' );
    is_deeply ( [ keys %{ $destroyed->{_after_objects} // {} } ],
        [], 'After destroyed widget registry remains empty' );

    my $cancel_cleanup = Tk86::After->new ( $mw, 60000, sub { } );
    is ( $cancel_cleanup->cancel, $cancel_cleanup, 'After cancel returns object' );
    is ( $cancel_cleanup->cancel, $cancel_cleanup, 'After cancel is idempotent' );
}

$mw->destroy;
done_testing ();
