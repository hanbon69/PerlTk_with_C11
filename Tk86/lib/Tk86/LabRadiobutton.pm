package Tk86::LabRadiobutton;
use v5.44;
use Carp;
use parent 'Tk86::Frame';
use Tk86              ();
use Tk86::Radiobutton ();

our $AUTOLOAD;

sub new ( $class, $parent, %args ) {
    my $labels = delete $args{-radiobuttons};
    croak ('LabRadiobutton requires -radiobuttons') unless ref($labels) eq 'ARRAY' && @{$labels};
    my $value = delete $args{-value};
    $value = $labels->[-1] unless defined($value);
    my $variable = delete $args{-variable};
    $variable = \$value unless defined($variable);
    my $self = $class->_create ( $parent, 'frame', 'labRadiobutton' );
    my @buttons;

    for my $label ( @{$labels} ) {
        my %buttonArgs = (
            %args,
            -text     => $label,
            -value    => $label,
            -variable => $variable,
        );
        my $button = Tk86::Radiobutton->new ( $self, %buttonArgs );
        $button->pack ( -side => 'left', -expand => 1, -fill => 'both' );
        push @buttons, $button;
        $self->Advertise ( $label => $button );
    }
    $self->{_buttons}  = \@buttons;
    $self->{_labels}   = [ @{$labels} ];
    $self->{_variable} = $variable;
    $self->{_value}    = $value;
    $self->Advertise ( buttons => \@buttons );
    return $self;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        return $self->{_buttons}[0]->configure;
    }
    if ( @args == 1 ) {
        return $self->{_buttons}[0]->configure ( $args[0] );
    }
    croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    delete $args{-radiobuttons};
    my $variable = delete $args{-variable};
    my $value    = delete $args{-value};
    if (%args) {
        $_->configure (%args) for @{ $self->{_buttons} };
    }
    if ( defined($variable) ) {
        $self->{_variable} = $variable;
        $_->configure ( -variable => $variable ) for @{ $self->{_buttons} };
    }
    $self->{_value} = $value if defined($value);
    return $self;
}

sub cget ( $self, $option ) {
    return [ @{ $self->{_labels} } ] if $option eq '-radiobuttons';
    return $self->{_variable}        if $option eq '-variable';
    return $self->{_value}           if $option eq '-value';
    return $self->{_buttons}[0]->cget ($option);
}

sub buttons ($self) {
    return wantarray ? @{ $self->{_buttons} } : $self->{_buttons};
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_buttons}[0]->$method (@args);
}

sub DESTROY ($self) { return }

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, qw( -radiobuttons -variable -value ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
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
