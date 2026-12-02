package Tk::Tk86::Callback;
use v5.44;
use Carp     ();
use Tk::Tk86 ();

sub new ( $class, $callback, @args ) {
    Carp::croak ('Callback requires a code reference') unless ref($callback) eq 'CODE';
    return bless { callback => $callback, args => [@args] }, $class;
}

sub Call ( $self, @args ) {
    return $self->{callback}-> ( @{ $self->{args} }, @args );
}

sub as_string ($self) {
    return Tk::Tk86::callback ( sub { return $self->Call (@_) } );
}

1;
