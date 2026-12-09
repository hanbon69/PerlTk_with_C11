package Tk86::Animation;
use v5.44;
use parent 'Tk86::Photo';
use Tk86 ();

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

sub clear_frames ($self) {
    for my $frame ( @{ $self->{_frames} } ) {
        next unless ref($frame) && $frame->can ('delete');
        eval { $frame->delete };
    }
    $self->{_frames}      = [];
    $self->{_frame_index} = 0;
    return $self;
}

sub load_gif ( $self, $file ) {
    return 0 unless defined($file) && length($file);
    my @frames;
    for my $index ( 0 .. 1000 ) {
        my $frame = eval {
            Tk86::Photo->new (
                $self->MainWindow,
                -file   => $file,
                -format => "gif -index $index",
            );
        };
        last unless $frame;
        push @frames, $frame;
    }
    return 0 unless @frames;
    $self->clear_frames;
    $self->{_frames} = \@frames;
    $self->_apply_gif_info ($file);
    $self->set_image       (0);
    return scalar @frames;
}

sub add_gif ( $self, $file ) {
    return 0 unless defined($file) && length($file);
    my @frames;
    for my $index ( 0 .. 1000 ) {
        my $frame = eval {
            Tk86::Photo->new (
                $self->MainWindow,
                -file   => $file,
                -format => "gif -index $index",
            );
        };
        last unless $frame;
        push @frames, $frame;
    }
    return 0 unless @frames;
    my $was_empty = !@{ $self->{_frames} };
    $self->add_frame       (@frames);
    $self->_apply_gif_info ($file);
    $self->set_image       (0) if $was_empty;
    return scalar @frames;
}

sub _apply_gif_info ( $self, $file ) {
    return unless defined($file) && length($file);
    open( my $fh, '<:raw', $file ) or return;
    local $/;
    my $data = <$fh>;
    close($fh);
    return unless defined($data) && substr( $data, 0, 6 ) =~ /\AGIF8[79]a/;
    my $gce = index( $data, "\x21\xF9\x04" );
    if ( $gce >= 0 ) {
        my $packed   = ord( substr( $data, $gce + 3, 1 ) );
        my ($delay)  = unpack( 'v', substr( $data, $gce + 4, 2 ) );
        my $disposal = ( $packed >> 2 ) & 7;
        $self->{_disposal} = $disposal == 2 || $disposal == 3 ? 1 : 0;
        $self->{_period}   = $delay * 10 if defined($delay) && $delay > 0;
    }
    my $netscape = index( $data, "NETSCAPE2.0" );
    if ( $netscape >= 0 ) {
        my $loop_at = index( $data, "\x03\x01", $netscape + 11 );
        if ( $loop_at >= 0 && $loop_at + 3 < length($data) ) {
            my ($loop) = unpack( 'v', substr( $data, $loop_at + 2, 2 ) );
            $self->{_loop} = $loop ? $loop : 'forever';
        }
    }
    return;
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
    $self->blank if $self->{_disposal};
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
    $self->{_after} = Tk86::after (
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
        Tk86::afterCancel ($after);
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
