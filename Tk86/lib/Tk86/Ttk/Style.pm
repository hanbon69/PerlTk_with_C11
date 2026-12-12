package Tk86::Ttk::Style;
use v5.44;
use Carp ();
use Tk86 ();

sub new ( $class, $name ) {
    return bless { _name => $name }, $class;
}

sub Name ($self) { return $self->{_name} }

sub configure ( $self, @args ) {
    if ( !@args ) {
        return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'configure', $self->{_name} ) );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::splitList (
            Tk86::invoke ( 'ttk::style', 'configure', $self->{_name}, $args[0] ) );
    }
    Tk86::invoke ( 'ttk::style', 'configure', $self->{_name}, Tk86::Widget::_options (@args) );
    return $self;
}

sub map ( $self, @args ) {
    if ( !@args ) {
        return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'map', $self->{_name} ) );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'map', $self->{_name}, $args[0] ) );
    }
    Tk86::invoke ( 'ttk::style', 'map', $self->{_name},
        map { Tk86::Widget::_tcl_value ($_) } @args );
    return $self;
}

sub lookup ( $self, $option, $state = undef ) {
    return Tk86::invoke ( 'ttk::style', 'lookup', $self->{_name}, $option,
        defined($state) ? ( Tk86::Widget::_tcl_value ($state) ) : () );
}

sub layout ( $self, @args ) {
    if (@args) {
        Tk86::invoke ( 'ttk::style', 'layout', $self->{_name},
            map { Tk86::Widget::_tcl_value ($_) } @args );
        return $self;
    }
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'layout', $self->{_name} ) );
}

sub layoutTree ($self) {
    my $raw   = Tk86::invoke ( 'ttk::style', 'layout', $self->{_name} );
    my $count = Tk86::invoke ( 'llength',    $raw );
    my @elements;
    return wantarray ? () : [] if $count < 1;
    my $first     = Tk86::invoke ( 'lindex',  $raw, 0 );
    my $first_len = Tk86::invoke ( 'llength', $first );
    if ( $first_len > 1 ) {
        for my $index ( 0 .. $count - 1 ) {
            my $spec = Tk86::invoke ( 'lindex', $raw, $index );
            push @elements, [ Tk86::splitList ($spec) ];
        }
    }
    else {
        push @elements, [ Tk86::splitList ($raw) ];
    }
    return wantarray ? @elements : \@elements;
}

sub elementNames ($self) {
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'element', 'names' ) );
}

sub elementCreate ( $self, $name, @args ) {
    Tk86::invoke ( 'ttk::style', 'element', 'create', $name,
        map { Tk86::Widget::_tcl_value ($_) } @args );
    return $name;
}

sub elementConfigure ( $self, $name, @args ) {
    Carp::croak ('ttk element options does not accept option arguments')
        if @args;
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'element', 'options', $name ) );
}

sub elementOptions ( $self, $name, @args ) {
    return $self->elementConfigure ( $name, @args );
}

1;
