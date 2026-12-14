package Tk86::Listbox;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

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

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $self->bind ( '<<Cut>>',   sub { $self->clipboardCut } );
    $self->bind ( '<<Paste>>', sub { $self->clipboardPaste } );
    $self->bind ( '<<Clear>>', sub { $self->deleteSelected } );
    return $self;
}

sub curselection ($self) {
    return Tk86::splitList ( $self->_invoke_parts ('curselection') );
}

sub get ( $self, @indices ) {
    my $value = $self->_invoke_parts ( 'get', @indices );
    return $value if @indices == 1;
    return Tk86::splitList ($value);
}

sub SetList ( $self, @items ) {
    $self->delete ( 0, 'end' );
    $self->insert ( 'end', @items );
    return $self;
}

sub selectAll ($self) {
    $self->selectionSet ( 0, 'end' );
    return $self;
}

sub unselectAll ($self) {
    $self->selectionClear ( 0, 'end' );
    return $self;
}

sub getSelected ($self) {
    my @items = map { $self->get ($_) } $self->curselection;
    return wantarray ? @items : ( $items[0] // '' );
}

sub deleteSelected ($self) {
    $self->delete ($_) for reverse $self->curselection;
    return $self;
}

sub BalloonInfo ( $self, $balloon, $x, $y, @options ) {
    my $index = $self->index ( '@' . $x . ',' . $y );
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        next if $@;
        if ( $option =~ /\A-(?:statusmsg|balloonmsg)\z/ && ref($info) eq 'ARRAY' ) {
            $balloon->Subclient ($index);
            return defined( $info->[$index] ) ? $info->[$index] : '';
        }
        return $info if defined($info);
    }
    return;
}

sub clipboardPaste ($self) {
    my $index = $self->index ('active') || 0;
    my $text  = eval { $self->clipboardGet };
    return unless defined($text);
    $self->insert ( $index++, $_ ) for split /\n/, $text;
    return $self;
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
