package Tk::Tk86::Ttk::Spinbox;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub get ($self) {
    return $self->_invoke_parts ('get');
}

sub set ( $self, $value ) {
    return $self->_invoke_parts ( 'set', $value );
}

1;
