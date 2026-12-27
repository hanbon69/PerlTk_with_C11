package Tk86::Pane;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk86::Frame';
use Tk86            ();
use Tk86::Canvas    ();
use Tk86::Scrollbar ();
use Tk86::Frame     ();

my %META = (
    '-sticky'         => [ 'sticky',         'Sticky',         undef ],
    '-gridded'        => [ 'gridded',        'Gridded',        undef ],
    '-xscrollcommand' => [ 'xScrollCommand', 'XScrollCommand', undef ],
    '-yscrollcommand' => [ 'yScrollCommand', 'YScrollCommand', undef ],
    '-scrollbars'     => [ 'scrollbars',     'Scrollbars',     'se' ],
    '-autohidetime'   => [ 'autoHideTime',   'AutoHideTime',   0 ],
);

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined $mw;
    $mw->bindClass (
        $class,
        '<Configure>',
        sub {
            my ($widget) = @_;
            return unless ref($widget) && eval { $widget->can ('QueueLayout') };
            $widget->QueueLayout (4);
            return;
        }
    );
    $mw->bindClass ( $class, '<FocusIn>', sub { return; } );
    return $class;
}

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $name (qw(-sticky -gridded -xscrollcommand -yscrollcommand -scrollbars -autohidetime)) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~ /\A-(?:background|borderwidth|relief|width|height|fg|foreground|label.*)\z/;
    }
    my $scrollbars   = defined $custom{-scrollbars}   ? $custom{-scrollbars}   : 'se';
    my $autohidetime = defined $custom{-autohidetime} ? $custom{-autohidetime} : 0;
    my $self         = $class->_frame_new ( $parent, 'frame', 'pane', %frame_args );
    my $canvas       = Tk86::Canvas->new    ( $self, -highlightthickness => 0 );
    my $xsb          = Tk86::Scrollbar->new ( $self, -orient             => 'horizontal' );
    my $ysb          = Tk86::Scrollbar->new ( $self, -orient             => 'vertical' );
    my $inner        = Tk86::Frame->new ($canvas);
    $canvas->pack   ( -side => 'top', -expand => 1, -fill => 'both' );
    $xsb->configure ( -command => [ 'xview', $canvas ] );
    $ysb->configure ( -command => [ 'yview', $canvas ] );
    my $window = $canvas->createWindow ( 0, 0, -anchor => 'nw', -window => $inner );
    $self->{_canvas}       = $canvas;
    $self->{_inner}        = $inner;
    $self->{_window}       = $window;
    $self->{_xsb}          = $xsb;
    $self->{_ysb}          = $ysb;
    $self->{_scrollbars}   = $scrollbars;
    $self->{_autohidetime} = $autohidetime;
    $self->{_needed}       = { x => 1,     y => 1 };
    $self->{_visible}      = { x => 0,     y => 0 };
    $self->{_hide_after}   = { x => undef, y => undef };
    $self->{_options}      = {
        -sticky         => exists $custom{-sticky}         ? $custom{-sticky}         : undef,
        -gridded        => exists $custom{-gridded}        ? $custom{-gridded}        : undef,
        -xscrollcommand => exists $custom{-xscrollcommand} ? $custom{-xscrollcommand} : undef,
        -yscrollcommand => exists $custom{-yscrollcommand} ? $custom{-yscrollcommand} : undef,
        -scrollbars     => $scrollbars,
        -autohidetime   => $autohidetime,
    };
    $self->_wire_scrollbars;
    $self->_apply_visibility (1);
    $self->Advertise ( 'frame'      => $inner );
    $self->Advertise ( 'canvas'     => $canvas );
    $self->Advertise ( 'xscrollbar' => $xsb );
    $self->Advertise ( 'yscrollbar' => $ysb );
    $inner->bind     ( '<Configure>', sub { $self->_layout } );
    $self->{LayoutPending} = 0;
    $self->{Slave}         = $inner;
    $self->{_slave}        = $inner;
    $self->OnDestroy (
        sub {
            if ( my $id = delete $self->{_layout_id} ) {
                eval { Tk86::afterCancel ($id) };
            }
            $self->_cancel_hide ($_) for qw(x y);
            return;
        }
    );
    $self->_layout;
    $self->_propagate_color_options ( '-background', '-foreground' );
    $class->ClassInit               ( $self->MainWindow );
    return $self;
}

sub _composite_color_children ( $self, $option ) {
    return
        grep { defined($_) } ( $self->{_inner}, $self->{_canvas}, $self->{_xsb}, $self->{_ysb}, );
}

sub _sticky_anchor ($self) {
    my $sticky = $self->{_options}{-sticky} // '';
    my $north  = $sticky =~ /n/;
    my $south  = $sticky =~ /s/;
    my $west   = $sticky =~ /w/;
    my $east   = $sticky =~ /e/;
    return 'nw' if $north && $west;
    return 'ne' if $north && $east;
    return 'sw' if $south && $west;
    return 'se' if $south && $east;
    return 'n'  if $north;
    return 's'  if $south;
    return 'w'  if $west;
    return 'e'  if $east;
    return 'center';
}

sub _layout ($self) {
    return unless $self->{_inner} && $self->{_inner}->Exists;
    my ( $width, $height ) = ( $self->{_inner}->ReqWidth, $self->{_inner}->ReqHeight );
    $width  ||= 1;
    $height ||= 1;
    $self->{_canvas}->configure ( -scrollregion => [ 0, 0, $width, $height ] );
    $self->{_canvas}->itemconfigure (
        $self->{_window},
        -width  => $width,
        -height => $height,
        -anchor => $self->_sticky_anchor,
    );
    return;
}

sub _autohide ($self) { return $self->{_scrollbars} =~ /o/ ? 1 : 0 }

sub _wire_scrollbars ($self) {
    my $canvas = $self->{_canvas};
    my $xsb    = $self->{_xsb};
    my $ysb    = $self->{_ysb};
    my $xcmd   = $self->{_options}{-xscrollcommand};
    my $ycmd   = $self->{_options}{-yscrollcommand};
    if ( defined $xcmd ) {
        $canvas->configure ( -xscrollcommand => $xcmd );
    }
    elsif ( $self->_autohide ) {
        $canvas->configure (
            -xscrollcommand => sub {
                my (@args) = @_;
                $self->_scrollbar_set ( 'x', @args );
                return;
            }
        );
    }
    else {
        $canvas->configure ( -xscrollcommand => [ 'set', $xsb ] );
    }
    if ( defined $ycmd ) {
        $canvas->configure ( -yscrollcommand => $ycmd );
    }
    elsif ( $self->_autohide ) {
        $canvas->configure (
            -yscrollcommand => sub {
                my (@args) = @_;
                $self->_scrollbar_set ( 'y', @args );
                return;
            }
        );
    }
    else {
        $canvas->configure ( -yscrollcommand => [ 'set', $ysb ] );
    }
    return;
}

sub _scrollbar_set ( $self, $axis, @args ) {
    my $scrollbar = $axis eq 'x' ? $self->{_xsb} : $self->{_ysb};
    Tk86::invoke ( $scrollbar->PathName, 'set', @args );
    my ( $first, $last ) = @args;
    my $needed = 1;
    $needed = 0
        if defined($first)
        && defined($last)
        && $first <= 0
        && $last >= 1;
    $self->{_needed}{$axis} = $needed;
    $self->_apply_visibility;
    return;
}

sub _cancel_hide ( $self, $axis ) {
    if ( my $after = delete $self->{_hide_after}{$axis} ) {
        Tk86::afterCancel ($after);
    }
    return;
}

sub _schedule_hide ( $self, $axis ) {
    $self->_cancel_hide ($axis);
    return unless $self->{_visible}{$axis};
    my $delay = $self->{_autohidetime} // 0;
    if ( $delay > 0 ) {
        $self->{_hide_after}{$axis} = Tk86::after (
            $delay,
            sub {
                delete $self->{_hide_after}{$axis};
                return if $self->{_needed}{$axis};
                return unless $self->{_visible}{$axis};
                $self->{_visible}{$axis} = 0;
                $self->_repack_scrollbars;
                return;
            }
        );
        return;
    }
    $self->{_visible}{$axis} = 0;
    $self->_repack_scrollbars;
    return;
}

sub _repack_scrollbars ($self) {
    my $xsb = $self->{_xsb};
    my $ysb = $self->{_ysb};
    eval { Tk86::invoke ( 'pack', 'forget', $xsb->PathName ) };
    eval { Tk86::invoke ( 'pack', 'forget', $ysb->PathName ) };
    $ysb->pack ( -side => 'right',  -fill => 'y' ) if $self->{_visible}{y};
    $xsb->pack ( -side => 'bottom', -fill => 'x' ) if $self->{_visible}{x};
    return;
}

sub _apply_visibility ( $self, $force = 0 ) {
    my $option     = $self->{_scrollbars};
    my $horizontal = $option =~ /[ns]/;
    my $vertical   = $option =~ /[ew]/;
    my $autohide   = $self->_autohide;
    my $changed    = 0;
    for my $spec ( [ 'x', $horizontal ], [ 'y', $vertical ] ) {
        my ( $axis, $enabled ) = @{$spec};
        next unless $enabled;
        if ( !$autohide || $self->{_needed}{$axis} ) {
            $self->_cancel_hide ($axis);
            if ( !$self->{_visible}{$axis} ) {
                $self->{_visible}{$axis} = 1;
                $changed = 1;
            }
            next;
        }
        next if $force && !$self->{_visible}{$axis};
        if ( $self->{_visible}{$axis} ) {
            if ( $force || !$self->{_hide_after}{$axis} ) {
                $self->_schedule_hide ($axis);
                $changed = 1;
            }
        }
    }
    $self->_repack_scrollbars if $changed || $force;
    return;
}

sub slave ($self) { return $self->{_inner} }

sub pack ( $self, @args ) {
    if ( @args && $args[0] =~ /\A(?:propagate|slaves)\z/ ) {
        return $self->{_inner}->pack (@args);
    }
    return $self->SUPER::pack (@args);
}

sub grid ( $self, @args ) {
    if (   @args
        && $args[0] =~ /\A(?:bbox|columnconfigure|location|propagate|rowconfigure|size|slaves)\z/ )
    {
        return $self->{_inner}->grid (@args);
    }
    return $self->SUPER::grid (@args);
}

sub xview ( $self, @args ) {
    my @values = $self->{_canvas}->xview (@args);
    @values = map { $_ + 0 } @values unless @args;
    return @args ? ( wantarray ? @values : undef ) : ( wantarray ? @values : $values[-1] );
}

sub yview ( $self, @args ) {
    my @values = $self->{_canvas}->yview (@args);
    @values = map { $_ + 0 } @values unless @args;
    return @args ? ( wantarray ? @values : undef ) : ( wantarray ? @values : $values[-1] );
}

sub see ( $self, @args ) {
    return $self->{_inner}->see (@args) if $self->{_inner}->can ('see');
    return;
}

sub _invoke_scroll_callback {
    my ( $callback, @args ) = @_;
    return unless defined $callback;
    if ( ref($callback) eq 'CODE' ) {
        $callback-> (@args);
        return;
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my @parts = @{$callback};
        my $head  = shift @parts;
        if ( blessed ($head) && $head->can ('Call') ) {
            $head->Call ( @parts, @args );
            return;
        }
        if ( ref($head) ) {
            my $method = shift @parts;
            $head->$method ( @parts, @args ) if defined $method;
            return;
        }
        if ( defined $head ) {
            eval { Tk86::invoke ( $head, @parts, @args ) };
            return;
        }
    }
    if ( blessed ($callback) && $callback->can ('Call') ) {
        $callback->Call (@args);
        return;
    }
    eval { Tk86::invoke ( $callback, @args ) };
    return;
}

sub AdjustXY {
    my @args = @_;
    if ( @args && blessed ( $args[0] ) && $args[0]->isa ('Tk86::Pane') ) {
        shift @args;
    }
    my ( $w, $Wref, $X, $st, $scrl, $getx ) = @args;
    my $W = $$Wref;

    if ( $w >= $W ) {
        my $v = 0;
        if ($getx) {
            $v |= 1 if defined($st) && $st =~ /[Ww]/;
            $v |= 2 if defined($st) && $st =~ /[Ee]/;
        }
        else {
            $v |= 1 if defined($st) && $st =~ /[Nn]/;
            $v |= 2 if defined($st) && $st =~ /[Ss]/;
        }

        if ( $v == 0 ) {
            $X = int( ( $w - $W ) / 2 );
        }
        elsif ( $v == 1 ) {
            $X = 0;
        }
        elsif ( $v == 2 ) {
            $X = int( $w - $W );
        }
        else {
            $X     = 0;
            $$Wref = $w;
        }
        _invoke_scroll_callback ( $scrl, 0, 1 ) if $scrl;
    }
    elsif ($scrl) {
        $X = 0       if $X > 0;
        $X = $w - $W if ( $X + $W ) < $w;
        my $width = $W || 1;
        _invoke_scroll_callback ( $scrl, -$X / $width, ( -$X + $w ) / $width );
    }
    else {
        $X     = 0;
        $$Wref = $w;
    }

    return $X;
}

sub QueueLayout ( $self, $why = 0 ) {
    $self->{LayoutPending} = ( $self->{LayoutPending} // 0 ) | ( $why // 0 );
    return $self->{LayoutPending} if $self->{_layout_queued};
    $self->{_layout_queued} = 1;
    $self->{_layout_id}     = $self->afterIdle (
        sub {
            delete $self->{_layout_queued};
            delete $self->{_layout_id};
            $self->Layout if !$self->{_destroyed} && eval { $self->Exists };
            return;
        }
    );
    return $self->{LayoutPending};
}

sub Layout ($self) {
    return undef unless eval { $self->Exists };
    $self->{LayoutPending} = 0;
    $self->_layout;
    return undef;
}

sub SlaveGeometryRequest ( $self, $slave = undef ) {
    return $self->QueueLayout (1);
}

sub LostSlave ( $self, $slave = undef ) {
    delete $self->{Slave};
    delete $self->{_slave};
    return undef;
}

sub Manage ( $self, $slave = undef ) {
    if ( defined($slave) ) {
        $self->{Slave}  = $slave;
        $self->{_slave} = $slave;
    }
    $self->QueueLayout (2);
    return $self->QueueLayout (1);
}

sub xyview {
    my @args = @_;
    if ( @args && blessed ( $args[0] ) && $args[0]->isa ('Tk86::Pane') ) {
        shift @args;
    }
    my ( $horz, $pan, $cmd, $val, $mul ) = @args;
    return unless blessed ($pan) && $pan->isa ('Tk86::Pane');
    my $canvas = $pan->{_canvas} or return;
    my $axis   = $horz ? 'xview' : 'yview';
    if ( !defined($cmd) ) {
        return $canvas->$axis ();
    }
    if ( $cmd eq 'moveto' ) {
        return $canvas->$axis ( 'moveto', defined($val) ? $val : 0 );
    }
    if ( $cmd eq 'scroll' ) {
        return $canvas->$axis ( 'scroll', defined($val) ? $val : 0, $mul // 'units' );
    }
    return $canvas->$axis ( $cmd, $val, $mul );
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        if ( $args[0] =~
            /\A-(?:sticky|gridded|xscrollcommand|yscrollcommand|scrollbars|autohidetime)\z/ )
        {
            return [
                $args[0], $args[0], ucfirst( substr( $args[0], 1 ) ),
                undef,    $self->cget ( $args[0] )
            ];
        }
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args   = @args;
    my @colors = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    my %pane;
    for my $name ( keys %args ) {
        $pane{$name} = delete $args{$name}
            if $name =~
            /\A-(?:sticky|gridded|xscrollcommand|yscrollcommand|scrollbars|autohidetime)\z/;
    }
    $self->{_options}{$_} = $pane{$_} for keys %pane;
    my $rewire = exists $pane{-xscrollcommand} || exists $pane{-yscrollcommand};
    $self->{_scrollbars} =
        defined $pane{-scrollbars}
        ? $pane{-scrollbars}
        : ''
        if exists $pane{-scrollbars};
    $self->{_autohidetime} = $pane{-autohidetime} if exists $pane{-autohidetime};
    $self->_wire_scrollbars                       if $rewire || exists $pane{-scrollbars};
    $self->_apply_visibility (1)
        if $rewire || exists $pane{-scrollbars} || exists $pane{-autohidetime};
    $self->SUPER::configure         (%args)   if %args;
    $self->_propagate_color_options (@colors) if @colors;
    $self->_layout if %pane;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
    return [ $option, $db, $class, $default, $value ];
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -sticky -gridded -xscrollcommand -yscrollcommand -scrollbars -autohidetime ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return wantarray ? () : [];
    };
}

# Tk86 option cget wrapper
{
    my $tk86_original_cget = \&cget;
    no warnings 'redefine';
    *cget = sub {
        my ( $self, $option ) = @_;
        if ( $self->_custom_option_registered ($option) ) {
            my $value = eval { $self->$tk86_original_cget ($option) };
            return $value unless $@;
            return $self->{_exposed_options}{$option};
        }
        my $value = eval { $self->$tk86_original_cget ($option) };
        return $value unless $@;
        return undef if $@ =~ /unknown option/i;
        die $@;
    };
}

1;
