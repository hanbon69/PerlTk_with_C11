use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 widgets' );
isa_ok ( $mw, 'Tk::Tk86::MainWindow' );
is     ( $mw->PathName (), '.', 'main window path' );

my $button = $mw->Button ( -text => '한글' )->pack;
isa_ok ( $button, 'Tk::Tk86::Button' );
is     ( $button->PathName (),    '.button', 'button path' );
is     ( $button->cget ('-text'), '한글',      'Unicode option round trip' );
$button->configure ( -text => 'OK' );
is ( $button->cget ('-text'), 'OK', 'configure updates widget' );

my $called = 0;
$button->configure ( -command => sub { $called++ } );
$button->invoke;
is ( $called, 1, 'Button command callback' );

my $label = $mw->Label ( -text => '라벨' )->pack;
isa_ok ( $label, 'Tk::Tk86::Label' );

my $entry = $mw->Entry ()->pack;
$entry->insert ( 'end', '입력' );
$entry->insert ( 'end', '한글' );
is ( $entry->get (), '입력한글', 'Entry insert/get' );

my $text = $mw->Text ( -width => 30, -height => 4 )->pack;
$text->insert ( 'end', "한글\nASCII\n" );
like ( $text->get ( '1.0', 'end' ), qr/한글\nASCII\n/, 'Text insert/get' );

my $canvas = $mw->Canvas         ( -width => 200, -height => 100 )->pack;
my $item   = $canvas->createLine ( 0, 0, 100, 100, -fill => 'red' );
ok ( $item, 'Canvas item created' );

my $group      = $mw->Labelframe ( -text => '그룹' )->pack;
my $groupLabel = $group->Label   ( -text => '내부' )->pack;
ok ( $groupLabel->Exists, 'Labelframe child exists' );

my $spin = $mw->Spinbox ( -from => 0, -to => 5 )->pack;
$spin->set (3);
is ( $spin->get, '3', 'Spinbox set/get' );

my $list = $mw->Listbox ()->pack;
$list->insert ( 'end', '하나', '둘' );
is_deeply ( [ $list->get ( 0, 1 ) ], [ '하나', '둘' ], 'Listbox insert/get' );
$list->selectionSet ( 0, 1 );
is_deeply ( [ $list->curselection ], [ 0, 1 ], 'Listbox curselection' );

my $pane      = $mw->Panedwindow ()->pack;
my $paneLabel = $pane->Label ( -text => '창' );
$pane->add ($paneLabel);
is_deeply (
    [ Tk::Tk86::splitList ( $pane->panes ) ],
    [ $paneLabel->PathName ],
    'Panedwindow add/panes'
);

my $checkCalled = 0;
my $check       = $mw->Checkbutton ( -command => sub { $checkCalled++ } )->pack;
$check->invoke;
is ( $checkCalled, 1, 'Checkbutton invoke callback' );

$mw->update;
cmp_ok ( $button->Width (), '>', 0, 'button realized' );
cmp_ok ( $canvas->Width (), '>', 0, 'canvas realized' );

$mw->destroy ();
done_testing ();
