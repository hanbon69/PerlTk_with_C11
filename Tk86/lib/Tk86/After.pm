package Tk86::After;
use v5.44;
use Carp ();
use Tk86 ();

sub new ( $class, $widget, $time, $method, @callback ) {
    Carp::croak ('After requires a widget') unless ref($widget);
    my $self = bless {
        widget    => $widget,
        time      => $time,
        method    => $method,
        callback  => \@callback,
        id        => undef,
        repeat    => 0,
        cancelled => 0,
    }, $class;
    $widget->{_after_objects} //= {};
    $self->_submit;
    return $self;
}

sub _invoke ($self) {
    my $method = $self->{method};
    my @args   = @{ $self->{callback} };
    if ( ref($method) eq 'CODE' ) {
        return $method-> ( $self->{widget}, @args );
    }
    if ( ref($method) ) {
        if ( ref($method) ne 'ARRAY' && !eval { $method->can ('Call') } ) {
            Carp::croak ('invalid Tk86 After method');
        }
        return Tk86::_after_callback ( $self->{widget}, $method, @args );
    }
    return $self->{widget}->$method (@args);
}

sub _widget_alive ($self) {
    my $widget = $self->{widget};
    return 0 unless defined $widget;
    return 0 if eval { $widget->{_destroyed} };
    if ( eval { $widget->can ('Exists') } ) {
        return eval { $widget->Exists } ? 1 : 0;
    }
    return 1;
}

sub _cancelAll ($widget) {
    my $objects = delete $widget->{_after_objects} // {};
    for my $object ( values %{$objects} ) {
        $object->cancel if ref($object) && eval { $object->can ('cancel') };
    }
    return;
}

sub submit ($self) {
    return $self->_submit;
}

sub _submit ($self) {
    unless ( $self->_widget_alive ) {
        $self->{cancelled} = 1;
        $self->{id}        = undef;
        return $self;
    }
    $self->{cancelled} = 0;
    my $id;
    $id = Tk86::after (
        $self->{time},
        sub {
            delete $self->{widget}{_after_objects}{$id} if defined($id);
            return                                      if $self->{cancelled};
            my $ok    = eval { $self->_invoke; 1 };
            my $error = $@;
            if ( $self->{repeat} && !$self->{cancelled} ) {
                $self->_submit;
            }
            die $error if !$ok;
            return;
        }
    );
    $self->{id} = $id;
    $self->{widget}{_after_objects}{$id} = $self;
    return $self;
}

sub cancel ($self) {
    $self->{cancelled} = 1;
    if ( defined( $self->{id} ) ) {
        Tk86::afterCancel ( $self->{id} );
        delete $self->{widget}{_after_objects}{ $self->{id} };
        $self->{id} = undef;
    }
    return $self;
}

sub time ( $self, $time = undef ) {
    if ( defined($time) ) {
        $self->{time} = $time;
        $self->cancel;
        if ( $self->_widget_alive ) {
            $self->{cancelled} = 0;
            $self->_submit;
        }
    }
    return $self->{time};
}

sub once ($self) {
    $self->{repeat} = 0;
    return $self;
}

sub repeat ($self) {
    $self->{repeat} = 1;
    return $self;
}

sub DESTROY ($self) {
    return;
}

1;
