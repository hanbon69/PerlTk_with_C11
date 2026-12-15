package Tk86::Scale;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

sub Activate ( $self, $x, $y ) {
    $self->_require_alive;
    return if $self->cget ('-state') eq 'disabled';
    my $identify = $self->identify ( $x, $y );
    if ( defined($identify) && $identify eq 'slider' ) {
        $self->configure ( -state => 'active' );
    }
    else {
        $self->configure ( -state => 'normal' );
    }
    return $self;
}

sub ControlPress ( $self, $x, $y ) {
    $self->_require_alive;
    my $identify = $self->identify ( $x, $y );
    return $self unless defined($identify);
    if ( $identify eq 'trough1' ) {
        $self->set ( $self->cget ('-from') );
    }
    elsif ( $identify eq 'trough2' ) {
        $self->set ( $self->cget ('-to') );
    }
    return $self;
}

sub EndDrag ($self) {
    $self->{_dragging} = 0 if $self->{_dragging};
    return $self;
}

sub Increment ( $self, $dir, $big, $repeat = undef ) {
    $self->_require_alive;
    my $increment;
    my $resolution = $self->cget ('-resolution');
    if ( defined($big) && $big eq 'big' ) {
        $increment = $self->cget ('-bigincrement');
        $increment = abs( $self->cget ('-to') - $self->cget ('-from') ) / 10.0 if $increment == 0;
        $increment = $resolution if $increment < $resolution;
    }
    else {
        $increment = $resolution;
    }
    if ( ( $self->cget ('-from') > $self->cget ('-to') ) ^ ( $dir eq 'up' ) ) {
        $increment = -$increment;
    }
    $self->set ( $self->get + $increment );
    if ( defined($repeat) ) {
        my $delay =
              $repeat eq 'again'   ? $self->cget ('-repeatinterval')
            : $repeat eq 'initial' ? $self->cget ('-repeatdelay')
            :                        0;
        if ( $delay > 0 ) {
            if ( $self->{_scale_after} ) {
                eval { $self->afterCancel ( $self->{_scale_after} ) };
            }
            $self->{_scale_after} = $self->after (
                $delay,
                sub {
                    delete $self->{_scale_after};
                    $self->Increment ( $dir, $big, 'again' ) if $self->Exists;
                    return;
                }
            );
        }
    }
    return $self;
}

1;
