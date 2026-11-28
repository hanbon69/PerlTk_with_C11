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

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk::Tk86::invoke ( $self->{_path}, @{$command},
            map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

1;
