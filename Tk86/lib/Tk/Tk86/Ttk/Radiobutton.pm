package Tk::Tk86::Ttk::Radiobutton;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub invoke ($self) {
    return $self->_invoke_parts ('invoke');
}

1;
