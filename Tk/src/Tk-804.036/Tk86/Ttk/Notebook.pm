package Tk::Tk86::Ttk::Notebook;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub tabs ($self) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ('tabs') );
}

1;
