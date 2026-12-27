use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
my $got;
my $entry = $mw->FloatEntry ( -command => sub { $got = $_[1] } );
isa_ok ( $entry, 'Tk86::FloatEntry' );
$entry->value ('floating');
is ( $entry->get,   'floating', 'value sets entry text' );
is ( $entry->value, 'floating', 'value reads entry text' );
$entry->invoke;
is ( $got, 'floating', 'invoke calls the command callback' );

$entry->post ( 10, 10, 100, 24 );
is ( $entry->manager, 'place', 'post places the entry' );
$entry->unpost;
is ( $entry->manager, undef, 'unpost removes the place manager' );

{

    package Local::FloatTarget;
    sub new { return bless { value => undef }, shift }
    sub set { my ( $self, $entry, $value ) = @_; $self->{value} = $value; return }
}

$entry->configure ( -value => 'configured' );
is ( $entry->get,             'configured', 'configure value' );
is ( $entry->cget ('-value'), 'configured', 'cget value' );

my $target = Local::FloatTarget->new;
$entry->configure ( -command => [ $target => 'set' ] );
$entry->value     ('array');
$entry->invoke;
is ( $target->{value},                 'array', 'array command callback' );
is ( ref( $entry->cget ('-command') ), 'ARRAY', 'cget command callback' );

ok ( length( Tk86::invoke ( 'bind', $entry->PathName, '<Escape>' ) ), 'Escape is bound to unpost' );
ok ( length( Tk86::invoke ( 'bind', $entry->PathName, '<Return>' ) ), 'Return is bound to invoke' );

$entry->post ( 20, 20, 120, 24 );
$entry->unpost;
$entry->unpost;
is ( $entry->manager, undef, 'unpost is idempotent' );

is ( $entry->cget ('-highlightthickness'), 0, 'FloatEntry defaults to no highlight border' );
$entry->value ('focus me');
$entry->FocusIn;
is ( $entry->getSelected, 'focus me', 'FocusIn selects the whole value' );

Tk86::eval ('proc tk86FloatCommand {value} {set ::tk86_float_seen $value}');
$entry->configure ( -command => 'tk86FloatCommand' );
$entry->value     ('Tcl command');
$entry->invoke;
is (
    Tk86::eval ('set ::tk86_float_seen'),
    'Tcl command',
    'string command callback receives the value'
);

$entry->post ( 10, 10, 100, 24 );
my $escape_command = Tk86::invoke ( 'bind', $entry->PathName, '<Escape>' );
Tk86::invoke ($escape_command);
is           ( $entry->manager, undef, 'Escape unposts the entry' );

$entry->post  ( 10, 10, 100, 24 );
$entry->value ('Return value');
my $return_command = Tk86::invoke ( 'bind', $entry->PathName, '<Return>' );
Tk86::invoke ($return_command);
is           ( $entry->manager, undef, 'Return unposts the entry' );
is (
    Tk86::eval ('set ::tk86_float_seen'),
    'Return value',
    'Return invokes the command before unposting'
);

$mw->update;
$mw->destroy;
done_testing ();
