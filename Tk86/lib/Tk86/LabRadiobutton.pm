package Tk86::LabRadiobutton;
use v5.44;
use Carp;
use parent 'Tk86::Frame';
use Tk86              ();
use Tk86::Radiobutton ();

our $AUTOLOAD;

my %META = (
    '-radiobuttons' => [ undef, undef, undef ],
    '-variable'     => [ undef, undef, undef ],
    '-value'        => [ undef, undef, undef ],
);

sub _custom_option_meta ( $self, $option ) {
    return ( undef, undef, $self->{_value_slot} )    if $option eq '-variable';
    return ( undef, undef, $self->{_value_default} ) if $option eq '-value';
    return ( undef, undef, undef )                   if $option eq '-radiobuttons';
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = $self->_custom_option_meta ($option);
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $meta{ $row->[0] } )
        {
            next if $placed{ $row->[0] }++;
            push @out, $self->_custom_option_row ( $row->[0] );
        }
        else {
            $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
            push @out, $row;
        }
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub new ( $class, $parent, %args ) {
    my $labels = delete $args{-radiobuttons};
    croak ('LabRadiobutton requires -radiobuttons') unless ref($labels) eq 'ARRAY' && @{$labels};
    my $last_label = $labels->[-1];
    my $value      = delete $args{-value};
    $value = $last_label unless defined($value);
    my $variable   = delete $args{-variable};
    my $value_slot = \$value;
    $variable = $value_slot unless defined($variable);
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
    $self->{_buttons}       = \@buttons;
    $self->{_labels}        = [ @{$labels} ];
    $self->{_variable}      = $variable;
    $self->{_value_slot}    = $value_slot;
    $self->{_value_default} = $last_label;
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
    if ( defined($value) ) {
        ${ $self->{_value_slot} } = $value;
    }
    return $self;
}

sub cget ( $self, $option ) {
    return [ @{ $self->{_labels} } ] if $option eq '-radiobuttons';
    return $self->{_variable}        if $option eq '-variable';
    return ${ $self->{_value_slot} } if $option eq '-value';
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
        return wantarray ? () : [];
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
        my $value = eval { $self->$tk86_original_cget ($option) };
        return $value unless $@;
        return undef if $@ =~ /unknown option/i;
        die $@;
    };
}

1;
