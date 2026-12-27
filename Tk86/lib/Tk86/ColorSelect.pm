package Tk86::ColorSelect;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Frame';
use Tk86 ();

my %META = (
    '-color'        => [ 'background',  'Background', '#d9d9d9' ],
    '-initialcolor' => [ 'background',  'Background', '#d9d9d9' ],
    '-color_space'  => [ 'color_space', 'ColorSpace', 'hsb' ],
    '-palette'      => [ 'palette',     'Palette',    undef ],
    '-selectmode'   => [ 'selectmode',  'Selectmode', undef ],
);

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

sub new ( $class, $parent, %args ) {
    my $color   = delete $args{-color}       // delete $args{-initialcolor};
    my $space   = delete $args{-color_space} // 'hsb';
    my $palette = delete $args{-palette};
    my $foreground;
    my $has_foreground = 0;
    if ( exists $args{-foreground} ) {
        $foreground     = delete $args{-foreground};
        $has_foreground = 1;
    }
    if ( exists $args{-fg} ) {
        $foreground     = delete $args{-fg};
        $has_foreground = 1;
    }
    my $self = $class->_create ( $parent, 'frame', 'colorselect', %args );
    if ($has_foreground) {
        $self->_exposed_option_set ( -foreground => $foreground );
    }
    $self->{_color}       = defined($color) ? $color : $self->cget ('-background');
    $self->{_entry}       = $self->{_color};
    $self->{_color_space} = $space;
    $self->{_labels}      = [qw(zero one two)];

    my $left  = $self->Frame;
    my $names = $self->Listbox (
        -width           => 20,
        -height          => 12,
        -relief          => 'sunken',
        -borderwidth     => 2,
        -exportselection => 0
    );
    my $scroll = $self->Scrollbar (
        -orient      => 'vertical',
        -command     => [ 'yview', $names ],
        -relief      => 'sunken',
        -borderwidth => 2
    );
    $names->configure ( -yscrollcommand => [ 'set', $scroll ] );
    $names->pack  ( -side => 'left' );
    $scroll->pack ( -side => 'right', -fill => 'y' );
    $left->pack   ( -side => 'left',  -padx => '0.25c', -pady => '0.25c' );
    $self->{_names} = $names;

    my $palette_bar = $left->Frame;
    $palette_bar->pack ( -side => 'bottom', -fill => 'x' );
    my $add_button = $palette_bar->Button (
        -text    => 'Add',
        -command => sub { return $self->add_color },
    );
    my $delete_button = $palette_bar->Button (
        -text    => 'Delete',
        -command => sub { return $self->_delete_selected_color },
    );
    $add_button->pack    ( -side => 'left',  -expand => 1, -fill => 'x' );
    $delete_button->pack ( -side => 'right', -expand => 1, -fill => 'x' );
    $self->{_palette_add}    = $add_button;
    $self->{_palette_delete} = $delete_button;

    my $middle = $self->Frame;
    $middle->pack ( -side => 'left', -expand => 1, -fill => 'y' );
    my $spaces = $self->Optionmenu (
        -variable => \$self->{_color_space},
        -command  => sub { return $self->color_space (shift) },
        -options  => [
            [ 'HSB color space' => 'hsb' ],
            [ 'RGB color space' => 'rgb' ],
            [ 'CMY color space' => 'cmy' ],
        ]
    );
    $spaces->pack ( -side => 'top', -fill => 'x' );
    $self->{_scale_labels} = [];
    $self->{_scales}       = [];

    for my $i ( 0 .. 2 ) {
        my $row = $self->Frame;
        $row->pack ( -side => 'top', -expand => 1, -fill => 'x' );
        my $label = $self->Label ( -textvariable => \$self->{_labels}[$i] );
        my $scale = $self->Scale (
            -from    => 0,
            -to      => 1000,
            -length  => '6c',
            -orient  => 'horizontal',
            -command => sub { return $self->scale_changed ( $i, @_ ) }
        );
        $label->pack ( -side => 'top', -anchor => 'w' );
        $scale->pack ( -side => 'top', -anchor => 'w' );
        push @{ $self->{_scale_labels} }, $label;
        push @{ $self->{_scales} },       $scale;
    }
    my $nameRow = $self->Frame;
    $nameRow->pack ( -side => 'top', -fill => 'x' );
    $self->Label ( -text => 'Name:' )->pack ( -side => 'left' );
    my $entry = $self->Entry (
        -relief       => 'sunken',
        -borderwidth  => 2,
        -textvariable => \$self->{_entry},
        -width        => 12
    );
    $entry->pack ( -side => 'right', -expand => 1, -fill => 'x' );
    $entry->bind ( '<Return>', sub { return $self->color ( $self->{_entry} ) } );
    $self->{_entry_widget} = $entry;

    my $right = $self->Frame;
    $right->pack ( -side => 'right', -padx => '0.25c', -pady => '0.25c' );
    my $swatch     = $self->Canvas       ( -width => '2.5c', -height => '4c' );
    my $swatchItem = $swatch->createOval ( '0.3c', '0.3c', '2.2c', '3.7c' );
    $swatch->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $value = $self->Label ( -textvariable => \$self->{_color}, -width => 13 );
    $value->pack ( -side => 'bottom', -pady => '0.25c' );
    $self->{_swatch}      = $swatch;
    $self->{_swatch_item} = $swatchItem;

    $names->bind ( '<ButtonRelease-1>', sub { return $self->_palette_selected } );
    $names->bind ( '<<ListboxSelect>>', sub { return $self->_palette_selected } );
    $names->bind ( '<Delete>',          sub { return $self->_delete_selected_color } );
    $names->bind ( '<KP_Delete>',       sub { return $self->_delete_selected_color } );
    $self->color_space ($space);
    $self->_load_names;
    if ( defined($palette) ) {
        $self->set_palette ( ref($palette) eq 'ARRAY' ? @{$palette} : $palette );
    }
    $self->color                    ( $self->{_color} );
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub _rgbTxtPath {
    return (
        '/usr/local/lib/X11/rgb.txt',   '/usr/lib/X11/rgb.txt',
        '/usr/X11R6/lib/X11/rgb.txt',   '/usr/local/X11R5/lib/X11/rgb.txt',
        '/X11/R5/lib/X11/rgb.txt',      '/X11/R4/lib/rgb/rgb.txt',
        '/usr/openwin/lib/X11/rgb.txt', '/usr/share/X11/rgb.txt',
        '/usr/X11/share/X11/rgb.txt',   '/usr/X11R6/share/X11/rgb.txt',
        '/etc/X11R6/rgb.txt',           '/etc/X11/rgb.txt',
    );
}

sub _load_names ($self) {
    my @paths = qw(
        /usr/share/X11/rgb.txt /usr/lib/X11/rgb.txt /usr/local/lib/X11/rgb.txt
        /etc/X11/rgb.txt
    );
    for my $path (@paths) {
        next unless open( my $fh, '<', $path );
        my @names;
        while ( my $line = <$fh> ) {
            next if $line =~ /^\s*!/;
            my @fields = split ' ', $line;
            next if @fields < 4;
            my $name = join ' ', @fields[ 3 .. $#fields ];
            my $ok   = eval { $self->rgb ($name); 1 };
            push @names, $name if $ok;
        }
        close($fh);
        $self->{_palette}                     = [@names];
        $self->{_palette_index}               = {};
        $self->{_palette_index}{ $names[$_] } = $_ for 0 .. $#names;
        $self->{_names}->insert ( 'end', @names ) if @names;
        last;
    }
    unless ( @{ $self->{_palette} // [] } ) {
        my @fallback = qw(
            black white red green blue yellow cyan magenta gray grey
            orange purple brown pink gold navy maroon olive teal silver
            darkred darkgreen darkblue lightblue lightgreen lightyellow
        );
        $self->{_palette}                        = [@fallback];
        $self->{_palette_index}                  = {};
        $self->{_palette_index}{ $fallback[$_] } = $_ for 0 .. $#fallback;
        $self->{_names}->insert ( 'end', @fallback );
    }
    return;
}

sub _palette_selected ( $self, $index = undef ) {
    my $names = $self->{_names} or return;
    unless ( defined($index) ) {
        my @selected = $names->curselection;
        $index = $selected[0];
    }
    return unless defined($index);
    my ($name) = $names->get ($index);
    return unless defined($name) && length($name);
    $self->color ($name);
    return $name;
}

sub _sync_palette_selection ( $self, $color ) {
    my $names = $self->{_names} or return;
    my $index = $self->{_palette_index}{$color};
    $names->selectionClear ( 0, 'end' );
    return unless defined($index);
    $names->selectionSet ($index);
    $names->see          ($index);
    $names->activate     ($index);
    return;
}

sub rgb ( $self, $name ) {
    return Tk86::splitList ( Tk86::invoke ( 'winfo', 'rgb', $self->{_path}, $name ) );
}

sub Hex ( $self, @rgb ) {
    @rgb = $self->rgb ( $rgb[0] ) if @rgb == 1;
    return sprintf '#%04x%04x%04x', @rgb;
}

sub hsvToRgb ( $self, $hue, $sat, $value ) {
    my $v = int( 65535 * $value );
    return ( $v, $v, $v ) if $sat == 0;
    $hue *= 6;
    $hue = 0 if $hue >= 6;
    my $i = int($hue);
    my $f = $hue - $i;
    my $p = int( 65535 * $value * ( 1 - $sat ) );
    my $q = int( 65535 * $value * ( 1 - $sat * $f ) );
    my $t = int( 65535 * $value * ( 1 - $sat * ( 1 - $f ) ) );
    return ( $v, $t, $p ) if $i == 0;
    return ( $q, $v, $p ) if $i == 1;
    return ( $p, $v, $t ) if $i == 2;
    return ( $p, $q, $v ) if $i == 3;
    return ( $t, $p, $v ) if $i == 4;
    return ( $v, $p, $q );
}

sub rgbToHsv ( $self, $red, $green, $blue ) {
    my ( $r, $g, $b ) = map { $_ / 65535 } ( $red, $green, $blue );
    my $max = $r > $g ? $r : $g;
    $max = $b if $b > $max;
    my $min = $r < $g ? $r : $g;
    $min = $b if $b < $min;
    my $delta = $max - $min;
    return ( 0, 0, $max ) if $delta == 0;
    my $hue;

    if ( $max == $r ) {
        $hue = ( $g - $b ) / $delta;
    }
    elsif ( $max == $g ) {
        $hue = 2 + ( $b - $r ) / $delta;
    }
    else {
        $hue = 4 + ( $r - $g ) / $delta;
    }
    $hue /= 6;
    $hue++ if $hue < 0;
    return ( $hue, $delta / $max, $max );
}

sub palette ($self) {
    return wantarray ? @{ $self->{_palette} // [] } : [ @{ $self->{_palette} // [] } ];
}

sub _rebuild_palette_index ($self) {
    my @palette = @{ $self->{_palette} // [] };
    $self->{_palette_index} = {};
    $self->{_palette_index}{ $palette[$_] } = $_ for 0 .. $#palette;
    return;
}

sub set_palette ( $self, @names ) {
    @names = @{ $names[0] } if @names == 1 && ref( $names[0] ) eq 'ARRAY';
    my @palette;
    my %seen;
    for my $name (@names) {
        next unless defined($name) && length($name);
        next if $seen{$name}++;
        next unless eval { $self->rgb ($name); 1 };
        push @palette, $name;
    }
    $self->{_palette} = \@palette;
    $self->_rebuild_palette_index;
    $self->{_names}->delete ( 0, 'end' );
    $self->{_names}->insert ( 'end', @palette ) if @palette;
    return $self;
}

sub add_color ( $self, $name = undef ) {
    $name //= $self->{_entry};
    return unless defined($name) && length($name);
    if ( exists $self->{_palette_index}{$name} ) {
        my $index = $self->{_palette_index}{$name};
        $self->{_names}->selectionClear ( 0, 'end' );
        $self->{_names}->selectionSet   ($index);
        $self->{_names}->see            ($index);
        return;
    }
    return unless eval { $self->rgb ($name); 1 };
    push @{ $self->{_palette} }, $name;
    my $index = $#{ $self->{_palette} };
    $self->{_palette_index}{$name} = $index;
    $self->{_names}->insert ( 'end', $name );
    $self->{_names}->see    ($index);
    return $index;
}

sub delete_color ( $self, $name = undef ) {
    return unless defined($name) && exists $self->{_palette_index}{$name};
    my $index   = delete $self->{_palette_index}{$name};
    my @palette = grep { $_ ne $name } @{ $self->{_palette} // [] };
    $self->{_palette} = \@palette;
    $self->_rebuild_palette_index;
    $self->{_names}->delete ($index);
    return 1;
}

sub _delete_selected_color ($self) {
    my ($index) = $self->{_names}->curselection;
    return unless defined($index);
    my ($name) = $self->{_names}->get ($index);
    return $self->delete_color ($name);
}

sub names ($self) {
    return $self->palette;
}

sub hex ( $self, @rgb ) {
    return $self->Hex (@rgb);
}

sub color_space ( $self, $space = undef ) {
    if ( defined($space) ) {
        $space = 'hsb' unless $space =~ /^(?:hsb|rgb|cmy)$/;
        $self->{_color_space} = $space;
        my %labels = (
            hsb => [qw(Hue Saturation Brightness)],
            rgb => [qw(Red Green Blue)],
            cmy => [qw(Cyan Magenta Yellow)],
        );
        $self->{_labels} = [ @{ $labels{$space} } ];
        $self->set_scales;
    }
    return $self->{_color_space};
}

sub set_scales ($self) {
    return unless defined $self->{_color};
    return unless ref( $self->{_scales} ) eq 'ARRAY' && @{ $self->{_scales} } == 3;
    my @rgb = $self->rgb ( $self->{_color} );
    my @values;
    if ( $self->{_color_space} eq 'hsb' ) {
        @values = $self->rgbToHsv (@rgb);
    }
    elsif ( $self->{_color_space} eq 'cmy' ) {
        @values = map { 1 - $_ / 65535 } @rgb;
    }
    else {
        @values = map { $_ / 65535 } @rgb;
    }
    for my $i ( 0 .. 2 ) {
        $self->{_scales}[$i]->set ( int( $values[$i] * 1000 + 0.5 ) );
    }
    return;
}

sub scale_changed ( $self, $index = undef, $value = undef ) {
    return '' unless defined $self->{_color};
    my @rgb    = $self->rgb ( $self->{_color} );
    my @values = map { $self->{_scales}[$_]->get / 1000 } 0 .. 2;
    if ( $self->{_color_space} eq 'hsb' ) {
        @rgb = $self->hsvToRgb (@values);
    }
    elsif ( $self->{_color_space} eq 'cmy' ) {
        @rgb = map { int( ( 1 - $_ ) * 65535 ) } @values;
    }
    else {
        @rgb = map { int( $_ * 65535 ) } @values;
    }
    $self->{_color} = $self->Hex (@rgb);
    $self->{_entry} = $self->{_color};
    $self->{_swatch}->itemConfigure ( $self->{_swatch_item}, -fill => $self->{_color} );
    $self->_sync_palette_selection ( $self->{_color} );
    return '';
}

sub color ( $self, $name = undef ) {
    if ( defined($name) && length($name) ) {
        if ( $name eq 'cancel' ) {
            $self->{_color} = undef;
            $self->{_entry} = '';
            return;
        }
        my $ok = eval { $self->rgb ($name); 1 };
        croak ("invalid Tk86 color: $name") unless $ok;
        $self->{_color} = $name;
        $self->{_entry} = $name;
        $self->{_swatch}->itemConfigure (
            $self->{_swatch_item},
            -fill    => $name,
            -outline => $name
        );
        $self->_sync_palette_selection ($name);
        $self->set_scales;
    }
    return $self->{_color};
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure (@args) if !@args || @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args    = @args;
    my @colors  = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    my $palette = delete $args{-palette};
    $self->color       ( $args{-color} )        if exists $args{-color};
    $self->color       ( $args{-initialcolor} ) if exists $args{-initialcolor};
    $self->color_space ( $args{-color_space} )  if exists $args{-color_space};

    if ( defined($palette) ) {
        $self->set_palette ( ref($palette) eq 'ARRAY' ? @{$palette} : $palette );
    }
    delete @args{qw(-color -initialcolor -color_space)};
    my $result = $self->SUPER::configure (%args);
    $self->_propagate_color_options (@colors) if @colors;
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    return $self->color       if $option eq '-color' || $option eq '-initialcolor';
    return $self->color_space if $option eq '-color_space';
    if ( $option eq '-palette' ) {
        my @palette = $self->palette;
        return \@palette;
    }
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -color -color_space -initialcolor -palette -selectmode ) );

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
        return $self->$tk86_original_cget ($option);
    };
}

1;
