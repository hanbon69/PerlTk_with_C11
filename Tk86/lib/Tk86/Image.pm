package Tk86::Image;
use v5.44;
use utf8;
use Carp;
use overload '""' => sub { $_[0]->Name }, fallback => 1;
use Tk86 ();

my $AUTO_NAME = 0;
our $AUTOLOAD;

my %META = (
    '-data'    => [ undef,     undef,     undef ],
    '-format'  => [ undef,     undef,     undef ],
    '-file'    => [ undef,     undef,     undef ],
    '-gamma'   => [ 'gamma',   'Gamma',   1 ],
    '-height'  => [ undef,     undef,     0 ],
    '-palette' => [ 'palette', 'Palette', '' ],
    '-width'   => [ undef,     undef,     0 ],
);

sub _normalize_option_value ( $self, $option, $value ) {
    if (   defined($value)
        && !ref($value)
        && $value eq ''
        && $option =~ /\A-(?:data|format|file)\z/ )
    {
        return undef;
    }
    if (   $option eq '-gamma'
        && defined($value)
        && !ref($value)
        && $value =~ /\A([+-]?\d+)\.0+\z/ )
    {
        return 0 + $1;
    }
    return $value;
}

sub _configure_row ( $self, $row ) {
    my $option = $row->[0];
    my @row    = @{$row};
    $row[1] = undef unless @row > 1;
    $row[2] = undef unless @row > 2;
    $row[3] = undef unless @row > 3;
    $row[4] = undef unless @row > 4;
    if ( my $meta = $META{$option} ) {
        my ( $db, $class, $default ) = @{$meta};
        my $value = $self->_normalize_option_value ( $option, $row[4] );
        return [ $option, $db, $class, $default, $value ];
    }
    return \@row;
}

sub ClassInit {
    my ( $package, $mw ) = @_;
    return $package;
}

sub Install {
    my ( $class, $mw ) = @_;
    return;
}

sub Construct ( $base, $name ) {
    my $class = ( caller(0) )[0];
    no strict 'refs';
    *{"Tk86::Widget::$name"} = sub {
        my $parent = shift;
        return $class->new ( $parent, @_ );
    };
    return $class;
}

sub new ( $class, $parent, %args ) {
    croak ("parent must be a Tk86::Widget")
        unless blessed ($parent) && $parent->isa ('Tk86::Widget');
    my $type   = $class->_image_type;
    my $prefix = lc($type);
    my $name   = delete( $args{-name} ) // 'perl' . ucfirst($prefix) . ++$AUTO_NAME;
    Tk86::invoke ( 'image', 'create', $type, $name, Tk86::Widget::_options (%args) );
    my $self = bless {
        _parent     => $parent,
        _name       => $name,
        _type       => $type,
        _generation => $Tk86::BACKEND_GENERATION,
        _destroyed  => 0,
    }, $class;
    $parent->{_images}{$name} = $self;
    return $self;
}

sub new_existing ( $class, $parent, $name ) {
    return unless defined($name) && length($name);
    my $type = eval { Tk86::invoke ( 'image', 'type', $name ) };
    return unless defined($type) && length($type);
    my %type_class = (
        photo     => 'Tk86::Photo',
        bitmap    => 'Tk86::Bitmap',
        pixmap    => 'Tk86::Pixmap',
        tixpixmap => 'Tk86::TixPixmap',
    );
    my $implementation = $type_class{$type} // 'Tk86::Image';
    eval "require $implementation; 1" or $implementation = 'Tk86::Image';
    my $self = bless {
        _parent     => $parent,
        _name       => $name,
        _type       => $type,
        _generation => $Tk86::BACKEND_GENERATION,
        _destroyed  => 0,
    }, $implementation;
    my $existing = $parent->{_images}{$name};
    return $existing if $existing && eval { $existing->_image_exists };
    $parent->{_images}{$name} = $self;
    return $self;
}

sub Tk_image ($self) {
    my $class = ref($self) || $self;
    return $class->_image_type;
}

sub _image_exists ($self) {
    return 0 if $self->{_destroyed};
    return 0
        unless defined( $self->{_generation} )
        && $self->{_generation} == $Tk86::BACKEND_GENERATION;
    my $names = eval { Tk86::invoke ( 'image', 'names' ) };
    return 0 if !defined($names);
    return scalar grep { $_ eq $self->{_name} } Tk86::splitList ($names);
}

sub _require_alive ($self) {
    croak ("cannot operate on a destroyed image") if $self->{_destroyed};
    croak ("image belongs to a previous Tk86 backend generation")
        unless defined( $self->{_generation} )
        && $self->{_generation} == $Tk86::BACKEND_GENERATION;
    croak ( "image \"" . $self->{_name} . "\" no longer exists" )
        unless $self->_image_exists;
    return;
}

sub _image_value ($value) {
    return $value->Name
        if blessed ($value) && $value->isa ('Tk86::Image');
    return Tk86::Widget::_tcl_value ($value);
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->_dispatch ( $method, @args );
}

sub _dispatch ( $self, $method, @args ) {
    $self->_require_alive;
    return Tk86::invoke_list ( $self->{_name}, $method, map { _image_value ($_) } @args );
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( !@args ) {
        my @rows = map { [ Tk86::splitList ($_) ] }
            Tk86::splitList ( Tk86::invoke ( $self->{_name}, 'configure' ) );
        @rows = map { $self->_configure_row ($_) } @rows;
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my @row = Tk86::splitList ( Tk86::invoke ( $self->{_name}, 'configure', $args[0] ) );
        @row = @{ $self->_configure_row ( \@row ) } if @row;
        return wantarray ? @row : \@row;
    }
    Carp::croak ('Tk86 image configure requires option/value pairs')
        if @args % 2;
    Tk86::invoke ( $self->{_name}, 'configure', map { _image_value ($_) } @args );
    return wantarray ? () : '';
}

sub cget ( $self, $option ) {
    return $self->_normalize_option_value ( $option, $self->_dispatch ( 'cget', $option ) );
}

sub data ( $self, @args ) {
    $self->_require_alive;
    return Tk86::binaryInvoke ( $self->{_name}, 'data', map { _image_value ($_) } @args );
}

sub names ($class) {
    return Tk86::splitList ( Tk86::invoke ( 'image', 'names' ) );
}

sub types ($class) {
    my @types = map { ucfirst($_) } Tk86::splitList ( Tk86::invoke ( 'image', 'types' ) );
    if ( defined $Tk86::Compound::AVAILABLE && $Tk86::Compound::AVAILABLE ) {
        push @types, 'Compound' unless grep { lc($_) eq 'compound' } @types;
    }
    return wantarray ? @types : \@types;
}

sub Name ($self) { return $self->{_name} }
sub type ($self) { return $self->{_type} }

sub image ( $self, $subcommand, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'image', $subcommand, $self->{_name}, map { _image_value ($_) } @args );
}

sub inuse ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'image', 'inuse', $self->{_name} );
}

sub width ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'image', 'width', $self->{_name} );
}

sub height ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'image', 'height', $self->{_name} );
}

sub delete ($self) {
    return if $self->{_destroyed};
    if (   defined( $self->{_generation} )
        && $self->{_generation} == $Tk86::BACKEND_GENERATION
        && $self->_image_exists )
    {
        my $ok = eval { Tk86::invoke ( 'image', 'delete', $self->{_name} ); 1 };
        croak ($@) unless $ok;
    }
    delete $self->{_parent}{_images}{ $self->{_name} } if $self->{_parent};
    $self->{_destroyed} = 1;
    return;
}

sub destroy ($self) {
    return $self->delete;
}

sub DESTROY ($self) { return }

1;
