package Tk86::Scrollbar;
use v5.44;
use parent 'Tk86::Widget';
use Tk86 ();

sub get ($self) {
    my @values = Tk86::splitList ( $self->_invoke_parts ('get') );
    return wantarray ? @values : \@values;
}

sub set ( $self, @values ) {
    $self->_invoke_parts ( 'set', @values );
    return $self;
}

sub Needed ($self) {
    my @values = $self->get;
    return 1 unless @values == 2;
    return 1 if $values[0] != 0.0;
    return 1 if $values[1] != 1.0;
    return 0;
}

sub ScrlByUnits ( $self, $orient, $amount ) {
    $self->_require_alive;
    my $command = $self->cget ('-command');
    return unless defined($command) && length($command);
    my $axis = substr( $self->cget ('-orient'), 0, 1 );
    return if !defined($orient) || index( $orient, $axis ) < 0;
    my @info = $self->get;
    if ( @info == 2 ) {
        $self->Callback ( '-command', 'scroll', $amount, 'units' );
    }
    else {
        $self->Callback ( '-command', ( $info[2] // 0 ) + $amount );
    }
    return $self;
}

sub ScrlByPages ( $self, $orient, $amount ) {
    $self->_require_alive;
    my $command = $self->cget ('-command');
    return unless defined($command) && length($command);
    my $axis = substr( $self->cget ('-orient'), 0, 1 );
    return if !defined($orient) || index( $orient, $axis ) < 0;
    my @info = $self->get;
    if ( @info == 2 ) {
        $self->Callback ( '-command', 'scroll', $amount, 'pages' );
    }
    else {
        $self->Callback ( '-command', ( $info[2] // 0 ) + $amount * ( ( $info[1] // 1 ) - 1 ) );
    }
    return $self;
}

sub ScrlToPos ( $self, $position ) {
    $self->_require_alive;
    my $command = $self->cget ('-command');
    return unless defined($command) && length($command);
    my @info = $self->get;
    if ( @info == 2 ) {
        $self->Callback ( '-command', 'moveto', $position );
    }
    else {
        $self->Callback ( '-command', int( ( $info[0] // 0 ) * $position ) );
    }
    return $self;
}

sub ScrlTopBottom ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    if ( !defined($y) ) {
        my $event = $self->XEvent or return;
        ( $x, $y ) = ( $event->x, $event->y );
    }
    my $element = $self->identify ( $x, $y );
    return unless defined($element) && length($element);
    if ( $element =~ /1\z/ ) {
        $self->ScrlToPos (0);
    }
    elsif ( $element =~ /2\z/ ) {
        $self->ScrlToPos (1);
    }
    return $self;
}

1;
