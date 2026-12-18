package Tk86::ItemStyle;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);

sub ClassInit {
    my ( $package, $mw ) = @_;
    return $package;
}

sub Install {
    my ( $class, $mw ) = @_;
    return;
}

sub new ( $class, $widget, $type, %args ) {
    Carp::croak ('ItemStyle requires a widget') unless blessed ($widget);
    Carp::croak ('ItemStyle type is required')  unless defined($type) && length($type);
    return bless {
        widget  => $widget,
        type    => $type,
        options => {%args},
    }, $class;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $option = $args[0];
        return $self->{options}{$option};
    }
    Carp::croak ('odd number of arguments to ItemStyle configure') if @args % 2;
    my %args = @args;
    $self->{options} = { %{ $self->{options} }, %args };
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{options}{$option};
}

sub type ($self) {
    return $self->{type};
}

sub widget ($self) {
    return $self->{widget};
}

sub delete ($self) {
    $self->{options} = {};
    return;
}

1;
