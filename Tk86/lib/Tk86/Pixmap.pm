package Tk86::Pixmap;
use v5.44;
use Carp       ();
use File::Temp ();
use parent 'Tk86::Photo';

my %COLOR = (
    black   => [ 0,   0,   0 ],
    white   => [ 255, 255, 255 ],
    red     => [ 255, 0,   0 ],
    green   => [ 0,   128, 0 ],
    blue    => [ 0,   0,   255 ],
    yellow  => [ 255, 255, 0 ],
    cyan    => [ 0,   255, 255 ],
    magenta => [ 255, 0,   255 ],
    gray    => [ 128, 128, 128 ],
    grey    => [ 128, 128, 128 ],
    orange  => [ 255, 165, 0 ],
    purple  => [ 128, 0,   128 ],
    none    => [ 255, 255, 255 ],
);

sub type { return 'pixmap' }

sub _rgb ($value) {
    $value = lc( $value // 'none' );
    $value =~ s/^\s+|\s+$//g;
    return $COLOR{$value} if exists $COLOR{$value};
    if ( $value =~ /^#([0-9a-f]{3})$/ ) {
        return [ map { hex($_) * 17 } split //, $1 ];
    }
    if ( $value =~ /^#([0-9a-f]{6})$/ ) {
        return [ map { hex($_) } $1 =~ /(..)(..)(..)/ ];
    }
    if ( $value =~ /^rgb:([0-9a-f]{1,4})\/([0-9a-f]{1,4})\/([0-9a-f]{1,4})$/ ) {
        return [ map { int( hex($_) / 0xffff * 255 ) } $1, $2, $3 ];
    }
    return [ 0, 0, 0 ];
}

sub _parse_xpm ($text) {
    my @quoted = $text =~ /"((?:\\.|[^"\\])*)"/g;
    Carp::croak ('invalid XPM data') unless @quoted >= 2;
    my ( $width, $height, $colors, $cpp ) = split /\s+/, shift @quoted;
    Carp::croak ('invalid XPM dimensions')
        unless defined($width) && defined($height) && $width =~ /\A\d+\z/ && $height =~ /\A\d+\z/;
    $colors //= 0;
    $cpp    //= 1;
    $cpp = 1 if $cpp < 1;
    my %palette;
    my %transparent_key;

    for ( 1 .. $colors ) {
        my $line = shift @quoted;
        Carp::croak ('invalid XPM color table') unless defined($line);
        Carp::croak ('invalid XPM color table') if length($line) < $cpp;
        my $key  = substr( $line, 0, $cpp );
        my $rest = substr( $line, $cpp );
        $rest =~ s/\A\s+//;
        my ( $type, $color ) = split /\s+/, $rest;
        my $value = defined($color) ? $color : $type;
        $value = 'black' unless defined($value) && length($value);

        if ( lc($value) eq 'none' ) {
            $transparent_key{$key} = 1;
            $palette{$key}         = [ 0, 0, 0 ];
        }
        else {
            $palette{$key} = _rgb ($value);
        }
    }
    Carp::croak ('invalid XPM pixel data') if @quoted < $height;
    my $pixels = '';
    my @transparent;
    for my $y ( 0 .. $height - 1 ) {
        my $row = $quoted[$y];
        Carp::croak ("short XPM row $y") if length($row) < $width * $cpp;
        for my $x ( 0 .. $width - 1 ) {
            my $key = substr( $row, $x * $cpp, $cpp );
            if ( $transparent_key{$key} ) {
                push @transparent, [ $x, $y ];
            }
            my $rgb = $palette{$key} // [ 0, 0, 0 ];
            $pixels .= pack 'C3', @{$rgb};
        }
    }
    return ( "P6\n$width $height\n255\n" . $pixels, \@transparent );
}

sub _xpm_to_ppm ($text) {
    my ($ppm) = _parse_xpm ($text);
    return $ppm;
}

sub Tk_image { return 'pixmap' }

sub new ( $class, $parent, %args ) {
    my $file = delete $args{-file};
    my $data = delete $args{-data};
    delete @args{qw(-maskdata -maskfile -maskcolor -foreground -background)};

    my $bytes;
    if ( defined($file) ) {
        open( my $fh, '<:raw', $file ) or Carp::croak ("can't open $file: $!");
        local $/;
        $bytes = <$fh>;
        close($fh);
    }
    elsif ( defined($data) ) {
        $bytes = "$data";
    }

    if ( defined($bytes) && $bytes =~ /\/\*\s*XPM\s*\*\// ) {
        my ( $ppm, $transparent ) = _parse_xpm ($bytes);
        my $fh = File::Temp->new ( SUFFIX => '.ppm' );
        binmode( $fh, ':raw' ) or Carp::croak ("cannot write XPM data: $!");
        print {$fh} $ppm       or Carp::croak ("cannot write XPM data: $!");
        close($fh)             or Carp::croak ("cannot close XPM data: $!");
        my $self = $class->SUPER::new ( $parent, -file => $fh->filename, %args );
        $self->transparency ( 'set', @{$_}[ 0, 1 ], 1 ) for @{$transparent};
        return $self;
    }
    Carp::croak ("can't open $file: $!") if defined($file) && !defined($bytes);
    return $class->SUPER::new ( $parent, defined($file) ? ( -file => $file ) : ( -data => $bytes ),
        %args );
}

1;
