package Tk::Tk86::TixGrid;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Canvas    ();
use Tk::Tk86::Scrollbar ();

my %PASSIVE = map { $_ => 1 } qw(
    -bordercolor -browsecmd -command -editdonecmd -editnotifycmd
    -format -gridded -selectmode -selectunit -state -anchor -width -height
);

sub new ( $class, $parent, %args ) {
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~ /\A-(?:background|borderwidth|relief|width|height|takefocus)\z/;
    }
    my $self   = $class->_create ( $parent, 'frame', 'tixGrid', %frame_args );
    my $canvas = Tk::Tk86::Canvas->new    ( $self, -width  => 400, -height => 200 );
    my $xsb    = Tk::Tk86::Scrollbar->new ( $self, -orient => 'horizontal' );
    my $ysb    = Tk::Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    $canvas->pack      ( -side => 'top',    -expand => 1, -fill => 'both' );
    $ysb->pack         ( -side => 'right',  -fill   => 'y' );
    $xsb->pack         ( -side => 'bottom', -fill   => 'x' );
    $canvas->configure ( -xscrollcommand => [ 'set',   $xsb ] );
    $canvas->configure ( -yscrollcommand => [ 'set',   $ysb ] );
    $xsb->configure    ( -command        => [ 'xview', $canvas ] );
    $ysb->configure    ( -command        => [ 'yview', $canvas ] );
    $self->Advertise   ( canvas => $canvas );
    $self->Advertise   ( hsb    => $xsb );
    $self->Advertise   ( vsb    => $ysb );
    $self->{_grid_canvas} = $canvas;
    $self->{_format}      = {};
    $self->{_cells}       = {};
    $self->{_selection}   = {};
    $self->{_anchor}      = undef;
    $self->{_options}     = {
        -selectunit  => 'cell',
        -selectmode  => 'single',
        -state       => 'normal',
        -gridded     => 1,
        -bordercolor => 'black',
        -format      => undef,
    };
    $self->{_options}{$_} = $args{$_} for keys %args;
    $self->_draw;
    return $self;
}

sub _key ( $x, $y ) {
    return $x . ',' . $y;
}

sub _cell ( $self, $x, $y ) {
    return $self->{_cells}{ _key ( $x, $y ) };
}

sub _unit_key ( $self, $x, $y ) {
    my $unit = $self->{_options}{-selectunit} // 'cell';
    return $x if $unit eq 'column';
    return $y if $unit eq 'row';
    return _key ( $x, $y );
}

sub _check_coordinate ( $name, $value ) {
    Carp::croak ("TixGrid $name must be a non-negative integer")
        unless defined($value) && !ref($value) && $value =~ /\A\d+\z/;
    return 0 + $value;
}

sub set ( $self, $x, $y, @args ) {
    $x = _check_coordinate ( 'x coordinate', $x );
    $y = _check_coordinate ( 'y coordinate', $y );
    Carp::croak ('TixGrid set requires option pairs') if @args % 2;
    my %args = @args;
    $self->{_cells}{ _key ( $x, $y ) } = {
        x => $x,
        y => $y,
        %args,
    };
    $self->_draw;
    return;
}

sub unset ( $self, $x, $y, @args ) {
    delete $self->{_cells}{ _key ( $x, $y ) };
    $self->_draw;
    return;
}

sub get ( $self, $x, $y, $option = '-text' ) {
    my $cell = $self->_cell ( $x, $y ) or return;
    return $cell->{$option};
}

sub entrycget ( $self, $x, $y, $option ) {
    return $self->get ( $x, $y, $option );
}

sub entryconfigure ( $self, $x, $y, @args ) {
    Carp::croak ('TixGrid entryconfigure requires option pairs') if @args % 2;
    my $cell = $self->_cell ( $x, $y ) or return $self;
    my %args = @args;
    @{$cell}{ keys %args } = values %args;
    $self->_draw;
    return $self;
}

sub delete ( $self, $what, @values ) {
    if ( $what eq 'all' ) {
        $self->{_cells} = {};
    }
    elsif ( $what eq 'column' ) {
        for my $x (@values) {
            delete $self->{_cells}{$_}
                for grep { ( split /,/, $_ )[0] == $x } keys %{ $self->{_cells} };
        }
    }
    elsif ( $what eq 'row' ) {
        for my $y (@values) {
            delete $self->{_cells}{$_}
                for grep { ( split /,/, $_ )[1] == $y } keys %{ $self->{_cells} };
        }
    }
    $self->_draw;
    return;
}

sub size ( $self, $what ) {
    my $axis =
          $what eq 'column' ? 0
        : $what eq 'row'    ? 1
        :                     Carp::croak ("unknown TixGrid size unit: $what");
    my $max = -1;
    for my $key ( keys %{ $self->{_cells} } ) {
        my @parts = split /,/, $key;
        $max = $parts[$axis] if $parts[$axis] > $max;
    }
    return $max + 1;
}

sub format ( $self, $what, @args ) {
    if (@args) {
        Carp::croak ('TixGrid format requires option pairs') if @args % 2;
        my %args = @args;
        $self->{_format}{$what} = \%args;
    }
    return $self->{_format}{$what} // {};
}

sub index ( $self, $x, $y ) {
    return $self->{_cells}{ _key ( $x, $y ) } ? 0 : '';
}

sub grid ($self) {
    return $self;
}

sub nearest ( $self, $x, $y ) {
    my $gx    = int( $x / 80 );
    my $gy    = int( $y / 20 );
    my $max_x = $self->size ('column') - 1;
    my $max_y = $self->size ('row') - 1;
    return if $max_x < 0 || $max_y < 0;
    return if $gx < 0 || $gy < 0 || $gx > $max_x || $gy > $max_y;
    return ( $gx, $gy );
}

sub anchor ( $self, $operation = 'get', @args ) {
    if ( $operation eq 'set' && @args >= 2 ) {
        $self->{_anchor} = [ $args[0], $args[1] ];
    }
    elsif ( $operation eq 'clear' ) {
        $self->{_anchor} = undef;
    }
    return unless $self->{_anchor};
    return @{ $self->{_anchor} };
}

sub _range_keys ( $self, $x1, $y1, $x2, $y2 ) {
    my $unit = $self->{_options}{-selectunit} // 'cell';
    if ( $unit eq 'column' ) {
        ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
        return map { $_ } $x1 .. $x2;
    }
    if ( $unit eq 'row' ) {
        ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
        return map { $_ } $y1 .. $y2;
    }
    my @keys;
    ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
    ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
    for my $x ( $x1 .. $x2 ) {
        for my $y ( $y1 .. $y2 ) {
            push @keys, _key ( $x, $y );
        }
    }
    return @keys;
}

sub _selection_add ( $self, @keys ) {
    for my $key (@keys) {
        if ( ( $self->{_options}{-selectmode} // 'single' ) eq 'single' ) {
            $self->{_selection} = {};
        }
        $self->{_selection}{$key} = 1;
    }
    return;
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_selection} = {};
    }
    elsif ( $operation eq 'set' || $operation eq 'adjust' ) {
        my ( $x1, $y1, $x2, $y2 ) = @args;
        Carp::croak ('TixGrid selection set requires x and y') unless @args >= 2;
        $x2 = $x1 unless defined($x2);
        $y2 = $y1 unless defined($y2);
        $self->_selection_add ( $self->_range_keys ( $x1, $y1, $x2, $y2 ) );
    }
    elsif ( $operation eq 'includes' ) {
        my ( $x1, $y1, $x2, $y2 ) = @args;
        return 0 unless @args >= 2;
        $x2 = $x1 unless defined($x2);
        $y2 = $y1 unless defined($y2);
        my $unit = $self->{_options}{-selectunit} // 'cell';
        if ( $unit eq 'column' ) {
            ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
            for my $x ( $x1 .. $x2 ) {
                return 1 if $self->{_selection}{$x};
            }
            return 0;
        }
        if ( $unit eq 'row' ) {
            ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
            for my $y ( $y1 .. $y2 ) {
                return 1 if $self->{_selection}{$y};
            }
            return 0;
        }
        for my $key ( $self->_range_keys ( $x1, $y1, $x2, $y2 ) ) {
            return 1 if $self->{_selection}{$key};
        }
        return 0;
    }
    elsif ( $operation eq 'get' ) {
        return map { split /,/ } sort keys %{ $self->{_selection} };
    }
    $self->_draw;
    return;
}

sub selectionSet ( $self, @args ) { return $self->selection ( 'set', @args ) }

sub selectionClear ( $self, @args ) {
    if (@args) {
        my $unit = $self->{_options}{-selectunit} // 'cell';
        if ( $unit eq 'column' ) {
            delete $self->{_selection}{ $args[0] };
        }
        elsif ( $unit eq 'row' ) {
            delete $self->{_selection}{ $args[1] };
        }
        else {
            delete $self->{_selection}{ _key ( $args[0], $args[1] ) };
        }
        $self->_draw;
        return;
    }
    return $self->selection ('clear');
}

sub selectionIncludes ( $self, @args ) { return $self->selection ( 'includes', @args ) }

sub see ( $self, $x, $y ) {
    my $canvas = $self->{_grid_canvas};
    $canvas->xview ( 'moveto', ( $x * 80 ) / ( ( $self->size ('column') || 1 ) * 80 ) );
    $canvas->yview ( 'moveto', ( $y * 20 ) / ( ( $self->size ('row')    || 1 ) * 20 ) );
    return;
}

sub move ( $self, $what, $from, $to ) {
    my $axis = $what eq 'column' ? 0 : 1;
    my %moved;
    for my $key ( keys %{ $self->{_cells} } ) {
        my @parts = split /,/, $key;
        my $cell  = delete $self->{_cells}{$key};
        if ( $parts[$axis] == $from ) {
            $parts[$axis] = $to;
        }
        elsif ( $from < $to && $parts[$axis] > $from && $parts[$axis] <= $to ) {
            $parts[$axis]--;
        }
        elsif ( $from > $to && $parts[$axis] >= $to && $parts[$axis] < $from ) {
            $parts[$axis]++;
        }
        $cell->{ $axis ? 'y' : 'x' } = $parts[$axis];
        $moved{ _key ( $parts[0], $parts[1] ) } = $cell;
    }
    $self->{_cells} = \%moved;
    $self->_draw;
    return;
}

sub sort ($self) { return $self }

sub dragsite ( $self, @args ) {
    $self->{_dragsite} = [@args] if @args;
    return @{ $self->{_dragsite} // [] };
}

sub dropsite ( $self, @args ) {
    $self->{_dropsite} = [@args] if @args;
    return @{ $self->{_dropsite} // [] };
}
sub bdtype ( $self, @args ) { $self->{_bdtype} = [@args]; return }

sub geometryinfo ( $self, @args ) {
    my $canvas = $self->{_grid_canvas};
    return ( $canvas->cget ('-width'), $canvas->cget ('-height') );
}

sub editSet ( $self, $x, $y ) {
    $self->{_edit_cell} = [ $x, $y ];
    return;
}

sub editApply ($self) {
    return if !$self->{_edit_cell};
    my ( $x, $y ) = @{ delete $self->{_edit_cell} };
    return ( $x, $y );
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $option = $args[0];
        if ( exists $self->{_options}{$option} ) {
            return [
                $option, $option, ucfirst( substr( $option, 1 ) ),
                undef,   $self->{_options}{$option}
            ];
        }
        return $self->SUPER::configure ($option);
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %grid;
    for my $name ( keys %args ) {
        if ( exists $self->{_options}{$name} ) {
            $grid{$name} = delete $args{$name};
        }
    }
    $self->{_options}{$_} = $grid{$_} for keys %grid;
    if ( exists $args{-width} ) {
        $self->{_grid_canvas}->configure ( -width => $args{-width} );
        delete $args{-width};
    }
    if ( exists $args{-height} ) {
        $self->{_grid_canvas}->configure ( -height => $args{-height} );
        delete $args{-height};
    }
    $self->SUPER::configure (%args) if %args;
    $self->_draw;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

sub _draw ($self) {
    my $canvas = $self->{_grid_canvas};
    $canvas->delete ('all');
    my $max_x = 0;
    my $max_y = 0;
    for my $key ( sort keys %{ $self->{_cells} } ) {
        my $cell = $self->{_cells}{$key};
        my $x    = $cell->{x} * 80;
        my $y    = $cell->{y} * 20;
        if ( defined( $cell->{-image} ) ) {
            $canvas->createImage ( $x + 2, $y + 2, -image => $cell->{-image}, -anchor => 'nw' );
        }
        else {
            my $text    = $cell->{-text} // '';
            my $fill    = $cell->{-background} // $cell->{-bg} // '';
            my @options = ( -text => $text, -anchor => 'nw' );
            push @options, ( -fill => $fill )          if defined($fill) && length($fill);
            push @options, ( -font => $cell->{-font} ) if defined( $cell->{-font} );
            $canvas->createText ( $x + 4, $y + 2, @options );
        }
        $max_x = $cell->{x} if $cell->{x} > $max_x;
        $max_y = $cell->{y} if $cell->{y} > $max_y;
    }
    if ( $self->{_options}{-gridded} ) {
        my $color = $self->{_format}{grid}{-color} // '#d0d0d0';
        for my $x ( 0 .. $max_x + 1 ) {
            $canvas->createLine (
                $x * 80, 0, $x * 80, ( $max_y + 1 ) * 20,
                -fill => $color,
                -tags => 'grid'
            );
        }
        for my $y ( 0 .. $max_y + 1 ) {
            $canvas->createLine (
                0, $y * 20, ( $max_x + 1 ) * 80, $y * 20,
                -fill => $color,
                -tags => 'grid'
            );
        }
        $canvas->lower ('grid');
    }
    $canvas->configure ( -scrollregion => [ 0, 0, ( $max_x + 1 ) * 80, ( $max_y + 1 ) * 20 ] );
    return;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -selectunit -selectmode -state -gridded -bordercolor -format -height -width ) );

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
