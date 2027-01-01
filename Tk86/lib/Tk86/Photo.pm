package Tk86::Photo;
use v5.44;
use Carp;
use File::Temp   ();
use MIME::Base64 qw(decode_base64 encode_base64);
use parent 'Tk86::Image';

sub _image_type ($class) { return 'photo' }

sub new ( $class, $parent, %args ) {
    my $file   = delete $args{-file};
    my $data   = delete $args{-data};
    my $format = delete $args{-format};
    my $self   = $class->SUPER::new ( $parent, %args );
    if ( defined($file) || defined($data) ) {
        my $ok = eval {
            $self->read (
                defined($file)   ? $file                  : ( -data => $data ),
                defined($format) ? ( -format => $format ) : ()
            );
            1;
        };
        if ( !$ok ) {
            my $error = $@;
            $self->delete;
            croak ($error);
        }
    }
    return $self;
}

sub _format_spec ($format) {
    return ( undef, [] ) unless defined($format);
    $format = _binary_bytes ($format)
        if blessed ($format) && $format->isa ('Tk86::Binary');
    my @parts;
    if ( ref($format) eq 'ARRAY' ) {
        @parts = @{$format};
    }
    elsif ( !ref($format) ) {
        @parts = Tk86::splitList ($format);
    }
    else {
        croak ("Tk86 Photo format must be a string or array reference");
    }
    return ( '', [] ) unless @parts;
    my $name = shift @parts;
    $name = '' unless defined($name);
    croak ("Tk86 Photo format name must be a string") if ref($name);
    return ( $name, \@parts );
}

sub _format_name ($format) {
    return undef unless defined($format);
    $format = _binary_bytes ($format)
        if blessed ($format) && $format->isa ('Tk86::Binary');
    return '' if ref($format) eq 'ARRAY' && !@{$format};
    if ( ref($format) eq 'ARRAY' ) {
        my $name = $format->[0];
        return defined($name) && !ref($name) ? $name : undef;
    }
    return undef if ref($format);
    my @parts = eval { Tk86::splitList ($format) };
    return undef if $@;
    return '' unless @parts;
    my $name = shift @parts;
    return defined($name) && !ref($name) ? $name : undef;
}

sub _is_jpeg ($name) {
    return defined($name) && $name =~ /\Ajpe?g\z/i;
}

sub _match_option ( $arg, $context, @allowed ) {
    return $arg if grep { $_ eq $arg } @allowed;
    my @matches = grep { index( $_, $arg ) == 0 } @allowed;
    croak ("ambiguous Tk86 $context option: $arg") if @matches > 1;
    croak ("unknown Tk86 $context option: $arg") unless @matches;
    return $matches[0];
}

sub _match_photo_option ( $arg, $context, @allowed ) {
    my $name = _match_option ( $arg, $context,
        qw(-background -compositingrule -format -from -grayscale -shrink -subsample -to -zoom) );
    croak ("unknown Tk86 $context option: $arg") unless grep { $_ eq $name } @allowed;
    return $name;
}

sub _match_jpeg_option ( $arg, $context, @allowed ) {
    my $name = _match_option (
        $arg, $context,
        qw(-background -compositingrule -format -from -grayscale -shrink -subsample -to -zoom
            -optimize -progressive -quality -smooth)
    );
    croak ("unknown Tk86 $context option: $arg") unless grep { $_ eq $name } @allowed;
    return $name;
}

sub _find_format (@args) {
    my $format;
    for ( my $index = 0 ; $index < @args ; $index++ ) {
        my $arg = $args[$index];
        next unless defined($arg) && $arg =~ /^-/;
        my @matches = grep { index( $_, $arg ) == 0 } qw(
            -background -compositingrule -format -from -grayscale -shrink -subsample -to -zoom
            -optimize -progressive -quality -smooth
        );
        next unless @matches == 1;
        my $name = $matches[0];

        if ( $name eq '-format' ) {
            return undef if $index + 1 >= @args;
            $format = defined( $args[ ++$index ] ) ? $args[$index] : '';
        }
        elsif ( $name eq '-from' ) {
            for ( 1 .. 4 ) {
                last unless $index + 1 < @args && _coordinate_token ( $args[ $index + 1 ] );
                $index++;
            }
        }
        elsif ( $name =~ /^-(?:background|quality|smooth)\z/ ) {
            $index++ if $index + 1 < @args;
        }
        elsif ( $name =~ /^-(?:grayscale|optimize|progressive)\z/ ) {
            $index++
                if $index + 1 < @args
                && defined( $args[ $index + 1 ] )
                && $args[ $index + 1 ] =~ /^(?:1|0|true|false|yes|no|on|off)\z/i;
        }
    }
    return $format;
}

sub _binary_bytes ($data) {
    return blessed ($data) && $data->isa ('Tk86::Binary') ? $$data : "$data";
}

sub _looks_like_jpeg ($bytes) {
    return $bytes =~ /^\xff\xd8/ || $bytes =~ /\A\s*\/9j\//;
}

sub _jpeg_bytes ($data) {
    my $bytes = _binary_bytes ($data);
    return $bytes if $bytes =~ /^\xff\xd8/;
    my $decoded = eval { decode_base64 ($bytes) };
    croak ("cannot decode Tk86 JPEG data")
        unless defined($decoded) && $decoded =~ /^\xff\xd8/;
    return $decoded;
}

sub _read_file_bytes ($file) {
    open( my $fh, '<:raw', $file ) or croak ("cannot read Tk86 Photo $file: $!");
    local $/;
    my $bytes = <$fh>;
    close($fh);
    return $bytes;
}

sub _file_looks_like_jpeg ($file) {
    open( my $fh, '<:raw', $file ) or croak ("cannot read Tk86 Photo $file: $!");
    my $bytes = '';
    my $count = read( $fh, $bytes, 3 );
    close($fh);
    return defined($count) && $count == 3 && $bytes =~ /^\xff\xd8/;
}

sub _coordinate_token ($value) {
    return defined($value) && !ref($value) && $value =~ /\A-?[0-9]/;
}

sub _coordinates ( $args, $name ) {
    my @coordinates;
    if ( @{$args} && ref( $args->[0] ) eq 'ARRAY' ) {
        @coordinates = @{ shift @{$args} };
    }
    else {
        push @coordinates, shift @{$args}
            while @coordinates < 4 && @{$args} && _coordinate_token ( $args->[0] );
    }
    croak ("Tk86 Photo $name requires 1 to 4 coordinates")
        unless @coordinates >= 1 && @coordinates <= 4;
    return \@coordinates;
}

sub _jpeg_read_options ($options) {
    my %parsed;
    while ( @{$options} ) {
        my $name = _match_option ( shift @{$options}, 'JPEG read', qw(-fast -grayscale) );
        $parsed{$name} = 1;
    }
    return \%parsed;
}

sub _jpeg_ppm ( $bytes, $format_options ) {
    my $options = _jpeg_read_options ($format_options);
    return Tk86::jpegToPpm ( $bytes, $options->{-fast} // 0, $options->{-grayscale} // 0 );
}

sub _load_ppm ( $self, $ppm, @generic_options ) {
    if (@generic_options) {
        my $temporary = File::Temp->new ( SUFFIX => '.ppm' );
        my $path      = $temporary->filename;
        binmode( $temporary, ':raw' ) or croak ("cannot set Tk86 PPM binary mode: $!");
        print {$temporary} $ppm       or croak ("cannot write Tk86 PPM: $!");
        close($temporary)             or croak ("cannot close Tk86 PPM: $!");
        $self->_dispatch ( 'read', $path, '-format', 'ppm', @generic_options );
    }
    else {
        $self->_dispatch ( 'put', Tk86::binary ($ppm) );
    }
    return undef;
}

sub read ( $self, @args ) {
    my @original = @args;
    my ( $file, $data, $format );
    my @generic_options;
    while (@args) {
        my $arg = shift @args;
        if ( $arg eq '-data' || $arg eq '-file' ) {
            croak ("Tk86 Photo read option requires a value: $arg") unless @args;
            my $value = shift @args;
            if   ( $arg eq '-data' ) { $data = $value }
            else                     { $file = $value }
        }
        elsif ( $arg =~ /^-/ ) {
            my $name = _match_photo_option ( $arg, 'Photo read', qw(-format -from -to -shrink) );
            if ( $name eq '-format' ) {
                croak ("Tk86 Photo read option requires a value: $arg") unless @args;
                my $value = shift @args;
                $format = defined($value) ? $value : '';
            }
            elsif ( $name eq '-from' ) {
                push @generic_options, -from, @{ _coordinates ( \@args, '-from' ) };
            }
            elsif ( $name eq '-to' ) {
                push @generic_options, -to, @{ _coordinates ( \@args, '-to' ) };
            }
            elsif ( $name eq '-shrink' ) {
                push @generic_options, '-shrink';
            }
        }
        else {
            croak ("Tk86 Photo read accepts one file") if defined($file);
            $file = $arg;
        }
    }
    croak ("Tk86 Photo read requires a file or data") unless defined($file) || defined($data);
    my $name = _format_name ($format);
    my $jpeg = _is_jpeg ($name);
    my $bytes;
    if ( !defined($format) ) {
        if ( defined($data)
            && ( !ref($data) || blessed ($data) && $data->isa ('Tk86::Binary') ) )
        {
            $bytes = _binary_bytes ($data);
            $jpeg  = _looks_like_jpeg ($bytes);
        }
        elsif ( defined($file) ) {
            $jpeg = _file_looks_like_jpeg ($file);
        }
    }
    if ($jpeg) {
        my ( undef, $format_options ) = _format_spec ($format);
        $bytes = _jpeg_bytes ($data) if defined($data);
        $bytes = _read_file_bytes ($file) unless defined($bytes);
        my $ppm = _jpeg_ppm ( $bytes, $format_options );
        _load_ppm ( $self, $ppm, @generic_options );
        return undef;
    }
    if ( !defined($file) && defined($data) ) {
        $self->_dispatch ( 'put', $data, defined($format) ? ( -format => $format ) : () );
        return undef;
    }
    $self->_dispatch ( 'read', @original );
    return undef;
}

sub put ( $self, @args ) {
    my @original = @args;
    my $data     = shift @args;
    my $format;
    my @to;
    while (@args) {
        my $arg  = shift @args;
        my $name = _match_photo_option ( $arg, 'Photo put', qw(-format -to) );
        if ( $name eq '-format' ) {
            croak ("Tk86 Photo format requires a value") unless @args;
            my $value = shift @args;
            $format = defined($value) ? $value : '';
        }
        elsif ( $name eq '-to' ) {
            @to = @{ _coordinates ( \@args, '-to' ) };
        }
    }
    my $name = _format_name ($format);
    my $jpeg = _is_jpeg ($name);
    if (  !defined($format)
        && defined($data)
        && ( !ref($data) || blessed ($data) && $data->isa ('Tk86::Binary') ) )
    {
        $jpeg = _looks_like_jpeg ( _binary_bytes ($data) );
    }
    if ( !$jpeg ) {
        $self->_dispatch ( 'put', @original );
        return undef;
    }
    my ( undef, $format_options ) = _format_spec ($format);
    my $ppm = _jpeg_ppm ( _jpeg_bytes ($data), $format_options );
    $self->_dispatch ( 'put', Tk86::binary ($ppm), @to ? ( -to => @to ) : () );
    return undef;
}

sub _jpeg_boolean ( $value, $name ) {
    return 1 if defined($value) && $value =~ /^(?:1|true|yes|on)\z/i;
    return 0 if defined($value) && $value =~ /^(?:0|false|no|off)\z/i;
    croak ("Tk86 JPEG $name must be a boolean");
}

sub _jpeg_range ( $value, $name ) {
    croak ("Tk86 JPEG $name must be an integer from 0 to 100")
        unless defined($value) && $value =~ /\A\d+\z/ && $value <= 100;
    return 0 + $value;
}

sub _jpeg_format_options ($options) {
    my %parsed;
    while ( @{$options} ) {
        my $name = _match_option ( shift @{$options},
            'JPEG format', qw(-grayscale -optimize -progressive -quality -smooth) );
        if ( $name =~ /^-(?:grayscale|optimize|progressive)\z/ ) {
            $parsed{$name} = 1;
        }
        elsif ( $name =~ /^-(?:quality|smooth)\z/ ) {
            croak ("Tk86 JPEG option requires a value: $name") unless @{$options};
            $parsed{$name} = shift @{$options};
        }
    }
    return \%parsed;
}

sub _jpeg_encode ( $self, @args ) {
    my $format;
    my %jpeg;
    my %generic;
    while (@args) {
        my $name = _match_jpeg_option ( shift @args, 'JPEG',
            qw(-background -format -from -grayscale -optimize -progressive -quality -smooth) );
        if ( $name eq '-format' ) {
            croak ("Tk86 Photo format requires a value") unless @args;
            my $value = shift @args;
            $format = defined($value) ? $value : '';
        }
        elsif ( $name eq '-background' ) {
            croak ("Tk86 JPEG background requires a value") unless @args;
            $generic{-background} = shift @args;
        }
        elsif ( $name eq '-from' ) {
            $generic{-from} = _coordinates ( \@args, '-from' );
        }
        elsif ( $name =~ /^-(?:quality|smooth)\z/ ) {
            croak ("Tk86 JPEG option requires a value: $name") unless @args;
            $jpeg{$name} = shift @args;
        }
        elsif ( $name =~ /^-(?:grayscale|optimize|progressive)\z/ ) {
            $jpeg{$name} = 1;
            if (   @args
                && defined( $args[0] )
                && $args[0] !~ /^-/
                && $args[0] =~ /^(?:1|0|true|false|yes|no|on|off)\z/i )
            {
                $jpeg{$name} = shift @args;
            }
        }
    }
    my ( $format_name, $format_options ) = _format_spec ($format);
    my $from_format = _jpeg_format_options ($format_options);
    $jpeg{$_} = $from_format->{$_} for keys %{$from_format};
    croak ("Tk86 JPEG encoding requires -format jpeg")
        unless defined($format_name) && $format_name =~ /\Ajpe?g\z/i;
    my @ppm_options = ( -background => $generic{-background} // '#d9d9d9' );
    push @ppm_options, -from, @{ $generic{-from} } if exists( $generic{-from} );
    my $ppm = $self->SUPER::data ( -format => 'ppm', @ppm_options );
    croak ("Tk86 JPEG cannot encode an empty image")
        unless $ppm =~ /\AP6\n[1-9]\d* [1-9]\d*\n255\n/;
    return Tk86::jpegEncode (
        $ppm,
        _jpeg_range   ( $jpeg{-quality}     // 75, 'quality' ),
        _jpeg_range   ( $jpeg{-smooth}      // 0,  'smooth' ),
        _jpeg_boolean ( $jpeg{-optimize}    // 0, 'optimize' ),
        _jpeg_boolean ( $jpeg{-progressive} // 0, 'progressive' ),
        _jpeg_boolean ( $jpeg{-grayscale}   // 0, 'grayscale' )
    );
}

sub data ( $self, @args ) {
    my $format = _find_format (@args);
    my ($name) = _format_name ($format);
    return $self->SUPER::data (@args) unless _is_jpeg ($name);
    return encode_base64 ( $self->_jpeg_encode (@args) );
}

sub _write_boolean_token ($value) {
    return defined($value) && !ref($value) && $value =~ /^(?:1|0|true|false|yes|no|on|off)\z/i;
}

sub _parse_write_args (@args) {
    my ( @events, @positionals );
    my $boolean_event;
    while (@args) {
        my $arg = shift @args;
        if ( $arg =~ /^-/ ) {
            my $name = _match_jpeg_option ( $arg, 'Photo write',
                qw(-background -format -from -grayscale -optimize -progressive -quality -smooth) );
            my $event = { kind => 'option', name => $name, values => [] };
            push @events, $event;
            if ( $name =~ /^-(?:background|format|quality|smooth)\z/ ) {
                croak ("Tk86 Photo write option requires a value: $name") unless @args;
                my $value = shift @args;
                push @{ $event->{values} }, defined($value) ? $value : '';
            }
            elsif ( $name eq '-from' ) {
                push @{ $event->{values} }, @{ _coordinates ( \@args, '-from' ) };
            }
            $boolean_event = $name =~ /^-(?:grayscale|optimize|progressive)\z/ ? $#events : undef;
        }
        else {
            push @events, { kind => 'positional', value => $arg, boolean_event => $boolean_event };
            push @positionals, $#events;
            $boolean_event = undef;
        }
    }
    my @files = grep {
        my $event = $events[$_];
        !defined( $event->{boolean_event} ) || !_write_boolean_token ( $event->{value} );
    } @positionals;
    croak ("Tk86 Photo write accepts one file") if @files > 1;
    my $file_index = @files ? $files[0] : @positionals == 1 ? $positionals[0] : undef;
    croak ("Tk86 Photo write requires a file") unless defined($file_index);
    my $file = $events[$file_index]{value};
    croak ("Tk86 Photo write requires a file") if ref($file);
    my @options;
    for my $index ( 0 .. $#events ) {
        my $event = $events[$index];
        next unless $event->{kind} eq 'option';
        push @options, $event->{name}, @{ $event->{values} };
        if (   $event->{name} =~ /^-(?:grayscale|optimize|progressive)\z/
            && $index + 1 <= $#events
            && $events[ $index + 1 ]{kind} eq 'positional'
            && $index + 1 != $file_index
            && _write_boolean_token ( $events[ $index + 1 ]{value} ) )
        {
            push @options, $events[ ++$index ]{value};
        }
    }
    return ( $file, @options );
}

sub write ( $self, @args ) {
    my @original = @args;
    my $format   = _find_format (@original);
    my ($name)   = _format_name ($format);
    return $self->_dispatch ( 'write', @original ) if defined($format) && !_is_jpeg ($name);
    my ( $file, @options ) = _parse_write_args (@original);
    my $jpeg = _is_jpeg ($name) || ( !defined($format) && $file =~ /\.jpe?g\z/i );
    return $self->_dispatch ( 'write', @original ) unless $jpeg;
    my $data = $self->_jpeg_encode ( @options, defined($format) ? () : ( -format => 'jpeg' ) );
    open( my $fh, '>:raw', $file ) or croak ("cannot write Tk86 JPEG $file: $!");
    my $ok     = print {$fh} $data;
    my $error  = $!;
    my $closed = close($fh);
    croak ("cannot write Tk86 JPEG $file: $error") unless $ok;
    croak ("cannot close Tk86 JPEG $file: $!")     unless $closed;
    return $file;
}

sub get ( $self, @args ) {
    return $self->_dispatch ( 'get', @args );
}

sub copy ( $self, @args ) {
    $self->_dispatch ( 'copy', map { Tk86::Image::_image_value ($_) } @args );
    return undef;
}

sub transparency ( $self, @args ) {
    my $result = $self->_dispatch ( 'transparency', @args );
    return undef if @args && ( $args[0] eq 'set' || $args[0] eq '-set' );
    return $result;
}

sub blank ($self) {
    $self->_dispatch ('blank');
    return undef;
}

sub redither ($self) {
    $self->_dispatch ('redither');
    return undef;
}

sub formats ($self) {
    my @formats = qw(JPEG PNG GIF PPM);
    return wantarray ? @formats : \@formats;
}

use Tk86::Submethods ( 'transparency' => [qw(get set)] );

1;
