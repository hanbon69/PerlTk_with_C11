use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 widgets' );
isa_ok ( $mw, 'Tk86::MainWindow' );
is     ( $mw->PathName (), '.', 'main window path' );
is     ( Tk86::invoke ( 'llength', [ 'a', 'b' ] ),
    2, 'invoke converts nested Perl arrays to Tcl lists' );

my $button = $mw->Button ( -text => '한글' )->pack;
isa_ok ( $button, 'Tk86::Button' );
is     ( $button->PathName (),    '.button', 'button path' );
is     ( $button->cget ('-text'), '한글',      'Unicode option round trip' );
$button->configure ( -text => 'OK' );
is ( $button->cget ('-text'), 'OK', 'configure updates widget' );

my $configured = $button->configure ('-text');
is_deeply (
    [ @{$configured}[ 0, 1, 2, 4 ] ],
    [ '-text', 'text', 'Text', 'OK' ],
    'configure option query returns a Tk-compatible tuple'
);
my @configured = $button->configure;
cmp_ok ( scalar(@configured), '>', 0, 'configure returns all options' );
is     ( ref( $configured[0] ), 'ARRAY', 'each configure row is an array reference' );
cmp_ok ( scalar( @{ $configured[0] } ), '>=', 4, 'configure rows retain option metadata' );

my $named = $mw->Button ( Name => 'action_button', -text => 'named' );
is ( $named->PathName, '.action_button', 'Name option controls widget path' );
my $namedAgain = $mw->Button ( Name => 'action_button', -text => 'again' );
is ( $namedAgain->PathName, '.action_button1', 'duplicate Name gets a unique suffix' );
my $unnamed = $mw->Button ( -text => 'unnamed' );
is ( $unnamed->PathName, '.button1', 'unnamed widget avoids a named path collision' );
is ( $named->MainWindow, $mw,        'MainWindow resolves the root widget' );
is_deeply (
    [ $button->bindtags ],
    [ 'Tk86::Button', 'Button', '.button', '.', 'all' ],
    'bindtags include Perl and native Tk classes'
);
$button->bindtags ( [ 'Tk86::Button', '.button', '.', 'all' ] );
is_deeply (
    [ $button->bindtags ],
    [ 'Tk86::Button', '.button', '.', 'all' ],
    'bindtags can be replaced like Tk'
);

my $frame = $mw->Frame     ( Name => 'container' )->pack;
my $child = $frame->Button ( Name => 'inside' )->pack;
is        ( $child->Parent,             $frame, 'Parent returns the owning widget' );
is        ( $child->toplevel->PathName, '.',    'toplevel resolves MainWindow' );
is_deeply ( [ $frame->children ], [$child], 'children returns widget references' );
is        ( $child->manager, 'pack', 'manager reports the geometry manager' );
my @packInfo = $child->packInfo;
is ( $packInfo[0], '-in',  'packInfo starts with -in' );
is ( $packInfo[1], $frame, 'packInfo maps -in to its widget object' );
is_deeply ( [ $frame->packSlaves ], [$child], 'packSlaves maps paths to widgets' );
$child->packForget;
is ( $child->manager, '', 'packForget clears the pack manager' );
$frame->Advertise ( inside => $child );
is ( $frame->Subwidget ('inside'), $child, 'Advertise and Subwidget expose components' );
my $idle = 0;
my $id   = $mw->afterIdle ( sub { $idle++ } );
$mw->update;
is ( $idle,                1,      'afterIdle runs its callback' );
is ( $mw->afterInfo ($id), 'once', 'afterIdle object reports once mode after firing' );

my $called = 0;
$button->configure ( -command => sub { $called++ } );
$button->invoke;
is ( $called, 1, 'Button command callback' );

my $label = $mw->Label ( -text => '라벨' )->pack;
isa_ok ( $label, 'Tk86::Label' );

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
    [ Tk86::splitList ( $pane->panes ) ],
    [ $paneLabel->PathName ],
    'Panedwindow add/panes'
);

my $scrollbar = $mw->Scrollbar ( -orient => 'vertical' )->pack;
$scrollbar->set ( 0, 1 );
is ( $scrollbar->Needed, 0, 'scrollbar with full range is not needed' );
$scrollbar->set ( 0, 0.5 );
my @range = $scrollbar->get;
cmp_ok ( $range[0], '==', 0,   'scrollbar set/get first value' );
cmp_ok ( $range[1], '==', 0.5, 'scrollbar set/get second value' );
is     ( $scrollbar->Needed, 1, 'partial scrollbar range is needed' );
cmp_ok ( $scrollbar->ReqWidth,  '>', 0, 'scrollbar reports requested width' );
cmp_ok ( $scrollbar->ReqHeight, '>', 0, 'scrollbar reports requested height' );

my $scrollFrame  = $mw->Frame         ( Name => 'scrolls' );
my $scrolledText = $scrollFrame->Text ( -width => 20, -height => 3 );
$scrollFrame->AddScrollbars ($scrolledText);
isa_ok ( $scrollFrame->Subwidget ('scrolled'),
    'Tk86::Text', 'AddScrollbars advertises its widget' );
isa_ok ( $scrollFrame->Subwidget ('xscrollbar'),
    'Tk86::Scrollbar', 'AddScrollbars creates xscrollbar' );
isa_ok ( $scrollFrame->Subwidget ('yscrollbar'),
    'Tk86::Scrollbar', 'AddScrollbars creates yscrollbar' );
is ( $scrollFrame->cget ('-scrollbars'), 'sw', 'AddScrollbars default placement' );
$scrollFrame->scrollbars ('ne');
is ( $scrollFrame->scrollbars, 'ne', 'AddScrollbars placement changes' );
$scrollFrame->configure ( -scrollbars => 'sw' );
is ( $scrollFrame->cget ('-scrollbars'), 'sw', 'AddScrollbars configure updates placement' );

my $scrolled = $mw->Scrolled ( 'Text', -scrollbars => 'se', -width => 20, -height => 3 )->pack;
$scrolled->insert ( 'end', 'scrolled' );
$mw->update;
is ( $scrolled->get ( '1.0', 'end-1c' ), 'scrolled', 'Scrolled updates with scrollcommands' );

my $checkCalled = 0;
my $check       = $mw->Checkbutton ( -command => sub { $checkCalled++ } )->pack;
$check->invoke;
is ( $checkCalled, 1, 'Checkbutton invoke callback' );

my $spin_api = $mw->Spinbox ( -from => 0, -to => 10, -repeatinterval => 0 )->pack;
$mw->update;
$spin_api->set (5);
isa_ok ( $spin_api, 'Tk86::Entry', 'Spinbox inherits the Entry API' );
$spin_api->Invoke ('buttonup');
is ( $spin_api->get, 6, 'Spinbox Invoke increments the value' );
$spin_api->Invoke ('buttondown');
is ( $spin_api->get, 5, 'Spinbox Invoke decrements the value' );
$spin_api->Button1        ( 2, 2 );
$spin_api->Motion         ( 2, 2 );
$spin_api->Button1Release ( 2, 2 );
pass ('Spinbox Button1/Motion/Button1Release complete');

my $button_calls = 0;
my $event_button = $mw->Button (
    -text           => 'event',
    -relief         => 'raised',
    -command        => sub { $button_calls++ },
    -repeatdelay    => 0,
    -repeatinterval => 0,
)->pack;
$mw->update;
$event_button->Enter;
is ( $event_button->cget ('-state'), 'active', 'Button Enter sets active state' );
$event_button->Leave;
is ( $event_button->cget ('-state'), 'normal', 'Button Leave restores normal state' );
$event_button->butDown;
is ( $event_button->cget ('-relief'), 'sunken', 'Button butDown sets sunken relief' );
is ( $event_button->cget ('-state'),  'active', 'Button butDown sets active state' );
$event_button->butUp;
is ( $event_button->cget ('-relief'), 'raised', 'Button butUp restores original relief' );
is ( $event_button->cget ('-state'),  'normal', 'Button butUp restores normal state' );
is ( $button_calls,                   1,        'Button butUp invokes the command' );

my $over_button = $mw->Button (
    -text           => 'over',
    -relief         => 'raised',
    -overrelief     => 'ridge',
    -repeatdelay    => 0,
    -repeatinterval => 0,
)->pack;
$mw->update;
$over_button->Enter;
is ( $over_button->cget ('-relief'), 'ridge', 'Button Enter applies overrelief' );
$over_button->Leave;
is ( $over_button->cget ('-relief'), 'raised', 'Button Leave restores overrelief' );

my $repeat_calls  = 0;
my $repeat_button = $mw->Button (
    -text           => 'repeat',
    -command        => sub { $repeat_calls++ },
    -repeatdelay    => 0,
    -repeatinterval => 0,
)->pack;
$mw->update;
$repeat_button->butDown;
$repeat_button->AutoInvoke;
is ( $repeat_calls, 1, 'Button AutoInvoke invokes while pressed' );
$repeat_button->butUp;
is ( $repeat_calls, 1, 'Button butUp skips invoke after AutoInvoke' );

my $pw_event = $mw->Panedwindow (
    -orient => 'horizontal',
    -width  => 200,
    -height => 80,
);
$pw_event->pack;
my $pw_left  = $pw_event->Frame ( -width => 50, -height => 50 );
my $pw_right = $pw_event->Frame ( -width => 50, -height => 50 );
$pw_event->add ( $pw_left,  -minsize => 20 );
$pw_event->add ( $pw_right, -minsize => 20 );
$mw->update;
my @pw_sash = Tk86::splitList ( $pw_event->sash ( 'coord', 0 ) );
$pw_event->MarkSash ( $pw_sash[0], $pw_sash[1], 1 );
is ( $pw_event->{_sash}, 0, 'Panedwindow MarkSash records the sash' );
$pw_event->DragSash ( $pw_sash[0] + 10, $pw_sash[1], 1 );
my @pw_proxy = Tk86::splitList ( $pw_event->proxy ('coord') );
cmp_ok ( $pw_proxy[0], '>', $pw_sash[0], 'Panedwindow DragSash moves the proxy' );
$pw_event->ReleaseSash (1);
ok ( !exists $pw_event->{_sash}, 'Panedwindow ReleaseSash clears the sash' );
$pw_event->MarkSash ( $pw_sash[0], $pw_sash[1], 0 );
$pw_event->DragSash ( $pw_sash[0] + 15, $pw_sash[1], 0 );
my @pw_moved = Tk86::splitList ( $pw_event->sash ( 'coord', 0 ) );
cmp_ok ( $pw_moved[0], '>', $pw_sash[0], 'Panedwindow DragSash places the sash directly' );
$pw_event->ReleaseSash (0);
$pw_event->Motion      ( $pw_moved[0], $pw_moved[1] );
ok ( exists $pw_event->{_panecursor}, 'Panedwindow Motion caches the cursor over a sash' );
ok ( defined $pw_event->{_pwAfterId}, 'Panedwindow Motion schedules a cursor check' );
$pw_event->Leave;
ok ( !exists $pw_event->{_panecursor}, 'Panedwindow Leave restores the cursor' );
ok ( !defined $pw_event->{_pwAfterId}, 'Panedwindow Leave cancels the cursor check' );

$mw->update;
cmp_ok ( $button->Width (), '>', 0, 'button realized' );
cmp_ok ( $canvas->Width (), '>', 0, 'canvas realized' );

$mw->destroy ();
done_testing ();
