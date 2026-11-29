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

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk::Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

1;
