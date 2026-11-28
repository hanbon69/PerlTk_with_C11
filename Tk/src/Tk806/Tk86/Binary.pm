package Tk::Tk86::Binary;
use v5.44;

sub new ( $class, $value ) {
    my $copy = defined($value) ? $value : '';
    utf8::encode ($copy);
    return bless \$copy, $class;
}

1;
