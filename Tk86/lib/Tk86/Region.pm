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

sub configure {
    my ( $self, @args ) = @_;
    if ( !@args ) {
        my @rows =
            map { [ $_, $self->cfgName ($_), $self->cfgClass ($_), undef, $self->cget ($_) ] }
            sort keys %INDEX;
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $key = $args[0];
        my @row =
            ( $key, $self->cfgName ($key), $self->cfgClass ($key), undef, $self->cget ($key) );
        return wantarray ? @row : \@row;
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

sub cget {
    my ( $self, $key ) = @_;
    my ($method) = $key =~ /\A-(\w+)\z/;
    Carp::croak ("Invalid Region option $key") unless $method && $self->can ($method);
    return $self->$method;
}

sub bbox {
    my ( $self, @args ) = @_;
    if (@args) {
        my @values;
        if ( @args == 1 ) {
            my $arg = $args[0];
            if ( ref($arg) eq 'ARRAY' ) {
                @values = @{$arg};
            }
            elsif ( defined($arg) ) {
                my $text = $arg;
                $text =~ s/\A\s+//;
                $text =~ s/\s+\z//;
                @values = length($text) ? split /\s+/, $text : ();
            }
        }
        else {
            @values = @args;
        }
        Carp::croak ('Region bbox requires x1 y1 x2 y2') unless @values == 4;
        my ( $x1, $y1, $x2, $y2 ) = @values;
        ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
        ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
        $self->x      ($x1);
        $self->y      ($y1);
        $self->width  ( $x2 - $x1 );
        $self->height ( $y2 - $y1 );
    }
    my @result = ( $self->x, $self->y, $self->x + $self->width, $self->y + $self->height );
    return wantarray ? @result : \@result;
}

sub rootx {
    my ( $self, @args ) = @_;
    $self->x ( $args[0] - $self->widget->rootx ) if @args;
    return $self->widget->rootx + $self->x;
}

sub rooty {
    my ( $self, @args ) = @_;
    $self->y ( $args[0] - $self->widget->rooty ) if @args;
    return $self->widget->rooty + $self->y;
}

sub rootxy {
    my ( $self, @args ) = @_;
    if (@args) {
        my ( $x, $y ) = @args;
        $self->rootx ($x);
        $self->rooty ($y);
    }
    my @result = ( $self->rootx, $self->rooty );
    return wantarray ? @result : \@result;
}

sub rootbbox {
    my ($self) = @_;
    my ( $x1, $y1 ) = $self->rootxy;
    my @result = ( $x1, $y1, $x1 + $self->width, $y1 + $self->height );
    return wantarray ? @result : \@result;
}

*Width  = \&width;
*Height = \&height;
*X      = \&rootx;
*Y      = \&rooty;

1;
