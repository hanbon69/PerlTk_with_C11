package Tk86::Checkbutton;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $default;
    if ( !exists $args{-variable} ) {
        my $value = 0;
        $default = \$value;
        $args{-variable} = $default;
    }
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_default_variable} = $default if $default;
    return $self;
}

sub _sync_value ($self) {
    my $variable = $self->cget ('-variable');
    if (   defined( $self->{_default_variable} )
        && ref($variable) eq 'SCALAR'
        && $variable == $self->{_default_variable} )
    {
        $self->{Value} = ${$variable};
        return;
    }
    if ( !ref($variable) && defined($variable) && length($variable) ) {
        my $value = eval { Tk86::invoke ( 'set', $variable ) };
        $self->{Value} = $value if defined($value);
    }
    return;
}

sub invoke ($self) {
    my $result = $self->_invoke_parts ('invoke');
    $self->_sync_value;
    return $result;
}

sub Invoke ($self) { return $self->invoke }

sub select {
    my $self = shift;
    $self->_require_alive;
    my $result = $self->_invoke_parts ( 'select', @_ );
    $self->_sync_value;
    return $result;
}

sub deselect {
    my $self = shift;
    $self->_require_alive;
    my $result = $self->_invoke_parts ( 'deselect', @_ );
    $self->_sync_value;
    return $result;
}

sub toggle {
    my $self = shift;
    $self->_require_alive;
    my $result = $self->_invoke_parts ( 'toggle', @_ );
    $self->_sync_value;
    return $result;
}

1;
