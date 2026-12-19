package Tk86::Clipboard;
use v5.44;
use Scalar::Util qw(blessed);
require Tk86::Widget;

sub _bind_class_operation ( $mw, $class, $operation ) {
    my $method = 'clipboard' . $operation;
    $mw->bindClass (
        $class,
        "<<$operation>>",
        sub {
            my ($widget) = @_;
            $widget->$method if blessed ($widget) && $widget->can ($method);
            return 'break';
        }
    );
    return;
}

sub clipboardOperations {
    my $first = shift;
    if ( ref($first) ) {
        my $widget = eval { $first->DelegateFor ('bind') } || $first;
        for my $operation (@_) {
            my $method = 'clipboard' . $operation;
            $widget->bind (
                "<<$operation>>",
                sub {
                    my ($event_widget) = @_;
                    $event_widget->$method
                        if blessed ($event_widget) && $event_widget->can ($method);
                    return 'break';
                }
            );
        }
        return $widget;
    }
    my $mw = shift;
    for my $operation (@_) {
        _bind_class_operation ( $mw, $first, $operation );
    }
    return $first;
}

*Tk86::Widget::clipboardOperations = \&clipboardOperations;

sub clipEvents {
    return qw(Copy Cut Paste);
}

sub ClassInit ( $class, $mw ) {
    for my $operation ( $class->clipEvents ) {
        _bind_class_operation ( $mw, $class, $operation );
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
