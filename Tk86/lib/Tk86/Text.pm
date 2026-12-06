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

sub Insert ( $self, @args ) {
    if ( @args == 1 ) {
        my $string = $args[0];
        return unless defined($string) && length($string);
        $self->insert ( 'insert', $string );
        $self->see    ('insert');
        return;
    }
    return $self->insert (@args);
}

sub selectAll ($self) {
    $self->tagAdd ( 'sel', '1.0', 'end' );
    return $self;
}

sub unselectAll ($self) {
    $self->tagRemove ( 'sel', '1.0', 'end' );
    return $self;
}

sub selectLine ($self) {
    $self->tagRemove ( 'sel', '1.0', 'end' );
    $self->tagAdd    ( 'sel', 'insert linestart', 'insert lineend' );
    return $self;
}

sub selectWord ($self) {
    $self->tagRemove ( 'sel', '1.0', 'end' );
    $self->tagAdd    ( 'sel', 'insert wordstart', 'insert wordend' );
    return $self;
}

sub GetTextTaggedWith ( $self, $tag ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
    my @text;
    while (@ranges) {
        my $first = shift @ranges;
        my $last  = shift @ranges;
        push @text, $self->Get ( $first, $last );
    }
    return join( "\n", @text );
}

sub DeleteTextTaggedWith ( $self, $tag ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
    for ( my $index = $#ranges - 1 ; $index >= 0 ; $index -= 2 ) {
        $self->Delete ( $ranges[$index], $ranges[ $index + 1 ] );
    }
    return $self;
}

sub getSelected ($self) {
    return $self->GetTextTaggedWith ('sel');
}

sub deleteSelected ($self) {
    $self->DeleteTextTaggedWith ('sel');
    return;
}

sub InsertSelection ($self) {
    my $text = eval { $self->SelectionGet };
    $self->Insert ($text) if defined($text) && length($text);
    return;
}

sub deleteBefore ($self) {
    if ( $self->compare ( 'insert', '!=', '1.0' ) ) {
        $self->Delete ('insert-1c');
        $self->See    ('insert');
    }
    return;
}

sub Backspace ($self) {
    if ( @{ [ Tk86::splitList ( $self->tagRanges ('sel') ) ] } ) {
        $self->deleteSelected;
    }
    else {
        $self->deleteBefore;
    }
    return;
}

sub OverstrikeMode ( $self, $mode = undef ) {
    $self->{OVERSTRIKE_MODE} = 0 unless exists $self->{OVERSTRIKE_MODE};
    $self->{OVERSTRIKE_MODE} = $mode if defined($mode);
    return $self->{OVERSTRIKE_MODE};
}

sub ToggleInsertMode ($self) {
    $self->OverstrikeMode ( !$self->OverstrikeMode );
    return $self->OverstrikeMode;
}

sub InsertKeypress ( $self, $char ) {
    return unless defined($char) && length($char);
    if ( $self->OverstrikeMode ) {
        my $current = $self->Get ('insert');
        $self->Delete ('insert') unless $current eq "\n";
    }
    $self->Insert ($char);
    return;
}

sub GotoLineNumber ( $self, $line_number ) {
    return unless defined($line_number);
    $line_number =~ s/\A\s+|\s+\z//g;
    return if $line_number =~ /\D/;
    my ($last_line) = split /\./, $self->Index ('end');
    $line_number = $last_line if $line_number > $last_line;
    $self->{LAST_GOTO_LINE} = $line_number;
    $self->markSet ( 'insert', $line_number . '.0' );
    $self->See     ('insert');
    return;
}

sub EditMenuItems ($self) {
    my @items;
    for my $operation ( $self->clipEvents ) {
        push @items, [ 'command', "~$operation", -command => [ $self, "clipboard$operation" ] ];
    }
    push @items,
        '-',
        [ 'command', 'Select All',   -command => [ $self, 'selectAll' ] ],
        [ 'command', 'Unselect All', -command => [ $self, 'unselectAll' ] ];
    return \@items;
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

1;
