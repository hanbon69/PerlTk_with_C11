package Tk86::Ttk::Scale;
use v5.44;
use parent 'Tk86::Ttk::Widget';
use Tk86 ();

sub get ( $self, @args ) {
    return $self->_invoke_parts ( 'get', @args );
}

sub set ( $self, $value ) {
    return $self->_invoke_parts ( 'set', $value );
}

sub coords ( $self, $value = undef ) {
    return Tk86::splitList ( $self->_invoke_parts ( 'coords', defined($value) ? $value : () ) );
}

1;
