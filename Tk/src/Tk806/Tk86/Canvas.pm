package Tk::Tk86::Canvas;
use v5.44;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

my %ALIASES = (
    AddTag          => ['addtag'],
    createArc       => [ 'create', 'arc' ],
    createBitmap    => [ 'create', 'bitmap' ],
    createImage     => [ 'create', 'image' ],
    createLine      => [ 'create', 'line' ],
    createOval      => [ 'create', 'oval' ],
    createPolygon   => [ 'create', 'polygon' ],
    createRectangle => [ 'create', 'rectangle' ],
    createText      => [ 'create', 'text' ],
    createWindow    => [ 'create', 'window' ],
    Delete          => ['delete'],
    DTag            => ['dtag'],
    Find            => ['find'],
    GetTags         => ['gettags'],
    IMove           => ['imove'],
    itemCget        => ['itemcget'],
    itemConfigure   => ['itemconfigure'],
    itemcget        => ['itemcget'],
    itemconfigure   => ['itemconfigure'],
    lower           => ['lower'],
    moveTo          => ['moveto'],
    raise           => ['raise'],
    rChars          => ['rchars'],
    scanDrag        => [ 'scan',   'dragto' ],
    scanMark        => [ 'scan',   'mark' ],
    selectClear     => [ 'select', 'clear' ],
    selectFrom      => [ 'select', 'from' ],
    selectItem      => [ 'select', 'item' ],
    selectTo        => [ 'select', 'to' ],
    tagBind         => ['tagbind'],
);

sub lower ( $self, @args ) {
    return $self->_dispatch ( 'lower', @args );
}

sub raise ( $self, @args ) {
    return $self->_dispatch ( 'raise', @args );
}

sub addtag ( $self, @args ) {
    return $self->_dispatch ( 'addtag', @args );
}

sub bbox ( $self, @args ) {
    return $self->_dispatch ( 'bbox', @args );
}

sub coords ( $self, @args ) {
    return $self->_dispatch ( 'coords', @args );
}

sub dchars ( $self, @args ) {
    return $self->_dispatch ( 'dchars', @args );
}

sub dtag ( $self, @args ) {
    return $self->_dispatch ( 'dtag', @args );
}

sub find ( $self, @args ) {
    return $self->_dispatch ( 'find', @args );
}

sub focusItem ( $self, @args ) {
    return $self->_dispatch ( 'focus', @args );
}

sub gettags ( $self, @args ) {
    return $self->_dispatch ( 'gettags', @args );
}

sub icursor ( $self, @args ) {
    return $self->_dispatch ( 'icursor', @args );
}

sub insert ( $self, @args ) {
    return $self->_dispatch ( 'insert', @args );
}

sub itemBind ( $self, @args ) {
    return $self->_dispatch ( 'bind', @args );
}

sub move ( $self, @args ) {
    return $self->_dispatch ( 'move', @args );
}

sub postscript ( $self, @args ) {
    return $self->_dispatch ( 'postscript', @args );
}

sub scale ( $self, @args ) {
    return $self->_dispatch ( 'scale', @args );
}

sub select ( $self, @args ) {
    return $self->_dispatch ( 'select', @args );
}

sub type ( $self, @args ) {
    return $self->_dispatch ( 'type', @args );
}

sub xview ( $self, @args ) {
    return $self->_dispatch ( 'xview', @args );
}

sub yview ( $self, @args ) {
    return $self->_dispatch ( 'yview', @args );
}

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk::Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

1;
