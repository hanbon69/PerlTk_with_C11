package Tk86::Ttk::Treeview;
use v5.44;
use parent 'Tk86::Ttk::Widget';
use Tk86 ();

my %ALIASES = (
    tagAdd       => [ 'tag', 'add' ],
    tagConfigure => [ 'tag', 'configure' ],
    tagDelete    => [ 'tag', 'delete' ],
    tagHas       => [ 'tag', 'has' ],
    tagNames     => [ 'tag', 'names' ],
    tagRemove    => [ 'tag', 'remove' ],
);

sub selection ( $self, @args ) {
    if (@args) {
        if ( @args >= 2 && $args[0] =~ /\A(?:set|add|remove|toggle)\z/ ) {
            my ( $op, @items ) = @args;
            my $items = @items == 1 ? $items[0] : \@items;
            return $self->_invoke_parts ( 'selection', $op, $items );
        }
        return $self->_invoke_parts ( 'selection', @args );
    }
    return Tk86::splitList ( $self->_invoke_parts ('selection') );
}

sub children ( $self, $item, @children ) {
    if (@children) {
        my $new = @children == 1 ? $children[0] : [@children];
        $self->_invoke_parts ( 'children', $item, $new );
        return $self;
    }
    return Tk86::splitList ( $self->_invoke_parts ( 'children', $item ) );
}

sub item ( $self, $item, @args ) {
    if ( @args == 1 ) {
        return $self->_invoke_parts ( 'item', $item, $args[0] );
    }
    if ( @args > 1 ) {
        $self->_invoke_parts ( 'item', $item, Tk86::Widget::_options (@args) );
        return $self;
    }
    return Tk86::splitList ( $self->_invoke_parts ( 'item', $item ) );
}

sub column ( $self, $column, @args ) {
    if ( @args == 1 ) {
        return $self->_invoke_parts ( 'column', $column, $args[0] );
    }
    if ( @args > 1 ) {
        $self->_invoke_parts ( 'column', $column, Tk86::Widget::_options (@args) );
        return $self;
    }
    return Tk86::splitList ( $self->_invoke_parts ( 'column', $column ) );
}

sub heading ( $self, $column, @args ) {
    if ( @args == 1 ) {
        return $self->_invoke_parts ( 'heading', $column, $args[0] );
    }
    if ( @args > 1 ) {
        $self->_invoke_parts ( 'heading', $column, Tk86::Widget::_options (@args) );
        return $self;
    }
    return Tk86::splitList ( $self->_invoke_parts ( 'heading', $column ) );
}

sub set ( $self, $item, $column = undef, $value = undef ) {
    return Tk86::splitList ( $self->_invoke_parts ( 'set', $item ) ) if !defined($column);
    return $self->_invoke_parts ( 'set', $item, $column ) if !defined($value);
    return $self->_invoke_parts ( 'set', $item, $column, $value );
}

sub get ( $self, $item, $column ) {
    return $self->_invoke_parts ( 'set', $item, $column );
}

sub bbox ( $self, $item, $column = undef ) {
    return Tk86::splitList (
        $self->_invoke_parts ( 'bbox', $item, defined($column) ? $column : () ) );
}

sub move ( $self, $item, $parent, $index ) {
    return $self->_invoke_parts ( 'move', $item, $parent, $index );
}

sub next ( $self, $item ) {
    return $self->_invoke_parts ( 'next', $item );
}

sub prev ( $self, $item ) {
    return $self->_invoke_parts ( 'prev', $item );
}

sub parent ( $self, $item ) {
    return $self->_invoke_parts ( 'parent', $item );
}

sub focus ( $self, $item = undef ) {
    return $self->_invoke_parts ('focus') if !defined($item);
    return $self->_invoke_parts ( 'focus', $item );
}

sub see ( $self, $item ) {
    return $self->_invoke_parts ( 'see', $item );
}

sub exists ( $self, $item ) {
    return $self->_invoke_parts ( 'exists', $item );
}

sub index ( $self, $item ) {
    return $self->_invoke_parts ( 'index', $item );
}

sub tag ( $self, @args ) {
    my $result;
    if ( @args > 2 && ( $args[0] eq 'add' || $args[0] eq 'remove' ) ) {
        my ( $op, $tag, @items ) = @args;
        my $items = @items == 1 ? $items[0] : \@items;
        $result = $self->_invoke_parts ( 'tag', $op, $tag, $items );
    }
    else {
        $result = $self->_invoke_parts ( 'tag', @args );
    }
    if (@args) {
        my $op = $args[0];
        return Tk86::splitList ($result)
            if $op eq 'names'
            || ( $op eq 'has'       && @args == 2 )
            || ( $op eq 'configure' && @args <= 2 );
    }
    return $result;
}

sub xview ( $self, @args ) {
    my $result = $self->_invoke_parts ( 'xview', @args );
    return @args ? $result : Tk86::splitList ($result);
}

sub yview ( $self, @args ) {
    my $result = $self->_invoke_parts ( 'yview', @args );
    return @args ? $result : Tk86::splitList ($result);
}

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

1;
