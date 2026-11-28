package Tk::Tk86::MainWindow;
use v5.44;
use utf8;
use Carp;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

sub new ( $class, %args ) {
    Tk::Tk86::new                 ();
    Tk::Tk86::resetAfterCallbacks ();
    my $self = bless {
        _path         => '.',
        _command      => '',
        _destroyed    => 0,
        _child_counts => {},
        _children     => {},
        _images       => {},
    }, $class;
    $self->title    ( $args{-title} )    if exists $args{-title};
    $self->geometry ( $args{-geometry} ) if exists $args{-geometry};
    return $self;
}

sub title ( $self, @args ) {
    croak ("cannot set a title on a destroyed window") if $self->{_destroyed};
    return Tk::Tk86::invoke ( 'wm', 'title', '.', @args );
}

sub geometry ( $self, @args ) {
    croak ("cannot set geometry on a destroyed window") if $self->{_destroyed};
    return Tk::Tk86::invoke ( 'wm', 'geometry', '.', @args );
}

sub wmAttributes ( $self, @args ) {
    croak ("cannot call wm attributes on a destroyed window") if $self->{_destroyed};
    return Tk::Tk86::invoke ( 'wm', 'attributes', '.', @args );
}

sub update ($self) {
    croak            ("cannot update a destroyed window") if $self->{_destroyed};
    Tk::Tk86::invoke ('update');
    return $self;
}

sub updateIdletasks ($self) {
    croak            ("cannot update a destroyed window") if $self->{_destroyed};
    Tk::Tk86::invoke ( 'update', 'idletasks' );
    return $self;
}

sub mainLoop ($self) {
    croak              ("cannot run the event loop for a destroyed window") if $self->{_destroyed};
    Tk::Tk86::mainLoop ();
    return $self;
}

sub destroy ($self) {
    return if $self->{_destroyed} || $self->{_destroying};
    $self->{_destroying} = 1;
    my $ok = eval { Tk::Tk86::invoke ( 'destroy', '.' ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->{_destroying} = 0;
        croak ($error);
    }
    $self->_clear_callbacks;
    $self->_clear_variables;
    Tk::Tk86::destroy             ();
    Tk::Tk86::resetAfterCallbacks ();
    $self->{_destroying} = 0;
    $self->_mark_destroyed;
    $_->{_destroyed} = 1 for values %{ $self->{_images} };
    %{ $self->{_children} } = ();
    %{ $self->{_images} }   = ();
    return;
}

1;
