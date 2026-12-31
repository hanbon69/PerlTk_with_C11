use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Variable ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage105' );

# 1. Scalar Variable creation, lookup, identity, and public accessors.
{
    my $value    = 'initial';
    my $variable = Tk86::variable ( \$value );
    isa_ok ( $variable, 'Tk86::Variable', 'scalar variable implementation' );
    like   ( $variable->Name, qr/\A::perlVar\d+\z/, 'scalar variable Name format' );
    my $saved_name = $variable->Name;
    is ( refaddr ( $variable->Ref ), refaddr ( \$value ), 'scalar Ref returns original reference' );
    is (
        refaddr ( Tk86::Variable->Lookup ( $variable->Name ) ),
        refaddr ($variable),
        'Lookup returns live scalar variable'
    );
    is ( Tk86::Variable->Lookup ('::noSuchPerlVar'), undef, 'Lookup unknown returns undef' );
    is ( $variable->Get,                        'initial',  'scalar Get returns initial value' );
    is ( $variable->Set ('one'),                'one',      'scalar Set returns assigned value' );
    is ( $variable->Get,                        'one',      'scalar Get reads assigned value' );
    is ( $value,                                'one',      'scalar Set updates Perl scalar' );
    is ( Tk86::variableGet ( $variable->Name ), 'one',      'scalar Set updates Tcl variable' );
    Tk86::variableSet ( $variable->Name, 'tcl' );
    is ( $value,                      'tcl',               'Tcl write updates Perl scalar' );
    is ( $variable->Get,              'tcl',               'scalar Get reads Tcl write' );
    is ( refaddr ( $variable->Sync ), refaddr ($variable), 'Sync returns the variable object' );

    my $second = Tk86::variable ( \$value );
    is ( refaddr ($second),  refaddr ($variable), 'second new on same target returns same object' );
    is ( $variable->Release, undef, 'first Release returns undef and keeps handle alive' );
    ok ( tied($value), 'target remains tied while another reference is held' );
    is ( $variable->Release, undef, 'last Release returns undef' );
    ok ( !tied($value), 'target is untied after final Release' );
    is ( $value,                               'tcl', 'scalar value is preserved after Release' );
    is ( Tk86::Variable->Lookup ($saved_name), undef, 'Lookup returns undef after Release' );
    is ( $variable->Release,                   undef, 'Release after destruction is idempotent' );

    my $name_ok = eval { $variable->Name; 1 };
    ok   ( !$name_ok, 'Name after Release croaks' );
    like ( $@, qr/Tk86 variable is destroyed/, 'Name destroyed error' );
    my $ref_ok = eval { $variable->Ref; 1 };
    ok   ( !$ref_ok, 'Ref after Release croaks' );
    like ( $@, qr/Tk86 variable is destroyed/, 'Ref destroyed error' );
    my $sync_ok = eval { $variable->Sync; 1 };
    ok   ( !$sync_ok, 'Sync after Release croaks' );
    like ( $@, qr/Tk86 variable is destroyed/, 'Sync destroyed error' );
    my $acquire_ok = eval { $variable->Acquire; 1 };
    ok   ( !$acquire_ok, 'Acquire after Release croaks' );
    like ( $@, qr/Tk86 variable is destroyed/, 'Acquire destroyed error' );
}

# 2. Scalar traces, Set return after trace, and Detach lifecycle.
{
    my $value    = 'base';
    my $variable = Tk86::variable ( \$value );
    my @writes;
    my $write_trace = sub {
        my ( $index, $new, $op ) = @_;
        push @writes, [ $index, $new, $op ];
        return $new . '-traced';
    };
    is (
        refaddr ( $variable->AddTrace ( 'w', $write_trace ) ),
        refaddr ($variable),
        'AddTrace returns variable object'
    );
    is ( $variable->Set ('next'), 'next-traced', 'scalar Set returns traced stored value' );
    is ( $variable->Get,          'next-traced', 'scalar Get contains traced value' );
    is ( $value,                  'next-traced', 'Perl scalar contains traced value' );
    is_deeply ( \@writes, [ [ undef, 'next', 'w' ] ], 'write trace callback arguments' );

    my @w_list = $variable->TraceInfo ('w');
    is ( scalar(@w_list),   1,      'TraceInfo operation list returns one callback' );
    is ( ref( $w_list[0] ), 'CODE', 'TraceInfo operation list callback type' );
    my $w_scalar = $variable->TraceInfo ('w');
    is ( $w_scalar,                  1, 'TraceInfo operation scalar returns callback count' );
    is ( $variable->TraceInfo ('r'), 0, 'TraceInfo untraced operation scalar count zero' );
    my $removed = $variable->RemoveTrace ( 'w', $write_trace );
    is ( refaddr ($removed),         refaddr ($variable), 'RemoveTrace returns variable object' );
    is ( $variable->TraceInfo ('w'), 0,                   'RemoveTrace removes callback' );
    is ( $variable->Set ('plain'),   'plain', 'Set returns plain value after trace removal' );

    my $bad_ok = eval { $variable->AddTrace ( 'z', $write_trace ); 1 };
    ok   ( !$bad_ok, 'AddTrace rejects invalid trace operation' );
    like ( $@, qr/invalid Tk86 trace operation: z/, 'AddTrace invalid operation error' );

    my $read_value;
    my $read_trace = sub {
        my ( $index, $old, $op ) = @_;
        $read_value = $old . '-read';
        return $read_value;
    };
    $variable->AddTrace ( 'r', $read_trace );
    my $fetched = $value;
    is ( $fetched,       'plain-read', 'tied scalar FETCH applies read trace' );
    is ( $variable->Get, 'plain-read', 'Get sees read trace result' );
    is ( Tk86::variableGet ( $variable->Name ), 'plain-read',
        'read trace result synchronizes Tcl' );
    $variable->RemoveTrace ('r');

    my $undef_hits  = 0;
    my $undef_trace = sub { $undef_hits++; return };
    $variable->AddTrace ( 'u', $undef_trace );
    my $trace_name = $variable->Name;
    is ( $variable->Detach, undef, 'Detach returns undef' );
    is ( $undef_hits,       1,     'Detach invokes unset trace' );
    ok ( !tied($value), 'Detach unties scalar target' );
    is ( $value,                               'plain-read', 'Detach preserves scalar value' );
    is ( Tk86::Variable->Lookup ($trace_name), undef,        'Lookup returns undef after Detach' );

    my $invalid_ok = eval { Tk86::Variable->new ('not-a-reference'); 1 };
    ok ( !$invalid_ok, 'Variable new rejects non-reference target' );
    like ( $@, qr/must be a scalar, array, or hash reference/,
        'Variable new invalid target error' );
}

# 3. ListVariable and HashVariable public query/update/Detach contracts.
{
    my @items    = ( 'a', 'b' );
    my $list_var = Tk86::variable ( \@items );
    isa_ok    ( $list_var, 'Tk86::ListVariable', 'list variable implementation' );
    is_deeply ( $list_var->Get, [ 'a', 'b' ], 'ListVariable Get returns initial list' );
    my $list_copy = $list_var->Get;
    push @{$list_copy}, 'copy-only';
    is_deeply ( $list_var->Get, [ 'a', 'b' ], 'ListVariable Get returns copy' );
    my $array_set = $list_var->Set ( [ 'x', 'y' ] );
    is_deeply ( $array_set, [ 'x', 'y' ], 'ListVariable Set arrayref returns copy' );
    is_deeply ( \@items,    [ 'x', 'y' ], 'ListVariable Set arrayref updates target' );
    my $list_set = $list_var->Set ( 'p', 'q' );
    is_deeply ( $list_set, [ 'p', 'q' ], 'ListVariable Set list returns copy' );
    is        ( Tk86::variableGet ( $list_var->Name ), 'p q', 'ListVariable Set updates Tcl list' );
    my $scalar_set = $list_var->Set ('single');
    is_deeply ( $scalar_set, ['single'], 'ListVariable Set scalar wraps in one element' );
    is (
        refaddr ( $list_var->Sync ),
        refaddr ($list_var),
        'ListVariable Sync returns variable object'
    );
    my $list_name = $list_var->Name;
    is        ( $list_var->Detach, undef, 'ListVariable Detach returns undef' );
    ok        ( !tied(@items), 'ListVariable Detach unties array' );
    is_deeply ( \@items, ['single'], 'ListVariable Detach preserves array value' );
    is ( Tk86::Variable->Lookup ($list_name), undef, 'ListVariable Lookup cleared after Detach' );

    my %hash     = ( a => 1, b => 2 );
    my $hash_var = Tk86::variable ( \%hash );
    isa_ok    ( $hash_var, 'Tk86::HashVariable', 'hash variable implementation' );
    is_deeply ( $hash_var->Get, { a => 1, b => 2 }, 'HashVariable Get returns initial hash' );
    my $hash_copy = $hash_var->Get;
    $hash_copy->{a} = 99;
    is ( $hash{a}, 1, 'HashVariable Get returns copy' );
    my $pairs_set = $hash_var->Set ( c => 3, d => 4 );
    is_deeply ( $pairs_set, { c => 3, d => 4 }, 'HashVariable Set pairs returns copy' );
    is_deeply ( \%hash,     { c => 3, d => 4 }, 'HashVariable Set pairs updates target' );
    my $href_set = $hash_var->Set ( { e => 5 } );
    is_deeply ( $href_set, { e => 5 }, 'HashVariable Set hashref returns copy' );
    is        ( Tk86::variableGet ( $hash_var->Name ), 'e 5', 'HashVariable Set updates Tcl dict' );
    my $odd_ok = eval { $hash_var->Set ( 'odd', 'value', 'missing' ); 1 };
    ok   ( !$odd_ok, 'HashVariable Set rejects odd key/value count' );
    like ( $@, qr/hash variable requires key\/value pairs/, 'HashVariable odd Set error' );
    is (
        refaddr ( $hash_var->Sync ),
        refaddr ($hash_var),
        'HashVariable Sync returns variable object'
    );
    my $hash_name = $hash_var->Name;
    is        ( $hash_var->Detach, undef, 'HashVariable Detach returns undef' );
    ok        ( !tied(%hash), 'HashVariable Detach unties hash' );
    is_deeply ( \%hash, { e => 5 }, 'HashVariable Detach preserves hash value' );
    is ( Tk86::Variable->Lookup ($hash_name), undef, 'HashVariable Lookup cleared after Detach' );
}

# 4. ResetAll lifecycle across variable types.
{
    my $scalar = 's';
    my @array  = ( 1, 2 );
    my %hash   = ( a => 1 );
    my $sv     = Tk86::variable ( \$scalar );
    my $av     = Tk86::variable ( \@array );
    my $hv     = Tk86::variable ( \%hash );
    my $sname  = $sv->Name;
    my $aname  = $av->Name;
    my $hname  = $hv->Name;
    is ( Tk86::Variable->ResetAll, undef, 'ResetAll returns undef' );
    ok ( !tied($scalar), 'ResetAll unties scalar' );
    ok ( !tied(@array),  'ResetAll unties array' );
    ok ( !tied(%hash),   'ResetAll unties hash' );
    is_deeply (
        [ $scalar, \@array,  \%hash ],
        [ 's',     [ 1, 2 ], { a => 1 } ],
        'ResetAll preserves variable values'
    );
    is ( Tk86::Variable->Lookup ($sname), undef, 'ResetAll clears scalar lookup' );
    is ( Tk86::Variable->Lookup ($aname), undef, 'ResetAll clears array lookup' );
    is ( Tk86::Variable->Lookup ($hname), undef, 'ResetAll clears hash lookup' );
    my $released_ok = eval { $sv->Name; 1 };
    ok ( !$released_ok, 'ResetAll invalidates variable objects' );
}

$mw->destroy;
done_testing ();
