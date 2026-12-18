use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub variable_name ($target) {
    my $variable = Tk86::variable ($target);
    my $name     = $variable->Name;
    $variable->Release;
    return $name;
}

my $mw = Tk86::MainWindow->new;

my $text  = '초기';
my $entry = $mw->Entry ( -textvariable => \$text )->pack;
is ( $entry->get, '초기', 'Perl scalar initializes Tcl textvariable' );
is (
    refaddr ( $entry->cget ('-textvariable') ),
    refaddr ( \$text ),
    'cget returns the original Perl scalar reference'
);
$entry->delete ( 0, 'end' );
$entry->insert ( 'end', 'Tcl 변경' );
is ( $text, 'Tcl 변경', 'Tcl widget write updates Perl scalar' );
$text = 'Perl 변경';
is ( $entry->get, 'Perl 변경', 'Perl scalar write updates Tcl widget' );

my $other = '다른 값';
my $ok    = eval {
    $entry->configure ( -bogus => 1, -textvariable => \$other );
    1;
};
ok ( !$ok,          'invalid variable configure fails' );
ok ( tied($text),   'failed configure keeps the previous variable tied' );
ok ( !tied($other), 'failed configure releases the new variable' );
$text = '기존 유지';
is ( $entry->get, '기존 유지', 'failed configure keeps previous synchronization' );

$entry->configure ( -textvariable => \$other );
ok ( !tied($text), 'successful configure releases the previous variable' );
ok ( tied($other), 'successful configure ties the new variable' );
is (
    refaddr ( $entry->cget ('-textvariable') ),
    refaddr ( \$other ),
    'cget follows reconfigured variable'
);
$text = '무시됨';
is ( $entry->get, '다른 값', 'old scalar no longer drives the widget' );
$other = '새 변수';
is ( $entry->get, '새 변수', 'new scalar drives the widget' );

my ($variableName) = Tk86::splitList ( Tk86::eval ('info vars ::perlVar*') );
ok ( $variableName, 'Tcl backing variable exists' );
$entry->destroy;
ok ( !tied($other), 'widget destroy unties the Perl scalar' );
is ( Tk86::eval ("info exists $variableName"),
    0, 'widget destroy removes the Tcl backing variable' );

my $shared = '공유';
my $label1 = $mw->Label ( -textvariable => \$shared )->pack;
my $label2 = $mw->Label ( -textvariable => \$shared )->pack;
$shared = '함께 변경';
is ( $label1->cget ('-text'), '함께 변경', 'first shared Label updates' );
is ( $label2->cget ('-text'), '함께 변경', 'second shared Label updates' );
$label1->destroy;
$shared = '하나 해제';
is ( $label2->cget ('-text'), '하나 해제', 'shared variable survives partial release' );

my $checked = 0;
my $check   = $mw->Checkbutton ( -variable => \$checked )->pack;
$check->invoke;
is ( $checked, 1, 'Checkbutton writes Tcl variable to Perl' );
$checked = 0;
$check->invoke;
is ( $checked, 1, 'Perl variable write updates Checkbutton state' );

my $ttkText  = 'ttk 초기';
my $ttkEntry = $mw->TtkEntry ( -textvariable => \$ttkText )->pack;
is ( $ttkEntry->get, 'ttk 초기', 'ttk Entry initial textvariable' );
$ttkEntry->insert ( 'end', ' 값' );
is ( $ttkText, 'ttk 초기 값', 'ttk Entry writes Perl scalar' );
$ttkText = 'ttk Perl';
is ( $ttkEntry->get, 'ttk Perl', 'Perl scalar writes ttk Entry' );

my $ttkName = variable_name ( \$ttkText );
Tk86::eval ("unset $ttkName");
is         ( Tk86::eval ("info exists $ttkName"), 0, 'Tcl variable can be unset manually' );
Tk86::eval ("set $ttkName {다시 연결}");
is         ( $ttkText,       '다시 연결', 'Tcl variable trace reconnects after unset' );
is         ( $ttkEntry->get, '다시 연결', 'widget reconnects after manual unset' );

my $items = 'one two';
my $list  = $mw->Listbox ( -listvariable => \$items )->pack;
is ( $list->size, 2, 'listvariable initializes Listbox' );
$items = 'a b c';
is ( $list->size, 3, 'Perl list string updates Listbox' );

my @arrayItems = ( 'one', 'two' );
my $arrayList  = $mw->Listbox ( -listvariable => \@arrayItems )->pack;
isa_ok ( $arrayList->cget ('-listvariable'), 'ARRAY', 'listvariable returns array reference' );
is     ( $arrayList->size, 2, 'array reference initializes Listbox' );
push @arrayItems, 'three';
is ( $arrayList->size, 3, 'Perl array push updates Listbox' );
$arrayList->delete (0);
is_deeply ( \@arrayItems, [ 'two', 'three' ], 'Listbox delete updates Perl array' );
$arrayList->insert ( 'end', 'four' );
is_deeply ( \@arrayItems, [ 'two', 'three', 'four' ], 'Listbox insert updates Perl array' );
splice @arrayItems, 1, 1, 'replacement';
is_deeply ( [ $arrayList->get (1) ], ['replacement'], 'Perl array splice updates Listbox' );

my $arrayName = variable_name ( \@arrayItems );
Tk86::eval ("set $arrayName {alpha beta gamma}");
is_deeply  ( \@arrayItems, [ 'alpha', 'beta', 'gamma' ], 'Tcl list write updates Perl array' );
Tk86::eval ("unset $arrayName");
Tk86::eval ("set $arrayName {delta epsilon}");
is_deeply  ( \@arrayItems, [ 'delta', 'epsilon' ], 'array trace reconnects after unset' );

my %hash         = ( a => 1, b => 2 );
my $hashVariable = Tk86::variable ( \%hash );
isa_ok ( $hashVariable, 'Tk86::HashVariable', 'hash variable implementation' );
my $hashName = $hashVariable->Name;
is                ( Tk86::variableGet ($hashName), 'a 1 b 2', 'hash initializes Tcl dictionary' );
Tk86::variableSet ( $hashName, 'c 3 a 1' );
is_deeply         ( \%hash, { a => 1, c => 3 }, 'Tcl dictionary write updates Perl hash' );
$hash{d} = 4;
is ( Tk86::variableGet ($hashName), 'a 1 c 3 d 4', 'Perl hash write updates Tcl dictionary' );
delete $hash{a};
is ( Tk86::variableGet ($hashName), 'c 3 d 4', 'Perl hash delete updates Tcl dictionary' );
$hashVariable->Set ( { x => 9 } );
is_deeply ( \%hash, { x => 9 }, 'hash variable Set replaces contents' );
$ok = eval { Tk86::eval ("set $hashName odd"); 1 };
ok        ( !$ok, 'invalid Tcl dictionary is rejected' );
like      ( $@, qr/trace callback failed/, 'invalid dictionary reports trace error' );
is_deeply ( \%hash, { x => 9 }, 'invalid dictionary leaves Perl hash unchanged' );
$hashVariable->Release;
ok ( !tied(%hash), 'hash variable release unties hash' );

is (
    Tk86::dict ( 'a', 1, 'b', [ 2, 3 ] ),
    'a 1 b {2 3}',
    'dict builder converts nested Perl structures'
);

my $cycle = [];
push @{$cycle}, $cycle;
my $cycleError   = eval { Tk86::variable ( [$cycle] ); 1 };
my $cycleMessage = $@;
ok   ( !$cycleError, 'cyclic Perl structures are rejected' );
like ( $cycleMessage, qr/nesting is too deep/, 'cyclic structures report the nesting limit' );

my @nestedItems = ( [ 1, 2 ], { a => [ 3, 4 ] } );
my $nestedList  = Tk86::variable ( \@nestedItems );
my $nestedName  = $nestedList->Name;
Tk86::eval ("set $nestedName [list [list x y] [dict create b [list 5 6]]]");
is_deeply (
    \@nestedItems,
    [ [ 'x', 'y' ], { b => [ 5, 6 ] } ],
    'Tcl nested list and dictionary update Perl array elements'
);
$nestedItems[0] = [ 7, 8 ];
is (
    Tk86::variableGet ($nestedName),
    '{7 8} {b {5 6}}',
    'Perl nested structures update the Tcl list'
);

my $nestedScalar = { a => [ 1, 2 ] };
my $nestedValue  = Tk86::variable ( \$nestedScalar );
my $scalarName   = $nestedValue->Name;
Tk86::eval ("dict set $scalarName a [list 3 4]");
is_deeply ( $nestedScalar, { a => [ 3, 4 ] }, 'Tcl dictionary updates a nested Perl scalar value' );
$nestedScalar = { b => [ 5, 6 ] };
is ( Tk86::variableGet ($scalarName), 'b {5 6}',
    'Perl nested scalar value updates Tcl dictionary' );

my %nestedHash   = ( a => [ 1, 2 ], b => { c => 3 } );
my $deepHash     = Tk86::variable ( \%nestedHash );
my $deepHashName = $deepHash->Name;
Tk86::eval ("dict set $deepHashName a [list 7 8]");
is_deeply (
    \%nestedHash,
    { a => [ 7, 8 ], b => { c => 3 } },
    'Tcl dictionary preserves nested Perl hash values'
);
$nestedHash{b} = { c => 4 };
is (
    Tk86::variableGet ( $deepHash->Name ),
    'a {7 8} b {c 4}',
    'Perl nested hash value updates Tcl dictionary'
);
$nestedItems[0][0] = 99;
is (
    Tk86::variableGet ($nestedName),
    '{7 8} {b {5 6}}',
    'direct nested array modification is not observed automatically'
);
$nestedList->Sync;
is (
    Tk86::variableGet ($nestedName),
    '{99 8} {b {5 6}}',
    'Sync pushes a direct nested array modification'
);

$nestedHash{b}{c} = 9;
is (
    Tk86::variableGet ( $deepHash->Name ),
    'a {7 8} b {c 4}',
    'direct nested hash modification is not observed automatically'
);
$deepHash->Sync;
is (
    Tk86::variableGet ( $deepHash->Name ),
    'a {7 8} b {c 9}',
    'Sync pushes a direct nested hash modification'
);

$nestedScalar->{a}[0] = 42;
is ( Tk86::variableGet ($scalarName),
    'b {5 6}', 'direct nested scalar modification is not observed automatically' );
$nestedValue->Sync;
is (
    Tk86::variableGet ($scalarName),
    'a 42 b {5 6}',
    'Sync pushes a direct nested scalar modification'
);

$deepHash->Release;
$nestedList->Release;
$nestedValue->Release;

my $publicValue = 'A';
my $variable    = Tk86::variable ( \$publicValue );
isa_ok ( $variable, 'Tk86::Variable' );
my $publicName = $variable->Name;
$publicValue = 'B';
is                ( Tk86::variableGet ($publicName), 'B', 'public variable Perl to Tcl' );
Tk86::variableSet ( $publicName, 'C' );
is                ( $publicValue, 'C', 'public variable Tcl to Perl' );
$variable->Release;
ok ( !tied($publicValue), 'public variable release unties scalar' );
is ( Tk86::eval ("info exists $publicName"), 0, 'public variable release removes Tcl variable' );

my @rollbackArray = ( 1, 2 );
my $rollbackList  = Tk86::variable ( \@rollbackArray );
my $rollbackName  = $rollbackList->Name;
Tk86::eval ("trace add variable $rollbackName write {error rollback}");
$ok = eval { push @rollbackArray, 3; 1 };
ok        ( !$ok, 'failed array PUSH reports the Tcl trace error' );
like      ( $@, qr/cannot set Tcl variable/, 'failed array PUSH preserves the Tcl error' );
is_deeply ( \@rollbackArray, [ 1, 2 ], 'failed array PUSH rolls Perl data back' );
$ok = eval { $rollbackList->Set ( [ 9, 9 ] ); 1 };
ok         ( !$ok, 'failed array Set reports the Tcl trace error' );
is_deeply  ( \@rollbackArray, [ 1, 2 ], 'failed array Set rolls Perl data back' );
Tk86::eval ("trace remove variable $rollbackName write {error rollback}");
$rollbackArray[0] = 5;
is_deeply ( \@rollbackArray, [ 5, 2 ], 'array STORE works after the trace is removed' );
$rollbackList->Release;

my %rollbackHash     = ( a => 1 );
my $rollbackVar      = Tk86::variable ( \%rollbackHash );
my $rollbackHashName = $rollbackVar->Name;
Tk86::eval ("trace add variable $rollbackHashName write {error rollback}");
$ok = eval { $rollbackHash{b} = 2; 1 };
ok        ( !$ok, 'failed hash STORE reports the Tcl trace error' );
is_deeply ( \%rollbackHash, { a => 1 }, 'failed hash STORE rolls Perl data back' );
$ok = eval { $rollbackVar->Set ( { z => 9 } ); 1 };
ok         ( !$ok, 'failed hash Set reports the Tcl trace error' );
is_deeply  ( \%rollbackHash, { a => 1 }, 'failed hash Set rolls Perl data back' );
Tk86::eval ("trace remove variable $rollbackHashName write {error rollback}");
$rollbackHash{c} = 3;
is_deeply ( \%rollbackHash, { a => 1, c => 3 }, 'hash STORE works after the trace is removed' );
$rollbackVar->Release;

my $staleValue    = 'first';
my $staleVariable = Tk86::variable ( \$staleValue );

$mw->destroy;
ok ( !tied($shared),     'MainWindow destroy releases shared variable' );
ok ( !tied($ttkText),    'MainWindow destroy releases ttk variable' );
ok ( !tied($items),      'MainWindow destroy releases listvariable' );
ok ( !tied(@arrayItems), 'MainWindow destroy releases array listvariable' );
ok ( !tied($staleValue), 'MainWindow destroy detaches public variable' );
$ok = eval { $staleVariable->Name; 1 };
ok ( !$ok, 'public variable object is invalid after interpreter destroy' );

my $mw2    = Tk86::MainWindow->new;
my $entry2 = $mw2->Entry ( -textvariable => \$staleValue )->pack;
is ( $entry2->get, 'first', 'scalar reference can be reused in a new interpreter' );
$staleValue = 'second';
is ( $entry2->get, 'second', 'reused variable synchronizes in new interpreter' );
$entry2->insert ( 'end', ' 값' );
is ( $staleValue, 'second 값', 'reused variable receives Tcl writes' );
$mw2->destroy;
ok ( !tied($staleValue), 'new interpreter destroy releases reused variable' );

$mw2 = Tk86::MainWindow->new;
my $edgeScalar = "edge\0A\x{1F600}";
my $edgeVar    = Tk86::variable ( \$edgeScalar );
Tk86::variableSet ( $edgeVar->Name, "next\0B\x{1F600}" );
is ( $edgeScalar, "next\0B\x{1F600}",
    'scalar variable trace propagates NUL and non-BMP characters Tcl to Perl' );
$edgeScalar = "perl\0C\x{1F600}";
is ( Tk86::variableGet ( $edgeVar->Name ),
    "perl\0C\x{1F600}", 'scalar variable trace propagates NUL and non-BMP characters Perl to Tcl' );
$edgeVar->Release;

my $invalidScalar = "bad\xFF\x80";
my $invalidVar    = Tk86::variable ( \$invalidScalar );
Tk86::variableSet ( $invalidVar->Name, "tcl\xFF\x80" );
is ( unpack( 'H*', $invalidScalar ),
    '74636cff80', 'scalar variable trace propagates invalid UTF-8 Tcl to Perl' );
$invalidScalar = "perl\xFF\x80";
is (
    Tk86::invoke ( 'binary', 'encode', 'hex', Tk86::variableGet ( $invalidVar->Name ) ),
    '7065726cff80',
    'scalar variable trace propagates invalid UTF-8 Perl to Tcl'
);
$invalidVar->Release;

my @edgeArray = ( "one\0\1", "\x{1F600}" );
my $edgeList  = Tk86::variable ( \@edgeArray );
Tk86::variableSet ( $edgeList->Name, Tk86::list ( "two\0", "\x{1F600}two" ) );
is_deeply (
    \@edgeArray,
    [ "two\0", "\x{1F600}two" ],
    'array variable trace preserves NUL and non-BMP list values'
);
push @edgeArray, "three\0\x{1F600}";
is (
    Tk86::splitList ( Tk86::variableGet ( $edgeList->Name ) )->[2],
    "three\0\x{1F600}",
    'array variable push preserves mixed edge values'
);
$edgeList->Release;

my %edgeHash = ( "key\0A" => "value\0B" );
my $edgeDict = Tk86::variable ( \%edgeHash );
Tk86::variableSet ( $edgeDict->Name, Tk86::dict ( "key\0C", "value\0D", "emoji", "\x{1F600}" ) );
is_deeply (
    \%edgeHash,
    { "key\0C" => "value\0D", emoji => "\x{1F600}" },
    'hash variable trace preserves NUL keys and non-BMP values'
);
$edgeDict->Release;

$mw2->destroy;

done_testing;
