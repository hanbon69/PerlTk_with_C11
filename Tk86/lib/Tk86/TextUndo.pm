package Tk86::TextUndo;
use v5.44;
use utf8;
use parent 'Tk86::Text';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $self = $class->_create ( $parent, 'text', 'textundo', %args );
    $self->{UNDO} = [];
    $self->{REDO} = [];
    if (   Tk86::eval ('catch {event info <<Tk86TextUndo>>}') == 0
        && Tk86::eval ('event info <<Tk86TextUndo>>') eq '' )
    {
        Tk86::invoke ( 'event', 'add', '<<Tk86TextUndo>>', '<Control-z>' );
    }
    if (   Tk86::eval ('catch {event info <<Tk86TextRedo>>}') == 0
        && Tk86::eval ('event info <<Tk86TextRedo>>') eq '' )
    {
        Tk86::invoke ( 'event', 'add', '<<Tk86TextRedo>>', '<Control-y>' );
    }
    $self->bind ( '<<Tk86TextUndo>>', sub { return $self->undo } );
    $self->bind ( '<<Tk86TextRedo>>', sub { return $self->redo } );
    return $self;
}

sub _text ($self) {
    return Tk86::invoke ( $self->{_path}, 'get', '1.0', 'end-1c' );
}

sub _set_text ( $self, $text ) {
    Tk86::invoke ( $self->{_path}, 'delete', '1.0', 'end' );
    Tk86::invoke ( $self->{_path}, 'insert', '1.0', $text );
    return;
}

sub _capture_state ( $self, $text = undef ) {
    $text //= $self->_text;
    my %marks;
    for my $mark ( Tk86::splitList ( $self->markNames ) ) {
        next if $mark eq 'current';
        my $index = eval { $self->index ($mark) };
        $marks{$mark} = $index if defined($index) && length($index);
    }
    my %tags;
    for my $tag ( Tk86::splitList ( $self->tagNames ) ) {
        my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
        $tags{$tag} = \@ranges if @ranges;
    }
    return {
        text  => $text,
        marks => \%marks,
        tags  => \%tags,
    };
}

sub _restore_state ( $self, $state ) {
    $self->_set_text ( $state->{text} // '' );
    for my $tag ( sort keys %{ $state->{tags} // {} } ) {
        my @ranges = @{ $state->{tags}{$tag} };
        for ( my $index = 0 ; $index + 1 < @ranges ; $index += 2 ) {
            eval { $self->tagAdd ( $tag, $ranges[$index], $ranges[ $index + 1 ] ) };
        }
    }
    for my $mark ( sort keys %{ $state->{marks} // {} } ) {
        eval { $self->markSet ( $mark, $state->{marks}{$mark} ) };
    }
    return;
}

sub _record ( $self, $operation ) {
    my $before_text  = $self->_text;
    my $before_state = $self->_capture_state ($before_text);
    my $result       = $operation-> ();
    my $after_text   = $self->_text;
    my $after_state  = $self->_capture_state ($after_text);
    push @{ $self->{UNDO} }, [ $before_text, $after_text, $before_state, $after_state ];
    @{ $self->{REDO} } = ();
    return $result;
}

sub Insert ( $self, @args ) {
    $self->_require_alive;
    return $self->_record (
        sub {
            return Tk86::invoke ( $self->{_path}, 'insert',
                map { Tk86::Widget::_tcl_value ($_) } @args );
        }
    );
}

sub Delete ( $self, @args ) {
    $self->_require_alive;
    return $self->_record (
        sub {
            return Tk86::invoke ( $self->{_path}, 'delete',
                map { Tk86::Widget::_tcl_value ($_) } @args );
        }
    );
}

sub Replace ( $self, @args ) {
    $self->_require_alive;
    return $self->_record (
        sub {
            return Tk86::invoke ( $self->{_path}, 'replace',
                map { Tk86::Widget::_tcl_value ($_) } @args );
        }
    );
}

sub EditMenuItems ($self) {
    return [
        [ 'command', 'Undo', -command => [ $self, 'undo' ] ],
        [ 'command', 'Redo', -command => [ $self, 'redo' ] ],
        '-',
        @{ $self->SUPER::EditMenuItems },
    ];
}

sub ResetUndo ($self) {
    $self->{UNDO} = [];
    $self->{REDO} = [];
    return;
}

sub numberChanges ($self) { return scalar @{ $self->{UNDO} } }
sub SizeRedo      ($self) { return scalar @{ $self->{REDO} } }

sub getUndoAtIndex ( $self, $index ) { return $self->{UNDO}[$index] }
sub getRedoAtIndex ( $self, $index ) { return $self->{REDO}[$index] }

sub undo ($self) {
    $self->_require_alive;
    my $change = pop @{ $self->{UNDO} } or return;
    if ( $change->[2] ) {
        $self->_restore_state ( $change->[2] );
    }
    else {
        $self->_set_text ( $change->[0] );
    }
    push @{ $self->{REDO} }, $change;
    return;
}

sub redo ($self) {
    $self->_require_alive;
    my $change = pop @{ $self->{REDO} } or return;
    if ( $change->[3] ) {
        $self->_restore_state ( $change->[3] );
    }
    else {
        $self->_set_text ( $change->[1] );
    }
    push @{ $self->{UNDO} }, $change;
    return;
}

1;
