package Tk86::Panedwindow;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

sub MarkSash ( $self, $x, $y, $proxy = 1 ) {
    $self->_require_alive;
    my @what = Tk86::splitList ( $self->identify ( $x, $y ) );
    if ( @what >= 2 && defined( $what[1] ) && length( $what[1] ) ) {
        my ( $index, $which ) = @what[ 0, 1 ];
        $self->sash ( 'mark', $index, $x, $y ) unless $proxy;
        $self->{_sash} = $index;
        my @coord = Tk86::splitList ( $self->sash ( 'coord', $index ) );
        if ( @coord >= 2 ) {
            $self->{_dx} = $coord[0] - $x;
            $self->{_dy} = $coord[1] - $y;
        }
        else {
            $self->{_dx} = 0;
            $self->{_dy} = 0;
        }
    }
    return $self;
}

sub DragSash ( $self, $x, $y, $proxy = 1 ) {
    $self->_require_alive;
    if ( exists $self->{_sash} ) {
        my $target_x = $x + ( $self->{_dx} // 0 );
        my $target_y = $y + ( $self->{_dy} // 0 );
        if ($proxy) {
            $self->proxy ( 'place', $target_x, $target_y );
        }
        else {
            $self->sash ( 'place', $self->{_sash}, $target_x, $target_y );
        }
    }
    return $self;
}

sub ReleaseSash ( $self, $proxy = 1 ) {
    $self->_require_alive;
    if ( exists $self->{_sash} ) {
        if ($proxy) {
            my @coord = Tk86::splitList ( eval { $self->proxy ('coord') } // '' );
            $self->sash ( 'place', $self->{_sash}, $coord[0], $coord[1] )
                if @coord >= 2;
            eval { $self->proxy ('forget') };
        }
        delete @{$self}{qw(_sash _dx _dy)};
    }
    return $self;
}

sub Motion ( $self, $x, $y ) {
    $self->_require_alive;
    my @id = Tk86::splitList ( $self->identify ( $x, $y ) );
    if ( @id >= 2 && defined( $id[1] ) && length( $id[1] ) ) {
        unless ( exists $self->{_panecursor} ) {
            $self->{_panecursor} = eval { $self->cget ('-cursor') } // '';
            my $sashcursor = eval { $self->cget ('-sashcursor') } // '';
            my $cursor;
            if ( defined($sashcursor) && length($sashcursor) ) {
                $cursor = $sashcursor;
            }
            else {
                my $orient = eval { $self->cget ('-orient') } // 'vertical';
                $cursor = $orient eq 'horizontal' ? 'sb_h_double_arrow' : 'sb_v_double_arrow';
            }
            $self->configure ( -cursor => $cursor );
            if ( defined $self->{_pwAfterId} ) {
                eval { $self->afterCancel ( $self->{_pwAfterId} ) };
            }
            $self->{_pwAfterId} = $self->after ( 150, sub { $self->Cursor if $self->Exists } );
        }
        return $self;
    }
    if ( exists $self->{_panecursor} ) {
        my $cursor = delete $self->{_panecursor};
        $self->configure ( -cursor => $cursor );
    }
    return $self;
}

sub Cursor ($self) {
    $self->_require_alive;
    if ( exists $self->{_panecursor} ) {
        my $pointer = eval { $self->containing ( $self->pointerx, $self->pointery ) } // '';
        if ( defined($pointer) && $pointer eq $self->PathName ) {
            if ( defined $self->{_pwAfterId} ) {
                eval { $self->afterCancel ( $self->{_pwAfterId} ) };
            }
            $self->{_pwAfterId} = $self->after ( 150, sub { $self->Cursor if $self->Exists } );
        }
        else {
            my $cursor = delete $self->{_panecursor};
            $self->configure ( -cursor => $cursor );
            if ( defined $self->{_pwAfterId} ) {
                eval { $self->afterCancel ( $self->{_pwAfterId} ) };
                delete $self->{_pwAfterId};
            }
        }
    }
    return $self;
}

sub Leave ($self) {
    $self->_require_alive;
    if ( exists $self->{_panecursor} ) {
        my $cursor = delete $self->{_panecursor};
        $self->configure ( -cursor => $cursor );
    }
    if ( defined $self->{_pwAfterId} ) {
        eval { $self->afterCancel ( $self->{_pwAfterId} ) };
        delete $self->{_pwAfterId};
    }
    return $self;
}

1;
