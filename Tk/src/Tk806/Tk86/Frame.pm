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

    my $corner = Tk::Tk86::Frame->new ( $self, -bd => 0, -highlightthickness => 0 );
    $self->{_corner}            = $corner;
    $self->{_scrollbars_widget} = $widget;
    $self->{_xscrollbar}        = $xsb;
    $self->{_yscrollbar}        = $ysb;
    $self->{_scrollbars}        = ( $xsb ? 's' : '' ) . ( $ysb ? 'w' : '' );
    $self->{_needed}            = { x => 1, y => 1 };
    $self->{_in_layout}         = 0;

    $self->Advertise ( 'scrolled'   => $widget );
    $self->Advertise ( 'xscrollbar' => $xsb ) if $xsb;
    $self->Advertise ( 'yscrollbar' => $ysb ) if $ysb;
    $self->Advertise ( 'corner'     => $corner );
    $self->_layout_scrollbars;
    return $self;
}

sub _scrollbar_set ( $self, $axis, @args ) {
    my $scrollbar = $axis eq 'x' ? $self->{_xscrollbar} : $self->{_yscrollbar};
    Tk::Tk86::invoke ( $scrollbar->PathName, 'set', @args );
    my ( $first, $last ) = @args;
    my $needed = 1;
    if ( defined($first) && defined($last) && $first <= 0 && $last >= 1 ) {
        $needed = 0;
    }
    $self->{_needed}{$axis} = $needed;
    $self->_apply_scrollbar_visibility unless $self->{_in_layout};
    $self->_place_corner               unless $self->{_in_layout};
    return;
}

sub _pack_scrollbar ( $self, $axis ) {
    my $option = $self->{_scrollbars} // '';
    if ( $axis eq 'x' ) {
        $self->{_xscrollbar}->pack (
            -side => ( $option =~ /n/ ? 'top' : 'bottom' ),
            -fill => 'x'
        );
    }
    else {
        $self->{_yscrollbar}->pack (
            -side => ( $option =~ /w/ ? 'left' : 'right' ),
            -fill => 'y'
        );
    }
    return;
}

sub _apply_scrollbar_visibility ($self) {
    return if $self->{_in_layout};
    my $option     = $self->{_scrollbars} // '';
    my $horizontal = $option =~ /[ns]/;
    my $vertical   = $option =~ /[ew]/;
    my $autohide   = $option =~ /o/;
    for my $spec ( [ 'x', $horizontal, $self->{_xscrollbar} ],
        [ 'y', $vertical, $self->{_yscrollbar} ] )
    {
        my ( $axis, $enabled, $scrollbar ) = @{$spec};
        next unless $enabled && $scrollbar;
        my $wanted  = !$autohide || $self->{_needed}{$axis};
        my $managed = $scrollbar->manager;
        if ($wanted) {
            $self->_pack_scrollbar ($axis) if ( $managed // '' ) ne 'pack';
        }
        elsif ( ( $managed // '' ) eq 'pack' ) {
            $self->_forget_scrollbar ($scrollbar);
        }
    }
    return;
}

sub _forget_scrollbar ( $self, $scrollbar ) {
    Tk::Tk86::invoke ( 'pack', 'forget', $scrollbar->PathName );
    return;
}

sub _place_corner ($self) {
    my $corner = $self->{_corner} // return;
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    if (   !$xsb
        || !$ysb
        || ( $xsb->manager // '' ) ne 'pack'
        || ( $ysb->manager // '' ) ne 'pack' )
    {
        Tk::Tk86::invoke ( 'place', 'forget', $corner->PathName )
            if ( $corner->manager // '' ) eq 'place';
        return;
    }
    my $option = $self->{_scrollbars} // '';
    my $width  = $ysb->ReqWidth  || $ysb->Width  || 1;
    my $height = $xsb->ReqHeight || $xsb->Height || 1;
    my %place  = (
        -in     => $self,
        -width  => $width,
        -height => $height,
    );
    if ( $option =~ /n/ ) {
        $place{-rely} = 0;
        $place{-y}    = 0;
    }
    else {
        $place{-rely} = 1;
        $place{-y}    = -$height;
    }
    if ( $option =~ /w/ ) {
        $place{-relx} = 0;
        $place{-x} = 0;
    }
    else {
        $place{-relx} = 1;
        $place{-x} = -$width;
    }
    $corner->place (%place);
    $corner->lift;
    return;
}

sub _layout_scrollbars ($self) {
    my $widget = $self->{_scrollbars_widget} or return;
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    my $option = $self->{_scrollbars} // '';
    return unless $xsb || $ysb;

    $self->{_in_layout} = 1;
    $widget->packForget if ( $widget->manager // '' ) eq 'pack';
    $ysb->packForget    if $ysb;
    $xsb->packForget    if $xsb;

    my $autohide = $option =~ /o/;
    if ( $ysb && $option =~ /[ew]/ ) {
        $self->_pack_scrollbar ('y');
        $widget->configure (
            -yscrollcommand => $autohide
            ? sub { $self->_scrollbar_set ( 'y', @_ ) }
            : [ 'set', $ysb ]
        );
    }
    elsif ($ysb) {
        $widget->configure ( -yscrollcommand => '' );
    }
    if ( $xsb && $option =~ /[ns]/ ) {
        $self->_pack_scrollbar ('x');
        $widget->configure (
            -xscrollcommand => $autohide
            ? sub { $self->_scrollbar_set ( 'x', @_ ) }
            : [ 'set', $xsb ]
        );
    }
    elsif ($xsb) {
        $widget->configure ( -xscrollcommand => '' );
    }
    $widget->pack ( -side => 'top', -fill => 'both', -expand => 1 );
    $self->{_in_layout} = 0;
    $self->{_needed}    = { x => 1, y => 1 };
    $self->_apply_scrollbar_visibility;
    $self->_place_corner;
    return;
}

sub scrollbars ( $self, $option = undef ) {
    if ( defined($option) ) {
        croak ('invalid Tk86 scrollbar placement') unless $option =~ /\A[nsweo]*\z/;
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

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -scrollbars ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk::Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return $row;
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return $self;
    };
}

# Tk86 option cget wrapper
{
    my $tk86_original_cget = \&cget;
    no warnings 'redefine';
    *cget = sub {
        my ( $self, $option ) = @_;
        if ( $self->_custom_option_registered ($option) ) {
            my $value = eval { $self->$tk86_original_cget ($option) };
            return $value unless $@;
            return $self->{_exposed_options}{$option};
        }
        return $self->$tk86_original_cget ($option);
    };
}

1;
