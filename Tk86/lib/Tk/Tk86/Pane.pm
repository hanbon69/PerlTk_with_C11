package Tk::Tk86::Pane;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Canvas    ();
use Tk::Tk86::Scrollbar ();
use Tk::Tk86::Frame     ();

sub new ( $class, $parent, %args ) {
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~ /\A-(?:background|borderwidth|relief|width|height)\z/;
    }
    my $self   = $class->_create ( $parent, 'frame', 'pane', %frame_args );
    my $canvas = Tk::Tk86::Canvas->new    ( $self, -highlightthickness => 0 );
    my $xsb    = Tk::Tk86::Scrollbar->new ( $self, -orient             => 'horizontal' );
    my $ysb    = Tk::Tk86::Scrollbar->new ( $self, -orient             => 'vertical' );
    my $inner  = Tk::Tk86::Frame->new ($canvas);
    $canvas->pack      ( -side => 'top',    -expand => 1, -fill => 'both' );
    $ysb->pack         ( -side => 'right',  -fill   => 'y' );
    $xsb->pack         ( -side => 'bottom', -fill   => 'x' );
    $canvas->configure ( -xscrollcommand => [ 'set',   $xsb ] );
    $canvas->configure ( -yscrollcommand => [ 'set',   $ysb ] );
    $xsb->configure    ( -command        => [ 'xview', $canvas ] );
    $ysb->configure    ( -command        => [ 'yview', $canvas ] );
    my $window = $canvas->createWindow ( 0, 0, -anchor => 'nw', -window => $inner );
    $self->{_canvas}  = $canvas;
    $self->{_inner}   = $inner;
    $self->{_window}  = $window;
    $self->{_options} = {
        -sticky         => '',
        -gridded        => 1,
        -xscrollcommand => undef,
        -yscrollcommand => undef,
    };
    $self->{_options}{$_} = $args{$_} for keys %args;
    $self->Advertise ( 'frame'      => $inner );
    $self->Advertise ( 'canvas'     => $canvas );
    $self->Advertise ( 'xscrollbar' => $xsb );
    $self->Advertise ( 'yscrollbar' => $ysb );
    $inner->bind     ( '<Configure>', sub { $self->_layout } );
    $self->_layout;
    return $self;
}

sub _sticky_anchor ($self) {
    my $sticky = $self->{_options}{-sticky} // '';
    my $north  = $sticky =~ /n/;
    my $south  = $sticky =~ /s/;
    my $west   = $sticky =~ /w/;
    my $east   = $sticky =~ /e/;
    return 'nw' if $north && $west;
    return 'ne' if $north && $east;
    return 'sw' if $south && $west;
    return 'se' if $south && $east;
    return 'n'  if $north;
    return 's'  if $south;
    return 'w'  if $west;
    return 'e'  if $east;
    return 'center';
}

sub _layout ($self) {
    return unless $self->{_inner} && $self->{_inner}->Exists;
    my ( $width, $height ) = ( $self->{_inner}->ReqWidth, $self->{_inner}->ReqHeight );
    $width  ||= 1;
    $height ||= 1;
    $self->{_canvas}->configure ( -scrollregion => [ 0, 0, $width, $height ] );
    $self->{_canvas}->itemconfigure (
        $self->{_window},
        -width  => $width,
        -height => $height,
        -anchor => $self->_sticky_anchor,
    );
    return;
}

sub slave ($self) { return $self->{_inner} }

sub pack ( $self, @args ) {
    if ( @args && $args[0] =~ /\A(?:propagate|slaves)\z/ ) {
        return $self->{_inner}->pack (@args);
    }
    return $self->SUPER::pack (@args);
}

sub grid ( $self, @args ) {
    if (   @args
        && $args[0] =~ /\A(?:bbox|columnconfigure|location|propagate|rowconfigure|size|slaves)\z/ )
    {
        return $self->{_inner}->grid (@args);
    }
    return $self->SUPER::grid (@args);
}

sub xview ( $self, @args ) { return $self->{_canvas}->xview (@args) }
sub yview ( $self, @args ) { return $self->{_canvas}->yview (@args) }

sub see ( $self, @args ) {
    return $self->{_inner}->see (@args) if $self->{_inner}->can ('see');
    return;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        return [
            $args[0], $args[0], ucfirst( substr( $args[0], 1 ) ),
            undef,    $self->cget ( $args[0] )
            ]
            if $args[0] =~ /\A-(?:sticky|gridded|xscrollcommand|yscrollcommand)\z/;
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %pane;
    for my $name ( keys %args ) {
        $pane{$name} = delete $args{$name}
            if $name =~ /\A-(?:sticky|gridded|xscrollcommand|yscrollcommand)\z/;
    }
    $self->{_options}{$_} = $pane{$_} for keys %pane;
    $self->{_canvas}->configure ( -xscrollcommand => $pane{-xscrollcommand} )
        if exists $pane{-xscrollcommand};
    $self->{_canvas}->configure ( -yscrollcommand => $pane{-yscrollcommand} )
        if exists $pane{-yscrollcommand};
    $self->SUPER::configure (%args) if %args;
    $self->_layout                  if %pane;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -sticky -gridded -xscrollcommand -yscrollcommand ) );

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
