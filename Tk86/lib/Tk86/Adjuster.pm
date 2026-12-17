package Tk86::Adjuster;
use v5.44;
use parent 'Tk86::Frame';
use Tk86         ();
use Tk86::Button ();
use Tk86::Ev     ();
use Tk86::Frame  ();

sub new ( $class, $parent, %args ) {
    my $widget  = delete $args{-widget};
    my $side    = delete $args{-side}    // 'top';
    my $delay   = delete $args{-delay}   // 1;
    my $restore = delete $args{-restore} // 1;
    my $self    = $class->_create ( $parent, 'frame', 'adjuster' );
    my $sep     = Tk86::Frame->new ( $self, -bd => 1, -relief => 'sunken' );
    my $button  = Tk86::Button->new (
        $self,
        -text   => '...',
        -width  => 3,
        -height => 1,
        -relief => 'raised',
    );
    $sep->pack    ( -side => 'left', -expand => 1, -fill => 'both' );
    $button->pack ( -side => 'right' );
    $self->{_slave}           = $widget;
    $self->{_side}            = $side;
    $self->{_sep}             = $sep;
    $self->{_button}          = $button;
    $self->{_exposed_options} = {
        -widget  => $widget,
        -side    => $side,
        -delay   => $delay,
        -restore => $restore,
    };
    $self->_configure_side;
    my @drag = ( Tk86::Ev->new ('X'), Tk86::Ev->new ('Y') );

    for my $item ( $sep, $button ) {
        $item->bind ( '<ButtonPress-1>',
            [ sub { my ( $w, $x, $y ) = @_; $self->_drag_start ( $x, $y ) }, @drag ] );
        $item->bind ( '<B1-Motion>',
            [ sub { my ( $w, $x, $y ) = @_; $self->_drag_motion ( $x, $y ) }, @drag ] );
        $item->bind ( '<ButtonRelease-1>',
            [ sub { my ( $w, $x, $y ) = @_; $self->_drag_end ( $x, $y ) }, @drag ] );
        $item->bind ( '<Double-ButtonPress-1>', sub { $self->_restore_size; return } );
    }
    return $self;
}

sub _configure_side ($self) {
    my $cursor = $self->vert ? 'sb_h_double_arrow' : 'sb_v_double_arrow';
    for my $item ( $self->{_sep}, $self->{_button} ) {
        next unless $item;
        $item->configure ( -cursor => $cursor );
    }
    return;
}

sub _master ($self) {
    my $slave = $self->{_slave} or return;
    my $master;
    my $manager = eval { $slave->manager };
    if ( defined($manager) && $manager eq 'pack' ) {
        my %info = $slave->packInfo;
        $master = $info{-in};
    }
    elsif ( defined($manager) && $manager eq 'grid' ) {
        my %info = $slave->gridInfo;
        $master = $info{-in};
    }
    return $master // $slave->parent;
}

sub _prepare_resize ($self) {
    return if $self->{_resize_ready};
    my $slave   = $self->{_slave} or return;
    my $master  = $self->_master;
    my $manager = eval { $slave->manager } // '';
    if ($master) {
        eval { $master->packPropagate (0) } if $manager eq 'pack';
        eval { $master->gridPropagate (0) } if $manager eq 'grid';
    }
    if ( $manager eq 'pack' ) {
        my %info = $slave->packInfo;
        if ( $info{-expand} ) {
            eval { Tk86::invoke ( 'pack', 'configure', $slave->PathName, '-expand', 0 ); };
        }
    }
    elsif ( $manager eq 'grid' ) {
        my %info = $slave->gridInfo;
        if ( $self->vert && defined( $info{-column} ) ) {
            eval {
                Tk86::invoke ( 'grid', 'columnconfigure',
                    $master->PathName, $info{-column}, '-weight', 0 );
            };
        }
        elsif ( defined( $info{-row} ) ) {
            eval {
                Tk86::invoke ( 'grid', 'rowconfigure',
                    $master->PathName, $info{-row}, '-weight', 0 );
            };
        }
    }
    my ( $width, $height ) =
        $self->{_drag}
        ? ( $self->{_drag}{slave_width}, $self->{_drag}{slave_height} )
        : ( $slave->Width, $slave->Height );
    eval { $slave->configure ( -width => $width, -height => $height ) };
    $self->{_resize_ready} = 1;
    return;
}

sub _resize_target ( $self, $root_x, $root_y ) {
    my $drag = $self->{_drag} or return;
    my $delta =
        $self->vert
        ? ( $self->{_side} eq 'right'  ? $drag->{root_x} - $root_x : $root_x - $drag->{root_x} )
        : ( $self->{_side} eq 'bottom' ? $drag->{root_y} - $root_y : $root_y - $drag->{root_y} );
    my ( $width, $height ) = ( $drag->{slave_width}, $drag->{slave_height} );
    if ( $self->vert ) {
        $width += $delta;
        $width = 0 if $width < 0;
        my $max = $drag->{master_width} - $drag->{adjuster_width};
        $max   = 0    if $max < 0;
        $width = $max if $width > $max;
        return ( $width, $height, $width - $drag->{slave_width} );
    }
    $height += $delta;
    $height = 0 if $height < 0;
    my $max = $drag->{master_height} - $drag->{adjuster_height};
    $max    = 0    if $max < 0;
    $height = $max if $height > $max;
    return ( $width, $height, $height - $drag->{slave_height} );
}

sub _apply_resize ( $self, $root_x, $root_y ) {
    my $slave = $self->{_slave} or return;
    $self->_prepare_resize;
    my ( $width, $height ) = $self->_resize_target ( $root_x, $root_y );
    eval { $slave->configure ( $self->vert ? ( -width => $width ) : ( -height => $height ) ); };
    return;
}

sub _restore_size ($self) {
    return $self unless $self->cget ('-restore');
    my $slave = $self->{_slave} or return;
    delete $self->{_drag};
    $self->_hide_drag_line;
    my $width  = $self->{_restore_width}  // $slave->Width;
    my $height = $self->{_restore_height} // $slave->Height;
    eval { $slave->configure ( $self->vert ? ( -width => $width ) : ( -height => $height ) ); };
    return $self;
}

sub _drag_start ( $self, $root_x, $root_y ) {
    my $slave  = $self->{_slave} or return;
    my $master = $self->_master;
    if ( $self->cget ('-restore') ) {
        $self->{_restore_width}  //= $slave->Width;
        $self->{_restore_height} //= $slave->Height;
    }
    $self->{_drag} = {
        root_x          => $root_x,
        root_y          => $root_y,
        slave_width     => $slave->Width,
        slave_height    => $slave->Height,
        master_width    => $master ? $master->Width  : $slave->Width,
        master_height   => $master ? $master->Height : $slave->Height,
        adjuster_width  => $self->Width  || 1,
        adjuster_height => $self->Height || 1,
    };
    if ( $self->cget ('-delay') ) {
        $self->_show_drag_line;
    }
    return $self;
}

sub _drag_motion ( $self, $root_x, $root_y ) {
    return unless $self->{_drag};
    if ( $self->cget ('-delay') ) {
        my ( undef, undef, $delta ) = $self->_resize_target ( $root_x, $root_y );
        $self->_move_drag_line ($delta);
    }
    else {
        $self->_apply_resize ( $root_x, $root_y );
    }
    return $self;
}

sub _drag_end ( $self, $root_x, $root_y ) {
    return unless $self->{_drag};
    if ( $self->cget ('-delay') ) {
        $self->_apply_resize ( $root_x, $root_y );
        $self->_hide_drag_line;
    }
    delete $self->{_drag};
    return $self;
}

sub _show_drag_line ($self) {
    my $top  = $self->toplevel;
    my $line = $self->{_drag_line} //= Tk86::Frame->new ( $top, -bd => 0, -background => 'black' );
    my $x    = $self->rootx - $top->rootx;
    my $y    = $self->rooty - $top->rooty;
    $self->{_drag_line_x} = $x;
    $self->{_drag_line_y} = $y;
    if ( $self->vert ) {
        $line->place (
            -x      => $x,
            -y      => $y,
            -width  => 1,
            -height => $self->Height || 1,
        );
    }
    else {
        $line->place (
            -x      => $x,
            -y      => $y,
            -width  => $self->Width || 1,
            -height => 1,
        );
    }
    Tk86::invoke ( 'raise', $line->PathName );
    return;
}

sub _move_drag_line ( $self, $delta ) {
    my $line = $self->{_drag_line} or return;
    my $x    = $self->{_drag_line_x};
    my $y    = $self->{_drag_line_y};
    if ( $self->vert ) {
        $x += $self->{_side} eq 'right' ? -$delta : $delta;
        $line->place ( -x => $x, -y => $y );
    }
    else {
        $y += $self->{_side} eq 'bottom' ? -$delta : $delta;
        $line->place ( -x => $x, -y => $y );
    }
    return;
}

sub _hide_drag_line ($self) {
    $self->{_drag_line}->placeForget if $self->{_drag_line};
    return;
}

sub SizeChange ($self) {
    $self->_configure_side;
    return $self;
}

sub Mapped ($self) {
    $self->_prepare_resize;
    return $self;
}

sub delta_width ( $self, $dx = 0 ) {
    my $drag = $self->{_drag} or return $self;
    my $root_x =
        $self->{_side} eq 'right' ? $drag->{root_x} - $dx : $drag->{root_x} + $dx;
    $self->_apply_resize ( $root_x, $drag->{root_y} );
    return $self;
}

sub delta_height ( $self, $dy = 0 ) {
    my $drag = $self->{_drag} or return $self;
    my $root_y =
        $self->{_side} eq 'bottom' ? $drag->{root_y} - $dy : $drag->{root_y} + $dy;
    $self->_apply_resize ( $drag->{root_x}, $root_y );
    return $self;
}

sub delta_width_bar ( $self, $dx = 0 ) {
    my $drag = $self->{_drag} or return $self;
    my $root_x =
        $self->{_side} eq 'right' ? $drag->{root_x} - $dx : $drag->{root_x} + $dx;
    $self->_drag_motion ( $root_x, $drag->{root_y} );
    return $self;
}

sub delta_height_bar ( $self, $dy = 0 ) {
    my $drag = $self->{_drag} or return $self;
    my $root_y =
        $self->{_side} eq 'bottom' ? $drag->{root_y} - $dy : $drag->{root_y} + $dy;
    $self->_drag_motion ( $drag->{root_x}, $root_y );
    return $self;
}

sub slave ($self) { return $self->{_slave} }

sub side ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_side} = $value;
        $self->{_exposed_options}{-side} = $value;
        $self->_configure_side;
    }
    return $self->{_side};
}

sub vert ($self) {
    my $side = $self->{_side};
    return 1  if $side eq 'left';
    return -1 if $side eq 'right';
    return 0;
}

sub packed ( $self, $widget = undef, %args ) {
    $widget //= $self->{_slave};
    return unless $widget;
    $widget->pack ( %args, -fill => ( $self->vert ? 'y' : 'x' ) );
    return;
}

sub packAfter ( $self, $slave, %args ) {
    return $self unless $slave;
    my $side = $args{-side} // 'top';
    $self->side ($side);
    $self->{_slave} = $slave;
    $self->_exposed_option_set ( -widget => $slave );
    $self->packed              ( $slave, %args );
    return $self;
}

sub packForget ( $self, $forget_slave = undef ) {
    Tk86::Widget::packForget ($self);
    my $slave = $self->{_slave};
    $slave->packForget if $forget_slave && $slave && $slave->manager eq 'pack';
    return $self;
}

sub slave_expand_off ($self) {
    $self->_prepare_resize;
    return $self;
}

sub Restore ($self) {
    return $self unless $self->{_slave};
    return $self unless $self->cget ('-restore');
    $self->_restore_size;
    return $self;
}

sub packAdjust ( $self, %args ) {
    my $widget = $self->{_slave} or return;
    $widget->pack ( -side => 'top', -expand => 1, -fill => 'both' )
        unless $widget->manager;
    $self->pack                ( -side => 'top', -fill => 'x', %args );
    $self->_exposed_option_set ( -widget => $widget );
    return $self;
}

sub gridded ( $self, @args ) {
    $self->{_slave}->grid (@args) if $self->{_slave};
    return;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -widget -side -delay -background -foreground -restore ) );

1;
