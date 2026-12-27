package Tk86::Adjuster;
use v5.44;
use parent 'Tk86::Frame';
use Tk86         ();
use Tk86::Button ();
use Tk86::Ev     ();
use Tk86::Frame  ();

my %META = (
    '-widget'     => [ 'widget',     'Widget',     undef ],
    '-side'       => [ 'side',       'Side',       'top' ],
    '-delay'      => [ 'delay',      'Delay',      1 ],
    '-restore'    => [ 'restore',    'Restore',    1 ],
    '-background' => [ 'background', 'Background', undef ],
    '-foreground' => [ 'foreground', 'Foreground', 'black' ],
);

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined $mw;
    $mw->bindClass (
        $class,
        '<Configure>',
        sub {
            my ($widget) = @_;
            return unless ref($widget) && eval { $widget->can ('SizeChange') };
            $widget->SizeChange;
            return;
        }
    );
    $mw->bindClass (
        $class,
        '<Unmap>',
        sub {
            my ($widget) = @_;
            return unless ref($widget) && eval { $widget->can ('Restore') };
            $widget->Restore;
            return;
        }
    );
    $mw->bindClass (
        $class, '<Map>',
        sub {
            my ($widget) = @_;
            return unless ref($widget) && eval { $widget->can ('Mapped') };
            $widget->Mapped;
            return;
        }
    );
    return $class;
}

sub new ( $class, $parent, %args ) {
    my $widget  = exists $args{-widget}  ? delete $args{-widget}  : $parent;
    my $side    = exists $args{-side}    ? delete $args{-side}    : 'top';
    my $delay   = exists $args{-delay}   ? delete $args{-delay}   : 1;
    my $restore = exists $args{-restore} ? delete $args{-restore} : 1;
    $args{-foreground} = 'black'
        if !exists $args{-foreground} && !exists $args{-fg};
    my $self   = $class->_frame_new ( $parent, 'frame', 'adjuster', %args );
    my $sep    = Tk86::Frame->new ( $self, -bd => 1, -relief => 'sunken' );
    my $button = Tk86::Button->new (
        $self,
        -text   => '...',
        -width  => 3,
        -height => 1,
        -relief => 'raised',
    );
    $sep->pack    ( -side => 'left', -expand => 1, -fill => 'both' );
    $button->pack ( -side => 'right' );
    $self->{_slave}  = $widget;
    $self->{_side}   = $side;
    $self->{_sep}    = $sep;
    $self->{_button} = $button;
    @{ $self->{_exposed_options} }{qw(-widget -side -delay -restore)} =
        ( $widget, $side, $delay, $restore );
    $self->_configure_side;
    $self->_apply_colors;
    $class->ClassInit ( $self->MainWindow );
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

sub _apply_colors ($self) {
    my $background = eval { $self->SUPER::cget ('-background') };
    if ( defined $background ) {
        for my $item ( $self->{_sep}, $self->{_button} ) {
            next unless $item && eval { $item->Exists };
            eval                      { $item->configure ( -background => $background ) };
        }
    }
    if ( $self->{_drag_line} && eval { $self->{_drag_line}->Exists } ) {
        my $foreground = eval { $self->SUPER::cget ('-foreground') };
        eval { $self->{_drag_line}->configure ( -background => $foreground ) }
            if defined $foreground;
    }
    return $self;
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
    my $top   = $self->toplevel;
    my $color = eval { $self->cget ('-foreground') } // 'black';
    my $line  = $self->{_drag_line} //= Tk86::Frame->new ( $top, -bd => 0, -background => $color );
    $line->configure ( -background => $color ) if eval { $line->Exists };
    my $x = $self->rootx - $top->rootx;
    my $y = $self->rooty - $top->rooty;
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
    return '';
}

sub Mapped ($self) {
    $self->_prepare_resize;
    return 0;
}

sub delta_width ( $self, $dx = 0 ) {
    my $drag = $self->{_drag} or return undef;
    my $root_x =
        $self->{_side} eq 'right' ? $drag->{root_x} - $dx : $drag->{root_x} + $dx;
    $self->_apply_resize ( $root_x, $drag->{root_y} );
    return undef;
}

sub delta_height ( $self, $dy = 0 ) {
    my $drag = $self->{_drag} or return undef;
    my $root_y =
        $self->{_side} eq 'bottom' ? $drag->{root_y} - $dy : $drag->{root_y} + $dy;
    $self->_apply_resize ( $drag->{root_x}, $root_y );
    return undef;
}

sub delta_width_bar ( $self, $dx = 0 ) {
    my $drag = $self->{_drag} or return undef;
    my $root_x =
        $self->{_side} eq 'right' ? $drag->{root_x} - $dx : $drag->{root_x} + $dx;
    $self->_drag_motion ( $root_x, $drag->{root_y} );
    return undef;
}

sub delta_height_bar ( $self, $dy = 0 ) {
    my $drag = $self->{_drag} or return undef;
    my $root_y =
        $self->{_side} eq 'bottom' ? $drag->{root_y} - $dy : $drag->{root_y} + $dy;
    $self->_drag_motion ( $drag->{root_x}, $root_y );
    return undef;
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
    return $self unless $widget;
    $widget->pack ( %args, -fill => ( $self->vert ? 'y' : 'x' ) );
    return $self;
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
    return undef;
}

sub slave_expand_off ($self) {
    $self->_prepare_resize;
    return 0;
}

sub Restore ($self) {
    return undef unless $self->{_slave};
    return undef unless $self->cget ('-restore');
    $self->_restore_size;
    return undef;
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
    return $self;
}

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    my @copy = @{$meta};
    $copy[2] = $self->{_parent} if $option eq '-widget';
    return @copy;
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = $self->_custom_option_meta ($option);
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $meta{ $row->[0] } )
        {
            next if $placed{ $row->[0] }++;
            push @out, $self->_custom_option_row ( $row->[0] );
        }
        else {
            $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
            push @out, $row;
        }
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub configure ( $self, @args ) {
    if ( !@args || @args == 1 || @args % 2 ) {
        return $self->SUPER::configure (@args);
    }
    my %args = @args;
    my %custom;
    for my $name (qw(-widget -side -delay -restore)) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    if ( exists $custom{-widget} ) {
        $self->{_slave} = $custom{-widget};
        $self->_exposed_option_set ( -widget => $custom{-widget} );
    }
    if ( exists $custom{-side} ) {
        $self->side ( $custom{-side} );
    }
    for my $name (qw(-delay -restore)) {
        $self->_exposed_option_set ( $name => $custom{$name} ) if exists $custom{$name};
    }
    my $colors =
           exists $args{-background}
        || exists $args{-bg}
        || exists $args{-foreground}
        || exists $args{-fg};
    my $result = %args ? $self->SUPER::configure (%args) : $self;
    $self->_apply_colors if $colors;
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -widget -side -delay -background -foreground -restore ) );

1;
