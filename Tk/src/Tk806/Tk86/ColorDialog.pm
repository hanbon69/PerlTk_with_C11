package Tk::Tk86::ColorDialog;
use v5.44;
use utf8;
use Carp;
use Time::HiRes qw(sleep);
use parent 'Tk::Tk86::Toplevel';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $color = delete $args{-color} // delete $args{-initialcolor};
    my $self  = $class->_create ( $parent, 'toplevel', 'colordialog', %args );
    $self->title     ('Color Selection');
    $self->transient ( $parent->PathName );
    $self->{_done}   = 0;
    $self->{_result} = undef;
    my $select = $self->ColorSelect ( -color => $color );
    $select->pack ( -side => 'top', -fill => 'both', -expand => 1 );
    my $buttons = $self->Frame;
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $accept = $self->Button (
        -text    => 'Accept',
        -command => sub { return $self->Accept }
    );
    my $cancel = $self->Button (
        -text    => 'Cancel',
        -command => sub { return $self->Cancel }
    );
    $accept->pack ( -side => 'left', -expand => 1, -padx => 3, -pady => 3 );
    $cancel->pack ( -side => 'left', -expand => 1, -padx => 3, -pady => 3 );
    $self->{_select} = $select;
    $self->{_accept} = $accept;
    $self->{_cancel} = $cancel;
    $self->protocol ( 'WM_DELETE_WINDOW', sub { return $self->Cancel } );
    $self->withdraw;
    return $self;
}

sub Accept ($self) {
    $self->{_result} = $self->{_select}->cget ('-color');
    $self->{_done}   = 1;
    return;
}

sub Cancel ($self) {
    $self->{_result} = 'cancel';
    $self->{_done}   = 1;
    return;
}

sub Show ( $self, @args ) {
    $self->configure (@args) if @args;
    $self->_require_alive;
    $self->{_done} = 0;
    $self->deiconify;
    Tk::Tk86::invoke ( 'grab', $self->{_path} );
    $self->{_accept}->focus;
    my $flags = Tk::Tk86::WINDOW_EVENTS | Tk::Tk86::FILE_EVENTS | Tk::Tk86::TIMER_EVENTS |
        Tk::Tk86::IDLE_EVENTS | Tk::Tk86::DONT_WAIT;
    while ( !$self->{_done} ) {
        my $events = Tk::Tk86::doOneEvent ($flags);
        sleep(0.005) unless $events;
    }
    Tk::Tk86::invoke ( 'grab', 'release', $self->{_path} ) if $self->Exists;
    $self->withdraw                                        if $self->Exists;
    return $self->{_result};
}

sub configure ( $self, %args ) {
    if ( exists $args{-color} || exists $args{-initialcolor} ) {
        my $color = exists $args{-color} ? delete $args{-color} : delete $args{-initialcolor};
        $self->{_select}->configure ( -color => $color );
    }
    return $self->SUPER::configure (%args);
}

sub cget ( $self, $option ) {
    return $self->{_select}->cget ($option)
        if $option eq '-color' || $option eq '-initialcolor' || $option eq '-color_space';
    return $self->SUPER::cget ($option);
}

1;
