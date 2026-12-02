package Tk::Tk86::FloatEntry;
use v5.44;
use parent 'Tk::Tk86::Entry';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    $args{-highlightthickness} //= 0;
    my $command = delete $args{-command};
    my $value   = delete $args{-value};
    my $self    = $class->_create ( $parent, 'entry', 'floatEntry', %args );
    $self->{_float_command} = $command;
    $self->value ($value) if defined($value);
    $self->bind  ( '<Return>',  sub { $self->invoke } );
    $self->bind  ( '<FocusIn>', sub { $self->FocusIn } );
    return $self;
}

sub value ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->delete    ( 0, 'end' );
        $self->insert    ( 0, $value );
        $self->selection ( 'from', 0 );
        $self->selection ( 'to',   'end' );
    }
    return $self->get;
}

sub invoke ($self) {
    my $value    = $self->get;
    my $callback = $self->{_float_command};
    if ( ref($callback) eq 'CODE' ) {
        $callback-> ( $self, $value );
    }
    elsif ( defined($callback) && length($callback) ) {
        Tk::Tk86::invoke ( $callback, $value );
    }
    return $value;
}

sub post ( $self, $x, $y, $width = undef, $height = undef ) {
    $width  //= $self->ReqWidth;
    $height //= $self->ReqHeight;
    $self->place (
        -x          => $x,
        -y          => $y,
        -width      => $width,
        -height     => $height,
        -bordermode => 'ignore',
    );
    $self->lift;
    $self->focus;
    return $self;
}

sub unpost ($self) {
    Tk::Tk86::invoke ( 'place', 'forget', $self->PathName );
    return $self;
}

sub FocusIn ($self) {
    $self->focus;
    $self->selection ( 'from', 0 );
    $self->selection ( 'to',   'end' );
    $self->icursor   ('end');
    return;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -value -command -highlightthickness ) );

1;
