package Tk::Tk86::Photo;
use v5.44;
use Carp;
use parent 'Tk::Tk86::Image';

sub _image_type ($class) { return 'photo' }

sub new ( $class, $parent, %args ) {
    my $file   = delete $args{-file};
    my $data   = delete $args{-data};
    my $format = delete $args{-format};
    my $self   = $class->SUPER::new ( $parent, %args );
    if ( defined($file) || defined($data) ) {
        $self->read (
            defined($file)   ? $file                  : ( -data => $data ),
            defined($format) ? ( -format => $format ) : ()
        );
    }
    return $self;
}

sub read ( $self, @args ) {
    my @original = @args;
    my ( $file, $data, $format );
    while (@args) {
        my $arg = shift @args;
        if ( $arg =~ /^-/ ) {
            my $value = shift @args;
            if    ( $arg eq '-file' )   { $file   = $value }
            elsif ( $arg eq '-data' )   { $data   = $value }
            elsif ( $arg eq '-format' ) { $format = $value }
        }
        else {
            $file = $arg;
        }
    }
    my $jpeg = defined($format) && lc($format) eq 'jpeg';
    $jpeg ||= defined($file) && $file =~ /\.jpe?g\z/i;
    $jpeg ||= defined($data) && $data =~ /^\xff\xd8/;
    if ($jpeg) {
        my $bytes;
        if ( defined($data) ) {
            $bytes = "$data";
        }
        else {
            open( my $fh, '<:raw', $file ) or croak ("cannot read Tk86 JPEG: $!");
            local $/;
            $bytes = <$fh>;
            close($fh);
        }
        my $ppm = Tk::Tk86::jpegToPpm ($bytes);
        return $self->put ($ppm);
    }
    if ( !defined($file) && defined($data) ) {
        return $self->put ( $data, defined($format) ? ( -format => $format ) : () );
    }
    return $self->_dispatch ( 'read', @original );
}

sub formats ($self) {
    return qw(PNG GIF PPM);
}

1;
