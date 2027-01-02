package Tk86::Compound;
use v5.44;
use utf8;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk86::Image';
use Tk86 ();

our $VERSION   = '4.004';
our $AVAILABLE = 1;
my $AUTO_NAME = 0;

my %OPTION_META = (
    '-background'     => [ 'background',  'Background',  '#d9d9d9' ],
    '-borderwidth'    => [ 'borderWidth', 'BorderWidth', 0 ],
    '-font'           => [ 'font',        'Font',        'Helvetica -12 bold' ],
    '-foreground'     => [ 'foreground',  'Foreground',  'Black' ],
    '-padx'           => [ undef,         undef,         0 ],
    '-pady'           => [ undef,         undef,         0 ],
    '-relief'         => [ undef,         undef,         'flat' ],
    '-showbackground' => [ undef,         undef,         0 ],
    '-window'         => [ undef,         undef,         undef ],
);

my %ALIASES = (
    '-bd' => '-borderwidth',
    '-bg' => '-background',
    '-fg' => '-foreground',
);

my @ROW_ORDER = qw(
    -background -bd -bg -borderwidth -fg -font -foreground
    -padx -pady -relief -showbackground -window
);

my %BOOLEAN = map { $_ => 1 } qw(0 1 false true no yes off on);

my %RELIEF  = map { $_ => 1 } qw(flat raised sunken groove ridge);
my %ANCHOR  = map { $_ => 1 } qw(n ne e se s sw w nw center);
my %JUSTIFY = map { $_ => 1 } qw(left center right);

my %BITMAP_INFO = (
    'error' => [
        17, 17,
        [
            240, 15, 0,  88,  21,  0,   172, 42, 0,  22,  80,  0,   43, 160,
            0,   85, 64, 1,   163, 192, 0,   69, 65, 1,   131, 194, 0,  5,
            69,  1,  3,  202, 0,   5,   116, 1,  10, 168, 0,   20,  88, 0,
            232, 47, 0,  80,  21,  0,   160, 10, 0
        ]
    ],
    'gray12' => [
        16, 16,
        [
            0, 0, 34, 34, 0, 0, 136, 136, 0, 0, 34, 34, 0, 0, 136, 136,
            0, 0, 34, 34, 0, 0, 136, 136, 0, 0, 34, 34, 0, 0, 136, 136
        ]
    ],
    'gray25' => [
        16, 16,
        [
            0, 0, 34, 34, 0, 0, 136, 136, 0, 0, 34, 34, 0, 0, 136, 136,
            0, 0, 34, 34, 0, 0, 136, 136, 0, 0, 34, 34, 0, 0, 136, 136
        ]
    ],
    'gray50' => [
        16, 16,
        [
            85, 85, 170, 170, 85, 85, 170, 170, 85, 85, 170, 170, 85, 85, 170, 170,
            85, 85, 170, 170, 85, 85, 170, 170, 85, 85, 170, 170, 85, 85, 170, 170
        ]
    ],
    'gray75' => [
        16, 16,
        [
            119, 119, 221, 221, 119, 119, 221, 221, 119, 119, 221, 221, 119, 119, 221, 221,
            119, 119, 221, 221, 119, 119, 221, 221, 119, 119, 221, 221, 119, 119, 221, 221
        ]
    ],
    'hourglass' => [
        19, 21,
        [
            255, 255, 7,   85,  85,  5,  162, 42,  3,   102, 21,  1,  162, 42,  3,  102,
            21,  1,   194, 10,  3,   70, 5,   1,   130, 10,  3,   6,  5,   1,   2,  3,
            3,   134, 5,   1,   194, 10, 3,   102, 21,  1,   162, 42, 3,   102, 21, 1,
            162, 42,  3,   102, 21,  1,  162, 42,  3,   255, 255, 7,  171, 170, 2
        ]
    ],
    'info' => [
        8, 21,
        [ 60, 42, 22, 42, 20, 0, 0, 63, 21, 46, 20, 44, 20, 44, 20, 44, 20, 44, 215, 171, 85 ]
    ],
    'questhead' => [
        20, 22,
        [
            248, 31,  0,   172, 42,  0,   86,  85,  0,   235, 175, 0,   245, 95,
            1,   251, 191, 0,   117, 93,  1,   251, 190, 2,   117, 93,  5,   171,
            190, 10,  85,  95,  7,   171, 175, 0,   214, 87,  1,   172, 171, 0,
            216, 87,  0,   176, 170, 0,   80,  85,  0,   176, 11,  0,   208, 23,
            0,   176, 11,  0,   88,  21,  0,   168, 42,  0
        ]
    ],
    'question' => [
        17, 27,
        [
            240, 15, 0,  88,  21,  0,   172, 42, 0,  86,  85,  0,   43,  168,
            0,   21, 80, 1,   11,  160, 0,   5,  96, 1,   11,  160, 0,   5,
            96,  1,  11, 176, 0,   0,   88,  1,  0,  175, 0,   128, 85,  0,
            192, 42, 0,  64,  21,  0,   192, 2,  0,  64,  1,   0,   192, 2,
            0,   64, 1,  0,   192, 2,   0,   0,  0,  0,   128, 1,   0,   192,
            2,   0,  64, 1,   0,   192, 2,   0,  0,  1,   0
        ]
    ],
    'tk' => [
        32, 32,
        [
            0,   0,   0,   0,  0,   0,   0,   0,  0,   0,   0,   0, 0,   0,   0,   0,
            0,   0,   0,   0,  0,   0,   0,   0,  0,   252, 3,   0, 128, 255, 7,   12,
            224, 255, 7,   14, 240, 255, 15,  15, 240, 7,   134, 7, 120, 0,   199, 3,
            120, 0,   227, 1,  192, 128, 225, 0,  0,   192, 241, 0, 0,   224, 120, 14,
            0,   96,  184, 15, 0,   112, 220, 15, 0,   56,  108, 7, 0,   56,  182, 3,
            0,   28,  254, 13, 0,   28,  254, 12, 0,   30,  254, 7, 0,   14,  230, 3,
            0,   14,  192, 0,  0,   0,   0,   0,  0,   0,   0,   0, 0,   0,   0,   0,
            0,   0,   0,   0,  0,   0,   0,   0,  0,   0,   0,   0, 0,   0,   0,   0
        ]
    ],
    'transparent' => [
        16, 16,
        [
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
        ]
    ],
    'warning' =>
        [ 6, 19, [ 12, 22, 43, 21, 43, 21, 43, 22, 10, 22, 10, 22, 10, 0, 0, 30, 10, 22, 10 ] ],
);

sub _image_type ($class) { return 'compound' }

sub _match_name ( $value, $allowed, $context ) {
    return $value if $allowed->{$value};
    my @matches = grep { index( $_, $value ) == 0 } keys %{$allowed};
    Carp::croak (qq{ambiguous $context "$value"}) if @matches > 1;
    Carp::croak (qq{unknown $context "$value"}) unless @matches;
    return $matches[0];
}

sub _boolean ( $value, $option ) {
    my $text = defined($value) ? lc("$value") : '';
    if ( $BOOLEAN{$text} ) {
        return ( $text eq '1' || $text eq 'true' || $text eq 'yes' || $text eq 'on' ) ? 1 : 0;
    }
    Carp::croak (qq{expected boolean value but got "$value" for $option});
}

sub _resolve_window ( $self, $value ) {
    my $target;
    if ( blessed ($value) && eval { $value->isa ('Tk86::Widget') } ) {
        $target = $value;
    }
    elsif ( defined($value) && !ref($value) && length("$value") ) {
        $target = $self->{_parent}->MainWindow->_find_widget ("$value");
    }
    Carp::croak ( qq{bad window path name "} . ( defined($value) ? $value : '' ) . '"' )
        unless $target && eval { $target->Exists };
    return $target;
}

sub _pixels ( $self, $value, $option ) {
    return 0 unless defined($value) && length("$value") && !ref($value);
    my $path =
          $self->{_window} && $self->{_window}->Exists
        ? $self->{_window}->PathName
        : $self->{_parent}->PathName;
    my $pixels = eval { Tk86::invoke ( 'winfo', 'pixels', $path, $value ) };
    Carp::croak (qq{invalid pixel value "$value" for $option}) if $@ || !defined($pixels);
    return int($pixels);
}

sub _validate_color ( $self, $value, $option ) {
    return $value unless defined($value) && length("$value") && !ref($value);
    my $path =
          $self->{_window} && $self->{_window}->Exists
        ? $self->{_window}->PathName
        : $self->{_parent}->PathName;
    my $ok = eval { Tk86::invoke ( 'winfo', 'rgb', $path, $value ); 1 };
    Carp::croak (qq{unknown color name "$value" for $option}) unless $ok;
    return $value;
}

sub _font_name ($value) {
    if ( blessed ($value) && eval { $value->isa ('Tk86::Font') } ) {
        return $value->Name;
    }
    Carp::croak ('font must be a Tk86::Font or font name') if ref($value);
    return defined($value) ? $value : '';
}

sub _normalize_option ( $self, $option, $value ) {
    my $canonical = $ALIASES{$option} // $option;
    if ( $canonical eq '-background' || $canonical eq '-foreground' ) {
        return $self->_validate_color ( $value, $canonical );
    }
    if ( $canonical eq '-font' ) {
        return _font_name ($value);
    }
    if ( $canonical eq '-borderwidth' || $canonical eq '-padx' || $canonical eq '-pady' ) {
        my $pixels = $self->_pixels ( $value, $canonical );
        return $pixels;
    }
    if ( $canonical eq '-showbackground' ) {
        return _boolean ( $value, $canonical );
    }
    if ( $canonical eq '-relief' ) {
        return _match_name ( defined($value) ? "$value" : '', \%RELIEF, 'relief' );
    }
    if ( $canonical eq '-window' ) {
        return undef;
    }
    Carp::croak (qq{unknown option "$option"});
}

sub _default_options ($self) {
    return (
        -background     => '#d9d9d9',
        -borderwidth    => 0,
        -font           => 'Helvetica -12 bold',
        -foreground     => 'Black',
        -padx           => 0,
        -pady           => 0,
        -relief         => 'flat',
        -showbackground => 0,
        -window         => $self->{_parent},
    );
}

sub new ( $class, $parent, @args ) {
    Carp::croak ('parent must be a Tk86::Widget')
        unless blessed ($parent) && $parent->isa ('Tk86::Widget');
    my $name;
    if ( @args % 2 && defined( $args[0] ) && $args[0] !~ /\A-/ ) {
        $name = shift @args;
    }
    Carp::croak ('Tk86 Compound options must be key/value pairs') if @args % 2;
    my %given;
    for ( my $index = 0 ; $index < @args ; $index += 2 ) {
        my $key = $args[$index];
        Carp::croak (qq{unknown option "$key"})
            unless defined($key)
            && ( $OPTION_META{$key} || $ALIASES{$key} || $key eq '-name' );
        my $canonical = $key eq '-name' ? '-name' : ( $ALIASES{$key} // $key );
        $given{$canonical} = $args[ $index + 1 ];
    }
    my $window = $parent;
    if ( exists $given{-window} ) {
        $window = $given{-window};
        if ( defined($window) && !ref($window) ) {
            $window = $parent->MainWindow->_find_widget ("$window");
        }
        Carp::croak ( qq{bad window path name "}
                . ( defined( $given{-window} ) ? $given{-window} : '' )
                . '"' )
            unless blessed ($window) && eval { $window->isa ('Tk86::Widget') } && $window->Exists;
        $given{-window} = undef;
    }
    my $option_name = delete $given{-name};
    my $image_name  = $name // $option_name // 'perlCompound' . ++$AUTO_NAME;
    $image_name = 'perlCompound' . ++$AUTO_NAME
        unless defined($image_name) && length($image_name);
    Tk86::invoke ( 'image', 'create', 'photo', $image_name );
    my $self = bless {
        _parent     => $parent,
        _name       => $image_name,
        _type       => 'compound',
        _generation => $Tk86::BACKEND_GENERATION,
        _destroyed  => 0,
        _window     => $window,
        _options    => {},
        _lines      => [],
        _width      => 0,
        _height     => 0,
    }, $class;
    my %defaults = $self->_default_options;
    $self->{_options} = \%defaults;
    $self->{_options}{$_} = $given{$_}
        for grep { exists $given{$_} } keys %given;

    for my $option ( keys %{ $self->{_options} } ) {
        next if $option eq '-window';
        $self->{_options}{$option} =
            $self->_normalize_option ( $option, $self->{_options}{$option} );
    }
    $parent->{_images}{$image_name} = $self;
    $self->_update_size;
    return $self;
}

sub _row ( $self, $option ) {
    my $canonical = $ALIASES{$option} // $option;
    my ( $db, $class, $default ) = @{ $OPTION_META{$canonical} };
    my $value = $self->cget ($canonical);
    return [ $option, $db, $class, $default, $value ];
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( !@args ) {
        my @rows = map { $self->_row ($_) } @ROW_ORDER;
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        Carp::croak (qq{unknown option "$option"})
            unless defined($option) && ( $OPTION_META{$option} || $ALIASES{$option} );
        return Tk86::list_result ( $self->_row ($option) );
    }
    Carp::croak ( 'value missing for option "' . $args[-1] . '"' ) if @args % 2;
    for ( my $index = 0 ; $index < @args ; $index += 2 ) {
        my $key       = $args[$index];
        my $canonical = $ALIASES{$key} // $key;
        Carp::croak (qq{unknown option "$key"})
            unless defined($key) && ( $OPTION_META{$key} || $ALIASES{$key} );
        Carp::croak ('The -window option cannot be changed.')
            if $canonical eq '-window';
        my $value = $self->_normalize_option ( $canonical, $args[ $index + 1 ] );
        $self->{_options}{$canonical} = $value;
    }
    $self->_update_size;
    return wantarray ? () : '';
}

sub cget ( $self, $option ) {
    $self->_require_alive;
    Carp::croak (qq{unknown option "$option"})
        unless defined($option) && ( $OPTION_META{$option} || $ALIASES{$option} );
    my $canonical = $ALIASES{$option} // $option;
    my $value     = $self->{_options}{$canonical};
    if ( $canonical eq '-font' ) {
        require Tk86::Font;
        return Tk86::Font->new_named ( $self->{_parent}, "$value" );
    }
    if ( $canonical eq '-window' ) {
        return $self->{_window};
    }
    return $value;
}

sub _parse_options ( $self, $context, $allowed, @args ) {
    Carp::croak ( 'value missing for option "' . $args[-1] . '"' ) if @args % 2;
    my %allowed = map { $_ => 1 } @{$allowed};
    my %parsed;
    for ( my $index = 0 ; $index < @args ; $index += 2 ) {
        my $key = $args[$index];
        Carp::croak (qq{unknown option "$key"}) unless defined($key) && $allowed{$key};
        my $value = $args[ $index + 1 ];
        if ( $key eq '-anchor' ) {
            $value = _match_name ( defined($value) ? "$value" : '', \%ANCHOR, 'anchor' );
        }
        elsif ( $key eq '-justify' ) {
            $value = _match_name ( defined($value) ? "$value" : '', \%JUSTIFY, 'justify' );
        }
        elsif ( $key =~ /\A-(?:padx|pady|width|height|wraplength)\z/ ) {
            $value = $self->_pixels ( $value, $key );
        }
        elsif ( $key eq '-underline' ) {
            Carp::croak (qq{invalid integer "$value" for -underline})
                unless defined($value) && "$value" =~ /\A-?\d+\z/;
            $value = int($value);
        }
        elsif ( $key eq '-foreground' || $key eq '-fg' ) {
            $value = $self->_validate_color ( $value, $key );
        }
        elsif ( $key eq '-background' || $key eq '-bg' ) {
            $value = $self->_validate_color ( $value, $key );
        }
        elsif ( $key eq '-font' ) {
            $value = _font_name ($value);
        }
        $parsed{ $ALIASES{$key} // $key } = $value;
    }
    return %parsed;
}

sub _new_line ( $self, %opts ) {
    my $line = {
        anchor => $opts{-anchor} // 'center',
        padx   => $opts{-padx}   // 0,
        pady   => $opts{-pady}   // 0,
        items  => [],
    };
    push @{ $self->{_lines} }, $line;
    return $line;
}

sub _ensure_line ($self) {
    my $lines = $self->{_lines};
    $self->_new_line unless @{$lines};
    return $lines->[-1];
}

sub _bitmap_info ( $self, $name ) {
    my $key = lc("$name");
    return @{ $BITMAP_INFO{$key} }
        if exists $BITMAP_INFO{$key};
    if ( -f $name ) {
        open( my $fh, '<', $name ) or Carp::croak (qq{cannot read bitmap "$name": $!});
        local $/;
        my $data = <$fh>;
        close($fh);
        my ($w) = $data =~ /_width\s+(\d+)/;
        my ($h) = $data =~ /_height\s+(\d+)/;
        Carp::croak (qq{invalid bitmap file "$name"}) unless defined($w) && defined($h);
        my ($inside) = $data =~ /\{(.*)\}/s;
        my @bytes =
            map { /\A0x/i ? hex($_) : int($_) } ( $inside // '' ) =~ /0x[0-9a-fA-F]+|\b\d+\b/g;
        return ( int($w), int($h), \@bytes );
    }
    Carp::croak (qq{unknown bitmap "$name"});
}

sub _image_name ( $self, $value ) {
    if ( blessed ($value) && eval { $value->isa ('Tk86::Image') } ) {
        return $value->Name;
    }
    Carp::croak ('image option requires a Tk86::Image object or image name') if ref($value);
    my $name = defined($value) ? "$value" : '';
    Carp::croak ('image option requires an image') unless length($name);
    my $exists = eval { Tk86::invoke ( 'image', 'width', $name ) };
    Carp::croak (qq{image "$name" does not exist}) if $@ || !defined($exists);
    return $name;
}

sub add ( $self, $type, @args ) {
    $self->_require_alive;
    my $kind    = defined($type) ? lc("$type") : '';
    my @types   = qw(line text image bitmap space);
    my @matches = grep { index( $_, $kind ) == 0 } @types;
    Carp::croak (qq{unknown option "$type", must be bitmap, image, line, space, text or widget})
        unless length($kind) && @matches == 1;
    $kind = $matches[0];
    if ( $kind eq 'line' ) {
        my %opts = $self->_parse_options ( 'Line', [qw(-anchor -padx -pady)], @args );
        $self->_new_line (%opts);
    }
    elsif ( $kind eq 'text' ) {
        my %opts = $self->_parse_options (
            'Text',
            [
                qw(-anchor -background -bg -font -foreground -fg -justify -padx -pady -text -underline -wraplength)
            ],
            @args
        );
        my $line = $self->_ensure_line;
        push @{ $line->{items} },
            {
            type       => 'text',
            anchor     => $opts{-anchor} // 'center',
            padx       => $opts{-padx}   // 0,
            pady       => $opts{-pady}   // 0,
            text       => defined( $opts{-text} ) ? $opts{-text} : '',
            font       => $opts{-font},
            foreground => $opts{-foreground},
            background => $opts{-background},
            justify    => $opts{-justify}    // 'left',
            underline  => $opts{-underline}  // -1,
            wraplength => $opts{-wraplength} // 0,
            };
    }
    elsif ( $kind eq 'space' ) {
        my %opts = $self->_parse_options ( 'Space', [qw(-width -height)], @args );
        my $line = $self->_ensure_line;
        push @{ $line->{items} },
            {
            type   => 'space',
            anchor => 'center',
            padx   => 0,
            pady   => 0,
            width  => $opts{-width}  // 0,
            height => $opts{-height} // 0,
            };
    }
    elsif ( $kind eq 'bitmap' ) {
        my %opts = $self->_parse_options ( 'Bitmap',
            [qw(-anchor -background -bg -bitmap -foreground -fg -padx -pady)], @args );
        my $bitmap = defined( $opts{-bitmap} ) ? $opts{-bitmap} : '';
        my ( $bw, $bh, $bits ) = $self->_bitmap_info ($bitmap);
        my $line = $self->_ensure_line;
        push @{ $line->{items} },
            {
            type        => 'bitmap',
            anchor      => $opts{-anchor} // 'center',
            padx        => $opts{-padx}   // 0,
            pady        => $opts{-pady}   // 0,
            bitmap      => $bitmap,
            background  => $opts{-background},
            foreground  => $opts{-foreground},
            base_width  => $bw,
            base_height => $bh,
            bits        => $bits,
            };
    }
    elsif ( $kind eq 'image' ) {
        my %opts  = $self->_parse_options ( 'Image', [qw(-anchor -image -padx -pady)], @args );
        my $image = $self->_image_name ( $opts{-image} );
        my $line  = $self->_ensure_line;
        push @{ $line->{items} },
            {
            type        => 'image',
            anchor      => $opts{-anchor} // 'center',
            padx        => $opts{-padx}   // 0,
            pady        => $opts{-pady}   // 0,
            image       => $image,
            base_width  => 0,
            base_height => 0,
            };
    }
    $self->_update_size;
    return;
}

sub Line   { my $self = shift; return $self->add ( 'line',   @_ ); }
sub Text   { my $self = shift; return $self->add ( 'text',   @_ ); }
sub Image  { my $self = shift; return $self->add ( 'image',  @_ ); }
sub Bitmap { my $self = shift; return $self->add ( 'bitmap', @_ ); }
sub Space  { my $self = shift; return $self->add ( 'space',  @_ ); }

sub _text_measure ( $self, $text, $font ) {
    my $font_name = defined($font) && length($font) ? $font : $self->{_options}{-font};
    my @lines     = split /\n/, ( defined($text) && length($text) ? $text : '' ), -1;
    my $linespace = eval { Tk86::invoke ( 'font', 'metrics', $font_name, '-linespace' ) };
    $linespace = 13 unless defined($linespace) && $linespace > 0;
    my $max_width = 0;
    for my $line (@lines) {
        my $width = eval { Tk86::invoke ( 'font', 'measure', $font_name, $line ) };
        $width     = 0 unless defined $width;
        $max_width = $width if $width > $max_width;
    }
    my $height = scalar(@lines) * int($linespace);
    return ( $max_width, $height );
}

sub _compute_geometry ($self) {
    my $master_width  = 0;
    my $master_height = 0;
    for my $line ( @{ $self->{_lines} } ) {
        my $line_width  = 0;
        my $line_height = 0;
        for my $item ( @{ $line->{items} } ) {
            my ( $w, $h );
            if ( $item->{type} eq 'space' ) {
                ( $w, $h ) = ( $item->{width}, $item->{height} );
            }
            elsif ( $item->{type} eq 'text' ) {
                ( $w, $h ) = $self->_text_measure ( $item->{text}, $item->{font} );
            }
            elsif ( $item->{type} eq 'bitmap' ) {
                ( $w, $h ) = ( $item->{base_width}, $item->{base_height} );
            }
            elsif ( $item->{type} eq 'image' ) {
                my $iw = eval { Tk86::invoke ( 'image', 'width',  $item->{image} ) } // 0;
                my $ih = eval { Tk86::invoke ( 'image', 'height', $item->{image} ) } // 0;
                ( $w, $h ) = ( $iw, $ih );
            }
            else {
                ( $w, $h ) = ( 0, 0 );
            }
            $w += 2 * $item->{padx};
            $h += 2 * $item->{pady};
            $item->{width}  = $w;
            $item->{height} = $h;
            $line_width += $w;
            $line_height = $h if $h > $line_height;
        }
        $line->{width}  = $line_width + 2 * $line->{padx};
        $line->{height} = $line_height + 2 * $line->{pady};
        $master_width   = $line->{width} if $line->{width} > $master_width;
        $master_height += $line->{height};
    }
    $master_width  += 2 * $self->{_options}{-padx} + 2 * $self->{_options}{-borderwidth};
    $master_height += 2 * $self->{_options}{-pady} + 2 * $self->{_options}{-borderwidth};
    $self->{_width}  = $master_width;
    $self->{_height} = $master_height;
    return;
}

sub _fill_rect ( $self, $color, $x1, $y1, $x2, $y2 ) {
    return unless defined($color) && length("$color");
    return if $x2 <= $x1 || $y2 <= $y1;
    eval { Tk86::invoke ( $self->{_name}, 'put', $color, '-to', $x1, $y1, $x2, $y2 ) };
    return;
}

sub _draw_bitmap ( $self, $item, $x, $y, $line_height ) {
    my $fg        = $item->{foreground} // $self->{_options}{-foreground};
    my $bg        = $item->{background} // $self->{_options}{-background};
    my $w         = $item->{base_width};
    my $h         = $item->{base_height};
    my $bits      = $item->{bits} // [];
    my $row_bytes = int( ( $w + 7 ) / 8 );
    for my $row ( 0 .. $h - 1 ) {
        my $py = $y + $row;
        next if $py < 0 || $py >= $self->{_height};
        my $run_start;
        my $run_color;
        for ( my $col = 0 ; $col <= $w ; $col++ ) {
            my $pixel_color;
            if ( $col < $w ) {
                my $byte = $bits->[ $row * $row_bytes + int( $col / 8 ) ] // 0;
                my $set  = ( $byte >> ( $col % 8 ) ) & 1;
                $pixel_color = $set ? $fg : $bg;
            }
            if ( defined($run_color) && ( !defined($pixel_color) || $pixel_color ne $run_color ) ) {
                $self->_fill_rect ( $run_color, $x + $run_start, $py, $x + $col, $py + 1 );
                $run_start = undef;
                $run_color = undef;
            }
            if ( defined($pixel_color) && !defined($run_color) ) {
                $run_start = $col;
                $run_color = $pixel_color;
            }
        }
    }
    return;
}

sub _render ($self) {
    return unless $self->_image_exists;
    my $w = $self->{_width};
    my $h = $self->{_height};
    if ( $w > 0 && $h > 0 ) {
        eval { Tk86::invoke ( $self->{_name}, 'configure', '-width', $w, '-height', $h ) };
        eval { Tk86::invoke ( $self->{_name}, 'blank' ) };
    }
    if ( $self->{_options}{-showbackground} && $w > 0 && $h > 0 ) {
        my $bw = $self->{_options}{-borderwidth};
        $self->_fill_rect (
            $self->{_options}{-background},
            $self->{_options}{-padx},
            $self->{_options}{-pady},
            $self->{_width} - $self->{_options}{-padx},
            $self->{_height} - $self->{_options}{-pady},
        );
    }
    return if $w <= 0 || $h <= 0;
    my $dy = $self->{_options}{-pady} + $self->{_options}{-borderwidth};
    for my $line ( @{ $self->{_lines} } ) {
        my $dx      = $self->{_options}{-padx} + $line->{padx};
        my $extra_x = $self->{_width} - 2 * $self->{_options}{-padx} - $line->{width};
        if ( $line->{anchor} =~ /w\z/ ) {
            $extra_x = 0;
        }
        elsif ( $line->{anchor} =~ /\A(?:n|c|s|center)\z/ ) {
            $extra_x = int( $extra_x / 2 );
        }
        $dx += $extra_x;
        my $line_inner_h = $line->{height} - 2 * $line->{pady};
        for my $item ( @{ $line->{items} } ) {
            $dx += $item->{padx};
            my $extra_y = $line_inner_h - $item->{height};
            if ( $item->{anchor} =~ /\As/ ) {

                # bottom aligned
            }
            elsif ( $item->{anchor} =~ /n/ ) {
                $extra_y = 0;
            }
            else {
                $extra_y = int( $extra_y / 2 );
            }
            my $iy = $dy + $line->{pady} + $extra_y + $item->{pady};
            if ( $item->{type} eq 'image' ) {
                eval { Tk86::invoke ( $self->{_name}, 'copy', $item->{image}, '-to', $dx, $iy ); };
            }
            elsif ( $item->{type} eq 'bitmap' ) {
                $self->_draw_bitmap ( $item, $dx, $iy, $line_inner_h );
            }
            $dx += $item->{width} - $item->{padx};
        }
        $dy += $line->{height};
    }
    return;
}

sub _update_size ($self) {
    $self->_compute_geometry;
    $self->_render;
    return;
}

sub width ($self) {
    $self->_require_alive;
    return $self->{_width};
}

sub height ($self) {
    $self->_require_alive;
    return $self->{_height};
}

sub delete ($self) {
    return if $self->{_destroyed};
    $self->{_lines} = [];
    return $self->SUPER::delete;
}

sub destroy ($self) {
    return $self->delete;
}

1;
