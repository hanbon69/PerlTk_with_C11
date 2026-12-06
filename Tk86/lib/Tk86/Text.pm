package Tk86::Text;
use v5.44;
use Carp ();
use parent 'Tk86::Widget';
use Tk86 ();

my %ALIASES = (
    Compare      => ['compare'],
    Count        => ['count'],
    Debug        => ['debug'],
    Delete       => ['delete'],
    dLineInfo    => ['dlineinfo'],
    dlineinfo    => ['dlineinfo'],
    Edit         => ['edit'],
    Get          => ['get'],
    imageCreate  => [ 'image', 'create' ],
    imageNames   => [ 'image', 'names' ],
    Index        => ['index'],
    Insert       => ['insert'],
    markGravity  => [ 'mark', 'gravity' ],
    markNames    => [ 'mark', 'names' ],
    markNext     => [ 'mark', 'next' ],
    markPrevious => [ 'mark', 'previous' ],
    markSet      => [ 'mark', 'set' ],
    markUnset    => [ 'mark', 'unset' ],
    peerCreate   => [ 'peer', 'create' ],
    peerNames    => [ 'peer', 'names' ],
    Replace      => ['replace'],
    Search       => ['search'],
    See          => ['see'],
    tagAdd       => [ 'tag',    'add' ],
    tagBind      => [ 'tag',    'bind' ],
    tagCget      => [ 'tag',    'cget' ],
    tagConfigure => [ 'tag',    'configure' ],
    tagDelete    => [ 'tag',    'delete' ],
    tagLower     => [ 'tag',    'lower' ],
    tagNames     => [ 'tag',    'names' ],
    tagNextRange => [ 'tag',    'nextrange' ],
    tagPrevRange => [ 'tag',    'prevrange' ],
    tagRaise     => [ 'tag',    'raise' ],
    tagRanges    => [ 'tag',    'ranges' ],
    tagRemove    => [ 'tag',    'remove' ],
    windowCreate => [ 'window', 'create' ],
    windowNames  => [ 'window', 'names' ],
    XView        => ['xview'],
    YView        => ['yview'],
);

sub bbox ( $self, @args ) {
    return $self->_dispatch ( 'bbox', @args );
}

sub compare ( $self, @args ) {
    return $self->_dispatch ( 'compare', @args );
}

sub count ( $self, @args ) {
    return $self->_dispatch ( 'count', @args );
}

sub debug ( $self, @args ) {
    return $self->_dispatch ( 'debug', @args );
}

sub dlineinfo ( $self, @args ) {
    return $self->_dispatch ( 'dlineinfo', @args );
}

sub dump ( $self, @args ) {
    return $self->_dispatch ( 'dump', @args );
}

sub edit ( $self, @args ) {
    return $self->_dispatch ( 'edit', @args );
}

sub get ( $self, @args ) {
    return $self->_dispatch ( 'get', @args );
}

sub image ( $self, @args ) {
    return $self->_dispatch ( 'image', @args );
}

sub index ( $self, @args ) {
    return $self->_dispatch ( 'index', @args );
}

sub insert ( $self, @args ) {
    return $self->_dispatch ( 'insert', @args );
}

sub mark ( $self, @args ) {
    return $self->_dispatch ( 'mark', @args );
}

sub peer ( $self, @args ) {
    return $self->_dispatch ( 'peer', @args );
}

sub replace ( $self, @args ) {
    return $self->_dispatch ( 'replace', @args );
}

sub scan ( $self, @args ) {
    return $self->_dispatch ( 'scan', @args );
}

sub search ( $self, @args ) {
    return $self->_dispatch ( 'search', @args );
}

sub see ( $self, @args ) {
    return $self->_dispatch ( 'see', @args );
}

sub tag ( $self, @args ) {
    return $self->_dispatch ( 'tag', @args );
}

sub tagBind ( $self, $tag, @args ) {
    $self->_require_alive;
    my $key = $tag;
    if ( !@args ) {
        return Tk86::splitList ( $self->_dispatch ( 'tag', 'bind', $tag ) );
    }
    if ( @args == 1 ) {
        my $entry = $self->{_tag_bind_callbacks}{"$key\0$args[0]"};
        return $entry->[1] if ref($entry) eq 'ARRAY';
        return $self->_dispatch ( 'tag', 'bind', $tag, $args[0] );
    }
    my $sequence   = $args[0];
    my $callback   = $args[1];
    my $stored_key = "$key\0$sequence";
    my $old        = $self->{_tag_bind_callbacks}{$stored_key};
    my $old_delete = Tk86::Widget::_callback_cleanup ($old);
    my @cleanup;
    my $command = $self->_bind_command ( $callback, \@cleanup );
    my $ok      = eval { $self->_dispatch ( 'tag', 'bind', $tag, $sequence, $command ); 1 };

    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        Carp::croak ($error);
    }
    $self->_delete_callback ($old_delete);
    if ( ref($callback) eq 'CODE' || ref($callback) eq 'ARRAY' ) {
        $self->{_tag_bind_callbacks}{$stored_key} = [ $command, $callback, $cleanup[0] ];
    }
    else {
        delete $self->{_tag_bind_callbacks}{$stored_key};
    }
    return $self;
}

sub _clear_callbacks ($self) {
    for my $entry ( values %{ $self->{_tag_bind_callbacks} // {} } ) {
        $self->_delete_callback ( Tk86::Widget::_callback_cleanup ($entry) );
    }
    $self->{_tag_bind_callbacks} = {};
    return $self->SUPER::_clear_callbacks;
}

sub window ( $self, @args ) {
    return $self->_dispatch ( 'window', @args );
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
        return Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

1;
