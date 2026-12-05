package Tk86::Ttk::Checkbutton;
use v5.44;
use parent 'Tk86::Ttk::Widget';
use Tk86 ();

sub invoke ($self) {
    return $self->_invoke_parts ('invoke');
}

1;
