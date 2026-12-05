package Tk::Tk86::Ttk::Style;
use v5.44;
use Tk::Tk86 ();

sub new ( $class, $name ) {
    return bless { _name => $name }, $class;
}

sub Name ($self) { return $self->{_name} }

sub configure ( $self, @args ) {
    if ( !@args ) {
        return Tk::Tk86::splitList (
            Tk::Tk86::invoke ( 'ttk::style', 'configure', $self->{_name} ) );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk::Tk86::splitList (
            Tk::Tk86::invoke ( 'ttk::style', 'configure', $self->{_name}, $args[0] ) );
    }
    Tk::Tk86::invoke ( 'ttk::style', 'configure', $self->{_name},
        Tk::Tk86::Widget::_options (@args) );
    return $self;
}

sub map ( $self, @args ) {
    if ( !@args ) {
        return Tk::Tk86::splitList ( Tk::Tk86::invoke ( 'ttk::style', 'map', $self->{_name} ) );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk::Tk86::splitList (
            Tk::Tk86::invoke ( 'ttk::style', 'map', $self->{_name}, $args[0] ) );
    }
    Tk::Tk86::invoke ( 'ttk::style', 'map', $self->{_name},
        map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    return $self;
}

sub lookup ( $self, $option, $state = undef ) {
    return Tk::Tk86::invoke ( 'ttk::style', 'lookup', $self->{_name}, $option,
        defined($state) ? ($state) : () );
}

sub layout ( $self, @args ) {
    if (@args) {
        Tk::Tk86::invoke ( 'ttk::style', 'layout', $self->{_name},
            map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
        return $self;
    }
    return Tk::Tk86::splitList ( Tk::Tk86::invoke ( 'ttk::style', 'layout', $self->{_name} ) );
}

sub elementNames ($self) {
    return Tk::Tk86::splitList ( Tk::Tk86::invoke ( 'ttk::style', 'element', 'names' ) );
}

sub elementCreate ( $self, $name, @args ) {
    Tk::Tk86::invoke ( 'ttk::style', 'element', 'create', $name,
        map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    return $name;
}

sub elementConfigure ( $self, $name, @args ) {
    return Tk::Tk86::invoke ( 'ttk::style', 'element', 'configure', $name,
        map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
}

1;
