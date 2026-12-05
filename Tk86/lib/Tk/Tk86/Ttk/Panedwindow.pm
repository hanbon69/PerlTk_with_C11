package Tk::Tk86::Ttk::Panedwindow;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

sub add ( $self, $pane, %args ) {
    $self->_invoke_parts ( 'add', $pane, Tk::Tk86::Widget::_options (%args) );
    return $pane;
}

sub insert ( $self, $index, $pane, %args ) {
    $self->_invoke_parts ( 'insert', $index, $pane, Tk::Tk86::Widget::_options (%args) );
    return $pane;
}

sub forget ( $self, $pane ) {
    return $self->_invoke_parts ( 'forget', $pane );
}

sub pane ( $self, $pane, @args ) {
    if ( @args == 1 ) {
        return $self->_invoke_parts ( 'pane', $pane, $args[0] );
    }
    if ( @args > 1 ) {
        $self->_invoke_parts ( 'pane', $pane, Tk::Tk86::Widget::_options (@args) );
        return $self;
    }
    return Tk::Tk86::splitList ( $self->_invoke_parts ( 'pane', $pane ) );
}

sub panes ($self) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ('panes') );
}

sub proxy ( $self, @args ) {
    return $self->_invoke_parts ( 'proxy', @args );
}

1;
