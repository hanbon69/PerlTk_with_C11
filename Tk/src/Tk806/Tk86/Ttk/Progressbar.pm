package Tk::Tk86::Ttk::Progressbar;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub start ( $self, $interval = undef ) {
    return $self->_invoke_parts ( 'start', defined($interval) ? $interval : () );
}

sub stop ($self) {
    return $self->_invoke_parts ('stop');
}

sub step ( $self, $amount = undef ) {
    return $self->_invoke_parts ( 'step', defined($amount) ? $amount : () );
}

sub value ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->configure ( -value => $value );
    }
    return $self->_invoke_parts ( 'cget', '-value' );
}

1;
