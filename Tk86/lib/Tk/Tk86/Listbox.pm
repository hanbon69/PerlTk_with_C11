package Tk::Tk86::Listbox;
use v5.44;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

my %ALIASES = (
    Activate          => ['activate'],
    BBox              => ['bbox'],
    CurSelection      => ['curselection'],
    Delete            => ['delete'],
    Get               => ['get'],
    Index             => ['index'],
    Insert            => ['insert'],
    itemCget          => ['itemcget'],
    itemConfigure     => ['itemconfigure'],
    Nearest           => ['nearest'],
    scanDragTo        => [ 'scan', 'dragto' ],
    scanMark          => [ 'scan', 'mark' ],
    See               => ['see'],
    selectionAnchor   => [ 'selection', 'anchor' ],
    selectionClear    => [ 'selection', 'clear' ],
    selectionIncludes => [ 'selection', 'includes' ],
    selectionSet      => [ 'selection', 'set' ],
    Size              => ['size'],
    XView             => ['xview'],
    YView             => ['yview'],
);

sub curselection ($self) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ('curselection') );
}

sub get ( $self, @indices ) {
    my $value = $self->_invoke_parts ( 'get', @indices );
    return $value if @indices == 1;
    return Tk::Tk86::splitList ($value);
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
