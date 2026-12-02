package Tk::Tk86::Text;
use v5.44;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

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
        return Tk::Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

1;
