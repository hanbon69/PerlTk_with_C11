package Tk::Tk86::Ttk::Scale;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub get ($self) {
    return $self->_invoke_parts ('get');
}

sub set ( $self, $value ) {
    return $self->_invoke_parts ( 'set', $value );
}

sub coords ( $self, $value = undef ) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ( 'coords', defined($value) ? $value : () ) );
}

1;
