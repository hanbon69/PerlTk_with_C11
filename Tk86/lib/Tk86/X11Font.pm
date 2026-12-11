package Tk86::X11Font;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use overload '""' => 'as_string', fallback => 1;
use Tk86 ();

my @FIELD = qw(
    foundry family weight slant swidth adstyle pixel point xres yres space
    avgwidth registry encoding
);

for my $field (@FIELD) {
    my $method = ucfirst($field);
    no strict 'refs';
    *{$method} = sub {
        my $self = shift;
        $self->{$field} = shift if @_;
        return $self->{$field};
    };
    *{$field} = \&{$method};
}

sub new ( $class, $widget, @args ) {
    Carp::croak ('X11Font requires a widget') unless blessed ($widget);
    my %font;
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $pattern = $args[0];
        $font{Name} = $pattern;
        if ( $pattern =~ /\A(-[^-]*){14}\z/ ) {
            @font{@FIELD} = split /-/, substr( $pattern, 1 );
        }
    }
    else {
        Carp::croak ('odd number of arguments to X11Font') if @args % 2;
        %font = @args;
    }
    $font{$_} //= '*' for @FIELD;
    $font{MainWin} = $widget->MainWindow;
    $font{Name} //= join( '-', '', @font{@FIELD} );
    return bless \%font, $class;
}

sub Pattern ($self) {
    return join( '-', '', @{$self}{@FIELD} );
}

sub Name ( $self, $count = undef ) {
    return $self->{Name} unless wantarray;
    my $max     = $count // 128;
    my $pattern = $self->{Name} || $self->Pattern;
    my $names   = eval { Tk86::xlistfonts ( $pattern, $max ) };
    return () unless ref($names) eq 'ARRAY';
    return @{$names};
}

sub as_string {
    return scalar $_[0]->Name;
}

sub elem ( $self, $name, $value = undef ) {
    $self->{$name} = $value if defined($value);
    return $self->{$name};
}

sub Clone ( $self, @args ) {
    my %copy = %{$self};
    while (@args) {
        my ( $key, $value ) = splice @args, 0, 2;
        $copy{$key} = $value;
    }
    return bless \%copy, ref($self);
}

sub ascent ($self) {
    return Tk86::invoke ( 'font', 'metrics', scalar $self->Name, '-ascent' );
}

sub descent ($self) {
    return Tk86::invoke ( 'font', 'metrics', scalar $self->Name, '-descent' );
}

1;
