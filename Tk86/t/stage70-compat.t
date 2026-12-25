use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86 ();
require Tk86::Trace;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub tcl_list {
    my ($variable) = @_;
    return Tk86::splitList ( Tk86::variableGet ( $variable->Name ) );
}

# 1. ListVariable tie operations synchronize and roll back with Tcl.
{
    my @items    = ( 1, 2, 3, 4 );
    my $variable = Tk86::variable ( \@items );
    my $name     = $variable->Name;

    my $length = push @items, 5, 6;
    is ( $length,                   6,             'ListVariable push returns new length' );
    is ( Tk86::variableGet ($name), '1 2 3 4 5 6', 'ListVariable push updates Tcl' );

    my $popped = pop @items;
    is ( $popped,                   6,           'ListVariable pop returns removed value' );
    is ( Tk86::variableGet ($name), '1 2 3 4 5', 'ListVariable pop updates Tcl' );
    my $shifted = shift @items;
    is ( $shifted,                  1,         'ListVariable shift returns removed value' );
    is ( Tk86::variableGet ($name), '2 3 4 5', 'ListVariable shift updates Tcl' );

    my $unshifted = unshift @items, 0;
    is ( $unshifted,                5,           'ListVariable unshift returns new length' );
    is ( Tk86::variableGet ($name), '0 2 3 4 5', 'ListVariable unshift updates Tcl' );
    is ( scalar(@items),            5,           'ListVariable unshift length matches' );

    my $present = exists $items[2];
    ok ( $present, 'ListVariable exists sees present element' );
    my $deleted = delete $items[2];
    is ( $deleted, 3, 'ListVariable delete returns removed element' );
    my $still_present = exists $items[2];
    ok ( !$still_present,       'ListVariable delete removes element' );
    ok ( !defined( $items[2] ), 'ListVariable deleted slot is undef' );
    is_deeply (
        $variable->Get,
        [ 0, 2, undef, 4, 5 ],
        'ListVariable Set/Get reflects deleted slot'
    );

    @items = ();
    is ( scalar(@items),            0,  'ListVariable clear empties Perl array' );
    is ( Tk86::variableGet ($name), '', 'ListVariable clear synchronizes Tcl' );
    is_deeply ( $variable->Get, [], 'ListVariable clear Get empty' );

    @items = ( 1, 2, 3, 4 );
    my @negative_removed = splice @items, 1, -1;
    is_deeply (
        \@negative_removed,
        [ 2, 3 ],
        'ListVariable splice negative length removes correct range'
    );
    is_deeply ( \@items, [ 1, 4 ], 'ListVariable splice negative length result' );
    is        ( Tk86::variableGet ($name), '1 4', 'ListVariable splice negative length syncs Tcl' );

    @items = ( 1, 2, 3, 4 );
    my @replaced = splice @items, 1, -2, 'x', 'y';
    is_deeply ( \@replaced, [2], 'ListVariable splice negative length with replacement' );
    is_deeply (
        \@items,
        [ 1, 'x', 'y', 3, 4 ],
        'ListVariable splice negative length replacement result'
    );
    is ( Tk86::variableGet ($name), '1 x y 3 4', 'ListVariable splice replacement syncs Tcl' );

    @items = ( 1, 2, 3, 4 );
    my @no_removed = splice @items, 1, -5, 'z';
    is_deeply ( \@no_removed, [], 'ListVariable splice large negative removes nothing' );
    is_deeply ( \@items, [ 1, 'z', 2, 3, 4 ], 'ListVariable splice large negative inserts values' );
    is ( Tk86::variableGet ($name), '1 z 2 3 4', 'ListVariable splice large negative syncs Tcl' );

    @items = ( 1, 2, 3, 4 );
    my $last_removed = splice @items, 1, 2, 'a', 'b', 'c';
    is ( $last_removed, 3, 'ListVariable splice scalar returns last removed value' );
    is ( Tk86::variableGet ($name),
        '1 a b c 4', 'ListVariable splice scalar replacement syncs Tcl' );

    @items  = ( 1, 2, 3 );
    $#items = 1;
    is_deeply ( \@items, [ 1, 2 ], 'ListVariable STORESIZE shrinks array' );
    is        ( Tk86::variableGet ($name), '1 2', 'ListVariable shrink syncs Tcl' );
    $#items = 3;
    is ( scalar @items, 4, 'ListVariable STORESIZE grows array' );
    is ( scalar( @{ [ Tk86::splitList ( Tk86::variableGet ($name) ) ] } ),
        4, 'ListVariable grow syncs Tcl length' );

    my $set_result = $variable->Set ( [ 9, 8, 7 ] );
    is_deeply ( $set_result, [ 9, 8, 7 ], 'ListVariable Set returns copy' );
    is        ( Tk86::variableGet ($name), '9 8 7', 'ListVariable Set updates Tcl' );
    my $get_copy = $variable->Get;
    push @{$get_copy}, 6;
    is_deeply ( $variable->Get, [ 9, 8, 7 ], 'ListVariable Get returns a copy' );

    my $ok = eval {
        $variable->STORESIZE (-1);
        1;
    };
    ok   ( !$ok, 'ListVariable STORESIZE rejects negative size' );
    like ( $@, qr/negative/, 'ListVariable negative size reports error' );
    $variable->Release;
}

# 2. ListVariable Tcl writes invoke indexed write traces and rollback on bulk errors.
{
    my @traced = ( 10, 20 );
    my @events;
    my $trace = $mw->traceVariable (
        \@traced,
        'w',
        sub {
            my ( $index, $value, $op ) = @_;
            push @events, [ $index, $value, $op ];
            return $value + 1;
        }
    );
    my $name = $trace->[0]->Name;
    Tk86::variableSet ( $name, Tk86::list ( 11, 22 ) );
    is_deeply ( \@traced, [ 12, 23 ],
        'ListVariable Tcl write applies indexed write trace results' );
    is_deeply (
        \@events,
        [ [ 0, 11, 'w' ], [ 1, 22, 'w' ] ],
        'ListVariable Tcl write passes element indexes to write trace'
    );
    $mw->traceVdelete ( \@traced );

    my @rollback      = ( 1, 2 );
    my $rollback_var  = Tk86::variable ( \@rollback );
    my $rollback_name = $rollback_var->Name;
    Tk86::eval ("trace add variable $rollback_name write {error rollback}");
    my $check_rollback = sub {
        my ( $label, $code ) = @_;
        my $ok = eval { $code-> (); 1 };
        ok ( !$ok, "$label fails through Tcl write trace" );
        like (
            $@,
            qr/(?:cannot set Tcl variable|rollback)/,
            "$label reports Tcl write trace error"
        );
        is_deeply ( \@rollback, [ 1, 2 ], "$label rolls Perl array back" );
        is        ( Tk86::variableGet ($rollback_name), '1 2', "$label preserves Tcl list" );
    };
    $check_rollback-> ( 'ListVariable push rollback',      sub { push @rollback, 3 } );
    $check_rollback-> ( 'ListVariable unshift rollback',   sub { unshift @rollback, 0 } );
    $check_rollback-> ( 'ListVariable pop rollback',       sub { pop @rollback } );
    $check_rollback-> ( 'ListVariable shift rollback',     sub { shift @rollback } );
    $check_rollback-> ( 'ListVariable splice rollback',    sub { splice @rollback, 0, 1, 9 } );
    $check_rollback-> ( 'ListVariable delete rollback',    sub { delete $rollback[0] } );
    $check_rollback-> ( 'ListVariable clear rollback',     sub { @rollback  = () } );
    $check_rollback-> ( 'ListVariable storesize rollback', sub { $#rollback = 4 } );
    $check_rollback-> ( 'ListVariable Set rollback',       sub { $rollback_var->Set ( [9] ) } );
    Tk86::eval ("trace remove variable $rollback_name write {error rollback}");
    $rollback_var->Release;
}

# 3. HashVariable operations, iteration, and Tcl writes.
{
    my %hash     = ( a => 1, b => 2, c => 3 );
    my $variable = Tk86::variable ( \%hash );
    my $name     = $variable->Name;

    is_deeply ( [ keys %hash ], [ 'a', 'b', 'c' ], 'HashVariable keys are sorted' );
    is_deeply ( [ values %hash ], [ 1, 2, 3 ], 'HashVariable values follow sorted keys' );
    is ( scalar %hash,              3,             'HashVariable scalar context returns count' );
    is ( Tk86::variableGet ($name), 'a 1 b 2 c 3', 'HashVariable initializes Tcl dictionary' );

    my $present = exists $hash{b};
    ok ( $present, 'HashVariable exists sees present key' );
    my $deleted = delete $hash{b};
    is ( $deleted, 2, 'HashVariable delete returns removed value' );
    my $still_present = exists $hash{b};
    ok ( !$still_present, 'HashVariable delete removes key' );
    is ( Tk86::variableGet ($name), 'a 1 c 3', 'HashVariable delete synchronizes Tcl dictionary' );

    $hash{d} = 4;
    is (
        Tk86::variableGet ($name),
        'a 1 c 3 d 4',
        'HashVariable store synchronizes Tcl dictionary'
    );

    my $hash_copy = $variable->Get;
    $hash_copy->{a} = 99;
    is ( $hash{"a"}, 1, 'HashVariable Get returns a copy' );
    my $set_result = $variable->Set ( a => 7, z => 8 );
    is_deeply ( $set_result, { a => 7, z => 8 }, 'HashVariable Set returns copy' );
    is        ( Tk86::variableGet ($name), 'a 7 z 8', 'HashVariable Set updates Tcl' );

    %hash = ();
    is ( scalar %hash,              0,  'HashVariable clear empties Perl hash' );
    is ( Tk86::variableGet ($name), '', 'HashVariable clear synchronizes Tcl' );
    is ( scalar( keys %hash ),      0,  'HashVariable clear keys empty' );
    $variable->Release;
}

{
    my %traced = ( a => 1, b => 2 );
    my @events;
    my $trace = $mw->traceVariable (
        \%traced,
        'w',
        sub {
            my ( $key, $value, $op ) = @_;
            push @events, [ $key, $value, $op ];
            return $value + 10;
        }
    );
    my $name = $trace->[0]->Name;
    Tk86::variableSet ( $name, Tk86::dict ( a => 11, c => 33 ) );
    is_deeply (
        \%traced,
        { a => 21, c => 43 },
        'HashVariable Tcl write applies keyed write trace results'
    );
    is_deeply (
        [ sort { $a->[0] cmp $b->[0] } @events ],
        [ [ 'a', 11, 'w' ], [ 'c', 33, 'w' ] ],
        'HashVariable Tcl write passes keys to write trace'
    );
    $mw->traceVdelete ( \%traced );

    my %rollback      = ( a => 1, b => 2 );
    my $rollback_var  = Tk86::variable ( \%rollback );
    my $rollback_name = $rollback_var->Name;
    Tk86::eval ("trace add variable $rollback_name write {error rollback}");
    my $check_rollback = sub {
        my ( $label, $code ) = @_;
        my $ok = eval { $code-> (); 1 };
        ok ( !$ok, "$label fails through Tcl write trace" );
        like (
            $@,
            qr/(?:cannot set Tcl variable|rollback)/,
            "$label reports Tcl write trace error"
        );
        is_deeply ( \%rollback, { a => 1, b => 2 }, "$label rolls Perl hash back" );
        is ( Tk86::variableGet ($rollback_name), 'a 1 b 2', "$label preserves Tcl dictionary" );
    };
    $check_rollback-> ( 'HashVariable store rollback',  sub { $rollback{c} = 3 } );
    $check_rollback-> ( 'HashVariable delete rollback', sub { delete $rollback{a} } );
    $check_rollback-> ( 'HashVariable clear rollback',  sub { %rollback = () } );
    $check_rollback-> ( 'HashVariable Set rollback',    sub { $rollback_var->Set ( { z => 9 } ) } );
    Tk86::eval ("trace remove variable $rollback_name write {error rollback}");

    my $ok = eval { Tk86::variableSet ( $rollback_name, 'odd' ); 1 };
    ok ( !$ok, 'HashVariable rejects odd Tcl dictionary list' );
    like (
        $@,
        qr/(?:trace callback failed|even Tcl list|cannot set Tcl variable)/,
        'HashVariable odd dictionary reports error'
    );
    is_deeply (
        \%rollback,
        { a => 1, b => 2 },
        'HashVariable invalid Tcl write leaves Perl hash unchanged'
    );
    $rollback_var->Release;
}

# 4. Scalar variable rollback keeps Perl and Tcl synchronized.
{
    my $scalar   = 'before';
    my $variable = Tk86::variable ( \$scalar );
    my $name     = $variable->Name;
    Tk86::eval ("trace add variable $name write {error rollback}");
    my $ok = eval { $scalar = 'after'; 1 };
    ok ( !$ok, 'ScalarVariable rollback fails through Tcl write trace' );
    like (
        $@,
        qr/(?:cannot set Tcl variable|rollback)/,
        'ScalarVariable rollback reports Tcl write trace error'
    );
    is ( $scalar,                   'before', 'ScalarVariable rollback restores Perl scalar' );
    is ( Tk86::variableGet ($name), 'before', 'ScalarVariable rollback restores Tcl variable' );
    Tk86::eval ("trace remove variable $name write {error rollback}");
    $variable->Release;
}

$mw->destroy;
done_testing ();
