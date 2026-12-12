package Tk86::FontChooser;
use v5.44;
use Carp;
use Tk86 ();

sub new ( $class, %args ) {
    my $self = bless { _destroyed => 0 }, $class;
    $self->configure (%args) if %args;
    return $self;
}

sub _require_alive ($self) {
    croak ("cannot operate on a destroyed font chooser") if $self->{_destroyed};
    return;
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    return Tk86::splitList ( Tk86::invoke ( 'tk', 'fontchooser', 'configure' ) )
        if !@args;
    return Tk86::invoke ( 'tk', 'fontchooser', 'configure', $args[0] )
        if @args == 1;
    Carp::croak ('Tk86 font chooser configure requires option/value pairs')
        if @args % 2;
    Tk86::invoke ( 'tk', 'fontchooser', 'configure', map { Tk86::Widget::_tcl_value ($_) } @args );
    return $self;
}

sub cget ( $self, $option ) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', 'fontchooser', 'configure', $option );
}

sub show ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', 'fontchooser', 'show' );
}

sub hide ($self) {
    $self->_require_alive;
    return if !Tk86::eval ('winfo exists .__tk__fontchooser');
    return Tk86::invoke ( 'tk', 'fontchooser', 'hide' );
}

sub destroy ($self) {
    return if $self->{_destroyed};
    $self->hide;
    $self->{_destroyed} = 1;
    return;
}

sub DESTROY ($self) { return }

1;
