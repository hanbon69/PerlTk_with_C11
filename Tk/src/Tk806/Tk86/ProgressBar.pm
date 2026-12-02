package Tk::Tk86::ProgressBar;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Canvas';
use Tk::Tk86 ();

my @CUSTOM = qw(
    -from -to -blocks -gap -colors -length -padx -pady -anchor
    -resolution -value -variable -troughcolor -foreground
);

sub new ( $class, $parent, %args ) {
    $args{-borderwidth} = delete $args{-bd} if exists $args{-bd};
    my %custom;
    for my $key (@CUSTOM) {
        $custom{$key} = delete $args{$key} if exists $args{$key};
    }
    $custom{-foreground} = delete $args{-fg}    if exists $args{-fg};
    $custom{-width}      = delete $args{-width} if exists $args{-width};
    my $thickness  = $custom{-width}  // 20;
    my $length     = $custom{-length} // 100;
    my $anchor     = $custom{-anchor} // 'w';
    my $horizontal = $anchor =~ /[ew]/;
    my $self       = $class->_create (
        $parent, 'canvas', 'progressBar',
        -width  => $horizontal ? $length    : $thickness,
        -height => $horizontal ? $thickness : $length,
        %args
    );
    $self->{_from}        = $custom{-from}   // 0;
    $self->{_to}          = $custom{-to}     // 100;
    $self->{_blocks}      = $custom{-blocks} // 10;
    $self->{_gap}         = $custom{-gap}    // 1;
    $self->{_colors}      = $custom{-colors};
    $self->{_length}      = $length;
    $self->{_width}       = $thickness;
    $self->{_padx}        = $custom{-padx} // 0;
    $self->{_pady}        = $custom{-pady} // 0;
    $self->{_anchor}      = $anchor;
    $self->{_resolution}  = $custom{-resolution}  // 1;
    $self->{_troughcolor} = $custom{-troughcolor} // '#bdbdbd';
    $self->{_foreground}  = $custom{-foreground}  // 'blue';
    $self->{_value}       = $custom{-value}       // $self->{_from};

    if ( $custom{-variable} ) {
        $self->{_variable} = Tk::Tk86::variable ( $custom{-variable} );
        $self->{_value}    = $self->{_variable}->Get if !exists $custom{-value};
    }
    $self->value ( $self->{_value} ) if exists $custom{-value};
    $self->_draw;
    $self->bind ( '<Configure>', sub { $self->_draw } );
    return $self;
}

sub _current_value ($self) {
    if ( $self->{_variable} ) {
        my $value = $self->{_variable}->Get;
        return defined($value) ? $value : $self->{_from};
    }
    return $self->{_value};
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
    my $length = $self->{_length};
    my $thick  = $self->{_width};
    my $anchor = $self->{_anchor};
    my $horz   = $anchor =~ /[ew]/;
    my $x     = $self->{_padx} + $self->cget ('-borderwidth') + $self->cget ('-highlightthickness');
    my $y     = $self->{_pady} + $self->cget ('-borderwidth') + $self->cget ('-highlightthickness');
    my $value = $self->_current_value;
    my $range = $self->{_to} - $self->{_from};
    my $ratio = $range == 0 ? 0 : ( $value - $self->{_from} ) / $range;
    $ratio = 0 if $ratio < 0;
    $ratio = 1 if $ratio > 1;
    my $color = $self->_color_for ($value);

    $self->delete ('all');
    if ($horz) {
        $self->createRectangle (
            0, 0, $length + 2 * $x, $thick + 2 * $y,
            -fill    => $self->{_troughcolor},
            -width   => 0,
            -outline => undef
        );
        my $fillLength = $length * $ratio;
        my $x0         = $anchor eq 'e' ? $x + $length - $fillLength : $x;
        my $x1         = $anchor eq 'e' ? $x + $length               : $x + $fillLength;
        $self->createRectangle (
            $x0, $y, $x1, $y + $thick,
            -fill    => $color,
            -width   => 0,
            -outline => undef
        ) if $fillLength > 0;
    }
    else {
        $self->createRectangle (
            0, 0, $thick + 2 * $x, $length + 2 * $y,
            -fill    => $self->{_troughcolor},
            -width   => 0,
            -outline => undef
        );
        my $fillLength = $length * $ratio;
        my $y0         = $anchor eq 's' ? $y + $length - $fillLength : $y;
        my $y1         = $anchor eq 's' ? $y + $length               : $y + $fillLength;
        $self->createRectangle (
            $x, $y0, $x + $thick, $y1,
            -fill    => $color,
            -width   => 0,
            -outline => undef
        ) if $fillLength > 0;
    }
    return;
}

sub _apply_geometry ($self) {
    my $horz = $self->{_anchor} =~ /[ew]/;
    Tk::Tk86::Widget::configure (
        $self,
        -width  => $horz ? $self->{_length} : $self->{_width},
        -height => $horz ? $self->{_width}  : $self->{_length}
    );
    return;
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

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args           = @args;
        my $needs_geometry = 0;
        my $needs_draw     = 0;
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
            $self->{_variable}->Release if $self->{_variable};
            $self->{_variable} = Tk::Tk86::variable ($ref);
            $needs_draw = 1;
        }
        $self->_apply_geometry if $needs_geometry;
        return $self           if !%args && ( $needs_geometry || $needs_draw );
        my $result = Tk::Tk86::Widget::configure ( $self, %args );
        $self->_draw if $needs_draw;
        return $result;
    }
    return Tk::Tk86::Widget::configure ( $self, @args );
}

sub destroy ($self) {
    if ( $self->{_variable} ) {
        $self->{_variable}->Release;
        delete $self->{_variable};
    }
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
    return $self->{_variable}->Ref if $option eq '-variable' && $self->{_variable};
    return Tk::Tk86::Widget::cget ( $self, $option );
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -width -length -from -to -blocks -padx -pady -gap -colors -relief -value -variable -anchor -resolution -highlightthickness -troughcolor -bd -borderwidth -fg )
);

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk::Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return $row;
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
        return $self;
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
        return $self->$tk86_original_cget ($option);
    };
}

1;
