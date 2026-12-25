package Tk86::Ttk::Panedwindow;
use v5.44;
use parent 'Tk86::Ttk::Widget';
use Tk86 ();

sub add ( $self, $pane, %args ) {
    $self->_invoke_parts ( 'add', $pane, Tk86::Widget::_options (%args) );
    return $pane;
}

sub insert ( $self, $index, $pane, %args ) {
    $self->_invoke_parts ( 'insert', $index, $pane, Tk86::Widget::_options (%args) );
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
        $self->_invoke_parts ( 'pane', $pane, Tk86::Widget::_options (@args) );
        return $self;
    }
    return Tk86::splitList ( $self->_invoke_parts ( 'pane', $pane ) );
}

sub panes ($self) {
    return Tk86::splitList ( $self->_invoke_parts ('panes') );
}

sub sashpos ( $self, $index, $newpos = undef ) {
    return $self->_invoke_parts ( 'sashpos', $index, defined($newpos) ? $newpos : () );
}

sub proxy ( $self, @args ) {
    return $self->_invoke_parts ( 'proxy', @args );
}

1;
