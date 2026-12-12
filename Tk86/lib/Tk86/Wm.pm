package Tk86::Wm;
use v5.44;
use Carp ();
use Tk86 ();

my @SUBCOMMANDS = qw(
    aspect attributes client colormapwindows command deiconify focusmodel forget
    frame geometry grid group iconbitmap iconify iconimage iconmask iconname
    iconphoto iconposition iconwindow manage maxsize minsize overrideredirect
    positionfrom protocol resizable sizefrom stackorder state title transient
    withdraw wrapper
);

for my $subcommand (@SUBCOMMANDS) {
    my $method = 'wm' . ucfirst($subcommand);
    no strict 'refs';
    *{$method} = sub {
        my $self = shift;
        return $self->wm ( $subcommand, @_ );
    };
    *{"Tk86::Widget::$method"} = \&{$method};
}

sub wm {
    my $self       = shift;
    my $subcommand = shift;
    return Tk86::invoke ( 'wm', $subcommand, $self->PathName,
        map { Tk86::Widget::_tcl_value ($_) } @_ );
}

*Tk86::Widget::wm = \&wm;

sub SetBindtags ($self) {
    $self->bindtags ( [ ref($self), $self, 'all' ] );
    return $self;
}

sub WmDeleteWindow ($self) {
    my $top      = $self->toplevel;
    my $callback = $top->protocol ('WM_DELETE_WINDOW');
    if ( ref($callback) eq 'CODE' ) {
        $callback-> ($top);
    }
    else {
        $top->destroy;
    }
    return;
}

sub MoveResizeWindow ( $self, $x, $y, $width, $height ) {
    my $top = $self->toplevel;
    $top->withdraw;
    $top->geometry ( $width . 'x' . $height . '+' . $x . '+' . $y );
    $top->deiconify;
    return $self;
}

sub Post ( $self, $x, $y ) {
    my $top = $self->toplevel;
    $top->geometry ( '+' . int($x) . '+' . int($y) );
    $top->deiconify;
    Tk86::invoke ( 'raise', $top->PathName );
    return $self;
}

sub FullScreen ( $self, $over = 0 ) {
    my $top = $self->toplevel;
    $top->overrideredirect ($over) if $over;
    $top->geometry         ( '+' . 0 . '+' . 0 );
    $top->deiconify;
    return $self;
}

*Tk86::Widget::WmDeleteWindow   = \&WmDeleteWindow;
*Tk86::Widget::MoveResizeWindow = \&MoveResizeWindow;
*Tk86::Widget::Post             = \&Post;
*Tk86::Widget::FullScreen       = \&FullScreen;

1;
