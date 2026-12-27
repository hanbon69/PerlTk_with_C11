package Tk86::LabFrame;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86        ();
use Tk86::Frame ();
use Tk86::Label ();

our $AUTOLOAD;

my %META = (
    '-label'         => [ 'label',       'Label',      undef ],
    '-labelVariable' => [ undef,         undef,        undef ],
    '-labelside'     => [ 'labelSide',   'LabelSide',  'acrosstop' ],
    '-font'          => [ 'font',        'Font',       undef ],
    '-foreground'    => [ 'foreground',  'Foreground', 'black' ],
    '-borderwidth'   => [ 'borderWidth', 'Border',     2 ],
    '-relief'        => [ 'relief',      'Relief',     'groove' ],
    '-background'    => [ 'background',  'Background', undef ],
);

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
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

sub new ( $class, $parent, %args ) {
    my $label         = delete $args{-label};
    my $labelVariable = delete $args{-labelVariable};
    my $labelSide     = delete $args{-labelside};
    my $self          = $class->_create ( $parent, 'frame', 'labFrame' );
    my $border        = Tk86::Frame->new ( $self, -relief => 'groove', -bd => 2 );
    my $pad           = Tk86::Frame->new ($border);
    my $frame         = Tk86::Frame->new ($border);
    my %labelArgs     = ( -text => defined($label) ? $label : '', -foreground => 'black' );
    $labelArgs{-textvariable} = $labelVariable if defined($labelVariable);
    my $labelWidget = Tk86::Label->new ( $self, %labelArgs );
    $self->{_border}      = $border;
    $self->{_pad}         = $pad;
    $self->{_frame}       = $frame;
    $self->{_label}       = $labelWidget;
    $self->{_labelside}   = defined($labelSide) ? $labelSide : 'acrosstop';
    $self->{_layout_side} = $self->{_labelside};
    $self->{_geom}        = '';
    $self->Advertise ( border => $border );
    $self->Advertise ( frame  => $frame );
    $self->Advertise ( pad    => $pad );
    $self->Advertise ( label  => $labelWidget );
    $self->_apply_options (%args) if %args;
    $self->_apply_layout;
    return $self;
}

sub _ensure_label ($self) {
    return $self->{_label} if $self->{_label};
    my $label = Tk86::Label->new ( $self, -text => '', -foreground => 'black' );
    $self->{_label} = $label;
    $self->Advertise ( label => $label );
    return $label;
}

sub _forget_layout ($self) {
    for my $widget ( $self->{_border}, $self->{_pad}, $self->{_frame}, $self->{_label} ) {
        next unless $widget;
        eval { Tk86::invoke ( 'place', 'forget', $widget->PathName ) };
        eval { Tk86::invoke ( 'pack',  'forget', $widget->PathName ) };
    }
    return;
}

sub _apply_layout ($self) {
    my $border = $self->{_border} or return;
    my $pad    = $self->{_pad};
    my $frame  = $self->{_frame};
    my $label  = $self->{_label};
    my $side   = $self->{_layout_side} // $self->{_labelside} // 'acrosstop';
    $self->_forget_layout;
    if ( $side eq 'acrosstop' && $label ) {
        my $label_height = $label->ReqHeight;
        my $label_width  = $label->ReqWidth;
        my $y            = int( $label_height / 2 );
        my $ph           = $y - $border->cget ('-bd');
        $ph = 0 if $ph < 0;
        $label->place (
            -x      => 4,
            -y      => 0,
            -width  => $label_width + 12,
            -height => $label_height + 4,
        );
        $border->place (
            -x         => 0,
            -y         => $y,
            -relwidth  =>  1,
            -relheight =>  1,
            -width     => -4,
            -height    => -( $y + 2 ),
        );
        $pad->place (
            -x        => 0,
            -y        => 0,
            -relwidth => 1,
            -height   => $ph,
        );
        $frame->place (
            -x         => 0,
            -y         => $ph,
            -relwidth  => 1,
            -relheight => 1,
            -height    => -$ph,
        );
        Tk86::invoke ( 'raise', $label->PathName );
        $self->{_geom} = 'place';
    }
    else {
        my $pack_side =
              $side eq 'bottom' ? 'bottom'
            : $side eq 'left'   ? 'left'
            : $side eq 'right'  ? 'right'
            :                     'top';
        $label->pack  ( -side   => $pack_side ) if $label;
        $border->pack ( -side   => $pack_side, -expand => 1, -fill => 'both' );
        $frame->pack  ( -expand => 1, -fill => 'both' );
        $self->{_geom} = 'pack';
    }
    return $self;
}

sub _apply_options ( $self, %args ) {
    my %label_args;
    my %border_args;
    my %frame_args;
    my $need_layout = 0;
    for my $option ( keys %args ) {
        my $value = $args{$option};
        if ( $option eq '-label' ) {
            $self->_ensure_label->configure ( -text => $value );
            $need_layout = 1;
        }
        elsif ( $option eq '-labelVariable' || $option eq '-labelvariable' ) {
            $self->_ensure_label->configure ( -textvariable => $value );
            $need_layout = 1;
        }
        elsif ( $option eq '-labelside' ) {
            $self->_validate_side ($value);
            $self->{_labelside}   = $value;
            $self->{_layout_side} = $value;
            $need_layout          = 1;
        }
        elsif ( $option eq '-font' || $option eq '-foreground' ) {
            $self->_ensure_label->configure ( $option => $value );
            $need_layout = 1;
        }
        elsif ( $option eq '-borderwidth' || $option eq '-relief' ) {
            $border_args{$option} = $value;
        }
        elsif ( $option eq '-background' ) {
            $self->SUPER::configure ( -background => $value );
            $self->{_border}->configure ( -background => $value );
            $self->{_pad}->configure    ( -background => $value );
            $self->{_frame}->configure  ( -background => $value );
            $self->{_label}->configure  ( -background => $value )
                if $self->{_label};
        }
        else {
            $frame_args{$option} = $value;
        }
    }
    $self->{_border}->configure (%border_args) if %border_args;
    $self->{_frame}->configure  (%frame_args)  if %frame_args;
    $self->_apply_layout if $need_layout;
    return $self;
}

sub _validate_side ( $self, $side ) {
    return 1 if defined($side) && $side eq 'acrosstop';
    return 1 if defined($side) && $side =~ /\A(?:top|bottom|left|right)\z/;
    Carp::croak (qq{bad side "$side": must be top, bottom, left, or right});
}

sub labelside ( $self, $side = undef ) {
    return $self->{_labelside} unless defined($side);
    $self->_validate_side ($side);
    $self->{_layout_side} = $side;
    $self->_apply_layout;
    return $side eq 'acrosstop' ? 'form' : 'pack';
}

sub label ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->_ensure_label->configure ( -text => $value );
        $self->_apply_layout;
    }
    return $self->{_label} ? $self->{_label}->cget ('-text') : undef;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        return $self->{_frame}->configure;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return $self->labelside if $option eq '-labelside';
        return $self->{_label}->configure ($option)
            if ( $option eq '-label'
            || $option eq '-labelVariable'
            || $option eq '-labelvariable'
            || $option eq '-font'
            || $option eq '-foreground' )
            && $self->{_label};
        return $self->{_border}->configure ($option)
            if $option eq '-borderwidth' || $option eq '-relief';
        return $self->{_frame}->configure ($option);
    }
    croak ('odd number of arguments to configure') if @args % 2;
    return $self->_apply_options (@args);
}

sub cget ( $self, $option ) {
    return $self->labelside if $option eq '-labelside';
    if ( $option eq '-label' ) {
        return $self->{_label} ? $self->{_label}->cget ('-text') : undef;
    }
    if ( $option eq '-labelVariable' || $option eq '-labelvariable' ) {
        return undef unless $self->{_label};
        my $value = $self->{_label}->cget ('-textvariable');
        return ( ref($value) || ( defined($value) && length($value) ) ) ? $value : undef;
    }
    if ( $option eq '-font' || $option eq '-foreground' ) {
        return $self->{_label} ? $self->{_label}->cget ($option) : undef;
    }
    if ( $option eq '-borderwidth' || $option eq '-relief' ) {
        return $self->{_border}->cget ($option);
    }
    return $self->{_frame}->cget ($option);
}

sub pack ( $self, @args ) {
    if ( @args && $args[0] =~ /\A(?:propagate|slaves)\z/ ) {
        return $self->{_frame}->pack (@args);
    }
    return $self->SUPER::pack (@args);
}

sub grid ( $self, @args ) {
    if (   @args
        && $args[0] =~ /\A(?:bbox|columnconfigure|location|propagate|rowconfigure|size|slaves)\z/ )
    {
        return $self->{_frame}->grid (@args);
    }
    return $self->SUPER::grid (@args);
}

sub place ( $self, @args ) {
    if ( @args && $args[0] eq 'slaves' ) {
        return $self->{_frame}->place (@args);
    }
    return $self->SUPER::place (@args);
}

sub form ( $self, @args ) {
    if ( @args && defined( $args[0] ) && $args[0] eq 'slaves' ) {
        return $self->{_frame}->form (@args);
    }
    return Tk86::Widget::form ( $self, @args );
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_frame}->$method (@args);
}

sub DESTROY ($self) { return }

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -label -labelVariable -labelside -font -foreground -borderwidth -relief -background ) );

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
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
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
