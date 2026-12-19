package Tk86::Labelframe;
use v5.44;
use parent 'Tk86::Frame';
use Tk86 ();

sub _frame_native_foreground { return 1 }

sub new ( $class, $parent, %args ) {
    return $class->_frame_new ( $parent, 'labelframe', 'labelframe', %args );
}

sub CreateOptions {
    return ( shift->SUPER::CreateOptions, '-colormap', '-visual', '-container' );
}
1;
