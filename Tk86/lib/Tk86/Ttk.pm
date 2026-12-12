package Tk86::Ttk;
use v5.44;
use Carp ();
use Tk86 ();

sub require_ttk ($class) {
    return 1 if Tk86::eval ('llength [info commands ttk::button]');
    Tk86::eval ('lappend auto_path $tk_library; source [file join $tk_library ttk ttk.tcl]');
    return 1;
}

sub setTheme ( $class, $theme ) {
    $class->require_ttk;
    return Tk86::invoke ( 'ttk::style', 'theme', 'use', $theme );
}

sub theme ( $class, $theme = undef ) {
    $class->require_ttk;
    return Tk86::invoke ( 'ttk::style', 'theme', 'use' ) if !defined($theme);
    return $class->setTheme ($theme);
}

sub themes ($class) {
    $class->require_ttk;
    return Tk86::splitList ( Tk86::eval ('ttk::themes') );
}

sub style ( $class, $name ) {
    $class->require_ttk;
    require Tk86::Ttk::Style;
    return Tk86::Ttk::Style->new ($name);
}

sub themeNames ($class) {
    $class->require_ttk;
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'theme', 'names' ) );
}

sub themeCreate ( $class, $name, $parent = undef ) {
    $class->require_ttk;
    Tk86::invoke ( 'ttk::style', 'theme', 'create', $name,
        defined($parent) ? ( '-parent', $parent ) : () );
    return $name;
}

sub themeSettings ( $class, $name, $script = undef ) {
    $class->require_ttk;
    if ( !defined($script) ) {
        Tk86::invoke ( 'ttk::style', 'theme', 'settings', $name, '' );
        return $name;
    }
    return $script-> ( $class, $name ) if ref($script) eq 'CODE';
    return Tk86::invoke ( 'ttk::style', 'theme', 'settings', $name,
        Tk86::Widget::_tcl_value ($script) );
}

sub elementNames ($class) {
    $class->require_ttk;
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'element', 'names' ) );
}

sub elementCreate ( $class, $name, @args ) {
    $class->require_ttk;
    Tk86::invoke ( 'ttk::style', 'element', 'create', $name,
        map { Tk86::Widget::_tcl_value ($_) } @args );
    return $name;
}

sub elementConfigure ( $class, $name, @args ) {
    $class->require_ttk;
    Carp::croak ('ttk element options does not accept option arguments')
        if @args;
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'element', 'options', $name ) );
}

sub elementOptions ( $class, $name, @args ) {
    return $class->elementConfigure ( $name, @args );
}

sub layout ( $class, $style, @args ) {
    $class->require_ttk;
    return Tk86::invoke ( 'ttk::style', 'layout', $style,
        map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub styleConfigure ( $class, $style, %args ) {
    return $class->style ($style)->configure (%args);
}

sub styleMap ( $class, $style, @args ) {
    return $class->style ($style)->map (@args);
}

sub styleLookup ( $class, $style, $option, $state = undef ) {
    return $class->style ($style)->lookup ( $option, $state );
}

sub styleLayout ( $class, $style, @args ) {
    return $class->style ($style)->layout (@args);
}

1;
