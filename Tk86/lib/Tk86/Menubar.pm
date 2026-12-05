package Tk86::Menubar;
use v5.44;
use parent 'Tk86::Frame';
require Tk86::Menu;

sub new ( $class, $parent, %args ) {
    return $class->_create ( $parent, 'frame', 'menubar', %args );
}

1;
