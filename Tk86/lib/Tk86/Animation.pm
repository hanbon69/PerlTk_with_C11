package Tk86::Animation;
use v5.44;
use parent 'Tk86::Photo';
use MIME::Base64 ();
use Tk86         ();

sub new ( $class, $parent, %args ) {
    my $format = $args{-format};
    my $file   = $args{-file};
    my $data   = $args{-data};
    my $self   = $class->SUPER::new ( $parent, %args );
    $self->{_frames}       = [];
    $self->{_frame_index}  = 0;
    $self->{_frame_index_} = undef;
    $self->{_period}       = 100;
    $self->{_period_}      = 100;
    $self->{_loop}         = 'forever';
    $self->{_loop_}        = 'forever';
    $self->{_delta}        = 1;
    $self->{_delta_}       = 1;
    $self->{_disposal}     = 0;
    $self->{_blank_}       = 0;
    $self->{_playing}      = 0;
    $self->{_after}        = undef;
    $self->{_MainWIndow_}  = eval { $parent->MainWindow };

    if ( !$@ && defined $format ) {
        my $format_name =
            ref($format) eq 'ARRAY'
            ? $format->[0]
            : ( Tk86::splitList ($format) )[0];
        if ( defined($format_name) && lc($format_name) eq 'gif' ) {
            if ( defined($file) && length($file) && -f $file ) {
                $self->load_gif ($file);
            }
            elsif ( defined($data) && length($data) ) {
                $self->load_gif_data ($data);
            }
        }
    }
    $self->_get_gif_info;
    return $self;
}

sub MainWindow ($self) {
    return $self->{_MainWIndow_}
        if defined $self->{_MainWIndow_};
    return $self->{_parent}->MainWindow;
}

sub add_frame ( $self, @frames ) {
    $self->{_frames} = [] unless defined $self->{_frames};
    push @{ $self->{_frames} }, @frames;
    $self->{_frames_} = $self->{_frames};
    return scalar @{ $self->{_frames} };
}

sub clear_frames ($self) {
    for my $frame ( @{ $self->{_frames} } ) {
        next unless ref($frame) && $frame->can ('delete');
        eval { $frame->delete };
    }
    $self->{_frames}       = [];
    $self->{_frames_}      = $self->{_frames};
    $self->{_frame_index}  = 0;
    $self->{_frame_index_} = 0;
    return $self;
}

sub _gif_photo_frames ( $self, $kind, $source ) {
    my @frames;
    for my $index ( 0 .. 1000 ) {
        my $frame = eval {
            Tk86::Photo::new (
                'Tk86::Animation',
                $self->MainWindow,
                $kind   => $source,
                -format => "gif -index $index",
            );
        };
        last unless $frame;
        push @frames, $frame;
    }
    return @frames;
}

sub load_gif ( $self, $file ) {
    return 0 unless defined($file) && length($file);
    my @frames = $self->_gif_photo_frames ( '-file', $file );
    return 0 unless @frames;
    $self->_apply_gif_info ($file);
    my @composited = $self->_composite_frames ( 0, @frames );
    $_->delete for @frames;
    $self->clear_frames;
    $self->{_frames}  = \@composited;
    $self->{_frames_} = $self->{_frames};
    $self->set_image (0);
    return scalar @composited;
}

sub load_gif_data ( $self, $data ) {
    return 0 unless defined($data) && length($data);
    my $bytes = $self->_gif_bytes ($data);
    return 0 unless defined($bytes) && substr( $bytes, 0, 6 ) =~ /\AGIF8[79]a/;
    my $b64    = MIME::Base64::encode_base64 ( $bytes, '' );
    my @frames = $self->_gif_photo_frames ( '-data', $b64 );
    return 0 unless @frames;
    $self->_apply_gif_bytes ($bytes);
    my @composited = $self->_composite_frames ( 0, @frames );
    $_->delete for @frames;
    $self->clear_frames;
    $self->{_frames}  = \@composited;
    $self->{_frames_} = $self->{_frames};
    $self->set_image (0);
    return scalar @composited;
}

sub _gif_bytes ( $self, $data ) {
    return $data if $data =~ /\AGIF8[79]a/;
    my $decoded = MIME::Base64::decode_base64 ($data);
    return $decoded if substr( $decoded, 0, 6 ) =~ /\AGIF8[79]a/;
    return undef;
}

sub add_gif ( $self, $file ) {
    return 0 unless defined($file) && length($file);
    my @frames = $self->_gif_photo_frames ( '-file', $file );
    return 0 unless @frames;
    my $was_empty = !@{ $self->{_frames} };
    $self->_apply_gif_info ($file);
    my @composited = $self->_composite_frames ( 1, @frames );
    $_->delete for @frames;
    $self->add_frame (@composited);
    $self->set_image (0) if $was_empty;
    return scalar @composited;
}

sub _apply_gif_info ( $self, $file ) {
    return unless defined($file) && length($file);
    open( my $fh, '<:raw', $file ) or return;
    local $/;
    my $data = <$fh>;
    close($fh);
    return $self->_apply_gif_bytes ($data);
}

sub _apply_gif_bytes ( $self, $data ) {
    return unless defined($data) && substr( $data, 0, 6 ) =~ /\AGIF8[79]a/;
    my @frame_info = $self->_gif_frame_info ($data);
    $self->{_frame_info} = \@frame_info if @frame_info;

    if (@frame_info) {
        my ($first) = grep { defined( $_->{delay} ) && $_->{delay} > 0 } @frame_info;
        $self->{_period} = $first->{delay} if $first;
        my $disposal = $frame_info[0]{disposal} // 0;
        $self->{_disposal} = $disposal == 2 || $disposal == 3 ? 1 : 0;
        $self->{_blank_}   = $self->{_disposal};
    }
    my $netscape = index( $data, "NETSCAPE2.0" );
    if ( $netscape >= 0 ) {
        my $loop_at = index( $data, "\x03\x01", $netscape + 11 );
        if ( $loop_at >= 0 && $loop_at + 3 < length($data) ) {
            my ($loop) = unpack( 'v', substr( $data, $loop_at + 2, 2 ) );
            $self->{_loop} = $loop ? $loop : 'forever';
        }
    }
    $self->{_period_} = $self->{_period};
    $self->{_loop_}   = $self->{_loop};
    $self->{_blank_}  = $self->{_disposal};
    $self->{_delta_}  = $self->{_delta};
    return;
}

sub _gif_frame_info ( $self, $data ) {
    my $pos = 6;
    my $lsd = substr( $data, $pos, 7 );
    return unless length($lsd) == 7;
    $pos += 7;
    my $packed = ord( substr( $lsd, 4, 1 ) );
    if ( $packed & 0x80 ) {
        $pos += 3 * ( 2 << ( $packed & 7 ) );
    }
    my @frames;
    my $disposal = 0;
    my $delay    = 0;
    while ( $pos < length($data) ) {
        my $block = ord( substr( $data, $pos++, 1 ) );
        last if $block == 0x3B;
        if ( $block == 0x21 ) {
            my $label = ord( substr( $data, $pos++, 1 ) );
            if ( $label == 0xF9 && $pos + 1 < length($data) ) {
                my $size = ord( substr( $data, $pos++, 1 ) );
                if ( $size >= 4 ) {
                    my $gce_packed = ord( substr( $data, $pos, 1 ) );
                    ($delay) = unpack( 'v', substr( $data, $pos + 1, 2 ) );
                    $disposal = ( $gce_packed >> 2 ) & 7;
                }
                $pos += $size;
            }
            while ( $pos < length($data) ) {
                my $size = ord( substr( $data, $pos++, 1 ) );
                last if $size == 0;
                $pos += $size;
            }
            next;
        }
        if ( $block == 0x2C && $pos + 9 <= length($data) ) {
            my $image = substr( $data, $pos, 9 );
            $pos += 9;
            my ( $left, $top, $width, $height ) = unpack( 'v4', substr( $image, 0, 8 ) );
            my $flags = ord( substr( $image, 8, 1 ) );
            if ( $flags & 0x80 ) {
                $pos += 3 * ( 2 << ( $flags & 7 ) );
            }
            $pos++ if $pos < length($data);
            while ( $pos < length($data) ) {
                my $size = ord( substr( $data, $pos++, 1 ) );
                last if $size == 0;
                $pos += $size;
            }
            push @frames,
                {
                disposal => $disposal,
                delay    => $delay * 10,
                left     => $left,
                top      => $top,
                width    => $width,
                height   => $height,
                };
            $disposal = 0;
            $delay    = 0;
            next;
        }
        last;
    }
    return @frames;
}

sub _composite_frames ( $self, $append, @raw ) {
    my @info = @{ $self->{_frame_info} // [] };
    my $base = Tk86::Photo->new ( $self->MainWindow );
    if ( $append && @{ $self->{_frames} } ) {
        $base->copy ( $self->{_frames}[-1] );
    }
    else {
        $base->blank;
    }
    my @composited;
    for my $index ( 0 .. $#raw ) {
        my $before;
        if ( ( $info[$index]{disposal} // 0 ) == 3 ) {
            $before = Tk86::Photo->new ( $self->MainWindow );
            $before->copy ($base);
        }
        $base->copy ( $raw[$index], -compositingrule => 'over' );
        my $snapshot = Tk86::Photo::new ( 'Tk86::Animation', $self->MainWindow );
        $snapshot->copy ($base);
        push @composited, $snapshot;
        my $disposal = $info[$index]{disposal} // 0;
        if ( $disposal == 2 ) {
            $base->blank;
        }
        elsif ( $disposal == 3 && $before ) {
            $base->copy ($before);
        }
    }
    return @composited;
}

sub _get_gif_info ($obj) {
    return unless ref($obj);
    my $file = eval { $obj->cget ('-file') };
    if ( defined($file) && length($file) && -f $file && $obj->can ('_apply_gif_info') ) {
        $obj->_apply_gif_info ($file);
    }
    elsif ( $obj->can ('_apply_gif_info') && $obj->{_frame_info} ) {
        my $first = $obj->{_frame_info}[0] // {};
        $obj->{_disposal} =
            ( $first->{disposal} // 0 ) == 2 || ( $first->{disposal} // 0 ) == 3 ? 1 : 0;
        $obj->{_period} = $first->{delay} if defined( $first->{delay} ) && $first->{delay} > 0;
    }
    $obj->{_blank_}   //= $obj->{_disposal} // 0;
    $obj->{_disposal} //= $obj->{_blank_};
    $obj->{_period_}  //= $obj->{_period} // 100;
    $obj->{_period}   //= $obj->{_period_};
    $obj->{_loop_}    //= $obj->{_loop} // 'forever';
    $obj->{_loop}     //= $obj->{_loop_};
    $obj->{_delta_}   //= $obj->{_delta} // 1;
    $obj->{_delta}    //= $obj->{_delta_};
    return;
}

sub _next_image ( $obj, $delta = undef, $in_animation = 0 ) {
    return unless ref($obj);
    unless ($delta) {
        if    ( exists $obj->{_delta_} ) { $delta = $obj->{_delta_} // 0 }
        elsif ( exists $obj->{_delta} )  { $delta = $obj->{_delta} // 0 }
        else                             { $delta = 1 }
    }
    my $frames = $obj->{_frames_} // $obj->{_frames};
    return unless $frames && @{$frames};
    my $next = ( $obj->{_frame_index_} // $obj->{_frame_index} // 0 ) + $delta;
    if (   $next > @{$frames}
        && $in_animation
        && ( $obj->{_loop_} // $obj->{_loop} // 'forever' ) ne 'forever' )
    {
        return 0;
    }
    $next %= @{$frames};
    $obj->set_image ($next);
    return 1;
}

sub next_image_in_animation ( $obj, $delta = undef ) {
    my $continue = $obj->_next_image ( $delta, 1 );
    return undef unless $continue;
    return '';
}

sub gif_sequence ( $obj, %args ) {
    my $widget = $obj->MainWindow;
    my @images;
    while (1) {
        my $index = scalar @images;
        $args{-format} = "gif -index $index";
        my $image = eval { $widget->Photo (%args) };
        last unless $image;
        push @images, $image;
    }
    if (@images) {
        $obj->clear_frames;
        $obj->add_frame (@images);
        $obj->set_image (0);
    }
    return scalar @images;
}

sub frame_count ($self) {
    return -1 unless defined $self->{_frames_};
    return wantarray ? @{ $self->{_frames_} } : scalar @{ $self->{_frames_} };
}

sub set_disposal_method ( $self, $blank = 1 ) {
    $blank             = 1 if !defined $blank;
    $self->{_blank_}   = $blank;
    $self->{_disposal} = $blank ? 1 : 0;
    return $blank;
}

sub set_image ( $self, $index ) {
    my $frames = $self->{_frames_} // $self->{_frames};
    return unless $frames && @{$frames};
    $index                 = 0 unless $index < @{$frames};
    $self->{_frame_index}  = $index;
    $self->{_frame_index_} = $index;
    if ( $self->{_blank_} || $self->{_disposal} ) {
        $self->blank;
    }
    $self->copy ( $frames->[$index] );
    return $index;
}

sub next_image ( $self, $delta = undef ) {
    return $self->_next_image ($delta);
}

sub prev_image ($self) {
    return $self->next_image (-1);
}

sub start_animation ( $self, $period = undef ) {
    my $frames = $self->{_frames_} // $self->{_frames};
    return unless $frames && @{$frames};
    my $widget = $self->MainWindow;
    $self->stop_animation;
    if ($period) {
        $self->{_period_} = $period;
    }
    $self->{_period}  = $self->{_period_};
    $self->{_playing} = 1;
    my $id = $widget->repeat ( $self->{_period_}, [ $self => 'next_image_in_animation' ] );
    $self->{_NextId_} = $id;
    $self->{_after}   = $id;
    return $id;
}

sub pause_animation ($self) {
    $self->{_playing} = 0;
    my $id = delete $self->{_NextId_};
    delete $self->{_after};
    if ($id) {
        eval { $id->cancel };
    }
    return $id;
}

sub resume_animation ( $self, $period = undef ) {
    if ( !defined $self->{_period_} ) {
        $self->{_period_} = defined($period) ? $period : 100;
    }
    $self->{_period} = $self->{_period_};
    my $widget = $self->MainWindow;
    $self->{_playing} = 1;
    my $id = $widget->repeat ( $self->{_period_}, [ $self => 'next_image_in_animation' ] );
    $self->{_NextId_} = $id;
    $self->{_after}   = $id;
    return $id;
}

sub stop_animation ($self) {
    $self->pause_animation;
    return $self->set_image (0);
}

sub fast_forward ( $self, $delta = undef ) {
    $self->{_delta}  = $delta;
    $self->{_delta_} = $delta;
    if ( !exists $self->{_playing_} ) {
        my $playing = exists $self->{_NextId_} ? 1 : 0;
        $self->{_playing_} = $playing ? 1 : '';
        return $playing ? '' : $self->resume_animation;
    }
    my $playing = delete $self->{_playing_};
    return '' if $playing;
    return $self->pause_animation;
}

sub fast_reverse ( $self, $delta = undef ) {
    return $self->fast_forward ($delta);
}

sub set_period ( $self, $period ) {
    $self->{_period}  = $period;
    $self->{_period_} = $period;
    return $self;
}

sub period ($self) { return $self->{_period} // $self->{_period_} }

1;
