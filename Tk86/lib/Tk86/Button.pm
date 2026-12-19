package Tk86::Button;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    $mw->bindClass ( $class, '<Return>', '%W invoke' );
    return $class;
}

sub invoke ($self) {
    return $self->_invoke_parts ('invoke');
}

sub Invoke ($self) { return $self->invoke }

sub Enter ($self) {
    $self->_require_alive;
    $self->{_button_inside} = 1;
    if ( $self->cget ('-state') ne 'disabled' ) {
        $self->configure ( -state => 'active' );
        $self->{__relief__} = $self->cget ('-relief') unless exists $self->{__relief__};
        if ( $self->{_button_down} ) {
            $self->configure ( -relief => 'sunken' );
            $self->{__prelief__} = 'sunken';
        }
        else {
            my $over = eval { $self->cget ('-overrelief') } // '';
            if ( defined($over) && length($over) ) {
                $self->configure ( -relief => $over );
                $self->{__prelief__} = $over;
            }
        }
    }
    return $self;
}

sub Leave ($self) {
    $self->_require_alive;
    $self->{_button_inside} = 0;
    $self->configure ( -state => 'normal' )
        if $self->cget ('-state') ne 'disabled';
    if ( exists $self->{__relief__} ) {
        if ( exists $self->{__prelief__}
            && $self->{__prelief__} eq $self->cget ('-relief') )
        {
            $self->configure ( -relief => $self->{__relief__} );
        }
        delete @{$self}{qw(__relief__ __prelief__)};
    }
    return $self;
}

sub _cancel_button_repeat ($self) {
    if ( defined $self->{_repeat_after} ) {
        eval { $self->afterCancel ( $self->{_repeat_after} ) };
        delete $self->{_repeat_after};
    }
    return $self;
}

sub butDown ($self) {
    $self->_require_alive;
    $self->{__relief__} = $self->cget ('-relief') unless exists $self->{__relief__};
    if ( $self->cget ('-state') ne 'disabled' ) {
        $self->{_button_down}   = 1;
        $self->{_button_inside} = 1;
        $self->configure ( -relief => 'sunken', -state => 'active' );
        $self->{__prelief__} = 'sunken';
        $self->_cancel_button_repeat;
        $self->{_repeated} = 0;
        my $delay = eval { $self->cget ('-repeatdelay') } // 0;
        if ( $delay > 0 ) {
            $self->{_repeat_after} =
                $self->after ( $delay, sub { $self->AutoInvoke if $self->Exists } );
        }
    }
    return $self;
}

sub butUp ($self) {
    $self->_require_alive;
    $self->_cancel_button_repeat;
    if ( $self->{_button_down} ) {
        delete $self->{_button_down};
        if ( exists $self->{__relief__} ) {
            if ( exists $self->{__prelief__}
                && $self->{__prelief__} eq $self->cget ('-relief') )
            {
                $self->configure ( -relief => $self->{__relief__} );
            }
            delete @{$self}{qw(__relief__ __prelief__)};
        }
        if ( $self->{_button_inside} && $self->cget ('-state') ne 'disabled' ) {
            $self->configure ( -state => 'normal' );
            $self->invoke unless $self->{_repeated};
        }
        delete $self->{_repeated};
    }
    return $self;
}

sub AutoInvoke ($self) {
    $self->_require_alive;
    $self->_cancel_button_repeat;
    my $delay = eval { $self->cget ('-repeatinterval') } // 0;
    if (   $self->{_button_down}
        && $self->{_button_inside}
        && $self->cget ('-state') ne 'disabled' )
    {
        $self->{_repeated}++;
        $self->invoke;
    }
    if ( $delay > 0 && $self->{_button_down} ) {
        $self->{_repeat_after} =
            $self->after ( $delay, sub { $self->AutoInvoke if $self->Exists } );
    }
    return $self;
}

sub AmpWidgetPostHook ($self) {
    $self->bind ( '<<AltUnderlined>>', sub { $self->Invoke } );
    return $self;
}

sub deselect { my $self = shift; return $self->_dispatch ( 'deselect', @_ ); }
sub flash    { my $self = shift; return $self->_dispatch ( 'flash',    @_ ); }
sub select   { my $self = shift; return $self->_dispatch ( 'select',   @_ ); }
sub toggle   { my $self = shift; return $self->_dispatch ( 'toggle',   @_ ); }

1;
