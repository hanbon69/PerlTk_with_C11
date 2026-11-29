package Tk::Tk86::Scrolled;
use v5.44;
use utf8;
use Carp;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

our $AUTOLOAD;

sub new ( $class, $parent, $type, %args ) {
    my $scrollbars = delete $args{-scrollbars} // 'se';
    my $self       = $class->_create ( $parent, 'frame', 'scrolled' );
    my $file       = "Tk/Tk86/$type.pm";
    require $file;
    my $widgetClass = "Tk::Tk86::$type";
    my $widget      = $widgetClass->new ( $self, %args );
    require Tk::Tk86::Scrollbar;
    my $scrollbarClass = 'Tk::Tk86::Scrollbar';
    my $xscrollbar =
        $scrollbarClass->new ( $self, -orient => 'horizontal', -command => [ 'xview', $widget ] );
    my $yscrollbar =
        $scrollbarClass->new ( $self, -orient => 'vertical', -command => [ 'yview', $widget ] );
    $self->{_scrolled}   = $widget;
    $self->{_xscrollbar} = $xscrollbar;
    $self->{_yscrollbar} = $yscrollbar;
    $self->{_scrollbars} = $scrollbars;
    $self->Advertise ( 'scrolled'   => $widget );
    $self->Advertise ( 'xscrollbar' => $xscrollbar );
    $self->Advertise ( 'yscrollbar' => $yscrollbar );
    $self->_layout;
    return $self;
}

sub Advertise ( $self, $name, $widget = undef ) {
    if ( defined($widget) ) {
        $self->{_advertised}{$name} = $widget;
    }
    return $self->{_advertised}{$name};
}

sub Subwidget ( $self, $name ) {
    return $self->{_advertised}{$name};
}

sub _forget ( $self, $widget ) {
    Tk::Tk86::invoke ( 'pack', 'forget', $widget->PathName );
    return;
}

sub _layout ($self) {
    my $widget = $self->{_scrolled};
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    my $option = $self->{_scrollbars};
    $self->_forget ($_) for ( $widget, $xsb, $ysb );
    my $horizontal = $option =~ /[ns]/;
    my $vertical   = $option =~ /[ew]/;
    $widget->pack ( -side => 'top', -fill => 'both', -expand => 1 );

    if ($horizontal) {
        $xsb->pack         ( -side => ( $option =~ /n/ ? 'top' : 'bottom' ), -fill => 'x' );
        $widget->configure ( -xscrollcommand => [ 'set', $xsb ] );
    }
    else {
        $widget->configure ( -xscrollcommand => '' );
    }
    if ($vertical) {
        $ysb->pack         ( -side => ( $option =~ /w/ ? 'left' : 'right' ), -fill => 'y' );
        $widget->configure ( -yscrollcommand => [ 'set', $ysb ] );
    }
    else {
        $widget->configure ( -yscrollcommand => '' );
    }
    return;
}

sub scrollbars ( $self, $option = undef ) {
    if ( defined($option) ) {
        croak ('invalid Tk86 scrollbar placement') unless $option =~ /\A[ns]?[ew]?\z/;
        $self->{_scrollbars} = $option;
        $self->_layout;
    }
    return $self->{_scrollbars};
}

sub configure ( $self, %args ) {
    $self->_require_alive;
    my $scrollbars = delete $args{-scrollbars};
    $self->{_scrolled}->configure (%args) if %args;
    $self->scrollbars ($scrollbars) if defined($scrollbars);
    return $self;
}

sub cget ( $self, $option ) {
    return $self->scrollbars if $option eq '-scrollbars';
    return $self->{_scrolled}->cget ($option);
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_scrolled}->$method (@args);
}

sub DESTROY ($self) { return }

1;
