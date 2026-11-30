package Tk::Tk86::Frame;
use v5.44;
use Carp;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

sub AddScrollbars ( $self, $widget ) {
    croak ('AddScrollbars requires a widget') unless blessed ($widget);
    my %options = map { $_->[0] => $_ } $widget->configure;
    my $has_x   = exists $options{'-xscrollcommand'};
    my $has_y   = exists $options{'-yscrollcommand'};
    return $self unless $has_x || $has_y;

    require Tk::Tk86::Scrollbar;
    my $scrollbar = 'Tk::Tk86::Scrollbar';
    my $xsb =
          $has_x
        ? $scrollbar->new ( $self, -orient => 'horizontal', -command => [ 'xview', $widget ] )
        : undef;
    my $ysb =
          $has_y
        ? $scrollbar->new ( $self, -orient => 'vertical', -command => [ 'yview', $widget ] )
        : undef;

    $self->{_scrollbars_widget} = $widget;
    $self->{_xscrollbar}        = $xsb;
    $self->{_yscrollbar}        = $ysb;
    $self->{_scrollbars}        = ( $xsb ? 's' : '' ) . ( $ysb ? 'w' : '' );

    $self->Advertise   ( 'scrolled' => $widget );
    $self->Advertise   ( 'xscrollbar' => $xsb )               if $xsb;
    $self->Advertise   ( 'yscrollbar' => $ysb )               if $ysb;
    $widget->configure ( -xscrollcommand => [ 'set', $xsb ] ) if $xsb;
    $widget->configure ( -yscrollcommand => [ 'set', $ysb ] ) if $ysb;
    $self->_layout_scrollbars;
    return $self;
}

sub _layout_scrollbars ($self) {
    my $widget = $self->{_scrollbars_widget} or return;
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    my $option = $self->{_scrollbars} // '';
    return unless $xsb || $ysb;

    $widget->packForget if ( $widget->manager // '' ) eq 'pack';
    $ysb->packForget    if $ysb;
    $xsb->packForget    if $xsb;

    if ( $ysb && $option =~ /[ew]/ ) {
        $ysb->pack ( -side => ( $option =~ /w/ ? 'left' : 'right' ), -fill => 'y' );
    }
    if ( $xsb && $option =~ /[ns]/ ) {
        $xsb->pack ( -side => ( $option =~ /n/ ? 'top' : 'bottom' ), -fill => 'x' );
    }
    $widget->pack ( -side => 'top', -fill => 'both', -expand => 1 );
    return;
}

sub scrollbars ( $self, $option = undef ) {
    if ( defined($option) ) {
        croak ('invalid Tk86 scrollbar placement') unless $option =~ /\A[ns]?[ew]?\z/;
        $self->{_scrollbars} = $option;
        $self->_layout_scrollbars;
    }
    return $self->{_scrollbars};
}

sub configure ( $self, @args ) {
    if ( @args == 1 && $args[0] eq '-scrollbars' ) {
        return [ '-scrollbars', 'scrollbars', 'Scrollbars', $self->scrollbars, $self->scrollbars ];
    }
    if ( @args > 1 ) {
        my %args       = @args;
        my $scrollbars = delete $args{-scrollbars};
        if ( !%args && defined($scrollbars) ) {
            $self->scrollbars ($scrollbars);
            return $self;
        }
        my $result = $self->SUPER::configure (%args);
        $self->scrollbars ($scrollbars) if defined($scrollbars);
        return $result;
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    return $self->scrollbars if $option eq '-scrollbars';
    return $self->SUPER::cget ($option);
}

1;
