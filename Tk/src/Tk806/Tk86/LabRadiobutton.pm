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
    $self->{_buttons} = \@buttons;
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

1;
