package Tk::Tk86::Adjuster;
use v5.44;
use parent 'Tk::Tk86::Frame';
use Tk::Tk86         ();
use Tk::Tk86::Button ();
use Tk::Tk86::Frame  ();

sub new ( $class, $parent, %args ) {
    my $widget = delete $args{-widget};
    my $side   = delete $args{-side} // 'top';
    my $self   = $class->_create ( $parent, 'frame', 'adjuster' );
    my $sep    = Tk::Tk86::Frame->new ( $self, -bd => 1, -relief => 'sunken' );
    my $button = Tk::Tk86::Button->new (
        $self,
        -text   => '...',
        -width  => 3,
        -height => 1,
        -relief => 'raised',
    );
    $sep->pack    ( -side => 'left', -expand => 1, -fill => 'both' );
    $button->pack ( -side => 'right' );
    $self->{_slave} = $widget;
    $self->{_side}  = $side;
    return $self;
}

sub slave ($self) { return $self->{_slave} }

sub side ( $self, $value = undef ) {
    $self->{_side} = $value if defined($value);
    return $self->{_side};
}

sub vert ($self) {
    my $side = $self->{_side};
    return 1  if $side eq 'left';
    return -1 if $side eq 'right';
    return 0;
}

sub packed ( $self, $widget = undef, %args ) {
    $widget //= $self->{_slave};
    return unless $widget;
    $widget->pack ( %args, -fill => ( $self->vert ? 'y' : 'x' ) );
    return;
}

sub packAdjust ( $self, %args ) {
    my $widget = $self->{_slave} or return;
    $widget->pack ( -side => 'top', -expand => 1,   -fill => 'both' ) unless $widget->manager;
    $self->pack   ( -side => 'top', -fill   => 'x', %args );
    return $self;
}

sub gridded ( $self, @args ) {
    $self->{_slave}->grid (@args) if $self->{_slave};
    return;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -widget -side -delay -background -foreground -restore ) );

1;
