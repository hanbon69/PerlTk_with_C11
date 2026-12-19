package Tk86::Spinbox;
use v5.44;
use parent 'Tk86::Entry';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $self = $class->_create ( $parent, 'spinbox', 'spinbox', %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    Tk86::Entry::ClassInit ( $class, $mw );
    $mw->bindClass ( $class, '<4>', '%W invoke buttonup' );
    $mw->bindClass ( $class, '<5>', '%W invoke buttondown' );
    return $class;
}

sub Invoke ( $self, $element ) {
    $self->_require_alive;
    unless ( $self->{_outside} ) {
        $self->invoke ($element);
        $self->{_repeated}++;
    }
    my $delay = eval { $self->cget ('-repeatinterval') } // 0;
    if ( $delay > 0 ) {
        $self->{_repeat_after}->cancel if $self->{_repeat_after};
        $self->{_repeat_after} =
            $self->repeat ( $delay, sub { $self->Invoke ($element) if $self->Exists } );
    }
    return $self;
}

sub Button1 ( $self, $x, $y = undef ) {
    $self->_require_alive;
    my $element = eval { $self->identify ( $x, $y ) } // 'entry';
    $element = 'entry' unless defined($element) && length($element);
    $self->{_element} = $element;
    if ( $element eq 'entry' ) {
        return $self->SUPER::Button1 ( $x, $y );
    }
    if ( ( eval { $self->cget ('-state') } // 'normal' ) ne 'disabled' ) {
        eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', $element ); };
        $self->{_repeated} = 0;
        $self->{_outside}  = 0;
        $self->{_relief}   = eval { $self->cget ("-${element}relief") };
        $self->{_repeat_after}->cancel if $self->{_repeat_after};
        delete $self->{_repeat_after};
        my $delay = eval { $self->cget ('-repeatdelay') } // 0;
        $self->{_repeat_after} =
            $self->repeat ( $delay, sub { $self->Invoke ($element) if $self->Exists } )
            if $delay > 0;
    }
    return $self;
}

sub Motion ( $self, $x, $y = undef ) {
    $self->_require_alive;
    my $element = eval { $self->identify ( $x, $y ) };
    $self->{_element} = $element || 'entry' unless $self->{_element};
    if ( $self->{_element} eq 'entry' ) {
        return $self->SUPER::Motion ( $x, $y );
    }
    if ( !defined($element) || $element ne $self->{_element} ) {
        unless ( $self->{_outside} ) {
            $self->{_outside} = 1;
            eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', 'none' ); };
        }
    }
    elsif ( $self->{_outside} ) {
        eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', $element ); };
        $self->{_outside} = 0;
    }
    return $self;
}

sub Button1Release ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    $self->SUPER::Button1Release;
    my $element = $self->{_element};
    if ( defined($element) && $element ne 'entry' ) {
        my $repeated = $self->{_repeated};
        if ( defined($repeated) && !$repeated ) {
            $self->invoke ($element);
        }
        my $relief = delete $self->{_relief};
        $self->configure ( "-${element}relief", $relief ) if defined($relief);
    }
    $self->{_repeat_after}->cancel if $self->{_repeat_after};
    delete $self->{_repeat_after};
    eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', 'none' ) };
    return $self;
}

sub identify { my $self = shift; return $self->_dispatch ( 'identify', @_ ); }
sub invoke   { my $self = shift; return $self->_dispatch ( 'invoke',   @_ ); }
sub set      { my $self = shift; return $self->_dispatch ( 'set',      @_ ); }

sub selectionElement {
    my $self = shift;
    return $self->_dispatch ( 'selection', 'element', @_ );
}

1;
