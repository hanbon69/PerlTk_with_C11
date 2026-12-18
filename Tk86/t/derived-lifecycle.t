use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Derived;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::RichBox;
    use parent 'Tk86::Derived', 'Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'richBox', %args );
    }

    sub Populate ( $self, $args ) {
        my $first  = $self->Component ( Label => 'first',  -text => 'first' );
        my $second = $self->Component ( Label => 'second', -text => 'second' );
        my $grand  = $first->Label    ( Name => 'grand', -text => 'grand' );
        $first->pack;
        $second->pack;
        $grand->pack;
        $self->ConfigSpecs (
            '-command'    => [ 'CALLBACK', 'command', 'Command', undef ],
            '-passive'    => [ 'PASSIVE',  'passive', 'Passive', 'passive-default' ],
            '-method'     => ['METHOD'],
            '-value'      => [ 'SETMETHOD',   'value',      'Value',      0 ],
            '-selfopt'    => [ 'SELF',        'background', 'Background', 'white' ],
            '-child'      => [ 'CHILDREN',    'background', 'Background', 'white' ],
            '-desc'       => [ 'DESCENDANTS', 'background', 'Background', 'white' ],
            '-advertised' => [ 'ADVERTISED',  'background', 'Background', 'white' ],
            '-alias'      => '-command',
        );
        $self->ConfigDefault ($args);
        return;
    }

    sub method ( $self, $value = undef ) {
        $self->{_method} = $value if defined($value);
        return $self->{_method};
    }

    sub value ( $self, $value = undef ) {
        $self->{_value} = $value if defined($value);
        return $self->{_value};
    }

    sub ConfigChanged ( $self, $args, $changed ) {
        $self->{_config_changed_count}++;
        $self->{_last_changed} = { %{$changed} };
        $self->{_last_args}    = { %{$args} };
        return;
    }

    sub callback_target ( $self, @args ) {
        $self->{callback_args} = [@args];
        return 'array-called';
    }
}

my $mw  = Tk86::MainWindow->new;
my $box = Local::RichBox->new ($mw);
isa_ok ( $box, 'Local::RichBox' );

my $rows    = $box->configure;
my %options = map { $_->[0] => $_ } @{$rows};
for my $option (qw(-command -passive -method -value -selfopt -child -desc -advertised -alias)) {
    ok ( exists $options{$option}, "Derived exposes $option" );
    my $row = $box->configure ($option);
    is ( $row->[0], $option, "Derived configure query returns $option" );
}

my $callback_seen;
my $callback = sub { $callback_seen = [@_]; return 'called' };
$box->configure ( -command => $callback );
is ( $box->cget ('-command'), $callback, 'CALLBACK stores its original callback' );
is ( $box->cget ('-alias'),   $callback, 'CALLBACK alias resolves to the main callback' );
is ( $box->Callback ( -command, 'one', 'two' ), 'called', 'Callback invokes the callback' );
is_deeply ( $callback_seen, [ $box, 'one', 'two' ], 'Callback receives widget-first arguments' );
$box->configure ( -alias => sub { 'alias-called' } );
is ( $box->Callback ( -alias ), 'alias-called', 'CALLBACK alias can be set through its alias' );
$box->configure ( -command => [ $box, 'callback_target', 'extra' ] );
is ( $box->Callback ( -command, 'one', 'two' ),
    'array-called', 'CALLBACK array target/method form runs' );
is_deeply (
    $box->{callback_args},
    [ 'extra', $box, 'one', 'two' ],
    'CALLBACK array target/method receives widget-first arguments'
);
$box->configure ( -command => [ 'callback_target', $box, 'method-first' ] );
is ( $box->Callback ( -command, 'three' ),
    'array-called', 'CALLBACK method/target array form runs' );
is_deeply (
    $box->{callback_args},
    [ 'method-first', $box, 'three' ],
    'CALLBACK method/target array receives widget-first arguments'
);
require Tk86::Callback;
my $object_callback = Tk86::Callback->new ( sub { 'object-called' }, 'stored' );
$box->configure ( -command => $object_callback );
is ( $box->Callback ( -command ), 'object-called', 'CALLBACK object form runs' );
$box->configure ( -command => $callback );

$box->configure ( -passive => 'p1' );
is ( $box->cget ('-passive'), 'p1', 'PASSIVE stores its value' );
$box->configure ( -method => 'm1' );
is ( $box->cget ('-method'), 'm1', 'METHOD delegates to its method' );
$box->configure ( -value => 'v1' );
is ( $box->cget ('-value'), 'v1', 'SETMETHOD stores its value' );

$box->configure ( -selfopt => '#111111' );
is ( $box->cget ('-selfopt'), '#111111', 'SELF applies to the widget' );

$box->configure ( -child => '#222222' );
is ( $box->cget ('-child'), '#222222', 'CHILDREN applies to direct children' );

$box->configure ( -desc => '#333333' );
is ( $box->cget ('-desc'), '#333333', 'DESCENDANTS applies to descendants' );

$box->configure ( -advertised => '#444444' );
is ( $box->cget ('-advertised'), '#444444', 'ADVERTISED applies to advertised widgets' );

$mw->update;
$box->{_config_changed_count} = 0;
$box->configure ( -passive => 'p2', -value => 'v2' );
$box->configure ( -method  => 'm2' );
$box->configure ( -passive => 'p2-latest' );
$mw->update;
is ( $box->{_config_changed_count}, 1, 'ConfigChanged is coalesced per idle batch' );
ok ( $box->{_last_changed}{-passive}, 'ConfigChanged receives changed options' );
is ( $box->{_last_args}{-passive},
    'p2-latest', 'ConfigChanged receives the latest coalesced option value' );

my $container = $mw->Frame;
my $child     = Local::RichBox->new ($container);
$child->{_config_changed_count} = 0;
$child->configure ( -passive => 'parent-pending' );
$container->destroy;
$mw->update;
is ( $child->{_config_changed_count}, 0, 'parent destroy cancels pending child ConfigChanged' );
ok ( !exists $child->{_config_specs},               'parent destroy clears child ConfigSpecs' );
ok ( !exists $child->{_derived_cleanup_registered}, 'parent destroy clears child cleanup marker' );
ok ( !exists $child->{_pending_args},               'parent destroy clears pending child args' );

my $before_destroy = $box->{_config_changed_count};
$box->configure ( -passive => 'p3' );
$box->destroy;
$mw->update;
is ( $box->{_config_changed_count}, $before_destroy, 'destroy cancels pending ConfigChanged' );
ok ( !exists $box->{_derived_cleanup_registered}, 'destroy clears Derived cleanup marker' );

$mw->destroy;
done_testing;
