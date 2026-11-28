package Tk::Tk86::Ttk::Treeview;
use v5.44;
use parent 'Tk::Tk86::Ttk::Widget';
use Tk::Tk86 ();

my %ALIASES = (
    tagAdd       => [ 'tag', 'add' ],
    tagConfigure => [ 'tag', 'configure' ],
    tagDelete    => [ 'tag', 'delete' ],
    tagHas       => [ 'tag', 'has' ],
    tagNames     => [ 'tag', 'names' ],
    tagRemove    => [ 'tag', 'remove' ],
);

sub selection ( $self, @args ) {
    return $self->_invoke_parts ( 'selection', @args ) if @args;
    return Tk::Tk86::splitList ( $self->_invoke_parts ('selection') );
}

sub children ( $self, $item ) {
    return Tk::Tk86::splitList ( $self->_invoke_parts ( 'children', $item ) );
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
