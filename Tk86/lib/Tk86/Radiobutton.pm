package Tk86::Radiobutton;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    if ( !exists $args{-variable} ) {
        my $value = 0;
        $args{-variable} = \$value;
    }
    return $class->SUPER::new ( $parent, %args );
}

sub invoke ($self) {
    return $self->_invoke_parts ('invoke');
}

sub Invoke ($self) { return $self->invoke }

1;
