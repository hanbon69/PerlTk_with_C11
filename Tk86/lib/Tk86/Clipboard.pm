package Tk86::Clipboard;
use v5.44;
require Tk86::Widget;

sub clipboardOperations ( $mw, @operations ) {
    for my $operation (@operations) {
        my $method = 'clipboard' . $operation;
        $mw->bind ( "<<$operation>>", sub { $mw->$method } );
    }
    return;
}

*Tk86::Widget::clipboardOperations = \&clipboardOperations;

sub clipEvents {
    return qw(Copy Cut Paste);
}

sub ClassInit ( $class, $mw ) {
    require Tk86::Ev;
    for my $operation ( $class->clipEvents ) {
        my $method = 'clipboard' . $operation;
        $mw->bindClass (
            $class,
            "<<$operation>>",
            [
                sub {
                    my ($path) = @_;
                    my $widget = $mw->MainWindow->_find_widget ($path);
                    $widget->$method if $widget && $widget->can ($method);
                    return;
                },
                Tk86::Ev->new ('W'),
            ]
        );
    }
    return $class;
}

*Tk86::Clipboard::clipboardCopy  = \&Tk86::Widget::clipboardCopy;
*Tk86::Clipboard::clipboardCut   = \&Tk86::Widget::clipboardCut;
*Tk86::Clipboard::clipboardGet   = \&Tk86::Widget::clipboardGet;
*Tk86::Clipboard::clipboardPaste = \&Tk86::Widget::clipboardPaste;
*Tk86::Clipboard::clipboardSet   = \&Tk86::Widget::clipboardSet;
*Tk86::Clipboard::deleteSelected = \&Tk86::Widget::deleteSelected;
*Tk86::Clipboard::getSelected    = \&Tk86::Widget::getSelected;

1;
