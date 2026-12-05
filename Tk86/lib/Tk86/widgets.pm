package Tk86::widgets;
use v5.44;
use Carp ();

sub import ( $class, @modules ) {
    for my $module (@modules) {
        my $file = "Tk86/$module.pm";
        require $file;
    }
    return;
}

1;
