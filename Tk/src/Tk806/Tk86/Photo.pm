package Tk::Tk86::Photo;
use v5.44;
use utf8;
use Carp;
use Tk::Tk86 ();

my $AUTO_NAME = 0;
our $AUTOLOAD;

sub new ( $class, $parent, %args ) {
    croak ("parent must be a Tk::Tk86::Widget")
        unless blessed ($parent) && $parent->isa ('Tk::Tk86::Widget');

    my $name = delete( $args{-name} ) // 'perlPhoto' . ++$AUTO_NAME;
    Tk::Tk86::invoke ( 'image', 'create', 'photo', $name, Tk::Tk86::Widget::_options (%args) );
    my $self = bless {
        _parent    => $parent,
        _name      => $name,
        _destroyed => 0,
    }, $class;
    $parent->{_images}{$name} = $self;
    return $self;
}

sub _require_alive ($self) {
    croak ("cannot operate on a destroyed image") if $self->{_destroyed};
    return;
}

sub _image_value ($value) {
    return $value->{_name}
        if blessed ($value) && $value->isa ('Tk::Tk86::Photo');
    return Tk::Tk86::Widget::_tcl_value ($value);
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->_dispatch ( $method, @args );
}

sub _dispatch ( $self, $method, @args ) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( $self->{_name}, $method, map { _image_value ($_) } @args );
}

sub configure ( $self, %args ) {
    $self->_require_alive;
    Tk::Tk86::invoke ( $self->{_name}, 'configure', Tk::Tk86::Widget::_options (%args) );
    return $self;
}

sub cget ( $self, $option ) {
    return $self->_dispatch ( 'cget', $option );
}

sub data ( $self, @args ) {
    $self->_require_alive;
    return Tk::Tk86::binaryInvoke ( $self->{_name}, 'data', map { _image_value ($_) } @args );
}

sub Name   ($self) { return $self->{_name} }
sub width  ($self) { return Tk::Tk86::invoke ( 'image', 'width',  $self->{_name} ) }
sub height ($self) { return Tk::Tk86::invoke ( 'image', 'height', $self->{_name} ) }

sub formats ($self) {
    return qw(PNG GIF PPM);
}

sub delete ($self) {
    return if $self->{_destroyed};
    Tk::Tk86::invoke ( 'image', 'delete', $self->{_name} );
    delete $self->{_parent}{_images}{ $self->{_name} } if $self->{_parent};
    $self->{_destroyed} = 1;
    return;
}

sub destroy ($self) {
    return $self->delete;
}

sub DESTROY ($self) { return }

1;
