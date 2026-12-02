package Tk::Tk86::ReindexedROText;
use v5.44;
use parent 'Tk::Tk86::ReindexedText';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    $args{-state} //= 'disabled';
    return $class->SUPER::new ( $parent, %args );
}

1;
