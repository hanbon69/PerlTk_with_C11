package Tk::Tk86::Clipboard;
use v5.44;
require Tk::Tk86::Widget;

sub clipboardOperations ( $mw, @operations ) {
    for my $operation (@operations) {
        my $method = 'clipboard' . $operation;
        $mw->bind ( "<<$operation>>", sub { $mw->$method } );
    }
    return;
}

*Tk::Tk86::Widget::clipboardOperations = \&clipboardOperations;

1;
