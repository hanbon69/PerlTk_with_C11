package Tk86::Labelframe;
use v5.44;
use parent 'Tk86::Frame';
use Tk86 ();

my %META = (
    %{ Tk86::Frame::_frame_base_meta () },
    '-borderwidth' => [ 'borderWidth', 'BorderWidth', 2 ],
    '-class'       => [ 'class',       'Class',       'Labelframe' ],
    '-font'        => [ 'font',        'Font',        'Helvetica -12 bold' ],
    '-labelanchor' => [ 'labelAnchor', 'LabelAnchor', 'nw' ],
    '-labelwidget' => [ 'labelWidget', 'LabelWidget', '' ],
    '-relief'      => [ 'relief',      'Relief',      'groove' ],
    '-text'        => [ 'text',        'Text',        '' ],
);

sub _frame_tk84_meta {
    my ($self) = @_;
    return ref($self) eq 'Tk86::Labelframe' ? \%META : undef;
}

sub _frame_native_foreground { return 1 }

sub new ( $class, $parent, %args ) {
    if ( $class eq 'Tk86::Labelframe' ) {
        $args{-foreground} = 'Black'
            unless exists $args{-foreground} || exists $args{-fg};
        $args{-highlightcolor} = 'Black'              unless exists $args{-highlightcolor};
        $args{-font}           = 'Helvetica -12 bold' unless exists $args{-font};
        $args{-borderwidth}    = 2
            unless exists $args{-borderwidth} || exists $args{-bd};
        $args{-relief} = 'groove' unless exists $args{-relief};
    }
    return $class->_frame_new ( $parent, 'labelframe', 'labelframe', %args );
}

sub CreateOptions {
    return ( shift->SUPER::CreateOptions, '-colormap', '-visual', '-container' );
}
1;
