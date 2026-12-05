package Tk::Tk86::Menubar;
use v5.44;
use parent 'Tk::Tk86::Frame';
require Tk::Tk86::Menu;

sub new ( $class, $parent, %args ) {
    return $class->_create ( $parent, 'frame', 'menubar', %args );
}

1;
