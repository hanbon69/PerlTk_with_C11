package Tk86::Region;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);

my %INDEX = (
    '-widget' => 1,
    '-x'      => 2,
    '-y'      => 3,
    '-width'  => 4,
    '-height' => 5,
);

sub new ( $class, $widget, @args ) {
    Carp::croak ('Region requires a widget') unless blessed ($widget);
    Carp::croak ('odd number of arguments to Region') if @args % 2;
    my $self = bless [ \%INDEX, $widget, 0, 0, 0, 0 ], $class;
    $self->configure (@args) if @args;
    return $self;
}

sub _attr {
    my ( $self, $index, @args ) = @_;
    $self->[$index] = $args[0] if @args;
    return $self->[$index];
}

sub widget ($self) { return $self->[1] }
sub x              { return $_[0]->_attr ( 2, @_[ 1 .. $#_ ] ) }
sub y              { return $_[0]->_attr ( 3, @_[ 1 .. $#_ ] ) }
sub width          { return $_[0]->_attr ( 4, @_[ 1 .. $#_ ] ) }
sub height         { return $_[0]->_attr ( 5, @_[ 1 .. $#_ ] ) }

sub cfgDefault { return undef }

sub cfgName ( $class, $key ) {
    $key =~ s/\A-//;
    return lcfirst($key);
}
sub cfgClass ( $class, $key ) { return ucfirst( $class->cfgName ($key) ) }

sub configure ( $self, @args ) {
    if ( !@args ) {
        my @rows =
            map { [ $_, $self->cfgName ($_), $self->cfgClass ($_), undef, $self->cget ($_) ] }
            sort keys %INDEX;
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $key = $args[0];
        return [ $key, $self->cfgName ($key), $self->cfgClass ($key), undef, $self->cget ($key) ];
    }
    Carp::croak ('odd number of arguments to Region configure') if @args % 2;
    my %args = @args;
    for my $key ( keys %args ) {
        my ($method) = $key =~ /\A-(\w+)\z/;
        Carp::croak ("Invalid Region option $key") unless $method && $self->can ($method);
        $self->$method ( $args{$key} );
    }
    return $self;
}

sub cget ( $self, $key ) {
    my ($method) = $key =~ /\A-(\w+)\z/;
    Carp::croak ("Invalid Region option $key") unless $method && $self->can ($method);
    return $self->$method;
}

sub bbox ( $self, @args ) {
    if (@args) {
        my @values = ref( $args[0] ) ? @{ $args[0] } : @args;
        Carp::croak ('Region bbox requires x1 y1 x2 y2') unless @values == 4;
        my ( $x1, $y1, $x2, $y2 ) = @values;
        ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
        ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
        $self->x      ($x1);
        $self->y      ($y1);
        $self->width  ( $x2 - $x1 );
        $self->height ( $y2 - $y1 );
    }
    return ( $self->x, $self->y, $self->x + $self->width, $self->y + $self->height );
}

sub rootx ($self) { return $self->widget->rootx + $self->x }
sub rooty ($self) { return $self->widget->rooty + $self->y }

sub rootxy ($self) {
    my @result = ( $self->rootx, $self->rooty );
    return wantarray ? @result : \@result;
}

sub rootbbox ($self) {
    my ( $x1, $y1 ) = $self->rootxy;
    return ( $x1, $y1, $x1 + $self->width, $y1 + $self->height );
}

*Width  = \&width;
*Height = \&height;
*X      = \&rootx;
*Y      = \&rooty;

1;
