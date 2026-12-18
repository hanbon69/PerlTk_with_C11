package Tk86::Wm;
use v5.44;
use Carp ();
use Tk86 ();

my @SUBCOMMANDS = qw(
    aspect attributes client colormapwindows command deiconify focusmodel forget
    frame geometry grid group iconbitmap iconify iconimage iconmask iconname
    capture release
    iconphoto iconposition iconwindow manage maxsize minsize overrideredirect
    positionfrom protocol resizable sizefrom stackorder state title tracing
    transient withdraw wrapper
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

my %WM_LIST_QUERY = map { $_ => 1 } qw(stackorder iconposition client colormapwindows grid);

sub wm {
    my $self       = shift;
    my $subcommand = shift;
    if ( defined($subcommand) && $subcommand eq 'tracing' ) {
        return Tk86::invoke ( 'wm', 'tracing', map { Tk86::Widget::_tcl_value ($_) } @_ );
    }
    my $result = Tk86::invoke_list ( 'wm', $subcommand, $self->PathName,
        map { Tk86::Widget::_tcl_value ($_) } @_ );
    if ( defined($subcommand) && $WM_LIST_QUERY{$subcommand} ) {
        return Tk86::list_result ($result);
    }
    return $result;
}

*Tk86::Widget::wm = \&wm;

install_methods (__PACKAGE__);

sub protocol ( $self, $name, $callback = undef ) {
    $self->_require_alive;
    my $callbacks = $self->{_protocol_callbacks} //= {};
    if ( !defined($callback) ) {
        return $callbacks->{$name}[1] if $callbacks->{$name};
        return Tk86::invoke ( 'wm', 'protocol', $self->{_path}, $name );
    }
    my $command =
        ref($callback) eq 'CODE'
        ? Tk86::callback ($callback)
        : $callback;
    my $ok = eval {
        Tk86::invoke ( 'wm', 'protocol', $self->{_path}, $name, $command );
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($command) if ref($callback) eq 'CODE';
        croak ($error);
    }
    if ( my $old = delete $callbacks->{$name} ) {
        $self->_delete_callback ( $old->[0] );
    }
    if ( ref($callback) eq 'CODE' ) {
        $callbacks->{$name} = [ $command, $callback ];
    }
    return;
}

sub install_methods ( $package = __PACKAGE__ ) {
    no strict 'refs';
    for my $subcommand (@SUBCOMMANDS) {
        my $method = $package . '::' . $subcommand;
        next if defined &{$method};
        next if $package ne __PACKAGE__ && $package->can ($subcommand);
        *{$method} = sub {
            my $self = shift;
            return $self->wm ( $subcommand, @_ );
        };
    }
    my $protocol = $package . '::protocol';
    *{$protocol} = \&protocol if !defined &{$protocol};
    return;
}

sub Populate ( $cw, $args = undef ) {
    if ( ref($cw) && $cw->can ('ConfigSpecs') ) {
        my $ok = eval {
            $cw->ConfigSpecs (
                '-overanchor' => [ 'PASSIVE', undef, undef, undef ],
                '-popanchor'  => [ 'PASSIVE', undef, undef, undef ],
                '-popover'    => [ 'PASSIVE', undef, undef, undef ],
            );
            1;
        };
    }
    return;
}

sub SetBindtags ($self) {
    $self->bindtags ( [ ref($self), $self, 'all' ] );
    return $self;
}

sub AnchorAdjust ( $anchor, $x, $y, $width, $height ) {
    $anchor = 'c' unless defined($anchor) && length($anchor);
    $y += $anchor =~ /s/ ? $height : $anchor =~ /n/ ? 0 : $height / 2;
    $x += $anchor =~ /e/ ? $width  : $anchor =~ /w/ ? 0 : $width / 2;
    return ( $x, $y );
}

sub iconposition ( $self, @args ) {
    if ( @args == 1 ) {
        my $value = $args[0];
        if ( defined($value) && $value =~ /\A(\d+),(\d+)\z/ ) {
            return $self->wm ( 'iconposition', $1, $2 );
        }
        if ( defined($value) && $value =~ /\A([+-])(\d+)([+-])(\d+)\z/ ) {
            my $x = $1 eq '-' ? $self->winfo ('screenwidth') - $2  : $2;
            my $y = $3 eq '-' ? $self->winfo ('screenheight') - $4 : $4;
            return $self->wm ( 'iconposition', $x, $y );
        }
    }
    return $self->wm ( 'iconposition', @args );
}

sub Popup ( $self, @args ) {
    $self->configure (@args) if @args;
    $self->updateIdletasks;
    my ( $mw, $mh ) = ( $self->ReqWidth, $self->ReqHeight );
    my ( $rx, $ry, $rw, $rh ) = ( 0, 0, 0, 0 );
    my $base = $self->cget ('-popover');
    if ( defined($base) && length("$base") ) {
        if ( !ref($base) && $base eq 'cursor' ) {
            my @pointer = Tk86::splitList ( $self->winfo ('pointerxy') );
            ( $rx, $ry ) = @pointer;
        }
        else {
            my $widget =
                ref($base)
                ? $base
                : $self->MainWindow->_find_widget ("$base");
            if ($widget) {
                $rx = $widget->rootx;
                $ry = $widget->rooty;
                $rw = $widget->winfo ('width');
                $rh = $widget->winfo ('height');
            }
        }
    }
    else {
        $rx = -$self->winfo ('vrootx');
        $ry = -$self->winfo ('vrooty');
        $rw = $self->winfo ('screenwidth');
        $rh = $self->winfo ('screenheight');
    }
    my ( $x, $y ) = AnchorAdjust ( $self->cget ('-overanchor'), $rx, $ry, $rw, $rh );
    ( $x, $y ) = AnchorAdjust ( $self->cget ('-popanchor'), $x, $y, -$mw, -$mh );
    $x = 0 if $x < 0;
    $y = 0 if $y < 0;
    $x = 0 if $mw > $self->winfo ('screenwidth');
    $y = 0 if $mh > $self->winfo ('screenheight');
    $self->Post ( $x, $y );
    $self->update;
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

sub FullScreen ( $self, $over = undef ) {
    my $top    = $self->toplevel;
    my $width  = $self->winfo ('screenwidth');
    my $height = $self->winfo ('screenheight');
    $top->overrideredirect ( $over & 1 ) if defined($over);
    $top->geometry         ("${width}x${height}+0+0");
    $top->deiconify;
    Tk86::invoke ( 'raise', $top->PathName );
    return $self;
}

*Tk86::Widget::iconposition     = \&iconposition;
*Tk86::Widget::Popup            = \&Popup;
*Tk86::Widget::WmDeleteWindow   = \&WmDeleteWindow;
*Tk86::Widget::MoveResizeWindow = \&MoveResizeWindow;
*Tk86::Widget::Post             = \&Post;
*Tk86::Widget::FullScreen       = \&FullScreen;

1;
