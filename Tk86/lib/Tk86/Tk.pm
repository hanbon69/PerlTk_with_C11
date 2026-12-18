package Tk86::Tk;
use v5.44;
use Carp ();
use Tk86 ();

sub scaling ( $class, $factor = undef ) {
    return Tk86::invoke ( 'tk', 'scaling' ) if !defined($factor);
    Tk86::invoke ( 'tk', 'scaling', $factor );
    return Tk86::invoke ( 'tk', 'scaling' );
}

our $APPNAME;

sub appname ( $class, $name = undef ) {
    if ( defined($name) ) {
        $APPNAME = $name;
        return $APPNAME;
    }
    return $APPNAME if defined $APPNAME;
    return Tk86::invoke ( 'tk', 'appname' );
}

sub windowingsystem ($class) {
    return Tk86::invoke ( 'tk', 'windowingsystem' );
}

sub inactive ( $class, $milliseconds = undef ) {
    return Tk86::invoke ( 'tk', 'inactive', defined($milliseconds) ? $milliseconds : () );
}

sub useinputmethods ( $class, $value = undef ) {
    return Tk86::invoke ( 'tk', 'useinputmethods' ) if !defined($value);
    return Tk86::invoke ( 'tk', 'useinputmethods', $value ? 1 : 0 );
}

sub caret ( $class, @args ) {
    return Tk86::invoke ( 'tk', 'caret', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub busy ( $class, @args ) {
    return Tk86::invoke ( 'tk', 'busy', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub fontchooser ( $class, @args ) {
    return Tk86::invoke ( 'tk', 'fontchooser', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub setPalette ( $class, @args ) {
    if ( @args == 1 && ref( $args[0] ) eq 'HASH' ) {
        @args = %{ $args[0] };
    }
    elsif ( @args == 1 && ref( $args[0] ) eq 'ARRAY' ) {
        @args = @{ $args[0] };
    }
    return Tk86::invoke ( 'tk_setPalette', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub bisque ($class) {
    return Tk86::invoke ('tk_bisque');
}

sub darken ( $class, $color, $percent ) {
    return Tk86::invoke ( 'tk::Darken', $color, $percent );
}

sub messageBox ( $class, %args ) {
    return Tk86::invoke ( 'tk_messageBox', Tk86::Widget::_options (%args) );
}

sub getOpenFile ( $class, %args ) {
    return Tk86::invoke ( 'tk_getOpenFile', Tk86::Widget::_options (%args) );
}

sub getSaveFile ( $class, %args ) {
    return Tk86::invoke ( 'tk_getSaveFile', Tk86::Widget::_options (%args) );
}

sub chooseDirectory ( $class, %args ) {
    return Tk86::invoke ( 'tk_chooseDirectory', Tk86::Widget::_options (%args) );
}

sub chooseColor ( $class, %args ) {
    return Tk86::invoke ( 'tk_chooseColor', Tk86::Widget::_options (%args) );
}

sub dialog ( $class, $window, $title, $text, $bitmap, $default, @buttons ) {
    return Tk86::invoke ( 'tk_dialog', $window, $title, $text, $bitmap, $default, @buttons );
}

1;
