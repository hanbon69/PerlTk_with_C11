package Tk86::Tk;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use Tk86         ();

sub scaling ( $class, $factor = undef ) {
    return Tk86::invoke ( 'tk', 'scaling' ) if !defined($factor);
    Tk86::invoke ( 'tk', 'scaling', $factor );
    return;
}

our $APPNAME;

sub appname ( $class, $name = undef ) {
    if ( defined($name) ) {
        $APPNAME = $name;
        eval { Tk86::invoke ( 'tk', 'appname', $name ) };
        return $APPNAME;
    }
    my $app = eval { Tk86::invoke ( 'tk', 'appname' ) };
    if ( defined($app) && length($app) ) {
        $APPNAME = $app;
        return $app;
    }
    return $APPNAME if defined $APPNAME;
    return '';
}

sub windowingsystem ($class) {
    return Tk86::invoke ( 'tk', 'windowingsystem' );
}

sub inactive ( $class, @args ) {
    return Tk86::invoke ( 'tk', 'inactive', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub useinputmethods ( $class, $value = undef ) {
    return Tk86::invoke ( 'tk', 'useinputmethods' ) if !defined($value);
    return Tk86::invoke ( 'tk', 'useinputmethods', $value ? 1 : 0 );
}

sub caret ( $class, @args ) {
    my $result = Tk86::invoke ( 'tk', 'caret', map { Tk86::Widget::_tcl_value ($_) } @args );
    return wantarray ? Tk86::splitList ($result) : $result;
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
    my $rgb = Tk86::invoke ( 'winfo', 'rgb', '.', Tk86::Widget::_tcl_value ($color) );
    my @dark;
    for my $component ( split ' ', $rgb ) {
        my $value = int( $component / 256 * $percent / 100 );
        $value = 0   if $value < 0;
        $value = 255 if $value > 255;
        push @dark, $value;
    }
    return sprintf( '#%02x%02x%02x', @dark );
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

sub clipboardClear ($class) {
    Tk86::invoke ( 'clipboard', 'clear' );
    return;
}

sub clipboardAppend ( $class, @data ) {
    shift @data if @data && $data[0] eq '--';
    Tk86::invoke ( 'clipboard', 'append', map { Tk86::Widget::_tcl_value ($_) } @data );
    return;
}

sub clipboardGet ( $class, @args ) {
    return Tk86::invoke ( 'selection', 'get', '-selection', 'CLIPBOARD',
        map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub optionAdd ( $class, @args ) {
    Tk86::invoke ( 'option', 'add', map { Tk86::Widget::_tcl_value ($_) } @args );
    return;
}

sub optionGet ( $class, $name, $class_name = undef ) {
    my $value = Tk86::invoke (
        'option', 'get', '.',
        Tk86::Widget::_tcl_value ($name),
        Tk86::Widget::_tcl_value ( defined($class_name) ? $class_name : $name )
    );
    return length($value) ? $value : undef;
}

sub optionClear ( $class, @args ) {
    Tk86::invoke ( 'option', 'clear' );
    return;
}

sub optionReadfile ( $class, $file, $priority = 'interactive' ) {
    Tk86::invoke (
        'option',                         'readfile',
        Tk86::Widget::_tcl_value ($file), Tk86::Widget::_tcl_value ($priority)
    );
    return;
}

sub _mwm_target ( $class, @args ) {
    require Tk86::Mwm;
    require Tk86::MainWindow;
    if (   @args
        && blessed ( $args[0] )
        && eval { $args[0]->isa ('Tk86::Widget') } )
    {
        return ( shift @args, \@args );
    }
    my ($window) = Tk86::MainWindow->Existing;
    Carp::croak ('Usage $widget->mwm(...)') unless $window;
    return ( $window, \@args );
}

sub mwmDecorations ( $class, @args ) {
    my ( $widget, $rest ) = _mwm_target ( $class, @args );
    return $widget->mwm ( 'decorations', @{$rest} );
}

sub mwmIsmwmrunning ($class) {
    my ($widget) = _mwm_target ($class);
    return $widget->mwm ('ismwmrunning');
}

sub mwmProtocol ( $class, @args ) {
    my ( $widget, $rest ) = _mwm_target ( $class, @args );
    return $widget->mwm ( 'protocol', @{$rest} );
}

sub mwmTransientfor ( $class, @args ) {
    my ( $widget, $rest ) = _mwm_target ( $class, @args );
    return $widget->mwm ( 'transientfor', @{$rest} );
}

1;
