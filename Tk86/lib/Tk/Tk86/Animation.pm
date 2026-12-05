package Tk::Tk86::Animation;
use v5.44;
use parent 'Tk::Tk86::Photo';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_frames}      = [];
    $self->{_frame_index} = 0;
    $self->{_period}      = 100;
    $self->{_loop}        = 'forever';
    $self->{_delta}       = 1;
    $self->{_disposal}    = 0;
    $self->{_playing}     = 0;
    $self->{_after}       = undef;
    return $self;
}

sub MainWindow ($self) {
    return $self->{_parent}->MainWindow;
}

sub add_frame ( $self, @frames ) {
    push @{ $self->{_frames} }, @frames;
    return scalar @{ $self->{_frames} };
}

sub frame_count ($self) {
    return scalar @{ $self->{_frames} };
}

sub set_disposal_method ( $self, $blank = 1 ) {
    $self->{_disposal} = $blank ? 1 : 0;
    return $self->{_disposal};
}

sub set_image ( $self, $index ) {
    my $frames = $self->{_frames};
    return unless $frames && @{$frames};
    $index %= @{$frames};
    $self->{_frame_index} = $index;
    $self->copy ( $frames->[$index] );
    return $index;
}

sub next_image ( $self, $delta = undef ) {
    $delta //= $self->{_delta} // 1;
    my $frames = $self->{_frames};
    return unless $frames && @{$frames};
    my $next = ( $self->{_frame_index} // 0 ) + $delta;
    $next %= @{$frames};
    return $self->set_image ($next);
}

sub prev_image ($self) {
    return $self->next_image (-1);
}

sub start_animation ( $self, $period = undef ) {
    my $frames = $self->{_frames};
    return unless $frames && @{$frames};
    $self->{_period} = $period if defined($period);
    $self->stop_animation;
    $self->{_playing} = 1;
    $self->_schedule;
    return $self;
}

sub _schedule ($self) {
    return unless $self->{_playing};
    $self->{_after} = Tk::Tk86::after (
        $self->{_period},
        sub {
            return unless $self->{_playing};
            $self->next_image;
            $self->_schedule;
            return;
        }
    );
    return;
}

sub pause_animation ($self) {
    $self->{_playing} = 0;
    if ( my $after = delete $self->{_after} ) {
        Tk::Tk86::afterCancel ($after);
    }
    return;
}

sub resume_animation ( $self, $period = undef ) {
    $self->{_period} = $period if defined($period);
    $self->start_animation;
    return $self;
}

sub stop_animation ($self) {
    $self->pause_animation;
    $self->set_image (0);
    return $self;
}

sub fast_forward ( $self, $delta = 1 ) {
    $self->{_delta} = $delta;
    $self->start_animation unless $self->{_playing};
    return $self;
}

sub fast_reverse ( $self, $delta = 1 ) {
    return $self->fast_forward ( -$delta );
}

sub set_period ( $self, $period ) {
    $self->{_period} = $period;
    return $self;
}

sub period ($self) { return $self->{_period} }

1;
