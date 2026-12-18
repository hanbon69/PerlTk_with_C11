package Tk86::Trace;
use v5.44;
use Carp           ();
use Scalar::Util   qw(refaddr);
use Tk86::Variable ();

my %TRACE;

sub traceVariable ( $parent, $vref, $operation, $callback ) {
    Carp::croak ('traceVariable requires a widget')             unless ref($parent);
    Carp::croak ('traceVariable requires a variable reference') unless ref($vref);
    Carp::croak ('traceVariable requires an operation')
        unless defined($operation) && $operation =~ /\A[rwu]+\z/;
    Carp::croak ('traceVariable requires a callback') unless $callback;

    my $key   = "$vref";
    my $entry = $TRACE{$key};
    unless ($entry) {
        $entry = $TRACE{$key} = {
            variable  => Tk86::Variable->new ($vref),
            callbacks => {},
        };
    }
    my @callback = ref($callback) eq 'ARRAY' ? @{$callback} : ($callback);
    push @{ $entry->{callbacks}{$_} }, \@callback for split //, $operation;
    $entry->{variable}->AddTrace ( $operation, \@callback );
    return $entry;
}

sub _same_callback ( $stored, $callback ) {
    my $left  = ref($stored) eq 'ARRAY'   ? $stored->[0]   : $stored;
    my $right = ref($callback) eq 'ARRAY' ? $callback->[0] : $callback;
    return 0 unless ref($left) && ref($right);
    return refaddr ($left) == refaddr ($right);
}

sub traceVdelete ( $parent, $vref, $operation = undef, $callback = undef ) {
    my $key      = "$vref";
    my $entry    = $TRACE{$key} or return;
    my $variable = $entry->{variable};
    if ( !defined($operation) && !defined($callback) ) {
        my $value = $variable->{_value};
        $value = $variable->_run_trace ( 'w', undef, $value );
        $variable->{_value} = $value;
        $variable->_run_trace ( 'u', undef, $value );
        delete $entry->{callbacks};
        $variable->RemoveTrace ('rwu');
        delete $entry->{variable};
        $variable->Release;
        delete $TRACE{$key};
        return;
    }
    my @operations = defined($operation) ? split( //, $operation ) : qw(r w u);
    my $code =
        defined($callback)
        ? ( ref($callback) eq 'ARRAY' ? $callback->[0] : $callback )
        : undef;
    for my $op (@operations) {
        if ( defined($callback) ) {
            my $callbacks = $entry->{callbacks}{$op} or next;
            $entry->{callbacks}{$op} =
                [ grep { !_same_callback ( $_, $callback ) } @{$callbacks} ];
            $variable->RemoveTrace ( $op, $code ) if ref($code);
            delete $entry->{callbacks}{$op}
                unless @{ $entry->{callbacks}{$op} };
        }
        else {
            delete $entry->{callbacks}{$op};
            $variable->RemoveTrace ($op);
        }
    }
    if ( !keys %{ $entry->{callbacks} } ) {
        delete $entry->{variable};
        $variable->Release;
        delete $TRACE{$key};
    }
    return;
}

sub traceVinfo ( $parent, $vref ) {
    my $key      = "$vref";
    my $entry    = $TRACE{$key} or return;
    my $variable = $entry->{variable};
    return $variable->TraceInfo;
}

sub fetch {
    my ( $self, @args ) = @_;
    return eval { $self->Fetch (@args) }
        if ref($self) && eval { $self->can ('Fetch') };
    return $self;
}

sub store {
    my ( $self, @args ) = @_;
    return eval { $self->Store (@args) }
        if ref($self) && eval { $self->can ('Store') };
    return $self;
}

sub destroy {
    my ( $self, @args ) = @_;
    if ( ref($self) && eval { $self->can ('Fetch') } ) {
        my $value = eval { $self->Fetch (@args) };
        return $value;
    }
    return $self;
}

*Tk86::Widget::traceVariable = \&traceVariable;
*Tk86::Widget::traceVdelete  = \&traceVdelete;
*Tk86::Widget::traceVinfo    = \&traceVinfo;

1;
