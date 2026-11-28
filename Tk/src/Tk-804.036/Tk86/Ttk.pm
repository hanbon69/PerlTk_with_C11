package Tk::Tk86::Ttk;
use v5.44;
use Tk::Tk86 ();

sub require_ttk ($class) {
    return 1 if Tk::Tk86::eval ('llength [info commands ttk::button]');
    Tk::Tk86::eval ('lappend auto_path $tk_library; source [file join $tk_library ttk ttk.tcl]');
    return 1;
}

sub setTheme ( $class, $theme ) {
    $class->require_ttk;
    return Tk::Tk86::invoke ( 'ttk::style', 'theme', 'use', $theme );
}

sub theme ( $class, $theme = undef ) {
    $class->require_ttk;
    return Tk::Tk86::invoke ( 'ttk::style', 'theme', 'use' ) if !defined($theme);
    return $class->setTheme ($theme);
}

sub themes ($class) {
    $class->require_ttk;
    return Tk::Tk86::splitList ( Tk::Tk86::eval ('ttk::themes') );
}

sub style ( $class, $name ) {
    $class->require_ttk;
    require Tk::Tk86::Ttk::Style;
    return Tk::Tk86::Ttk::Style->new ($name);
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
