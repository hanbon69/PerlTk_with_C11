package Tk::Tk86::LabEntry;
use v5.44;
use Carp;
use parent 'Tk::Tk86::Frame';
use Tk::Tk86        ();
use Tk::Tk86::Entry ();
use Tk::Tk86::Label ();

our $AUTOLOAD;

sub new ( $class, $parent, %args ) {
    my $label         = delete $args{-label};
    my $labelVariable = delete $args{-labelVariable};
    my $labelPack     = delete $args{-labelPack};
    my $scrollbars    = delete $args{-scrollbars};
    my $self          = $class->_create ( $parent, 'frame', 'labentry' );

    if ( defined($label) || defined($labelVariable) || defined($labelPack) ) {
        my %labelArgs = ( -text => defined($label) ? $label : '' );
        $labelArgs{-textvariable} = $labelVariable if defined($labelVariable);
        my $labelWidget = Tk::Tk86::Label->new ( $self, %labelArgs );
        if ( ref($labelPack) eq 'ARRAY' ) {
            $labelWidget->pack ( @{$labelPack} );
        }
        else {
            $labelWidget->pack ( -side => 'top', -anchor => 'w' );
        }
        $self->{_label} = $labelWidget;
        $self->Advertise ( label => $labelWidget );
    }

    my $entry = Tk::Tk86::Entry->new ( $self, %args );
    $entry->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_entry} = $entry;
    $self->Advertise     ( entry => $entry );
    $self->AddScrollbars ($entry) if defined($scrollbars);
    return $self;
}

sub _label_option ($option) {
    return $option =~ /\A-label(?:Variable|Pack)?\z/;
}

sub _configure_label ( $self, %args ) {
    my $label = $self->{_label};
    for my $option ( keys %args ) {
        my $value = $args{$option};
        if ( $option eq '-label' ) {
            if ( !defined($label) ) {
                $self->{_label} = Tk::Tk86::Label->new ( $self, -text => $value );
                $self->{_label}->pack ( -side => 'top', -anchor => 'w' );
                $self->Advertise ( label => $self->{_label} );
            }
            else {
                $label->configure ( -text => $value );
            }
        }
        elsif ( $option eq '-labelVariable' ) {
            if ( !defined($label) ) {
                $self->{_label} = Tk::Tk86::Label->new ( $self, -textvariable => $value );
                $self->{_label}->pack ( -side => 'top', -anchor => 'w' );
                $self->Advertise ( label => $self->{_label} );
            }
            else {
                $label->configure ( -textvariable => $value );
            }
        }
        elsif ( $option eq '-labelPack' ) {
            if ( !defined($label) ) {
                croak ('-labelPack requires a label');
            }
            $label->pack ( ref($value) eq 'ARRAY' ? @{$value} : $value );
        }
    }
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        return $self->{_entry}->configure;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return $self->{_entry}->configure ($option)
            unless _label_option ($option) || $option eq '-scrollbars';
        return [
            $option, $option =~ s/^-//r,
            'Label',
            $self->cget ($option),
            $self->cget ($option)
        ];
    }
    croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %entry;
    my %label;
    for my $option ( keys %args ) {
        if ( _label_option ($option) ) {
            $label{$option} = delete $args{$option};
        }
        elsif ( $option eq '-scrollbars' ) {
            $self->scrollbars ( delete $args{$option} );
        }
        else {
            $entry{$option} = delete $args{$option};
        }
    }
    $self->{_entry}->configure (%entry) if %entry;
    $self->_configure_label (%label) if %label;
    return $self;
}

sub cget ( $self, $option ) {
    if ( $option eq '-label' ) {
        return defined( $self->{_label} ) ? $self->{_label}->cget ('-text') : undef;
    }
    if ( $option eq '-labelVariable' ) {
        return defined( $self->{_label} ) ? $self->{_label}->cget ('-textvariable') : undef;
    }
    if ( $option eq '-labelPack' ) {
        return undef;
    }
    return $self->SUPER::cget ($option) if $option eq '-scrollbars';
    return $self->{_entry}->cget ($option);
}

sub label ( $self, $value = undef ) {
    $self->configure ( -label => $value ) if defined($value);
    return $self->cget ('-label');
}

sub entry ($self) {
    return $self->{_entry};
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_entry}->$method (@args);
}

sub DESTROY ($self) { return }

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -label -labelPack -labelVariable -scrollbars ) );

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
