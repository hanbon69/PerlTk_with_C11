package Tk86::Derived;
use v5.44;
use Carp            ();
use Scalar::Util    qw(blessed);
use Tk86::Configure ();

sub InitObject ( $self, $args ) {
    $self->Populate      ($args)  if $self->can ('Populate');
    $self->ConfigDefault ($args)  if $self->can ('ConfigDefault');
    $self->configure     (%$args) if %$args;
    if ( !$self->{_derived_cleanup_registered} ) {
        $self->{_derived_cleanup_registered} = 1;
        $self->OnDestroy ( sub { $self->_cleanup_derived_state; return } );
    }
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

sub DelegateFor ( $self, $method ) {
    my $widget = $self->_delegate_for ($method);
    return defined($widget) ? $widget : $self;
}

sub Delegate ( $self, $method, @args ) {
    Carp::croak ('Delegate requires a method name')
        unless defined($method) && length($method);
    my $widget = $self->DelegateFor ($method);
    return wantarray
        ? $widget->$method (@args)
        : scalar $widget->$method (@args);
}

sub _config_spec ( $self, $option ) {
    my $specs = $self->ConfigSpecs;
    my $name  = $option =~ /\A-/ ? $option : "-$option";
    my $spec  = $specs->{$name} // $specs->{$option} // $specs->{DEFAULT};
    my %seen;
    while ( defined($spec) && !ref($spec) && $spec =~ /\A-/ && !$seen{$spec}++ ) {
        my $next = $specs->{$spec};
        last unless defined($next);
        $spec = $next;
    }
    return $spec;
}

sub _config_option ( $self, $option ) {
    my $specs     = $self->ConfigSpecs;
    my $name      = $option =~ /\A-/ ? $option : "-$option";
    my $canonical = $name;
    my $spec      = $specs->{$name} // $specs->{$option};
    my %seen;
    while ( defined($spec) && !ref($spec) && $spec =~ /\A-/ && !$seen{$spec}++ ) {
        $canonical = $spec;
        $spec      = $specs->{$spec};
    }
    return $canonical;
}

sub _descendants ($self) {
    my @descendants;
    my $walk;
    $walk = sub {
        my ($widget) = @_;
        for my $child ( $widget->children ) {
            push @descendants, $child;
            $walk-> ($child);
        }
        return;
    };
    $walk-> ($self);
    return @descendants;
}

sub _resolve_target ( $self, $target, $option, $name = undef ) {
    return () unless defined($target);
    if ( ref($target) eq 'HASH' ) {
        my @pairs;
        for my $key ( keys %{$target} ) {
            push @pairs, [ $target->{$key}, $key, 'widget' ];
        }
        return @pairs;
    }
    my $widget_option = defined($name) ? lc( $name =~ s/\A-//r ) : $option =~ s/\A-//r;
    $widget_option = "-$widget_option";
    if ( blessed ($target) ) {
        return ( [ $target, $widget_option, 'widget' ] );
    }
    if ( ref($target) eq 'ARRAY' ) {
        my @pairs;
        for my $item ( @{$target} ) {
            push @pairs, $self->_resolve_target ( $item, $option, $name );
        }
        return @pairs;
    }
    my $self_name = defined($name) ? lc( $name =~ s/\A-//r ) : $option =~ s/\A-//r;
    $self_name = "-$self_name";
    return ( [ $self, $self_name, 'self' ] ) if $target eq 'SELF';
    return ( [ $self, $name // $option, 'passive' ] )  if $target eq 'PASSIVE';
    return ( [ $self, $name // $option, 'callback' ] ) if $target eq 'CALLBACK';
    if ( $target eq 'METHOD' || $target eq 'SETMETHOD' ) {
        my $method = $option =~ s/\A-//r;
        return ( [ $self, $method, lc($target) ] );
    }
    if ( $target eq 'CHILDREN' ) {
        return map { [ $_, $widget_option, 'widget' ] } $self->children;
    }
    if ( $target eq 'DESCENDANTS' ) {
        return map { [ $_, $widget_option, 'widget' ] } $self->_descendants;
    }
    if ( $target eq 'ADVERTISED' ) {
        return map { [ $_, $widget_option, 'widget' ] } values %{ $self->{_advertised} // {} };
    }
    if ( my $widget = $self->Subwidget ($target) ) {
        return ( [ $widget, $widget_option, 'widget' ] );
    }
    return;
}

sub _targets ( $self, $option ) {
    my $spec      = $self->_config_spec ($option);
    my $canonical = $self->_config_option ($option);
    if ( !defined($spec) ) {
        my $delegate = $self->_delegate_for ($option);
        return ( [ $delegate, $option, 'widget' ] ) if $delegate;
        return;
    }
    my $target = ref($spec) eq 'ARRAY' ? $spec->[0] : $spec;
    my $name   = ref($spec) eq 'ARRAY' ? $spec->[1] : undef;
    my @pairs  = $self->_resolve_target ( $target, $canonical, $name );
    return @pairs if @pairs;
    my $delegate = $self->_delegate_for ($option);
    return ( [ $delegate, $option, 'widget' ] ) if $delegate;
    return;
}

sub _spec_row ( $self, $option ) {
    my $spec = $self->_config_spec ($option);
    return unless defined($spec) && ref($spec) eq 'ARRAY';
    my $value = eval { $self->cget ($option) };
    return [ $option, $spec->[1], $spec->[2], $spec->[3], $value ];
}

sub _spec_rows ($self) {
    my @rows;
    my $specs = $self->ConfigSpecs;
    for my $option ( sort keys %{$specs} ) {
        next if $option eq 'DEFAULT';
        my $row = $self->_spec_row ($option);
        push @rows, $row if $row;
    }
    return @rows;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = Tk86::Widget::configure ($self);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        my %index  = map { defined( $_->[0] ) ? ( $_->[0] => $_ ) : () } @rows;
        for my $row ( $self->_spec_rows ) {
            if ( my $old = $index{ $row->[0] } ) {
                @{$old} = @{$row};
            }
            else {
                push @rows, $row;
            }
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        my $spec   = $self->_config_spec ($option);
        if ( defined($spec) && ref($spec) eq 'ARRAY' ) {
            return $self->_spec_row ($option);
        }
        my ($pair) = $self->_targets ($option);
        return $pair->[0]->configure ( $pair->[1] ) if $pair && $pair->[2] eq 'widget';
        return Tk86::Widget::configure ( $self, $option );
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
                elsif ( $kind eq 'callback' ) {
                    $self->{_callback_config}{$name} = $args{$option};
                }
                elsif ( $kind eq 'method' || $kind eq 'setmethod' ) {
                    $self->$name ( $args{$option} );
                }
                elsif ( $kind eq 'self' ) {
                    Tk86::Widget::configure ( $self, $name => $args{$option} );
                }
                else {
                    $target->configure ( $name => $args{$option} );
                }
            }
        }
        else {
            Tk86::Widget::configure ( $self, $option => $args{$option} );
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
    return exists $self->{_config_specs} unless %{$changed};
    $self->{_pending_args}    = { %{ $self->{_pending_args}    // {} }, %{$args} };
    $self->{_pending_changed} = { %{ $self->{_pending_changed} // {} }, %{$changed} };
    return exists $self->{_config_specs} if $self->{_config_changed_after};
    $self->{_config_changed_after} = $self->afterIdle (
        sub {
            delete $self->{_config_changed_after};
            return if $self->{_destroyed};
            my $pending_args    = delete $self->{_pending_args}    // {};
            my $pending_changed = delete $self->{_pending_changed} // {};
            $self->ConfigChanged ( $pending_args, $pending_changed );
            return;
        }
    );
    return exists $self->{_config_specs};
}

sub ConfigChanged ( $self, $args, $changed ) {
    return;
}

sub _callback_array ( $self, $callback, @args ) {
    my @parts = @{$callback};
    my $head  = shift @parts;
    return $head-> ( $self, @parts, @args ) if ref($head) eq 'CODE';
    if ( blessed ($head) && $head->can ('Call') ) {
        return $head->Call ( @parts, $self, @args );
    }
    if ( ref($head) ) {
        my $method = shift @parts;
        return $head->$method ( @parts, $self, @args );
    }
    if ( defined($head) ) {
        if ( @parts && blessed ( $parts[0] ) && $parts[0]->can ($head) ) {
            my $target = shift @parts;
            return $target->$head ( @parts, $self, @args );
        }
        return $self->$head ( @parts, @args ) if $self->can ($head);
    }
    Carp::croak ('invalid Tk86 Derived callback');
}

sub Callback ( $self, $option, @args ) {
    my $spec = $self->_config_spec ($option);
    return unless defined($spec) && ref($spec) eq 'ARRAY' && $spec->[0] eq 'CALLBACK';
    my $callback = $self->{_callback_config}{ $spec->[1] // $option };
    return unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, @args );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        return $self->_callback_array ( $callback, @args );
    }
    if ( ref($callback) && $callback->can ('Call') ) {
        return $callback->Call ( $self, @args );
    }
    return $self->$callback (@args) if !ref($callback) && $self->can ($callback);
    return Tk86::call ( $callback, @args );
}

sub _cleanup_derived_state ($self) {
    if ( my $after = delete $self->{_config_changed_after} ) {
        eval { Tk86::afterCancel ($after) };
    }
    delete @{$self}{
        qw(_pending_args _pending_changed _delegates _passive_config _callback_config
            _config_specs _config_values _advertised _config_defaults
            _derived_cleanup_registered)
    };
    return;
}

sub destroy ($self) {
    $self->_cleanup_derived_state;
    return Tk86::Widget::destroy ($self);
}

sub cget ( $self, $option ) {
    my @targets = $self->_targets ($option);
    if (@targets) {
        my ( $target, $name, $kind ) = @{ $targets[0] };
        if ( $kind eq 'passive' ) {
            return $self->{_passive_config}{$name};
        }
        if ( $kind eq 'callback' ) {
            return $self->{_callback_config}{$name};
        }
        if ( $kind eq 'setmethod' ) {
            return $self->{_config_values}{$option};
        }
        if ( $kind eq 'method' ) {
            return $self->$name ();
        }
        if ( $kind eq 'self' ) {
            return Tk86::Widget::cget ( $self, $name );
        }
        return $target->cget ($name);
    }
    return Tk86::Widget::cget ( $self, $option );
}

1;
