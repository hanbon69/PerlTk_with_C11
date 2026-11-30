package Tk::Tk86::Derived;
use v5.44;
use Carp                ();
use Scalar::Util        qw(blessed);
use Tk::Tk86::Configure ();

sub InitObject ( $self, $args ) {
    $self->Populate      ($args)  if $self->can ('Populate');
    $self->ConfigDefault ($args)  if $self->can ('ConfigDefault');
    $self->configure     (%$args) if %$args;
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

sub ConfigDefault ( $self, $args = undef ) {
    my $specs = $self->ConfigSpecs;
    if ( defined($args) && ref($args) eq 'HASH' ) {
        for my $option ( keys %{$specs} ) {
            next if $option eq 'DEFAULT';
            next if exists $args->{$option};
            my $spec = $specs->{$option};
            if ( !ref($spec) ) {
                $args->{$spec} //= $args->{$option};
                delete $args->{$option};
                next;
            }
            next unless ref($spec) eq 'ARRAY';
            next unless defined $spec->[3];
            $args->{$option} = $spec->[3];
        }
    }
    $self->{_config_defaults} = 1;
    return $self;
}

sub ConfigAlias ( $self, @pairs ) {
    my $specs = $self->ConfigSpecs;
    while ( @pairs >= 2 ) {
        my $alias = shift @pairs;
        my $main  = shift @pairs;
        if ( exists $specs->{$main} ) {
            $specs->{$alias} = $specs->{$main};
        }
        elsif ( exists $specs->{$alias} ) {
            $specs->{$main} = $specs->{$alias};
        }
    }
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
    my %args     = @args;
    my $delegate = delete $args{-delegate};
    my $widget   = $self->$class ( Name => $name, %args );
    $self->Advertise ( $name => $widget );
    $self->Delegates ( map { $_ => $widget } @{$delegate} ) if ref($delegate) eq 'ARRAY';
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
            push @pairs, [ $target->{$key}, $key, 'widget' ];
        }
        return @pairs;
    }
    if ( blessed ($target) ) {
        return ( [ $target, $option, 'widget' ] );
    }
    if ( ref($target) eq 'ARRAY' ) {
        my @pairs;
        for my $item ( @{$target} ) {
            push @pairs, $self->_resolve_target ( $item, $option );
        }
        return @pairs;
    }
    return ( [ $self, $option, 'self' ] )    if $target eq 'SELF';
    return ( [ $self, $option, 'passive' ] ) if $target eq 'PASSIVE';
    if ( $target eq 'METHOD' || $target eq 'SETMETHOD' ) {
        my $method = $option =~ s/\A-//r;
        return ( [ $self, $method, lc($target) ] );
    }
    if ( $target eq 'CHILDREN' ) {
        return map { [ $_, $option, 'widget' ] } $self->children;
    }
    if ( $target eq 'ADVERTISED' ) {
        return map { [ $_, $option, 'widget' ] } values %{ $self->{_advertised} // {} };
    }
    if ( my $widget = $self->Subwidget ($target) ) {
        return ( [ $widget, $option, 'widget' ] );
    }
    return;
}

sub _targets ( $self, $option ) {
    my $spec = $self->_config_spec ($option);
    if ( !defined($spec) ) {
        my $delegate = $self->_delegate_for ($option);
        return ( [ $delegate, $option, 'widget' ] ) if $delegate;
        return ( [ $self,     $option, 'widget' ] );
    }
    my $target = ref($spec) eq 'ARRAY' ? $spec->[0] : $spec;
    my @pairs  = $self->_resolve_target ( $target, $option );
    return @pairs if @pairs;
    my $delegate = $self->_delegate_for ($option);
    return ( [ $delegate, $option, 'widget' ] ) if $delegate;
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
        return $pair->[0]->configure ( $pair->[1] ) if $pair && $pair->[2] eq 'widget';
        return Tk::Tk86::Widget::configure ( $self, $option );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %changed;
    for my $option ( keys %args ) {
        my $old     = $self->{_config_values}{$option};
        my @targets = $self->_targets ($option);
        if (@targets) {
            for my $pair (@targets) {
                my ( $target, $name, $kind ) = @{$pair};
                if ( $kind eq 'passive' ) {
                    $self->{_passive_config}{$name} = $args{$option};
                }
                elsif ( $kind eq 'method' || $kind eq 'setmethod' ) {
                    $self->$name ( $args{$option} );
                }
                elsif ( $kind eq 'self' ) {
                    Tk::Tk86::Widget::configure ( $self, $name => $args{$option} );
                }
                else {
                    $target->configure ( $name => $args{$option} );
                }
            }
        }
        else {
            Tk::Tk86::Widget::configure ( $self, $option => $args{$option} );
        }
        my $new = $args{$option};
        $changed{$option} = 1
            if !defined($old) || !defined($new) || "$old" ne "$new";
        $self->{_config_values}{$option} = $new;
    }
    $self->Configured ( \%args, \%changed ) if %changed;
    return $self;
}

sub Configured ( $self, $args, $changed ) {
    $self->afterIdle ( sub { $self->ConfigChanged ( $args, $changed ) } ) if %{$changed};
    return exists $self->{_config_specs};
}

sub ConfigChanged ( $self, $args, $changed ) {
    return;
}

sub cget ( $self, $option ) {
    my @targets = $self->_targets ($option);
    if (@targets) {
        my ( $target, $name, $kind ) = @{ $targets[0] };
        if ( $kind eq 'passive' ) {
            return $self->{_passive_config}{$name};
        }
        if ( $kind eq 'setmethod' ) {
            return $self->{_config_values}{$option};
        }
        if ( $kind eq 'method' ) {
            return $self->$name ();
        }
        if ( $kind eq 'self' ) {
            return Tk::Tk86::Widget::cget ( $self, $name );
        }
        return $target->cget ($name);
    }
    return Tk::Tk86::Widget::cget ( $self, $option );
}

1;
