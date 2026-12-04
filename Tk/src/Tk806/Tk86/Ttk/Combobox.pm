package Tk::Tk86::Ttk::Combobox;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub current ( $self, $index = undef ) {
    return $self->_invoke_parts ('current') if !defined($index);
    $self->_invoke_parts ( 'current', $index );
    return $self->_invoke_parts ('current');
}

sub values ( $self, $values = undef ) {
    if ( defined($values) ) {
        $self->configure ( -values => $values );
    }
    return Tk::Tk86::splitList ( $self->cget ('-values') );
}

sub set ( $self, @values ) {
    return $self->_invoke_parts ( 'set', @values );
}

sub get ($self) {
    return $self->_invoke_parts ('get');
}

sub popdownWindow ($self) {
    return Tk::Tk86::invoke ( 'ttk::combobox::PopdownWindow', $self->PathName );
}

1;
