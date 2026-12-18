package Tk86::Labelframe;
use v5.44;
use parent 'Tk86::Widget';

sub CreateOptions {
    return ( shift->SUPER::CreateOptions, '-colormap', '-visual', '-container' );
}
1;
