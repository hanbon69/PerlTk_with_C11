package Tk86::Variable;
use v5.44;
use utf8;
use Carp;
use Scalar::Util qw(refaddr weaken);
use Tk86         ();

my %VARIABLES;
my %NAMES;
my $NEXT_ID = 0;

sub new ( $class, $target ) {
    my $type = ref($target);
    $type = 'SCALAR' if $type eq 'REF';
    my $implementation;
    if ( $type eq 'SCALAR' ) {
        $implementation = 'Tk86::Variable';
    }
    elsif ( $type eq 'ARRAY' ) {
        $implementation = 'Tk86::ListVariable';
    }
    elsif ( $type eq 'HASH' ) {
        $implementation = 'Tk86::HashVariable';
    }
    else {
        croak ("Tk86 variable target must be a scalar, array, or hash reference");
    }

    my $key = refaddr ($target);
    if ( my $existing = $VARIABLES{$key} ) {
        return $existing->Acquire if !$existing->{_destroyed};
    }

    my $name = '::perlVar' . $NEXT_ID++;
    my $initial;
    if ( $type eq 'SCALAR' ) {
        $initial = $$target;
    }
    elsif ( $type eq 'ARRAY' ) {
        $initial = [ @{$target} ];
    }
    else {
        $initial = { %{$target} };
    }

    my $self;
    my $ok = eval {
        if ( $type eq 'SCALAR' ) {
            $self = tie( $$target, $implementation, $target, $name );
        }
        elsif ( $type eq 'ARRAY' ) {
            $self = tie( @{$target}, $implementation, $target, $name );
        }
        else {
            $self = tie( %{$target}, $implementation, $target, $name );
        }
        Tk86::variableCreate ( $name, $initial, $self );
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        {
            no warnings 'untie';
            if ( $type eq 'SCALAR' ) {
                untie($$target);
            }
            elsif ( $type eq 'ARRAY' ) {
                untie( @{$target} );
            }
            else {
                untie( %{$target} );
            }
        }
        delete( $NAMES{$name} );
        croak ($error);
    }
    $VARIABLES{$key} = $self;
    weaken ( $VARIABLES{$key} );
    return $self->Acquire;
}

sub Lookup ( $class, $name ) {
    return $NAMES{$name};
}

sub _tied_object ( $class, $target, $name, $value ) {
    my $self = bless {
        _target    => $target,
        _name      => $name,
        _value     => $value,
        _refs      => 0,
        _syncing   => 0,
        _destroyed => 0,
    }, $class;
    $NAMES{$name} = $self;
    weaken ( $NAMES{$name} );
    return $self;
}

sub _sync_to_tcl ($self) {
    return if $self->{_syncing} || $self->{_destroyed};
    $self->{_syncing} = 1;
    my $ok    = eval { Tk86::variableSet ( $self->{_name}, $self->_tcl_argument ); 1 };
    my $error = $@;
    $self->{_syncing} = 0;
    croak ($error) if !$ok;
    return;
}

sub _tcl_argument ($self) {
    return $self->_tcl_value;
}

sub _tcl_value ($self) {
    return $self->{_value};
}

sub _store_from_tcl ( $self, $value ) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $previous = $self->{_value};
    my $ok       = eval {
        my $next = $self->_run_trace ( 'w', undef, $value );
        $self->{_value} = $next;
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->{_value} = $previous;
        croak ($error);
    }
    return;
}

sub TIESCALAR ( $class, $target, $name ) {
    return $class->_tied_object ( $target, $name, $$target );
}

sub FETCH ($self) {
    return $self->{_value} if $self->{_syncing} || $self->{_destroyed};
    my $traces = $self->{_traces}{r};
    return $self->{_value} unless $traces && @{$traces};
    my $before = $self->{_value};
    my $value  = $self->_run_trace ( 'r', undef, $before );
    if ( Tk86::Variable::_trace_value_changed ( $before, $value ) ) {
        $self->{_value} = $value;
        my $ok = eval { $self->_sync_to_tcl; 1 };
        if ( !$ok ) {
            my $error = $@;
            $self->{_value} = $before;
            eval { $self->_sync_to_tcl };
            croak ($error);
        }
    }
    return $value;
}

sub AddTrace ( $self, $operations, $callback ) {
    for my $op ( split //, $operations ) {
        croak ("invalid Tk86 trace operation: $op") unless $op =~ /[rwu]/;
        push @{ $self->{_traces}{$op} }, $callback;
    }
    return $self;
}

sub RemoveTrace ( $self, $operations = 'rwu', $callback = undef ) {
    for my $op ( split //, $operations ) {
        if ( defined($callback) ) {
            my $traces = $self->{_traces}{$op} or next;
            $self->{_traces}{$op} = [
                grep {
                    my $stored = ref($_) eq 'ARRAY' ? $_->[0] : $_;
                    !(     ref($stored) eq 'CODE'
                        && ref($callback) eq 'CODE'
                        && refaddr ($stored) == refaddr ($callback) )
                } @{$traces}
            ];
        }
        else {
            delete $self->{_traces}{$op};
        }
    }
    return $self;
}

sub TraceInfo ( $self, $operation = undef ) {
    if ( defined($operation) ) {
        return @{ $self->{_traces}{$operation} // [] };
    }
    return %{ $self->{_traces} // {} };
}

sub _trace_value_changed ( $old, $new ) {
    return 1 if defined($old) != defined($new);
    return 0 unless defined($old);
    return "$old" ne "$new";
}

sub _run_trace ( $self, $op, $index, $value ) {
    return $value if $self->{_syncing} || $self->{_destroyed};
    my $traces   = $self->{_traces}{$op} or return $value;
    my $original = $value;
    my $result   = $value;
    my $invoked  = 0;
    for my $stored ( reverse @{$traces} ) {
        my @callback = ref($stored) eq 'ARRAY' ? @{$stored} : ($stored);
        my $sub      = shift @callback;
        next unless ref($sub) eq 'CODE';
        $result  = $sub-> ( $index, $original, $op, @callback );
        $invoked = 1;
    }
    return $invoked ? $result : $value;
}

sub STORE ( $self, $value ) {
    return $value if $self->{_syncing} || $self->{_destroyed};
    $value = $self->_run_trace ( 'w', undef, $value );
    my $previous = $self->{_value};
    $self->{_value} = $value;
    my $ok    = eval { $self->_sync_to_tcl; 1 };
    my $error = $@;
    if ( !$ok ) {
        $self->{_value} = $previous;
        eval { $self->_sync_to_tcl };
        croak ($error);
    }
    return $value;
}

sub Acquire ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    $self->{_refs}++;
    return $self;
}

sub Release ($self) {
    return if $self->{_destroyed};
    if ( --$self->{_refs} > 0 ) {
        return;
    }
    if ( $self->{_refs} < 0 ) {
        $self->{_refs} = 0;
        croak ("Tk86 variable released too many times");
    }
    $self->Detach;
    return;
}

sub Detach ($self) {
    return if $self->{_destroyed};
    $self->_run_trace ( 'u', undef, $self->{_value} );
    my $target = $self->{_target};
    my $type   = ref($target);
    {
        no warnings 'untie';
        if ( $type eq 'SCALAR' || $type eq 'REF' ) {
            untie($$target);
        }
        elsif ( $type eq 'ARRAY' ) {
            untie( @{$target} );
        }
        else {
            untie( %{$target} );
        }
    }
    if ( $type eq 'SCALAR' || $type eq 'REF' ) {
        $$target = $self->{_value};
    }
    elsif ( $type eq 'ARRAY' ) {
        @{$target} = @{ $self->{_value} };
    }
    else {
        %{$target} = %{ $self->{_value} };
    }
    Tk86::variableDestroy ( $self->{_name}, $self );
    delete( $NAMES{ $self->{_name} } );
    delete( $VARIABLES{ refaddr ($target) } );
    $self->{_destroyed} = 1;
    $self->{_refs}      = 0;
    $self->{_target}    = undef;
    return;
}

sub ResetAll ($class) {
    my @variables = grep { defined($_) } values %NAMES;
    $_->Detach for @variables;
    %VARIABLES = ();
    %NAMES     = ();
    return;
}

sub Name ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    return $self->{_name};
}

sub Ref ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    return $self->{_target};
}

sub Sync ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    $self->_sync_to_tcl;
    return $self;
}

sub Get ($self) {
    return $self->{_value};
}

sub Set ( $self, $value ) {
    ${ $self->{_target} } = $value;
    return $self->Get;
}

sub DESTROY ($self) { return }

package Tk86::ListVariable;
use v5.44;
use Carp;
use parent -norequire, 'Tk86::Variable';

sub TIEARRAY ( $class, $target, $name ) {
    return $class->_tied_object ( $target, $name, [ @{$target} ] );
}

sub _snapshot ($self) {
    return [ @{ $self->{_value} } ];
}

sub _commit ( $self, $snapshot ) {
    my $ok    = eval { $self->_sync_to_tcl; 1 };
    my $error = $@;
    if ( !$ok ) {
        @{ $self->{_value} } = @{$snapshot};
        eval { $self->_sync_to_tcl };
        croak ($error);
    }
    return;
}

sub FETCH ( $self, $index ) {
    return $self->{_value}[$index] if $self->{_syncing} || $self->{_destroyed};
    my $traces = $self->{_traces}{r};
    return $self->{_value}[$index] unless $traces && @{$traces};
    my $before = $self->{_value}[$index];
    my $value  = $self->_run_trace ( 'r', $index, $before );
    if ( Tk86::Variable::_trace_value_changed ( $before, $value ) ) {
        my $snapshot = $self->_snapshot;
        $self->{_value}[$index] = $value;
        my $ok = eval { $self->_sync_to_tcl; 1 };
        if ( !$ok ) {
            my $error = $@;
            @{ $self->{_value} } = @{$snapshot};
            eval { $self->_sync_to_tcl };
            croak ($error);
        }
    }
    return $value;
}

sub STORE ( $self, $index, $value ) {
    return $value if $self->{_syncing} || $self->{_destroyed};
    $value = $self->_run_trace ( 'w', $index, $value );
    my $snapshot = $self->_snapshot;
    $self->{_value}[$index] = $value;
    $self->_commit ($snapshot);
    return $value;
}

sub FETCHSIZE ($self) {
    return scalar @{ $self->{_value} };
}

sub EXTEND { return }

sub STORESIZE ( $self, $size ) {
    return $size if $self->{_syncing} || $self->{_destroyed};
    croak ("Tk86 array variable size must not be negative") if $size < 0;
    my $snapshot = $self->_snapshot;
    $#{ $self->{_value} } = $size - 1;
    $self->_commit ($snapshot);
    return $size;
}

sub EXISTS ( $self, $index ) {
    return exists $self->{_value}[$index];
}

sub DELETE ( $self, $index ) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    my $value    = delete $self->{_value}[$index];
    $self->_commit ($snapshot);
    return $value;
}

sub CLEAR ($self) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    $self->{_value} = [];
    $self->_commit ($snapshot);
    return;
}

sub PUSH ( $self, @values ) {
    return scalar @{ $self->{_value} } if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    push @{ $self->{_value} }, @values;
    $self->_commit ($snapshot);
    return scalar @{ $self->{_value} };
}

sub POP ($self) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    my $value    = pop @{ $self->{_value} };
    $self->_commit ($snapshot);
    return $value;
}

sub SHIFT ($self) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    my $value    = shift @{ $self->{_value} };
    $self->_commit ($snapshot);
    return $value;
}

sub UNSHIFT ( $self, @values ) {
    return scalar @{ $self->{_value} } if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    unshift @{ $self->{_value} }, @values;
    $self->_commit ($snapshot);
    return scalar @{ $self->{_value} };
}

sub SPLICE ( $self, $offset, $length, @values ) {
    return wantarray ? () : undef if $self->{_syncing} || $self->{_destroyed};
    my $size = scalar @{ $self->{_value} };
    $offset = $size + $offset if $offset < 0;
    $offset = 0               if $offset < 0;
    $offset = $size           if $offset > $size;
    if ( !defined $length ) {
        $length = $size - $offset;
    }
    elsif ( $length < 0 ) {
        my $end = $size + $length;
        $length = $end > $offset ? $end - $offset : 0;
    }
    my $snapshot = $self->_snapshot;
    my @removed  = splice @{ $self->{_value} }, $offset, $length, @values;
    $self->_commit ($snapshot);
    return wantarray ? @removed : ( defined $removed[-1] ? $removed[-1] : undef );
}

sub _tcl_argument ($self) {
    return $self->{_value};
}

sub _tcl_value ($self) {
    return Tk86::list ( @{ $self->{_value} } );
}

sub _store_from_tcl ( $self, $value ) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $previous = $self->{_value};
    my $ok       = eval {
        my $list = ref($value) eq 'ARRAY' ? $value : [ Tk86::splitList ($value) ];
        my @values =
            map { $self->_run_trace ( 'w', $_, $list->[$_] ) } 0 .. $#{$list};
        $self->{_value} = \@values;
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->{_value} = $previous;
        croak ($error);
    }
    return;
}

sub Get ($self) {
    return [ @{ $self->{_value} } ];
}

sub Set ( $self, @values ) {
    my $list     = @values == 1 && ref( $values[0] ) eq 'ARRAY' ? $values[0] : \@values;
    my $snapshot = $self->_snapshot;
    $self->{_value} = [ @{$list} ];
    $self->_commit ($snapshot);
    return $self->Get;
}

package Tk86::HashVariable;
use v5.44;
use Carp;
use parent -norequire, 'Tk86::Variable';

sub TIEHASH ( $class, $target, $name ) {
    return $class->_tied_object ( $target, $name, { %{$target} } );
}

sub _snapshot ($self) {
    return { %{ $self->{_value} } };
}

sub _commit ( $self, $snapshot ) {
    my $ok    = eval { $self->_sync_to_tcl; 1 };
    my $error = $@;
    if ( !$ok ) {
        %{ $self->{_value} } = %{$snapshot};
        eval { $self->_sync_to_tcl };
        croak ($error);
    }
    return;
}

sub FETCH ( $self, $key ) {
    return $self->{_value}{$key} if $self->{_syncing} || $self->{_destroyed};
    my $traces = $self->{_traces}{r};
    return $self->{_value}{$key} unless $traces && @{$traces};
    my $before = $self->{_value}{$key};
    my $value  = $self->_run_trace ( 'r', $key, $before );
    if ( Tk86::Variable::_trace_value_changed ( $before, $value ) ) {
        my $snapshot = $self->_snapshot;
        $self->{_value}{$key} = $value;
        my $ok = eval { $self->_sync_to_tcl; 1 };
        if ( !$ok ) {
            my $error = $@;
            %{ $self->{_value} } = %{$snapshot};
            eval { $self->_sync_to_tcl };
            croak ($error);
        }
    }
    return $value;
}

sub STORE ( $self, $key, $value ) {
    return $value if $self->{_syncing} || $self->{_destroyed};
    $value = $self->_run_trace ( 'w', $key, $value );
    my $snapshot = $self->_snapshot;
    $self->{_value}{$key} = $value;
    $self->_commit ($snapshot);
    return $value;
}

sub EXISTS ( $self, $key ) {
    return exists $self->{_value}{$key};
}

sub DELETE ( $self, $key ) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    my $value    = delete $self->{_value}{$key};
    $self->_commit ($snapshot);
    return $value;
}

sub CLEAR ($self) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $snapshot = $self->_snapshot;
    $self->{_value} = {};
    $self->_commit ($snapshot);
    return;
}

sub FIRSTKEY ($self) {
    $self->{_keys}  = [ sort keys %{ $self->{_value} } ];
    $self->{_index} = 0;
    return $self->NEXTKEY;
}

sub NEXTKEY ( $self, $lastkey = undef ) {
    my $keys = $self->{_keys} // [];
    return undef if $self->{_index} >= @{$keys};
    return $keys->[ $self->{_index}++ ];
}

sub SCALAR ($self) {
    return scalar keys %{ $self->{_value} };
}

sub _tcl_argument ($self) {
    return $self->{_value};
}

sub _tcl_value ($self) {
    return Tk86::dict ( map { ( $_, $self->{_value}{$_} ) } sort keys %{ $self->{_value} } );
}

sub _store_from_tcl ( $self, $value ) {
    return if $self->{_syncing} || $self->{_destroyed};
    my $previous = $self->{_value};
    my $ok       = eval {
        my %incoming;
        if ( ref($value) eq 'HASH' ) {
            %incoming = %{$value};
        }
        elsif ( ref($value) eq 'ARRAY' ) {
            croak ("Tk86 hash variable requires an even Tcl list") if @{$value} % 2;
            %incoming = @{$value};
        }
        else {
            my @items = Tk86::splitList ($value);
            croak ("Tk86 hash variable requires an even Tcl list") if @items % 2;
            %incoming = @items;
        }
        my %values =
            map { $_ => $self->_run_trace ( 'w', $_, $incoming{$_} ) } keys %incoming;
        $self->{_value} = \%values;
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->{_value} = $previous;
        croak ($error);
    }
    return;
}

sub Get ($self) {
    return { %{ $self->{_value} } };
}

sub Set ( $self, @values ) {
    my $hash;
    if ( @values == 1 && ref( $values[0] ) eq 'HASH' ) {
        $hash = $values[0];
    }
    else {
        croak ("Tk86 hash variable requires key/value pairs") if @values % 2;
        $hash = {@values};
    }
    my $snapshot = $self->_snapshot;
    $self->{_value} = { %{$hash} };
    $self->_commit ($snapshot);
    return $self->Get;
}

1;
