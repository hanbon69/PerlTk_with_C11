package Tk::Tk86::TextUndo;
use v5.44;
use utf8;
use parent 'Tk::Tk86::Text';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $self = $class->_create ( $parent, 'text', 'textundo', %args );
    $self->{UNDO} = [];
    $self->{REDO} = [];
    if (   Tk::Tk86::eval ('catch {event info <<Tk86TextUndo>>}') == 0
        && Tk::Tk86::eval ('event info <<Tk86TextUndo>>') eq '' )
    {
        Tk::Tk86::invoke ( 'event', 'add', '<<Tk86TextUndo>>', '<Control-z>' );
    }
    if (   Tk::Tk86::eval ('catch {event info <<Tk86TextRedo>>}') == 0
        && Tk::Tk86::eval ('event info <<Tk86TextRedo>>') eq '' )
    {
        Tk::Tk86::invoke ( 'event', 'add', '<<Tk86TextRedo>>', '<Control-y>' );
    }
    $self->bind ( '<<Tk86TextUndo>>', sub { return $self->undo } );
    $self->bind ( '<<Tk86TextRedo>>', sub { return $self->redo } );
    return $self;
}

sub _text ($self) {
    return Tk::Tk86::invoke ( $self->{_path}, 'get', '1.0', 'end-1c' );
}

sub _set_text ( $self, $text ) {
    Tk::Tk86::invoke ( $self->{_path}, 'delete', '1.0', 'end' );
    Tk::Tk86::invoke ( $self->{_path}, 'insert', '1.0', $text );
    return;
}

sub _record ( $self, $operation ) {
    my $before = $self->_text;
    my $result = $operation-> ();
    my $after  = $self->_text;
    push @{ $self->{UNDO} }, [ $before, $after ];
    @{ $self->{REDO} } = ();
    return $result;
}

sub Insert ( $self, @args ) {
    $self->_require_alive;
    return $self->_record (
        sub {
            return Tk::Tk86::invoke ( $self->{_path}, 'insert',
                map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
        }
    );
}

sub Delete ( $self, @args ) {
    $self->_require_alive;
    return $self->_record (
        sub {
            return Tk::Tk86::invoke ( $self->{_path}, 'delete',
                map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
        }
    );
}

sub Replace ( $self, @args ) {
    $self->_require_alive;
    return $self->_record (
        sub {
            return Tk::Tk86::invoke ( $self->{_path}, 'replace',
                map { Tk::Tk86::Widget::_tcl_value ($_) } @args );
        }
    );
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
    $self->_set_text ( $change->[0] );
    push @{ $self->{REDO} }, $change;
    return;
}

sub redo ($self) {
    $self->_require_alive;
    my $change = pop @{ $self->{REDO} } or return;
    $self->_set_text ( $change->[1] );
    push @{ $self->{UNDO} }, $change;
    return;
}

1;
