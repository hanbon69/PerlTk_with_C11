package Tk::Tk86::Ttk::Notebook;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub tabs ($self) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ('tabs') );
}

sub add ( $self, $window, %args ) {
    $self->_invoke_parts ( 'add', $window, Tk::Tk86::Widget::_options (%args) );
    return $window;
}

sub insert ( $self, $index, $window, %args ) {
    $self->_invoke_parts ( 'insert', $index, $window, Tk::Tk86::Widget::_options (%args) );
    return $window;
}

sub forget ( $self, $tab ) {
    return $self->_invoke_parts ( 'forget', $tab );
}

sub select ( $self, $tab = undef ) {
    return $self->_invoke_parts ('select') if !defined($tab);
    $self->_invoke_parts ( 'select', $tab );
    return $self->_invoke_parts ('select');
}

sub tab ( $self, $tab, @args ) {
    if ( @args == 1 ) {
        return $self->_invoke_parts ( 'tab', $tab, $args[0] );
    }
    if ( @args > 1 ) {
        $self->_invoke_parts ( 'tab', $tab, Tk::Tk86::Widget::_options (@args) );
        return $self;
    }
    return Tk::Tk86::splitList ( $self->_invoke_parts ( 'tab', $tab ) );
}

sub index ( $self, $tab ) {
    return $self->_invoke_parts ( 'index', $tab );
}

sub enable ( $self, $tab ) {
    $self->_invoke_parts ( 'tab', $tab, -state => 'normal' );
    return $self;
}

sub disable ( $self, $tab ) {
    $self->_invoke_parts ( 'tab', $tab, -state => 'disabled' );
    return $self;
}

sub hide ( $self, $tab ) {
    return $self->_invoke_parts ( 'hide', $tab );
}

sub show ( $self, $tab ) {
    $self->_invoke_parts ( 'tab', $tab, -state => 'normal' );
    return $self;
}

sub bbox ( $self, @args ) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ( 'bbox', @args ) );
}

1;
