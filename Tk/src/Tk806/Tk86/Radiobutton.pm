package Tk::Tk86::Radiobutton;
use v5.44;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

sub invoke ($self) {
    return $self->_invoke_parts ('invoke');
}

1;
