use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new;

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

my ($variableName) = Tk::Tk86::splitList ( Tk::Tk86::eval ('info vars ::perlVar*') );
ok ( $variableName, 'Tcl backing variable exists' );
$entry->destroy;
ok ( !tied($other), 'widget destroy unties the Perl scalar' );
is ( Tk::Tk86::eval ("info exists $variableName"),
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

my $items = 'one two';
my $list  = $mw->Listbox ( -listvariable => \$items )->pack;
is ( $list->size, 2, 'listvariable initializes Listbox' );
$items = 'a b c';
is ( $list->size, 3, 'Perl list string updates Listbox' );

my $publicValue = 'A';
my $variable    = Tk::Tk86::variable ( \$publicValue );
isa_ok ( $variable, 'Tk::Tk86::Variable' );
my $publicName = $variable->Name;
$publicValue = 'B';
is                    ( Tk::Tk86::variableGet ($publicName), 'B', 'public variable Perl to Tcl' );
Tk::Tk86::variableSet ( $publicName, 'C' );
is                    ( $publicValue, 'C', 'public variable Tcl to Perl' );
$variable->Release;
ok ( !tied($publicValue), 'public variable release unties scalar' );
is ( Tk::Tk86::eval ("info exists $publicName"), 0,
    'public variable release removes Tcl variable' );

$mw->destroy;
ok ( !tied($shared),  'MainWindow destroy releases shared variable' );
ok ( !tied($ttkText), 'MainWindow destroy releases ttk variable' );
ok ( !tied($items),   'MainWindow destroy releases listvariable' );

done_testing;
