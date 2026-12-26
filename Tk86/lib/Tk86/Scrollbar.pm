package Tk86::Scrollbar;
use v5.44;
use parent 'Tk86::CoreWidget';
use Scalar::Util qw(looks_like_number);
use Tk86         ();

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Foreground',          '#ececec' ],
    '-activerelief'        => [ 'activeRelief',        'Relief',              'raised' ],
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         2 ],
    '-command'             => [ 'command',             'Command',             '' ],
    '-cursor'              => [ 'cursor',              'Cursor',              '' ],
    '-elementborderwidth'  => [ 'elementBorderWidth',  'BorderWidth',         -1 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-jump'                => [ 'jump',                'Jump',                0 ],
    '-orient'              => [ 'orient',              'Orient',              'vertical' ],
    '-relief'              => [ 'relief',              'Relief',              'sunken' ],
    '-repeatdelay'         => [ 'repeatDelay',         'RepeatDelay',         300 ],
    '-repeatinterval'      => [ 'repeatInterval',      'RepeatInterval',      100 ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-troughcolor'         => [ 'troughColor',         'Background',          '#c3c3c3' ],
    '-width'               => [ 'width',               'Width',               '4m' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-command -cursor) };
}

sub _core_defaults {
    return (
        -borderwidth        => 2,
        -highlightcolor     => 'Black',
        -highlightthickness => 1,
        -troughcolor        => '#c3c3c3',
        -width              => '4m',
    );
}

sub _option_aliases {
    return {
        '-bd' => '-borderwidth',
        '-bg' => '-background',
    };
}

sub _int_arg ($value) {
    return $value      if !defined($value) || ref($value);
    return int($value) if looks_like_number ($value);
    return $value;
}

sub _format_fraction ($value) {
    return $value unless defined($value) && !ref($value);
    return sprintf( '%g', 0 + $value ) if looks_like_number ($value);
    return $value;
}

sub get ($self) {
    my @values = Tk86::splitList ( $self->_invoke_parts ('get') );
    return wantarray ? @values : \@values;
}

sub set ( $self, @values ) {
    $self->_dispatch_void ( 'set', @values );
    return;
}

sub delta ( $self, @args ) {
    @args = map { _int_arg ($_) } @args;
    return _format_fraction ( scalar $self->_dispatch ( 'delta', @args ) );
}

sub fraction ( $self, @args ) {
    @args = map { _int_arg ($_) } @args;
    return _format_fraction ( scalar $self->_dispatch ( 'fraction', @args ) );
}

sub identify ( $self, @args ) {
    @args = map { _int_arg ($_) } @args;
    return Tk86::list_result ( scalar $self->_dispatch ( 'identify', @args ) );
}

sub activate { my $self = shift; return $self->_dispatch_void ( 'activate', @_ ); }

sub Needed ($self) {
    my @values = $self->get;
    return 1 unless @values == 2;
    return 1 if $values[0] != 0.0;
    return 1 if $values[1] != 1.0;
    return 0;
}

sub Enter ( $self, $x, $y ) {
    $self->_require_alive;
    my $element = $self->identify ( $x, $y );
    $self->activate ( defined($element) ? $element : '' );
    return;
}

sub Leave ($self) {
    $self->_require_alive;
    $self->activate ('');
    return;
}

sub Motion ( $self, $x, $y ) {
    $self->_require_alive;
    my $element = $self->identify ( $x, $y );
    $self->activate ( defined($element) ? $element : '' );
    return;
}

sub ButtonDown ( $self, $x, $y, $button = 1 ) {
    $self->_require_alive;
    my $element = $self->identify ( $x, $y );
    $self->configure ( -activerelief => 'sunken' );
    if ( $button == 1 && defined($element) && $element eq 'slider' ) {
        $self->StartDrag ( $x, $y );
    }
    elsif ( $button == 2 && defined($element) && $element =~ /\A(?:trough[12]|slider)\z/ ) {
        my $position = $self->fraction ( $x, $y );
        my ( $head, $tail ) = $self->get;
        my $length = $tail - $head;
        $head = $position - $length / 2;
        $tail = $position + $length / 2;
        if ( $head < 0 ) {
            $head = 0;
            $tail = $length;
        }
        elsif ( $tail > 1 ) {
            $head = 1 - $length;
            $tail = 1;
        }
        $self->ScrlToPos ($head);
        $self->set       ( $head, $tail );
        $self->StartDrag ( $x, $y );
    }
    else {
        $self->Select ( $element, 'initial' );
    }
    return;
}

sub ButtonUp ( $self, $x, $y ) {
    $self->_require_alive;
    $self->{_sb_repeat}->cancel if $self->{_sb_repeat};
    delete $self->{_sb_repeat};
    $self->configure ( -activerelief => 'raised' );
    $self->EndDrag   ( $x, $y );
    my $element = $self->identify ( $x, $y );
    $self->activate ( defined($element) ? $element : '' );
    return;
}

sub Select ( $self, $element, $repeat = undef ) {
    $self->_require_alive;
    return unless defined($element);
    if ( $element eq 'arrow1' ) {
        $self->ScrlByUnits ( 'hv', -1 );
    }
    elsif ( $element eq 'trough1' ) {
        $self->ScrlByPages ( 'hv', -1 );
    }
    elsif ( $element eq 'trough2' ) {
        $self->ScrlByPages ( 'hv', 1 );
    }
    elsif ( $element eq 'arrow2' ) {
        $self->ScrlByUnits ( 'hv', 1 );
    }
    else {
        return;
    }
    my $delay =
          ( defined($repeat) && $repeat eq 'again' )
        ? ( eval { $self->cget ('-repeatinterval') } // 0 )
        : ( defined($repeat) && $repeat eq 'initial' )
        ? ( eval { $self->cget ('-repeatdelay') } // 0 )
        : 0;
    if ( $delay > 0 ) {
        $self->{_sb_repeat}->cancel if $self->{_sb_repeat};
        $self->{_sb_repeat} =
            $self->repeat ( $delay, sub { $self->Select ( $element, 'again' ) if $self->Exists } );
    }
    return;
}

sub StartDrag ( $self, $x, $y ) {
    $self->_require_alive;
    return unless defined( eval { $self->cget ('-command') } );
    $self->{_press_x} = $x;
    $self->{_press_y} = $y;
    my @values = $self->get;
    $self->{_init_values} = \@values;
    if ( @values == 2 ) {
        $self->{_init_pos} = $values[0];
    }
    elsif ( @values && $values[0] == 0 ) {
        $self->{_init_pos} = 0;
    }
    elsif (@values) {
        $self->{_init_pos} = $values[2] / $values[0];
    }
    return;
}

sub Drag ( $self, $x, $y ) {
    $self->_require_alive;
    return unless defined $self->{_init_pos};
    my $delta  = $self->delta ( $x - $self->{_press_x}, $y - $self->{_press_y} );
    my $values = $self->{_init_values} // [];
    if ( eval { $self->cget ('-jump') } ) {
        if ( @{$values} == 2 ) {
            $self->set ( $values->[0] + $delta, $values->[1] + $delta );
        }
        elsif ( @{$values} >= 4 ) {
            my $shift = int( $delta * $values->[0] );
            $self->set ( $values->[2] + $shift, $values->[3] + $shift );
        }
    }
    else {
        $self->ScrlToPos ( $self->{_init_pos} + $delta );
    }
    return;
}

sub EndDrag ( $self, $x, $y ) {
    $self->_require_alive;
    return unless defined $self->{_init_pos};
    if ( eval { $self->cget ('-jump') } ) {
        my $delta = $self->delta ( $x - $self->{_press_x}, $y - $self->{_press_y} );
        $self->ScrlToPos ( $self->{_init_pos} + $delta );
    }
    delete $self->{_init_pos};
    delete $self->{_init_values};
    delete $self->{_press_x};
    delete $self->{_press_y};
    return;
}

sub ScrlByUnits ( $self, $orient, $amount ) {
    $self->_require_alive;
    my $command = $self->cget ('-command');
    return unless defined($command) && length($command);
    my $axis = substr( $self->cget ('-orient'), 0, 1 );
    return if !defined($orient) || index( $orient, $axis ) < 0;
    my @info = $self->get;
    if ( @info == 2 ) {
        $self->Callback ( '-command', 'scroll', $amount, 'units' );
    }
    else {
        $self->Callback ( '-command', ( $info[2] // 0 ) + $amount );
    }
    return;
}

sub ScrlByPages ( $self, $orient, $amount ) {
    $self->_require_alive;
    my $command = $self->cget ('-command');
    return unless defined($command) && length($command);
    my $axis = substr( $self->cget ('-orient'), 0, 1 );
    return if !defined($orient) || index( $orient, $axis ) < 0;
    my @info = $self->get;
    if ( @info == 2 ) {
        $self->Callback ( '-command', 'scroll', $amount, 'pages' );
    }
    else {
        $self->Callback ( '-command', ( $info[2] // 0 ) + $amount * ( ( $info[1] // 1 ) - 1 ) );
    }
    return;
}

sub ScrlToPos ( $self, $position ) {
    $self->_require_alive;
    my $command = $self->cget ('-command');
    return unless defined($command) && length($command);
    my @info = $self->get;
    if ( @info == 2 ) {
        $self->Callback ( '-command', 'moveto', $position );
    }
    else {
        $self->Callback ( '-command', int( ( $info[0] // 0 ) * $position ) );
    }
    return;
}

sub ScrlTopBottom ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    if ( !defined($y) ) {
        my $event = $self->XEvent or return;
        ( $x, $y ) = ( $event->x, $event->y );
    }
    my $element = $self->identify ( $x, $y );
    return unless defined($element) && length($element);
    if ( $element =~ /1\z/ ) {
        $self->ScrlToPos (0);
    }
    elsif ( $element =~ /2\z/ ) {
        $self->ScrlToPos (1);
    }
    return;
}

1;
