package Tk::Tk86::Photo;
use v5.44;
use parent 'Tk::Tk86::Image';

sub _image_type ($class) { return 'photo' }

sub formats ($self) {
    return qw(PNG GIF PPM);
}

1;
