package Tk::Tk86::Ev;
use v5.44;
use Carp ();
use overload '""' => 'as_string', fallback => 1;

sub new ( $class, $name ) {
    Carp::croak ('Ev requires an event field') unless defined($name) && length($name);
    return bless { name => $name }, $class;
}

sub name ($self) { return $self->{name} }
sub as_string    { return '%' . $_[0]->{name} }

1;
