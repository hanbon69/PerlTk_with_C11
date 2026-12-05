package Tk86::ReindexedText;
use v5.44;
use parent 'Tk86::Text';
use Tk86::Reindex ();

sub new ( $class, $parent, %args ) {
    return $class->_create ( $parent, 'text', 'text', %args );
}

1;
