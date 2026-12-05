package Tk::Tk86::LabRadiobutton;
use v5.44;
use Carp;
use parent 'Tk::Tk86::Frame';
use Tk::Tk86              ();
use Tk::Tk86::Radiobutton ();

our $AUTOLOAD;

sub new ( $class, $parent, %args ) {
    my $labels = delete $args{-radiobuttons};
    croak ('LabRadiobutton requires -radiobuttons') unless ref($labels) eq 'ARRAY' && @{$labels};
    my $variable = delete $args{-variable};
    my $self     = $class->_create ( $parent, 'frame', 'labRadiobutton' );
    my @buttons;
    for my $label ( @{$labels} ) {
        my %buttonArgs = ( %args, -text => $label, -value => $label );
        $buttonArgs{-variable} = $variable if defined($variable);
        my $button = Tk::Tk86::Radiobutton->new ( $self, %buttonArgs );
        $button->pack ( -side => 'left', -expand => 1, -fill => 'both' );
        push @buttons, $button;
        $self->Advertise ( $label => $button );
    }
    $self->{_buttons}  = \@buttons;
    $self->{_variable} = $variable;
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
    $self->{_buttons}[0]->configure (%args) if %args;
    for my $button ( @{ $self->{_buttons} }[ 1 .. $#{ $self->{_buttons} } ] ) {
        $button->configure (%args) if %args;
    }
    return $self;
}

sub cget ( $self, $option ) {
    return [ map { $_->cget ('-text') } @{ $self->{_buttons} } ]
        if $option eq '-radiobuttons';
    return $self->{_variable} if $option eq '-variable';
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

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -radiobuttons -variable ) );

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
