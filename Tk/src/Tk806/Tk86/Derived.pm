package Tk::Tk86::Derived;
use v5.44;
use Carp                ();
use Scalar::Util        qw(blessed);
use Tk::Tk86::Configure ();

sub InitObject ( $self, $args ) {
    $self->Populate  ($args)  if $self->can ('Populate');
    $self->configure (%$args) if %$args;
    return;
}

sub ConfigSpecs ( $self, @args ) {
    if ( @args == 1 && ref( $args[0] ) eq 'HASH' ) {
        $self->{_config_specs} = $args[0];
        return $self;
    }
    if (@args) {
        my %spec = @args;
        $self->{_config_specs} = { %{ $self->{_config_specs} // {} }, %spec };
        return $self;
    }
    return $self->{_config_specs} // {};
}

sub ConfigDefault ($self) {
    $self->{_config_defaults} = 1;
    return $self;
}

sub Delegates ( $self, @args ) {
    if (@args) {
        my %delegate = @args;
        $self->{_delegates} = { %{ $self->{_delegates} // {} }, %delegate };
        return $self;
    }
    return $self->{_delegates} // {};
}

sub Component ( $self, $class, $name, @args ) {
    my $widget = $self->$class ( Name => $name, @args );
    $self->Advertise ( $name => $widget );
    return $widget;
}

sub Subwidget ( $self, $name = undef ) {
    my $advertised = $self->{_advertised} // {};
    return $advertised->{$name} if defined($name);
    return wantarray ? values %{$advertised} : [ values %{$advertised} ];
}

sub _delegate_for ( $self, $method ) {
    my $delegates = $self->{_delegates} // {};
    return $delegates->{$method} // $delegates->{DEFAULT};
}

sub _config_spec ( $self, $option ) {
    my $specs = $self->ConfigSpecs;
    my $name  = $option =~ /\A-/ ? $option : "-$option";
    return $specs->{$name} // $specs->{$option} // $specs->{DEFAULT};
}

sub _resolve_target ( $self, $target, $option ) {
    return () unless defined($target);
    if ( ref($target) eq 'HASH' ) {
        my @pairs;
        for my $key ( keys %{$target} ) {
            push @pairs, [ $target->{$key}, $key ];
        }
        return @pairs;
    }
    if ( blessed ($target) ) {
        return ( [ $target, $option ] );
    }
    if ( ref($target) eq 'ARRAY' ) {
        my @pairs;
        for my $item ( @{$target} ) {
            push @pairs, $self->_resolve_target ( $item, $option );
        }
        return @pairs;
    }
    return ( [ $self, $option ] ) if $target eq 'SELF'   || $target eq 'PASSIVE';
    return ()                     if $target eq 'METHOD' || $target eq 'SETMETHOD';
    if ( $target eq 'ADVERTISED' ) {
        return map { [ $_, $option ] } values %{ $self->{_advertised} // {} };
    }
    if ( my $widget = $self->Subwidget ($target) ) {
        return ( [ $widget, $option ] );
    }
    return;
}

sub _targets ( $self, $option ) {
    my $spec = $self->_config_spec ($option);
    if ( !defined($spec) ) {
        my $delegate = $self->_delegate_for ($option);
        return ( [ $delegate, $option ] ) if $delegate;
        return ( [ $self,     $option ] );
    }
    my $target = ref($spec) eq 'ARRAY' ? $spec->[0] : $spec;
    my @pairs  = $self->_resolve_target ( $target, $option );
    return @pairs if @pairs;
    my $delegate = $self->_delegate_for ($option);
    return ( [ $delegate, $option ] ) if $delegate;
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        return Tk::Tk86::Widget::configure ($self);
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        my $name   = $option =~ /\A-/ ? $option : "-$option";
        my $specs  = $self->ConfigSpecs;
        my $spec   = $specs->{$name} // $specs->{$option};
        if ( defined($spec) && ref($spec) eq 'ARRAY' ) {
            my $value = $self->cget ($option);
            return [ $option, $spec->[1], $spec->[2], $spec->[3], $value ];
        }
        my ($pair) = $self->_targets ($option);
        return $pair->[0]->configure ( $pair->[1] ) if $pair;
        return Tk::Tk86::Widget::configure ( $self, $option );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    for my $option ( keys %args ) {
        my @targets = $self->_targets ($option);
        if (@targets) {
            for my $pair (@targets) {
                $pair->[0]->configure ( $pair->[1] => $args{$option} );
            }
        }
        else {
            Tk::Tk86::Widget::configure ( $self, $option => $args{$option} );
        }
    }
    return $self;
}

sub cget ( $self, $option ) {
    my @targets = $self->_targets ($option);
    if (@targets) {
        my $pair = $targets[0];
        return $pair->[0]->cget ( $pair->[1] );
    }
    return Tk::Tk86::Widget::cget ( $self, $option );
}

1;
