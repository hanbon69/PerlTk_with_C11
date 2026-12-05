package Tk::Tk86::Wm;
use v5.44;
use Carp     ();
use Tk::Tk86 ();

my @SUBCOMMANDS = qw(
    aspect attributes client colormapwindows command deiconify focusmodel frame
    geometry group iconbitmap iconify iconimage iconmask iconname iconphoto
    iconwindow maxsize minsize overrideredirect positionfrom protocol resizable
    sizefrom stackorder state title transient withdraw wrapper
);

for my $subcommand (@SUBCOMMANDS) {
    my $method = 'wm' . ucfirst($subcommand);
    no strict 'refs';
    *{$method} = sub {
        my $self = shift;
        return $self->wm ( $subcommand, @_ );
    };
    *{"Tk::Tk86::Widget::$method"} = \&{$method};
}

sub wm {
    my $self       = shift;
    my $subcommand = shift;
    return Tk::Tk86::invoke ( 'wm', $subcommand, $self->PathName,
        map { Tk::Tk86::Widget::_tcl_value ($_) } @_ );
}

*Tk::Tk86::Widget::wm = \&wm;

sub SetBindtags ($self) {
    $self->bindtags ( [ ref($self), $self, 'all' ] );
    return $self;
}

sub WmDeleteWindow ($self) {
    my $callback = $self->protocol ('WM_DELETE_WINDOW');
    if ( ref($callback) eq 'CODE' ) {
        $callback-> ($self);
    }
    else {
        $self->destroy;
    }
    return;
}

sub MoveResizeWindow ( $self, $x, $y, $width, $height ) {
    $self->withdraw;
    $self->geometry ( $width . 'x' . $height . '+' . $x . '+' . $y );
    $self->deiconify;
    return $self;
}

sub Post ( $self, $x, $y ) {
    $self->geometry ( '+' . int($x) . '+' . int($y) );
    $self->deiconify;
    $self->raise;
    return $self;
}

sub FullScreen ( $self, $over = 0 ) {
    $self->overrideredirect ($over) if $over;
    $self->geometry         ( '+' . 0 . '+' . 0 );
    $self->deiconify;
    return $self;
}

1;
