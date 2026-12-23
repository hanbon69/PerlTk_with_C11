package Tk86::Font;
use v5.44;
use utf8;
use Carp;
use overload '""' => 'as_string', fallback => 1;
use Tk86 ();

my %TK_FIELD = (
    family     => '-family',
    size       => '-size',
    weight     => '-weight',
    slant      => '-slant',
    underline  => '-underline',
    overstrike => '-overstrike',
);

my %X_FIELD = map { $_ => 1 } qw(foundry swidth adstyle xres yres space avgwidth registry encoding);

sub new ( $class, $parent, @args ) {
    croak ('Tk86 font parent must be a widget')
        unless blessed ($parent) && $parent->isa ('Tk86::Widget');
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
            my $bare = $key =~ s/\A-//r;
            if ( $bare eq 'point' ) {
                $options{-size} = -int( $value / 10 + 0.5 );
            }
            elsif ( $bare eq 'pixel' ) {
                $options{-size} = -$value;
            }
            elsif ( exists $TK_FIELD{$bare} ) {
                $options{ $TK_FIELD{$bare} } = $value;
            }
            elsif ( exists $X_FIELD{$bare} ) {
                next;
            }
            else {
                $options{ $key =~ /\A-/ ? $key : "-$key" } = $value;
            }
        }
        $name = Tk86::invoke ( 'font', 'create', %options );
    }
    return bless {
        _parent     => $parent,
        _name       => $name,
        _existing   => $existing,
        _generation => $Tk86::BACKEND_GENERATION,
        _deleted    => 0,
    }, $class;
}

sub new_named ( $class, $parent, $name ) {
    return bless {
        _parent     => $parent,
        _name       => $name,
        _existing   => 1,
        _generation => $Tk86::BACKEND_GENERATION,
        _deleted    => 0,
    }, $class;
}

sub Name ( $self, $maximum = undef ) {
    $self->_require_alive;
    return $self->{_name} unless wantarray;
    my $max   = $maximum // 128;
    my $names = eval { Tk86::xlistfonts ( $self->Pattern, $max ) };
    return () unless ref($names) eq 'ARRAY';
    return @{$names};
}

sub as_string { return $_[0]->{_name} }

sub _require_alive ($self) {
    croak ("cannot operate on a deleted font") if $self->{_deleted};
    croak ("font belongs to a previous Tk86 backend generation")
        unless defined( $self->{_generation} )
        && $self->{_generation} == $Tk86::BACKEND_GENERATION;
    return;
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    return Tk86::splitList ( Tk86::invoke ( 'font', 'configure', $self->{_name} ) )
        if !@args;
    if ( @args == 1 ) {
        return Tk86::invoke ( 'font', 'configure', $self->{_name}, $args[0] );
    }
    croak        ('Tk86 font configure requires option/value pairs') if @args % 2;
    Tk86::invoke ( 'font', 'configure', $self->{_name}, @args );
    return undef;
}

sub families ($self) {
    my $result = Tk86::invoke ( 'font', 'families' );
    return wantarray ? Tk86::splitList ($result) : $result;
}

sub names ($self) {
    my $result = Tk86::invoke ( 'font', 'names' );
    return wantarray ? Tk86::splitList ($result) : $result;
}

sub create ( $class, @args ) {
    return Tk86::invoke ( 'font', 'create', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub cget ( $self, $option ) {
    return $self->configure ($option);
}

sub _tk84_actual_size ( $self, $size ) {
    return $size unless defined($size) && !ref($size);
    my $configured = eval { $self->configure ('-size') };
    if ( defined($configured) && $configured =~ /\A-?\d+\z/ && $configured < 0 ) {
        return 0 + $configured;
    }
    my $point = $size;
    if ( defined($configured) && $configured =~ /\A\d+\z/ && $configured > 0 ) {
        $point = 0 + $configured;
    }
    if ( defined($point) && $point > 0 ) {
        my $scaling = eval { Tk86::invoke ( 'tk', 'scaling' ) } // 1;
        $size = -int( $point * $scaling + 0.5 );
    }
    return $size;
}

sub actual ( $self, @args ) {
    $self->_require_alive;
    my $result = Tk86::invoke ( 'font', 'actual', $self->{_name}, @args );
    if (@args) {
        if ( @args == 1 && $args[0] eq '-size' ) {
            return $self->_tk84_actual_size ($result);
        }
        return $result;
    }
    my @items = Tk86::splitList ($result);
    for ( my $index = 0 ; $index + 1 < @items ; $index += 2 ) {
        if ( $items[$index] eq '-size' ) {
            $items[ $index + 1 ] = $self->_tk84_actual_size ( $items[ $index + 1 ] );
        }
    }
    return wantarray ? @items : \@items;
}

sub metrics ( $self, @args ) {
    $self->_require_alive;
    my $result = Tk86::invoke ( 'font', 'metrics', $self->{_name}, @args );
    return $result if @args;
    return Tk86::splitList ($result);
}

sub measure ( $self, $text ) {
    $self->_require_alive;
    return Tk86::invoke ( 'font', 'measure', $self->{_name}, $text );
}

sub Family     ( $self, @args ) { return $self->configure ( '-family',     @args ) }
sub Weight     ( $self, @args ) { return $self->configure ( '-weight',     @args ) }
sub Slant      ( $self, @args ) { return $self->configure ( '-slant',      @args ) }
sub Size       ( $self, @args ) { return $self->configure ( '-size',       @args ) }
sub Underline  ( $self, @args ) { return $self->configure ( '-underline',  @args ) }
sub Overstrike ( $self, @args ) { return $self->configure ( '-overstrike', @args ) }

sub _xonly { return '*' }

sub Foundry  { return '*' }
sub Swidth   { return '*' }
sub Adstyle  { return '*' }
sub Xres     { return '*' }
sub Yres     { return '*' }
sub Space    { return '*' }
sub Avgwidth { return '*' }
sub Registry { return '*' }
sub Encoding { return '*' }

sub Pattern ($self) {
    my @fields = qw(
        foundry family weight slant swidth adstyle pixel point
        xres yres space avgwidth registry encoding
    );
    my @parts;
    for my $field (@fields) {
        my $value;
        if    ( $X_FIELD{$field} ) { $value = '*' }
        elsif ( $field eq 'family' ) {
            $value = $self->Family;
            $value =~ s/(?:Times\s+New\s+Roman|New York)/Times/i;
            $value =~ s/(?:Courier\s+New|Monaco)/Courier/i;
            $value =~ s/(?:Arial|Geneva)/Helvetica/i;
        }
        elsif ( $field eq 'weight' ) {
            $value = $self->Weight;
            $value = 'medium' if $value eq 'normal';
        }
        elsif ( $field eq 'slant' ) {
            $value = substr( $self->Slant, 0, 1 );
        }
        elsif ( $field eq 'pixel' ) { $value = $self->Pixel }
        elsif ( $field eq 'point' ) { $value = $self->Point }
        else                        { $value = '*' }
        push @parts, $value;
    }
    return join( '-', '', @parts );
}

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
    my %options = $self->actual;
    while (@args) {
        my ( $key, $value ) = splice @args, 0, 2;
        $key = "-$key" if $key !~ /\A-/;
        $options{$key} = $value;
    }
    return ref($self)->new ( $self->{_parent}, %options );
}

sub ascent  ($self) { return $self->metrics ('-ascent') }
sub descent ($self) { return $self->metrics ('-descent') }

sub delete ($self) {
    return if $self->{_deleted} || $self->{_existing};
    if ( defined( $self->{_generation} )
        && $self->{_generation} == $Tk86::BACKEND_GENERATION )
    {
        eval { Tk86::invoke ( 'font', 'delete', $self->{_name} ) };
    }
    $self->{_deleted} = 1;
    return;
}

sub DESTROY ($self) { return }

1;
