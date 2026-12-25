package Tk86::X11Font;
use v5.44;
use utf8;
use Carp         ();
use Scalar::Util qw(blessed);
use overload '""' => 'as_string', fallback => 1;
use Tk86 ();

my @FIELD = qw(
    foundry family weight slant swidth adstyle pixel point xres yres space
    avgwidth registry encoding
);

sub elem ( $self, $name, @args ) {
    return undef if exists $self->{Name};
    my $old = $self->{$name};
    $self->{$name} = $args[0] if @args;
    return $old;
}

for my $field (@FIELD) {
    my $method = ucfirst($field);
    no strict 'refs';
    *{$method} = sub {
        my $self = shift;
        return $self->elem ( $field, @_ );
    };
    *{$field} = \&{$method};
}

sub new ( $class, $widget, @args ) {
    Carp::croak ('X11Font requires a widget') unless blessed ($widget);
    my %font;
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $pattern = $args[0];
        if ( $pattern =~ /\A(-[^-]*){14}\z/ ) {
            @font{@FIELD} = split /-/, substr( $pattern, 1 );
        }
        else {
            $font{Name} = $pattern;
            if ( $pattern =~ /\A[^-]?-([^-]*-){2,}/ ) {
                my $resolved = eval { Tk86::xlistfonts ( $pattern, 1 ) };
                my ($candidate) =
                    ref($resolved) eq 'ARRAY' ? @{$resolved} : ();
                if ( defined($candidate) && $candidate =~ /\A(-[^-]*){14}/ ) {
                    my @concrete = split /-/, substr( $candidate, 1 );
                    my @request  = split /-/, $pattern;
                    my %matched;
                    my $index = 0;
                    shift @request if $pattern =~ /\A-/;
                    while ( @request && @concrete ) {
                        if ( $request[0] eq '*' ) {
                            shift @request;
                        }
                        elsif ( $request[0] eq $concrete[0] ) {
                            $matched{ $FIELD[$index] } = shift @request;
                        }
                        $index++;
                        shift @concrete;
                    }
                    %font = %matched unless @request;
                }
            }
        }
    }
    else {
        Carp::croak ('odd number of arguments to X11Font') if @args % 2;
        %font = @args;
    }
    $font{$_} ||= '*' for @FIELD;
    $font{MainWin} = $widget->MainWindow;
    return bless \%font, $class;
}

sub Pattern ($self) {
    return join( '-', '', @{$self}{@FIELD} );
}

sub Name ( $self, $count = undef ) {
    my $max     = wantarray ? ( $count || 128 ) : 1;
    my $pattern = $self->{Name} || $self->Pattern;
    my $names   = eval { Tk86::xlistfonts ( $pattern, $max ) };
    $names = [] unless ref($names) eq 'ARRAY';
    return wantarray ? @{$names} : $names->[0];
}

sub as_string {
    return scalar $_[0]->Name;
}

sub Clone ( $self, @args ) {
    my $clone = bless { %{$self} }, ref($self);
    if ( !exists $clone->{Name} ) {
        Carp::croak ('odd number of arguments to X11Font Clone') if @args % 2;
        while (@args) {
            my ( $key, $value ) = splice @args, 0, 2;
            Carp::croak ('Tk86::X11Font->Clone( key => value, ... )') if !$value;
            $clone->{$key} = $value;
        }
    }
    return $clone;
}

sub ascent ($self) {
    my $name = scalar $self->Name;
    return Tk86::invoke ( 'font', 'metrics', $name, '-ascent' );
}

sub descent ($self) {
    my $name = scalar $self->Name;
    return Tk86::invoke ( 'font', 'metrics', $name, '-descent' );
}

1;
