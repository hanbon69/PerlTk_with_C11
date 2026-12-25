package Tk86::Ttk::Entry;
use v5.44;
use parent 'Tk86::Ttk::Widget';
use Tk86 ();

sub get ($self) {
    return $self->_invoke_parts ('get');
}

sub insert ( $self, $index, $string ) {
    return $self->_invoke_parts ( 'insert', $index, $string );
}

sub delete ( $self, $first, $last = undef ) {
    return $self->_invoke_parts ( 'delete', $first, defined($last) ? $last : () );
}

sub index ( $self, $index ) {
    return $self->_invoke_parts ( 'index', $index );
}

sub icursor ( $self, $index ) {
    return $self->_invoke_parts ( 'icursor', $index );
}

sub bbox ( $self, $index ) {
    return Tk86::splitList ( $self->_invoke_parts ( 'bbox', $index ) );
}

sub selection ( $self, @args ) {
    return $self->_invoke_parts ( 'selection', @args );
}

sub validate ($self) {
    return $self->_invoke_parts ('validate');
}

sub xview ( $self, @args ) {
    my $result = $self->_invoke_parts ( 'xview', @args );
    return @args ? $result : Tk86::splitList ($result);
}

1;
