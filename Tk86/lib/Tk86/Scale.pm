package Tk86::Scale;
use v5.44;
use parent 'Tk86::CoreWidget';
use Tk86 ();

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Foreground',   '#ececec' ],
    '-background'          => [ 'background',          'Background',   '#d9d9d9' ],
    '-bigincrement'        => [ 'bigIncrement',        'BigIncrement', 0 ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',  2 ],
    '-command'             => [ 'command',             'Command',      '' ],
    '-cursor'              => [ 'cursor',              'Cursor',       '' ],
    '-digits'              => [ 'digits',              'Digits',       0 ],
    '-font'                => [ 'font',                'Font',         'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',   'Black' ],
    '-from'                => [ 'from',                'From',         0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-label'               => [ 'label',               'Label',               '' ],
    '-length'              => [ 'length',              'Length',              100 ],
    '-orient'              => [ 'orient',              'Orient',              'vertical' ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-repeatdelay'         => [ 'repeatDelay',         'RepeatDelay',         300 ],
    '-repeatinterval'      => [ 'repeatInterval',      'RepeatInterval',      100 ],
    '-resolution'          => [ 'resolution',          'Resolution',          1 ],
    '-showvalue'           => [ 'showValue',           'ShowValue',           1 ],
    '-sliderlength'        => [ 'sliderLength',        'SliderLength',        '10m' ],
    '-sliderrelief'        => [ 'sliderRelief',        'SliderRelief',        'raised' ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-tickinterval'        => [ 'tickInterval',        'TickInterval',        0 ],
    '-to'                  => [ 'to',                  'To',                  100 ],
    '-troughcolor'         => [ 'troughColor',         'Background',          '#c3c3c3' ],
    '-variable'            => [ 'variable',            'Variable',            '' ],
    '-width'               => [ 'width',               'Width',               '5m' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-command -cursor -label -takefocus -variable) };
}

sub _core_defaults {
    return (
        -borderwidth    => 2,
        -font           => 'Helvetica -12 bold',
        -foreground     => 'Black',
        -highlightcolor => 'Black',
        -sliderlength   => '10m',
        -troughcolor    => '#c3c3c3',
        -width          => '5m',
    );
}

sub _normalize_option_value ( $self, $option, $value ) {
    if (   $option =~ /\A-(?:bigincrement|from|resolution|tickinterval|to)\z/
        && defined($value)
        && !ref($value)
        && $value =~ /\A([+-]?\d+)\.0+\z/ )
    {
        return 0 + $1;
    }
    return $value;
}

sub Activate ( $self, $x, $y ) {
    $self->_require_alive;
    return if $self->cget ('-state') eq 'disabled';
    my $identify = $self->identify ( $x, $y );
    if ( defined($identify) && $identify eq 'slider' ) {
        $self->configure ( -state => 'active' );
    }
    else {
        $self->configure ( -state => 'normal' );
    }
    return $self;
}

sub Enter ( $self, $x, $y ) {
    return $self->Activate ( $x, $y );
}

sub Leave ($self) {
    $self->_require_alive;
    $self->configure ( -state => 'normal' )
        if $self->cget ('-state') eq 'active';
    return $self;
}

sub ButtonDown ( $self, $x, $y ) {
    $self->_require_alive;
    $self->{_dragging} = 0;
    my $element = $self->identify ( $x, $y );
    return $self unless defined($element) && length($element);
    if ( $element eq 'trough1' ) {
        $self->Increment ( 'up', 'little', 'initial' );
    }
    elsif ( $element eq 'trough2' ) {
        $self->Increment ( 'down', 'little', 'initial' );
    }
    elsif ( $element eq 'slider' ) {
        $self->{_dragging} = 1;
        my @coords = Tk86::splitList ( $self->coords );
        if ( @coords >= 2 ) {
            $self->{_delta_x} = $x - $coords[0];
            $self->{_delta_y} = $y - $coords[1];
        }
        else {
            $self->{_delta_x} = 0;
            $self->{_delta_y} = 0;
        }
    }
    return $self;
}

sub Drag ( $self, $x, $y ) {
    $self->_require_alive;
    return $self unless $self->{_dragging};
    $self->set ( $self->get ( $x - ( $self->{_delta_x} // 0 ), $y - ( $self->{_delta_y} // 0 ) ) );
    return $self;
}

sub ButtonUp ( $self, $x, $y ) {
    $self->_require_alive;
    if ( $self->{_scale_after} ) {
        eval { $self->afterCancel ( $self->{_scale_after} ) };
        delete $self->{_scale_after};
    }
    $self->EndDrag;
    $self->Activate ( $x, $y );
    return $self;
}

sub ControlPress ( $self, $x, $y ) {
    $self->_require_alive;
    my $identify = $self->identify ( $x, $y );
    return $self unless defined($identify);
    if ( $identify eq 'trough1' ) {
        $self->set ( $self->cget ('-from') );
    }
    elsif ( $identify eq 'trough2' ) {
        $self->set ( $self->cget ('-to') );
    }
    return $self;
}

sub EndDrag ($self) {
    $self->{_dragging} = 0 if $self->{_dragging};
    return $self;
}

sub Increment ( $self, $dir, $big, $repeat = undef ) {
    $self->_require_alive;
    my $increment;
    my $resolution = $self->cget ('-resolution');
    if ( defined($big) && $big eq 'big' ) {
        $increment = $self->cget ('-bigincrement');
        $increment = abs( $self->cget ('-to') - $self->cget ('-from') ) / 10.0 if $increment == 0;
        $increment = $resolution if $increment < $resolution;
    }
    else {
        $increment = $resolution;
    }
    if ( ( $self->cget ('-from') > $self->cget ('-to') ) ^ ( $dir eq 'up' ) ) {
        $increment = -$increment;
    }
    $self->set ( $self->get + $increment );
    if ( defined($repeat) ) {
        my $delay =
              $repeat eq 'again'   ? $self->cget ('-repeatinterval')
            : $repeat eq 'initial' ? $self->cget ('-repeatdelay')
            :                        0;
        if ( $delay > 0 ) {
            if ( $self->{_scale_after} ) {
                eval { $self->afterCancel ( $self->{_scale_after} ) };
            }
            $self->{_scale_after} = $self->after (
                $delay,
                sub {
                    delete $self->{_scale_after};
                    $self->Increment ( $dir, $big, 'again' ) if $self->Exists;
                    return;
                }
            );
        }
    }
    return $self;
}

sub coords   { my $self = shift; return $self->_dispatch ( 'coords',   @_ ); }
sub get      { my $self = shift; return $self->_dispatch ( 'get',      @_ ); }
sub identify { my $self = shift; return $self->_dispatch ( 'identify', @_ ); }
sub set      { my $self = shift; return $self->_dispatch ( 'set',      @_ ); }

1;
