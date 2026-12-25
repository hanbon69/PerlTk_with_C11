use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86 ();
require Tk86::Trace;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. Multiple write callbacks receive the original value and the oldest result wins.
{
    my $value = 1;
    my @events;
    my $first = sub {
        my ( $index, $new, $op, @extra ) = @_;
        push @events, [ 'w1', defined($index) ? $index : 'undef', $new, $op, @extra ];
        return $new + 10;
    };
    my $second = sub {
        my ( $index, $new, $op, @extra ) = @_;
        push @events, [ 'w2', defined($index) ? $index : 'undef', $new, $op, @extra ];
        return $new + 100;
    };
    my $trace1 = $mw->traceVariable ( \$value, 'w', [ $first,  'one' ] );
    my $trace2 = $mw->traceVariable ( \$value, 'w', [ $second, 'two' ] );
    is ( ref($trace1), 'ARRAY',        'Trace traceVariable returns Tk 8.4-style array reference' );
    is ( scalar( @{$trace1} ), 2,      'Trace trace variable view has two elements' );
    is ( ref( $trace1->[1] ),  'HASH', 'Trace view second element is a hash reference' );
    is_deeply (
        [ sort keys %{ $trace1->[1] } ],
        [qw(-destroy -fetch -store)],
        'Trace view exposes Tk 8.4 operation keys'
    );
    my $store_view = $trace1->[1]{-store};
    is ( $store_view->[0],         1,       'Trace store view is active' );
    is ( scalar( @{$store_view} ), 3,       'Trace store view lists both callbacks' );
    is ( ref( $store_view->[1] ),  'ARRAY', 'Trace callback entry is normalized to arrayref' );
    is (
        refaddr ( $store_view->[1][0] ),
        refaddr ($first),
        'Trace first callback entry preserves callback reference'
    );
    is ( $store_view->[1][1], 'one', 'Trace first callback entry preserves extra argument' );
    is (
        refaddr ( $store_view->[2][0] ),
        refaddr ($second),
        'Trace second callback entry preserves callback reference'
    );
    is ( $store_view->[2][1], 'two', 'Trace second callback entry preserves extra argument' );
    is_deeply ( $trace2->[1]{-fetch},   [0], 'Trace unused fetch view is inactive' );
    is_deeply ( $trace2->[1]{-destroy}, [0], 'Trace unused destroy view is inactive' );

    $value = 5;
    is ( $value, 15, 'Trace oldest write callback result becomes final value' );
    is_deeply (
        \@events,
        [ [ 'w2', 'undef', 5, 'w', 'two' ], [ 'w1', 'undef', 5, 'w', 'one' ], ],
        'Trace write callbacks run in reverse order with the original value'
    );

    my $extra = 0;
    my $ok    = eval {
        $mw->traceVariable ( \$extra, 'w', sub { return $_[1] }, 'ignored-extra' );
        1;
    };
    ok ( $ok, 'Trace traceVariable ignores extra arguments like Tk 8.4' );
    $extra = 3;
    is ( $extra, 3, 'Trace extra traceVariable argument does not alter callback' );

    $mw->traceVdelete ( \$value );
    $mw->traceVdelete ( \$extra );
}

# 2. Multiple read callbacks use original values; read result is stored and synced.
{
    my $value = 1;
    my @events;
    my $first = sub {
        my ( $index, $old, $op ) = @_;
        push @events, [ 'r1', $old, $op ];
        return $old + 10;
    };
    my $second = sub {
        my ( $index, $old, $op ) = @_;
        push @events, [ 'r2', $old, $op ];
        return $old + 100;
    };
    my $trace1 = $mw->traceVariable ( \$value, 'r', $first );
    $mw->traceVariable ( \$value, 'r', $second );
    my $name = $trace1->[0]->Name;

    my $copy = $value;
    is ( $copy, 11, 'Trace oldest read callback result is returned' );
    is_deeply (
        \@events,
        [ [ 'r2', 1, 'r' ], [ 'r1', 1, 'r' ], ],
        'Trace read callbacks run in reverse order with the original value'
    );
    my %info = $mw->traceVinfo ( \$value );
    is ( $info{-value}, 11, 'Trace read callback result is stored in variable' );
    is ( Tk86::invoke ( 'set', $name ),
        11, 'Trace read callback result is synchronized to Tcl variable' );

    my $second_copy = $value;
    is ( $second_copy, 21, 'Trace next read applies callback to stored value' );
    %info = $mw->traceVinfo ( \$value );
    is ( $info{-value}, 21, 'Trace second read result updates stored value' );

    $mw->traceVdelete ( \$value );
}

# 3. Array and hash traces carry index/key and update stored slots.
{
    my @array = ( 1, 2 );
    my @events;
    my $cb = sub {
        my ( $index, $value, $op ) = @_;
        push @events, [ $index, $value, $op ];
        return $value + 10;
    };
    $mw->traceVariable ( \@array, 'r', $cb );
    my $element = $array[1];
    is        ( $element, 12, 'Trace array read callback result is returned' );
    is_deeply ( \@events, [ [ 1, 2, 'r' ] ], 'Trace array read callback receives index and value' );
    my %ainfo = $mw->traceVinfo ( \@array );
    ok        ( exists $ainfo{-ptr},    'Trace array traceVinfo exposes -ptr' );
    ok        ( !exists $ainfo{-value}, 'Trace array traceVinfo omits -value' );
    is_deeply ( $ainfo{-ptr}, [ 1, 12 ], 'Trace array read result stored in slot' );
    is        ( $ainfo{-ptr}[1], 12, 'Trace array traceVinfo ptr reflects updated slot' );
    my $second = $array[1];
    is ( $second, 22, 'Trace array second read uses stored slot value' );
    $mw->traceVdelete ( \@array );

    my @write_array = ( 1, 2 );
    my @write_events;
    my $w1 = sub {
        my ( $index, $value, $op ) = @_;
        push @write_events, [ 'w1', $index, $value, $op ];
        return $value + 10;
    };
    my $w2 = sub {
        my ( $index, $value, $op ) = @_;
        push @write_events, [ 'w2', $index, $value, $op ];
        return $value + 100;
    };
    $mw->traceVariable ( \@write_array, 'w', $w1 );
    $mw->traceVariable ( \@write_array, 'w', $w2 );
    $write_array[1] = 5;
    is ( $write_array[1], 15, 'Trace array write callbacks keep oldest result' );
    is_deeply (
        \@write_events,
        [ [ 'w2', 1, 5, 'w' ], [ 'w1', 1, 5, 'w' ], ],
        'Trace array write callbacks receive original slot value in reverse order'
    );
    $mw->traceVdelete ( \@write_array );

    my %hash = ( alpha => 1 );
    my @hash_events;
    $mw->traceVariable (
        \%hash,
        'r',
        sub {
            my ( $key, $value, $op ) = @_;
            push @hash_events, [ $key, $value, $op ];
            return $value + 5;
        }
    );
    my $hash_value = $hash{alpha};
    is ( $hash_value, 6, 'Trace hash read callback result is returned' );
    is_deeply (
        \@hash_events,
        [ [ 'alpha', 1, 'r' ] ],
        'Trace hash read callback receives key and value'
    );
    my %hinfo = $mw->traceVinfo ( \%hash );
    ok ( exists $hinfo{-ptr},    'Trace hash traceVinfo exposes -ptr' );
    ok ( !exists $hinfo{-value}, 'Trace hash traceVinfo omits -value' );
    is ( $hinfo{-ptr}{alpha}, 6, 'Trace hash read result stored under key' );
    $mw->traceVdelete ( \%hash );
}

# 4. traceVinfo Tk 8.4 fields, legible output, partial delete, and full delete.
{
    my $value = 'HELLO';
    my $cb    = sub { return $_[1] };
    my $trace = $mw->traceVariable ( \$value, 'rw', [ $cb, 'arg' ] );
    my %info  = $mw->traceVinfo ( \$value );
    is_deeply (
        [ sort keys %info ],
        [qw(-debug -destroy -fetch -legible -shadow -store -value -variable)],
        'Trace traceVinfo exposes Tk 8.4 scalar keys'
    );
    is ( refaddr ( $info{-variable} ), refaddr ( \$value ), 'Trace info variable matches target' );
    is ( $info{-debug},                0,                   'Trace info debug flag' );
    is ( $info{-shadow},               1,                   'Trace info shadow flag' );
    is ( $info{-value},                'HELLO',             'Trace info current value' );
    is ( $info{-fetch}[0],             1,                   'Trace info fetch is active' );
    is ( $info{-store}[0],             1,                   'Trace info store is active' );
    is_deeply ( $info{-destroy}, [0], 'Trace info destroy is inactive' );
    is ( ref( $info{-fetch}[1] ),         'ARRAY',       'Trace info fetch callback is arrayref' );
    is ( refaddr ( $info{-fetch}[1][0] ), refaddr ($cb), 'Trace info fetch callback matches' );
    is ( $info{-fetch}[1][1],             'arg',   'Trace info fetch callback argument retained' );
    is ( ref( $info{-legible} ),          'ARRAY', 'Trace info legible list is arrayref' );
    my $legible = join( "\n", @{ $info{-legible} } );
    like ( $legible, qr/^variable\s+:/m, 'Trace legible includes variable line' );
    like ( $legible, qr/^debug\s+:/m,    'Trace legible includes debug line' );
    like ( $legible, qr/^shadow\s+:/m,   'Trace legible includes shadow line' );
    like ( $legible, qr/^value\s+:/m,    'Trace legible includes value line' );
    like ( $legible, qr/^destroy\s+:/m,  'Trace legible includes destroy line' );
    like ( $legible, qr/^fetch\s+:/m,    'Trace legible includes fetch line' );
    like ( $legible, qr/^store\s+:/m,    'Trace legible includes store line' );

    my $missing = 1;
    my @none    = $mw->traceVinfo ( \$missing );
    is ( scalar(@none), 0, 'Trace traceVinfo untraced variable returns empty list' );
    my $none_scalar = $mw->traceVinfo ( \$missing );
    ok ( !defined($none_scalar), 'Trace traceVinfo untraced variable returns undef scalar' );

    $mw->traceVdelete ( \$value, 'r', $cb );
    my %after = $mw->traceVinfo ( \$value );
    is_deeply ( $after{-fetch}, [0], 'Trace partial delete clears fetch view' );
    is        ( $after{-store}[0], 1, 'Trace partial delete keeps store active' );
    $mw->traceVdelete ( \$value );
    ok ( !tied($value), 'Trace full delete releases tied variable' );

    my $delete_value = 5;
    my @delete_events;
    $mw->traceVariable (
        \$delete_value,
        'rwu',
        sub {
            my ( $index, $val, $op ) = @_;
            push @delete_events, [ $op, $val ];
            return $op eq 'w' ? $val + 1 : $val;
        }
    );
    $mw->traceVdelete ( \$delete_value );
    is ( $delete_value, 5, 'Trace full delete retains pre-final-write value' );
    is_deeply (
        \@delete_events,
        [ [ 'w', 5 ], [ 'u', 6 ] ],
        'Trace full delete runs write then undo with final write result'
    );
    ok ( !tied($delete_value), 'Trace full delete unties variable' );
    my @gone = $mw->traceVinfo ( \$delete_value );
    is ( scalar(@gone), 0, 'Trace full delete removes traceVinfo entry' );
}

$mw->destroy;
done_testing ();

1;
