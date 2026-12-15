package Tk86::MainWindow;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Widget';
use Scalar::Util qw(weaken);
use Tk86         ();
use Tk86::Wm     ();

my @WINDOWS;

sub new ( $class, %args ) {
    Tk86::new                 ();
    Tk86::resetAfterCallbacks ();
    Tk86::resetFileEvents     ();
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
    push @WINDOWS, $self;
    weaken ( $WINDOWS[-1] );
    return $self;
}

sub Existing {
    my @live;
    for my $window (@WINDOWS) {
        next unless defined($window) && $window->Exists;
        push @live, $window;
    }
    @WINDOWS = ();
    for my $window (@live) {
        push @WINDOWS, $window;
        weaken ( $WINDOWS[-1] );
    }
    return @live;
}

sub FindMenu ( $self, $char = undef ) {
    return $self->_find_menu_child ($char);
}

sub title ( $self, @args ) {
    croak ("cannot set a title on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'title', '.', @args );
}

sub geometry ( $self, @args ) {
    croak ("cannot set geometry on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'geometry', '.', @args );
}

sub wmAttributes ( $self, @args ) {
    croak ("cannot call wm attributes on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'attributes', '.', @args );
}

sub wmManage ($self) {
    croak ("cannot manage a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'manage', '.' );
}

sub wmForget ($self) {
    croak ("cannot forget a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'forget', '.' );
}

sub wmStackorder ( $self, @args ) {
    croak ("cannot query stack order on a destroyed window") if $self->{_destroyed};
    return Tk86::splitList ( Tk86::invoke ( 'wm', 'stackorder', '.', @args ) );
}

sub wmIconphoto ( $self, @args ) {
    croak ("cannot set iconphoto on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'iconphoto', '.', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub tk ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub scaling ( $self, $factor = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->scaling ($factor);
}

sub appname ( $self, $name = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->appname ($name);
}

sub windowingsystem ($self) {
    require Tk86::Tk;
    return Tk86::Tk->windowingsystem;
}

sub inactive ( $self, $milliseconds = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->inactive ($milliseconds);
}

sub useinputmethods ( $self, $value = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->useinputmethods ($value);
}

sub caret ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->caret ( $self->PathName, @args );
}

sub setPalette ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->setPalette (@args);
}

sub messageBox ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->messageBox (%args);
}

sub getOpenFile ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->getOpenFile (%args);
}

sub getSaveFile ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->getSaveFile (%args);
}

sub chooseDirectory ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->chooseDirectory (%args);
}

sub chooseColor ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->chooseColor (%args);
}

sub dialog ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->dialog ( $self->PathName, @args );
}

sub update ($self) {
    croak        ("cannot update a destroyed window") if $self->{_destroyed};
    Tk86::invoke ('update');
    return $self;
}

sub updateIdletasks ($self) {
    croak        ("cannot update a destroyed window") if $self->{_destroyed};
    Tk86::invoke ( 'update', 'idletasks' );
    return $self;
}

sub mainLoop ($self) {
    croak          ("cannot run the event loop for a destroyed window") if $self->{_destroyed};
    Tk86::mainLoop ();
    return $self;
}

sub destroy ($self) {
    return if $self->{_destroyed} || $self->{_destroying};
    $self->{_destroying} = 1;
    my $ok = eval { Tk86::invoke ( 'destroy', '.' ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->{_destroying} = 0;
        croak ($error);
    }
    $self->_run_on_destroy_tree;
    $self->_clear_callbacks;
    $self->_clear_variables;
    Tk86::destroy ();
    $self->{_destroying} = 0;
    $self->_mark_destroyed;
    $_->{_destroyed} = 1 for values %{ $self->{_images} };
    %{ $self->{_children} } = ();
    %{ $self->{_images} }   = ();
    return;
}

1;
