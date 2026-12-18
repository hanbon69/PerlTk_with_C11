package Tk86::ROText;
use v5.44;
use utf8;
use parent 'Tk86::Text';
use Tk86 ();

my @READ_ONLY_EVENTS = qw(
    <BackSpace> <Delete> <Control-h> <Control-d> <Control-k> <Control-o>
    <Control-t> <Control-v> <Control-x> <Shift-Insert>
    <ButtonPress-2> <ButtonRelease-2>
);

sub ClassInit ( $class, $mw ) {
    return $class->bindRdOnly ($mw);
}

sub new ( $class, $parent, %args ) {
    my $self = $class->_create ( $parent, 'text', 'rotext', %args );
    $class->ClassInit ( $self->MainWindow );
    $self->bind       ( $_, 'break' ) for @READ_ONLY_EVENTS;
    return $self;
}

sub clipEvents ($self) {
    return qw(Copy);
}

1;
