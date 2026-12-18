package Tk86::Ev;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use overload '""' => 'as_string', fallback => 1;

sub new ( $class, @args ) {
    Carp::croak ('Ev requires an event field') unless @args;
    if ( @args > 1 ) {
        return bless { kind => 'callback', parts => [@args] }, $class;
    }
    my $arg = $args[0];
    if ( ref($arg) eq 'ARRAY' ) {
        Carp::croak ('Ev callback requires an element') unless @{$arg};
        return bless { kind => 'callback', parts => [ @{$arg} ] }, $class;
    }
    return bless { kind => 'format', format => $arg }, $class;
}

sub kind ($self) { return $self->{kind} }

sub name ($self) {
    return $self->{format} if $self->{kind} eq 'format';
    return $self->{parts}[0];
}

sub format ($self) {
    return $self->{kind} eq 'format' ? $self->{format} : undef;
}

sub parts ($self) {
    return $self->{kind} eq 'callback' ? $self->{parts} : undef;
}

sub as_string ( $self, @ignored ) {
    if ( $self->{kind} eq 'format' ) {
        my $format = $self->{format};
        return '%' . $format if !ref($format) && length($format) == 1;
        return defined($format) ? "$format" : '';
    }
    return join ' ',
        map { blessed ($_) && $_->isa ('Tk86::Widget') ? $_->PathName : "$_" } @{ $self->{parts} };
}

1;
