package Tk::Tk86::Entry;
use v5.44;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

my %ALIASES = (
    Delete           => ['delete'],
    Get              => ['get'],
    ICursor          => ['icursor'],
    Index            => ['index'],
    Insert           => ['insert'],
    scanDragTo       => [ 'scan',      'dragto' ],
    scanMark         => [ 'scan',      'mark' ],
    selectionAdjust  => [ 'selection', 'adjust' ],
    selectionAnchor  => [ 'selection', 'anchor' ],
    selectionClear   => [ 'selection', 'clear' ],
    selectionFrom    => [ 'selection', 'from' ],
    selectionPresent => [ 'selection', 'present' ],
    selectionRange   => [ 'selection', 'range' ],
    selectionTo      => [ 'selection', 'to' ],
    XView            => ['xview'],
);

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk::Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

1;
