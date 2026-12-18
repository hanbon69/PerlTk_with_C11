package Tk86::Callback;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use Tk86         ();

sub new ( $class, $callback, @args ) {
    Carp::croak ('Callback requires a code reference or callback array')
        unless ref($callback) eq 'CODE'
        || ref($callback) eq 'ARRAY'
        || ( blessed ($callback) && $callback->can ('Call') );
    return bless { callback => $callback, args => [@args] }, $class;
}

sub Call ( $self, @args ) {
    my $callback = $self->{callback};
    my @extra    = @{ $self->{args} };
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( @extra, @args );
    }
    if ( blessed ($callback) && $callback->can ('Call') ) {
        return $callback->Call ( @extra, @args );
    }
    my @parts = @{$callback};
    return unless @parts;
    my $first = $parts[0];
    if ( ref($first) eq 'CODE' ) {
        my $code = shift @parts;
        return $code-> ( @parts, @extra, @args );
    }
    if ( blessed ($first) ) {
        if ( @parts >= 2 && !ref( $parts[1] ) && length( $parts[1] // '' ) ) {
            my ( $target, $method, @rest ) = @parts;
            return $target->$method ( @rest, @extra, @args );
        }
        if ( $first->can ('Call') ) {
            return $first->Call ( @parts[ 1 .. $#parts ], @extra, @args );
        }
    }
    if ( !ref($first) && @parts >= 2 && blessed ( $parts[1] ) ) {
        my ( $method, $target, @rest ) = @parts;
        return $target->$method ( @rest, @extra, @args );
    }
    if ( !ref($first) ) {
        my $method = shift @parts;
        if ( defined($Tk86::CALLBACK_WIDGET) && blessed ($Tk86::CALLBACK_WIDGET) ) {
            return $Tk86::CALLBACK_WIDGET->$method ( @parts, @extra, @args );
        }
    }
    return;
}

sub as_string ($self) {
    return Tk86::callback (
        sub {
            my ( $command, @args ) = @_;
            return $self->Call (@args);
        }
    );
}

1;
