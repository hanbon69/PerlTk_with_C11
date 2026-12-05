package Tk::Tk86::Font;
use v5.44;
use utf8;
use Carp;
use overload '""' => 'as_string', fallback => 1;
use Tk::Tk86 ();

sub new ( $class, $parent, @args ) {
    croak ('Tk86 font parent must be a widget')
        unless blessed ($parent) && $parent->isa ('Tk::Tk86::Widget');
    my $name;
    my $existing = 0;
    if ( @args == 1 && defined( $args[0] ) && $args[0] !~ /^-/ ) {
        $name     = $args[0];
        $existing = 1;
    }
    else {
        croak ('Tk86 font options must be key/value pairs') if @args % 2;
        my %options;
        while (@args) {
            my ( $key, $value ) = splice @args, 0, 2;
            $key = "-$key" if $key !~ /^-/;
            $options{$key} = $value;
        }
        $name = Tk::Tk86::invoke ( 'font', 'create', %options );
    }
    return bless {
        _parent     => $parent,
        _name       => $name,
        _existing   => $existing,
        _generation => $Tk::Tk86::BACKEND_GENERATION,
        _deleted    => 0,
    }, $class;
}

sub Name ($self) { return $self->{_name} }
sub as_string    { return $_[0]->{_name} }

sub _require_alive ($self) {
    croak ("cannot operate on a deleted font") if $self->{_deleted};
    croak ("font belongs to a previous Tk86 backend generation")
        unless defined( $self->{_generation} )
        && $self->{_generation} == $Tk::Tk86::BACKEND_GENERATION;
    return;
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( @args == 1 ) {
        return Tk::Tk86::invoke ( 'font', 'configure', $self->{_name}, $args[0] );
    }
    croak            ('Tk86 font configure requires option/value pairs') if @args % 2;
    Tk::Tk86::invoke ( 'font', 'configure', $self->{_name}, @args );
    return $self;
}

sub cget ( $self, $option ) {
    return $self->configure ($option);
}

sub actual ( $self, @args ) {
    $self->_require_alive;
    my $result = Tk::Tk86::invoke ( 'font', 'actual', $self->{_name}, @args );
    return wantarray ? Tk::Tk86::splitList ($result) : $result;
}

sub metrics ( $self, @args ) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'font', 'metrics', $self->{_name}, @args );
}

sub measure ( $self, $text ) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'font', 'measure', $self->{_name}, $text );
}

sub Family     ( $self, @args ) { return $self->configure ( '-family',     @args ) }
sub Weight     ( $self, @args ) { return $self->configure ( '-weight',     @args ) }
sub Slant      ( $self, @args ) { return $self->configure ( '-slant',      @args ) }
sub Size       ( $self, @args ) { return $self->configure ( '-size',       @args ) }
sub Underline  ( $self, @args ) { return $self->configure ( '-underline',  @args ) }
sub Overstrike ( $self, @args ) { return $self->configure ( '-overstrike', @args ) }

sub Pixel ( $self, @args ) {
    my $old = $self->configure ('-size');
    $old = '*' if $old > 0;
    $self->configure ( -size => -$args[0] ) if @args;
    return $old;
}

sub Point ( $self, @args ) {
    my $old = 10 * $self->configure ('-size');
    $old = '*' if $old < 0;
    $self->configure ( -size => int( $args[0] / 10 ) ) if @args;
    return $old;
}

sub Clone ( $self, @args ) {
    return ref($self)->new ( $self->{_parent}, $self->actual, @args );
}

sub ascent  ($self) { return $self->metrics ('-ascent') }
sub descent ($self) { return $self->metrics ('-descent') }

sub delete ($self) {
    return if $self->{_deleted} || $self->{_existing};
    if ( defined( $self->{_generation} )
        && $self->{_generation} == $Tk::Tk86::BACKEND_GENERATION )
    {
        eval { Tk::Tk86::invoke ( 'font', 'delete', $self->{_name} ) };
    }
    $self->{_deleted} = 1;
    return;
}

sub DESTROY ($self) { return }

1;
