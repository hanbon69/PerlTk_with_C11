package Tk86::ProgressBar;
use v5.44;
use Carp ();
use parent 'Tk86::Canvas';
use Tk86 ();

my %DEFAULT = (
    -width              => 0,
    -length             => 0,
    -from               => 0,
    -to                 => 100,
    -blocks             => 10,
    -padx               => 0,
    -pady               => 0,
    -gap                => 1,
    -colors             => undef,
    -relief             => 'sunken',
    -anchor             => 'w',
    -resolution         => 1.0,
    -highlightthickness => 0,
    -troughcolor        => 'grey55',
    -foreground         => 'Black',
);

my %META = (
    '-width'              => [ undef,                undef,                0 ],
    '-length'             => [ undef,                undef,                0 ],
    '-from'               => [ undef,                undef,                0 ],
    '-to'                 => [ undef,                undef,                100 ],
    '-blocks'             => [ undef,                undef,                10 ],
    '-padx'               => [ 'padX',               'Pad',                0 ],
    '-pady'               => [ 'padY',               'Pad',                0 ],
    '-gap'                => [ undef,                undef,                1 ],
    '-colors'             => [ undef,                undef,                undef ],
    '-relief'             => [ 'relief',             'Relief',             'sunken' ],
    '-value'              => [ undef,                undef,                undef ],
    '-variable'           => [ undef,                undef,                undef ],
    '-anchor'             => [ 'anchor',             'Anchor',             'w' ],
    '-resolution'         => [ undef,                undef,                1.0 ],
    '-highlightthickness' => [ 'highlightThickness', 'HighlightThickness', 0 ],
    '-troughcolor'        => [ 'troughColor',        'Background',         'grey55' ],
    '-foreground'         => [ 'foreground',         'Foreground',         'Black' ],
    '-fg'                 => [ 'foreground',         'Foreground',         'Black' ],
);

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined $mw;
    Tk86::Canvas::ClassInit ( $class, $mw );
    $mw->bindClass (
        $class,
        '<Configure>',
        sub {
            my ($widget) = @_;
            return unless ref($widget) && eval { $widget->can ('_layoutRequest') };
            $widget->_layoutRequest (1);
            return;
        }
    );
    return $class;
}

my @CUSTOM = qw(
    -from -to -blocks -gap -colors -length -width -padx -pady -anchor
    -resolution -value -variable -troughcolor -foreground
);

sub new ( $class, $parent, %args ) {
    $args{-borderwidth} = delete $args{-bd} if exists $args{-bd};
    my %custom;
    for my $key (@CUSTOM) {
        $custom{$key} = delete $args{$key} if exists $args{$key};
    }
    $custom{-foreground} = delete $args{-fg} if exists $args{-fg};
    my $thickness  = exists $custom{-width}  ? $custom{-width}  : $DEFAULT{-width};
    my $length     = exists $custom{-length} ? $custom{-length} : $DEFAULT{-length};
    my $anchor     = exists $custom{-anchor} ? $custom{-anchor} : $DEFAULT{-anchor};
    my $horizontal = $anchor =~ /[ew]/;
    my %defaults   = (
        -relief             => $DEFAULT{-relief},
        -highlightthickness => $DEFAULT{-highlightthickness},
    );
    my $self = $class->_create (
        $parent, 'canvas', 'progressBar',
        -width  => $horizontal ? $length    : $thickness,
        -height => $horizontal ? $thickness : $length,
        %defaults,
        %args,
    );
    $self->{_from}   = exists $custom{-from}   ? $custom{-from}   : $DEFAULT{-from};
    $self->{_to}     = exists $custom{-to}     ? $custom{-to}     : $DEFAULT{-to};
    $self->{_blocks} = exists $custom{-blocks} ? $custom{-blocks} : $DEFAULT{-blocks};
    $self->{_gap}    = exists $custom{-gap}    ? $custom{-gap}    : $DEFAULT{-gap};
    $self->{_colors} = $custom{-colors};
    $self->{_length} = $length;
    $self->{_width}  = $thickness;
    $self->{_padx}   = exists $custom{-padx} ? $custom{-padx} : $DEFAULT{-padx};
    $self->{_pady}   = exists $custom{-pady} ? $custom{-pady} : $DEFAULT{-pady};
    $self->{_anchor} = $anchor;
    $self->{_resolution} =
        exists $custom{-resolution}
        ? $custom{-resolution}
        : $DEFAULT{-resolution};
    $self->{_troughcolor} =
        exists $custom{-troughcolor}
        ? $custom{-troughcolor}
        : $DEFAULT{-troughcolor};
    $self->{_foreground} =
        exists $custom{-foreground}
        ? $custom{-foreground}
        : $DEFAULT{-foreground};
    $self->{_value} = exists $custom{-value} ? $custom{-value} : undef;

    if ( $custom{-variable} ) {
        $self->{_variable} = Tk86::variable ( $custom{-variable} );
        $self->{_value}    = $self->{_variable}->Get if !exists $custom{-value};
        $self->{_trace}    = sub { $self->_trace_draw (@_) };
        $self->{_variable}->AddTrace ( 'w', $self->{_trace} );
    }
    $self->value ( $self->{_value} ) if exists $custom{-value};
    $self->_apply_geometry;
    $self->_draw;
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub _current_value ($self) {
    return $self->{_trace_value} if defined( $self->{_trace_value} );
    if ( $self->{_variable} ) {
        my $value = $self->{_variable}->Get;
        return defined($value) ? $value : $self->{_from};
    }
    return defined( $self->{_value} ) ? $self->{_value} : $self->{_from};
}

sub _trace_draw ( $self, $index, $value, @extra ) {
    $self->{_trace_value} = $value;
    my $ok    = eval { $self->_draw; 1 };
    my $error = $@;
    delete $self->{_trace_value};
    die $error if !$ok;
    return $value;
}

sub _color_for ( $self, $value ) {
    my $colors = $self->{_colors};
    if ( ref($colors) eq 'ARRAY' ) {
        my $color = $self->{_foreground};
        for ( my $i = 0 ; $i + 1 < @{$colors} ; $i += 2 ) {
            last if $colors->[$i] > $value;
            $color = $colors->[ $i + 1 ];
        }
        return $color;
    }
    return $self->{_foreground};
}

sub _draw ($self) {
    my $anchor  = $self->{_anchor};
    my $horz    = $anchor =~ /[ew]/;
    my $reverse = $anchor =~ /[se]/;
    my $border  = $self->cget ('-borderwidth') + $self->cget ('-highlightthickness');
    my $x       = abs( $self->{_padx} ) + $border;
    my $y       = abs( $self->{_pady} ) + $border;
    my $length  = $horz ? $self->Width - 2 * $x  : $self->Height - 2 * $y;
    my $thick   = $horz ? $self->Height - 2 * $y : $self->Width - 2 * $x;
    $length = $self->_dimension_pixels ( $self->{_length}, $length ) if $length <= 1;
    $thick  = $self->_dimension_pixels ( $self->{_width},  $thick )  if $thick <= 1;
    $length = 1 if $length < 1;
    $thick  = 1 if $thick < 1;

    my $value = $self->_current_value;
    my $from  = $self->{_from};
    my $to    = $self->{_to};
    my ( $min, $max ) = $from < $to ? ( $from, $to ) : ( $to, $from );
    my $resolution = $self->{_resolution};
    $value = int( $value / $resolution ) * $resolution
        if defined($resolution) && $resolution > 0;
    my $range = $max - $min;
    my $ratio = $range == 0 ? 0 : ( $value - $min ) / $range;
    $ratio = 0 if $ratio < 0;
    $ratio = 1 if $ratio > 1;

    my $blocks = int( $self->{_blocks} // 1 );
    my $gap    = int( $self->{_gap}    // 0 );
    $blocks = 1 if $blocks < 1;
    my $gwidth = $gap * ( $blocks - 1 );
    my $bwidth = ( $length - $gwidth ) / $blocks;
    if ( $blocks <= 1 || $gap <= 0 || $bwidth < 3 ) {
        $blocks = 1;
        $bwidth = $length;
        $gap    = 0;
    }

    $self->delete ('all');
    if ($horz) {
        $self->createRectangle (
            0, 0, $length + 2 * $x, $thick + 2 * $y,
            -fill    => $self->{_troughcolor},
            -width   => 0,
            -outline => undef
        );
    }
    else {
        $self->createRectangle (
            0, 0, $thick + 2 * $x, $length + 2 * $y,
            -fill    => $self->{_troughcolor},
            -width   => 0,
            -outline => undef
        );
    }

    for my $block ( 0 .. $blocks - 1 ) {
        my $start = $block / $blocks;
        my $fill  = ( $ratio - $start ) * $blocks;
        $fill = 0 if $fill < 0;
        $fill = 1 if $fill > 1;
        next if $fill <= 0;

        my $block_value = $min + ( $max - $min ) * $start;
        my $color       = $self->_color_for ($block_value);
        my $filled      = $bwidth * $fill;
        if ($horz) {
            my $base =
                  $reverse
                ? $x + $length - $block * ( $bwidth + $gap ) - $bwidth
                : $x + $block * ( $bwidth + $gap );
            my ( $x0, $x1 ) =
                $reverse
                ? ( $base + $bwidth - $filled, $base + $bwidth )
                : ( $base, $base + $filled );
            $self->createRectangle (
                $x0, $y, $x1, $y + $thick,
                -fill    => $color,
                -width   => 0,
                -outline => undef
            );
        }
        else {
            my $base =
                  $reverse
                ? $y + $length - $block * ( $bwidth + $gap ) - $bwidth
                : $y + $block * ( $bwidth + $gap );
            my ( $y0, $y1 ) =
                $reverse
                ? ( $base + $bwidth - $filled, $base + $bwidth )
                : ( $base, $base + $filled );
            $self->createRectangle (
                $x, $y0, $x + $thick, $y1,
                -fill    => $color,
                -width   => 0,
                -outline => undef
            );
        }
    }
    return;
}

sub _dimension_pixels ( $self, $value, $fallback = 0 ) {
    return $fallback unless defined($value) && length($value);
    my $pixels = eval { $self->pixels ($value) };
    return $pixels if defined($pixels) && $pixels > 0;
    return $fallback;
}

sub _geometry_dimensions ($self) {
    my $border = $self->cget ('-borderwidth') + $self->cget ('-highlightthickness');
    my $length = $self->_dimension_pixels ( $self->{_length}, 0 );
    if ( $length <= 0 ) {
        my $range = abs( $self->{_to} - $self->{_from} );
        $length = $range + 2 * abs( $self->{_padx} ) + 2 * $border;
        $length = $range + 1 if $length <= $range;
    }
    my $width = $self->_dimension_pixels ( $self->{_width}, 0 );
    $width = 10 + 2 * abs( $self->{_pady} ) + 2 * $border
        if $width <= 0;
    return ( $length, $width );
}

sub _apply_geometry ($self) {
    my $horz = $self->{_anchor} =~ /[ew]/;
    my ( $length, $width ) = $self->_geometry_dimensions;
    Tk86::Widget::configure (
        $self,
        -width  => $horz ? $length : $width,
        -height => $horz ? $width  : $length
    );
    return;
}

sub _layoutRequest ( $self, $why = 0 ) {
    $self->{layout_pending} = ( $self->{layout_pending} // 0 ) | ( $why // 0 );
    unless ( $self->{_layout_after} ) {
        $self->{_layout_after} = $self->afterIdle (
            sub {
                delete $self->{_layout_after};
                $self->_arrange if $self->Exists;
                return;
            }
        );
    }
    return;
}

sub _arrange ($self) {
    my $why = delete $self->{layout_pending} // 0;
    delete $self->{_layout_after};
    $self->_apply_geometry if $why & 4;
    $self->_draw;
    return $self;
}

sub ConfigChanged ( $self, $args = undef, $changed = undef ) {
    $changed //= $args if !defined($changed) && ref($args) eq 'HASH';
    $changed //= {};
    my $why = 0;
    for my $key (qw(-from -to -blocks -padx -pady -gap -colors -resolution -troughcolor)) {
        if ( exists $changed->{$key} ) {
            $why |= 1;
            last;
        }
    }
    for my $key (qw(-borderwidth -length -width -highlightthickness -anchor)) {
        if ( exists $changed->{$key} ) {
            $why |= 4;
            last;
        }
    }
    $self->_layoutRequest ($why) if $why;
    return '';
}

sub Destroyed ($self) {
    if ( $self->{_variable} ) {
        $self->{_variable}->RemoveTrace ( 'w', $self->{_trace} ) if $self->{_trace};
        $self->{_variable}->Release;
        delete $self->{_variable};
        delete $self->{_trace};
    }
    if ( my $after = delete $self->{_layout_after} ) {
        eval { Tk86::afterCancel ($after) };
    }
    return [];
}

sub value ( $self, $value = undef ) {
    my $old = $self->_current_value;
    if ( defined($value) ) {
        $self->{_value} = $value;
        $self->{_variable}->Set ($value) if $self->{_variable};
        $self->_draw;
    }
    return $old;
}

sub anchor ( $self, $new = undef ) {
    my $old = $self->{_anchor};
    if ( defined($new) ) {
        Carp::croak (qq{bad anchor position "$new": must be n, s, w or e})
            unless $new =~ /\A[news]\z/;
        $self->configure ( -anchor => $new );
    }
    return $old;
}

sub variable ( $self, $ref = undef ) {
    my $old_variable = $self->{_variable};
    my $old          = $old_variable ? $old_variable->Get : undef;
    if ( defined($ref) ) {
        $self->configure ( -variable => $ref );
        ${$ref} = $old if ref($ref) eq 'SCALAR';
        $self->_layoutRequest (2);
    }
    return $old;
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args             = @args;
        my $needs_geometry   = 0;
        my $needs_draw       = 0;
        my $needs_regeometry = 0;
        if ( exists $args{-length} ) {
            $self->{_length} = delete $args{-length};
            $needs_geometry = 1;
        }
        if ( exists $args{-width} ) {
            $self->{_width} = delete $args{-width};
            $needs_geometry = 1;
        }
        for my $key (
            qw(-from -to -blocks -gap -colors -padx -pady -resolution -troughcolor -foreground))
        {
            if ( exists $args{$key} ) {
                my $slot = $key;
                $slot =~ s/\A-//;
                $self->{"_$slot"} = delete $args{$key};
                $needs_draw = 1;
            }
        }
        if ( exists $args{-anchor} ) {
            $self->{_anchor} = delete $args{-anchor};
            $needs_geometry  = 1;
            $needs_draw      = 1;
        }
        if ( exists $args{-fg} ) {
            $self->{_foreground} = delete $args{-fg};
            $needs_draw = 1;
        }
        if ( exists $args{-value} ) {
            $self->value ( delete $args{-value} );
            $needs_draw = 1;
        }
        if ( exists $args{-variable} ) {
            my $ref = delete $args{-variable};
            if ( $self->{_variable} ) {
                $self->{_variable}->RemoveTrace ( 'w', $self->{_trace} ) if $self->{_trace};
                $self->{_variable}->Release;
            }
            $self->{_variable} = Tk86::variable ($ref);
            $self->{_trace}    = sub { $self->_trace_draw (@_) };
            $self->{_variable}->AddTrace ( 'w', $self->{_trace} );
            $needs_draw = 1;
        }
        if (   exists $args{-highlightthickness}
            || exists $args{-borderwidth}
            || exists $args{-bd} )
        {
            $needs_regeometry = 1;
        }
        $self->_apply_geometry if $needs_geometry;
        $self->_draw           if $needs_geometry || $needs_draw;
        return $self           if !%args;
        my $result = Tk86::Widget::configure ( $self, %args );
        if ($needs_regeometry) {
            $self->_apply_geometry;
            $self->_draw;
        }
        return $result;
    }
    return Tk86::Widget::configure ( $self, @args );
}

sub destroy ($self) {
    $self->Destroyed;
    return $self->SUPER::destroy;
}

sub cget ( $self, $option ) {
    return $self->_current_value   if $option eq '-value';
    return $self->{_from}          if $option eq '-from';
    return $self->{_to}            if $option eq '-to';
    return $self->{_blocks}        if $option eq '-blocks';
    return $self->{_gap}           if $option eq '-gap';
    return $self->{_colors}        if $option eq '-colors';
    return $self->{_length}        if $option eq '-length';
    return $self->{_width}         if $option eq '-width';
    return $self->{_anchor}        if $option eq '-anchor';
    return $self->{_resolution}    if $option eq '-resolution';
    return $self->{_padx}          if $option eq '-padx';
    return $self->{_pady}          if $option eq '-pady';
    return $self->{_troughcolor}   if $option eq '-troughcolor';
    return $self->{_foreground}    if $option eq '-foreground' || $option eq '-fg';
    return $self->{_variable}->Ref if $option eq '-variable' && $self->{_variable};
    return Tk86::Widget::cget ( $self, $option );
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

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -width -length -from -to -blocks -padx -pady -gap -colors -relief -value -variable -anchor -resolution -highlightthickness -troughcolor -bd -borderwidth -foreground -fg )
);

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
