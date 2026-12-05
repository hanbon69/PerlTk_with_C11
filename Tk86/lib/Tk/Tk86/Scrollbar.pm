package Tk::Tk86::Scrollbar;
use v5.44;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

sub get ($self) {
    my @values = Tk::Tk86::splitList ( $self->_invoke_parts ('get') );
    return wantarray ? @values : \@values;
}

sub set ( $self, @values ) {
    $self->_invoke_parts ( 'set', @values );
    return $self;
}

sub Needed ($self) {
    my @values = $self->get;
    return 1 unless @values == 2;
    return 1 if $values[0] != 0.0;
    return 1 if $values[1] != 1.0;
    return 0;
}

1;
