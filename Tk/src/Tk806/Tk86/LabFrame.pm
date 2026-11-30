package Tk::Tk86::LabFrame;
use v5.44;
use parent 'Tk::Tk86::Frame';
use Tk::Tk86        ();
use Tk::Tk86::Frame ();
use Tk::Tk86::Label ();

our $AUTOLOAD;

sub new ( $class, $parent, %args ) {
    my $label         = delete $args{-label};
    my $labelVariable = delete $args{-labelVariable};
    my $labelSide     = delete $args{-labelside};
    my $self          = $class->_create ( $parent, 'frame', 'labFrame' );
    my $border        = Tk::Tk86::Frame->new ( $self, -relief => 'groove', -bd => 2 );
    my $labelWidget;
    if ( defined($label) || defined($labelVariable) ) {
        my %labelArgs = ( -text => defined($label) ? $label : '' );
        $labelArgs{-textvariable} = $labelVariable if defined($labelVariable);
        $labelWidget = Tk::Tk86::Label->new ( $self, %labelArgs );
    }
    my $frame = Tk::Tk86::Frame->new ($border);
    $self->{_border}    = $border;
    $self->{_frame}     = $frame;
    $self->{_label}     = $labelWidget;
    $self->{_labelside} = defined($labelSide) ? $labelSide : 'acrosstop';
    $self->Advertise ( border => $border );
    $self->Advertise ( frame  => $frame );
    $self->Advertise ( pad    => $frame );
    $self->Advertise ( label  => $labelWidget ) if $labelWidget;
    $self->_layout_label;
    $border->pack     ( -expand => 1, -fill => 'both' );
    $frame->pack      ( -expand => 1, -fill => 'both' );
    $frame->configure (%args) if %args;
    return $self;
}

sub _layout_label ($self) {
    my $label = $self->{_label};
    return unless $label;
    my $side = $self->{_labelside};
    $label->packForget if ( $label->manager // '' ) eq 'pack';
    $label->pack (
        -side => (
              $side eq 'bottom' ? 'bottom'
            : $side eq 'left'   ? 'left'
            : $side eq 'right'  ? 'right'
            :                     'top'
        )
    );
    return;
}

sub labelside ( $self, $side = undef ) {
    if ( defined($side) ) {
        $self->{_labelside} = $side;
        $self->_layout_label;
    }
    return $self->{_labelside};
}

sub label ( $self, $value = undef ) {
    if ( defined($value) ) {
        if ( $self->{_label} ) {
            $self->{_label}->configure ( -text => $value );
        }
        else {
            $self->{_label} = Tk::Tk86::Label->new ( $self, -text => $value );
            $self->Advertise ( label => $self->{_label} );
            $self->_layout_label;
        }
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
        return $self->{_label}->configure ($option) if $option eq '-label';
        return $self->{_frame}->configure ($option);
    }
    my %args          = @args;
    my $labelValue    = delete $args{-label};
    my $labelVariable = delete $args{-labelVariable};
    my $labelSide     = delete $args{-labelside};
    $self->label ($labelValue) if defined($labelValue);
    $self->{_label}->configure ( -textvariable => $labelVariable )
        if defined($labelVariable) && $self->{_label};
    $self->labelside ($labelSide) if defined($labelSide);
    $self->{_frame}->configure (%args) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->labelside                                          if $option eq '-labelside';
    return $self->{_label} ? $self->{_label}->cget ('-text') : undef if $option eq '-label';
    return $self->{_frame}->cget ($option);
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_frame}->$method (@args);
}

sub DESTROY ($self) { return }

1;
