package Tk::Tk86::Trace;
use v5.44;
use Carp               ();
use Tk::Tk86::Variable ();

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
            variable  => Tk::Tk86::Variable->new ($vref),
            callbacks => {},
        };
    }
    my @callback = ref($callback) eq 'ARRAY' ? @{$callback} : ($callback);
    push @{ $entry->{callbacks}{$_} }, \@callback for split //, $operation;
    $entry->{variable}->AddTrace ( $operation, \@callback );
    return $entry;
}

sub traceVdelete ( $parent, $vref, $operation = undef, $callback = undef ) {
    my $key      = "$vref";
    my $entry    = $TRACE{$key} or return;
    my $variable = delete $entry->{variable};
    $variable->RemoveTrace ( defined($operation) ? $operation : 'rwu' );
    $variable->Release;
    delete $TRACE{$key};
    return;
}

sub traceVinfo ( $parent, $vref ) {
    my $key      = "$vref";
    my $entry    = $TRACE{$key} or return;
    my $variable = $entry->{variable};
    return $variable->TraceInfo;
}

*Tk::Tk86::Widget::traceVariable = \&traceVariable;
*Tk::Tk86::Widget::traceVdelete  = \&traceVdelete;
*Tk::Tk86::Widget::traceVinfo    = \&traceVinfo;

1;
