package Tk86::Trace;
use v5.44;
use Carp           ();
use Scalar::Util   qw(refaddr);
use Tk86::Variable ();

my %TRACE;

sub traceVariable {
    my ( $parent, $vref, $operation, $callback ) = @_;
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
            target    => $vref,
            callbacks => {},
        };
        $entry->{view} = [
            $entry->{variable},
            {
                -fetch   => [0],
                -store   => [0],
                -destroy => [0],
            },
        ];
    }
    my @callback = ref($callback) eq 'ARRAY' ? @{$callback} : ($callback);
    push @{ $entry->{callbacks}{$_} }, \@callback for split //, $operation;
    $entry->{variable}->AddTrace ( $operation, \@callback );
    _refresh_view ($entry);
    return $entry->{view};
}

sub _view_callbacks ($callbacks) {
    my $list = $callbacks || [];
    return [0] unless @{$list};
    return [ 1, map { ref($_) eq 'ARRAY' ? [ @{$_} ] : $_ } @{$list} ];
}

sub _refresh_view ($entry) {
    my $view  = $entry->{view} or return;
    my %views = (
        -fetch   => _view_callbacks ( $entry->{callbacks}{r} ),
        -store   => _view_callbacks ( $entry->{callbacks}{w} ),
        -destroy => _view_callbacks ( $entry->{callbacks}{u} ),
    );
    for my $key ( keys %views ) {
        my $target = $view->[1]{$key} ||= [];
        @{$target} = @{ $views{$key} };
    }
    return $view;
}

sub _same_callback ( $stored, $callback ) {
    my $left  = ref($stored) eq 'ARRAY'   ? $stored->[0]   : $stored;
    my $right = ref($callback) eq 'ARRAY' ? $callback->[0] : $callback;
    return 0 unless ref($left) && ref($right);
    return refaddr ($left) == refaddr ($right);
}

sub traceVdelete {
    my ( $parent, $vref, $operation, $callback ) = @_;
    my $key      = "$vref";
    my $entry    = $TRACE{$key} or return;
    my $variable = $entry->{variable};
    if ( !defined($operation) && !defined($callback) ) {
        my $before = $variable->{_value};
        my $value  = $variable->_run_trace ( 'w', undef, $before );
        $variable->{_value} = $before;
        $variable->_run_trace ( 'u', undef, $value );
        delete $entry->{callbacks};
        _refresh_view ($entry);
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
    _refresh_view ($entry);
    if ( !keys %{ $entry->{callbacks} } ) {
        delete $entry->{variable};
        $variable->Release;
        delete $TRACE{$key};
    }
    return;
}

sub traceVinfo {
    my ( $parent, $vref ) = @_;
    my $key      = "$vref";
    my $entry    = $TRACE{$key} or return;
    my $variable = $entry->{variable};
    my $type     = ref($vref);
    $type = 'SCALAR' if $type eq 'REF';
    my $fetch   = _view_callbacks ( $entry->{callbacks}{r} );
    my $store   = _view_callbacks ( $entry->{callbacks}{w} );
    my $destroy = _view_callbacks ( $entry->{callbacks}{u} );
    my %info    = (
        -variable => $vref,
        -debug    => 0,
        -shadow   => 1,
        -fetch    => $fetch,
        -store    => $store,
        -destroy  => $destroy,
    );

    if ( $type eq 'SCALAR' ) {
        $info{-value} = $variable->Get;
    }
    else {
        $info{-ptr} = $variable->Get;
    }
    my $legible_value = sub {
        my ($value) = @_;
        return 'undef' unless defined $value;
        return ref($value) ? "$value" : "'$value'";
    };
    my @legible = (
        sprintf( "%-9s : %s", 'variable', $legible_value-> ($vref) ),
        sprintf( "%-9s : %s", 'debug',    $legible_value-> ( $info{-debug} ) ),
        sprintf( "%-9s : %s", 'shadow',   $legible_value-> ( $info{-shadow} ) ),
    );
    if ( $type eq 'SCALAR' ) {
        push @legible, sprintf( "%-9s : %s", 'value', $legible_value-> ( $info{-value} ) );
    }
    else {
        push @legible, sprintf( "%-9s : %s", 'ptr', $legible_value-> ( $info{-ptr} ) );
    }
    push @legible, sprintf( "%-9s : %s", 'destroy', $legible_value-> ($destroy) );
    push @legible, sprintf( "%-9s : %s", 'fetch',   $legible_value-> ($fetch) );
    push @legible, sprintf( "%-9s : %s", 'store',   $legible_value-> ($store) );
    $info{-legible} = \@legible;
    return %info;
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
