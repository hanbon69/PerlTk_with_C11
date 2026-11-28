package Tk::Tk86::Ttk::Style;
use v5.44;
use Tk::Tk86 ();

sub new ( $class, $name ) {
    return bless { _name => $name }, $class;
}

sub Name ($self) { return $self->{_name} }

sub configure ( $self, %args ) {
    Tk::Tk86::invoke ( 'ttk::style', 'configure', $self->{_name},
        Tk::Tk86::Widget::_options (%args) );
    return $self;
}

sub map ( $self, @args ) {
    Tk::Tk86::invoke ( 'ttk::style', 'map', $self->{_name},
        map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    return $self;
}

sub lookup ( $self, $option, $state = undef ) {
    return Tk::Tk86::invoke ( 'ttk::style', 'lookup', $self->{_name}, $option,
        defined($state) ? ($state) : () );
}

sub layout ( $self, @args ) {
    Tk::Tk86::invoke ( 'ttk::style', 'layout', $self->{_name},
        map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    return $self;
}

1;
