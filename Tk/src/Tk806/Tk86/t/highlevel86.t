use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 high level' );

require Tk::Tk86::Tk;
ok ( Tk::Tk86::Tk->can ('messageBox'),  'Tk utility exposes messageBox' );
ok ( Tk::Tk86::Tk->can ('getOpenFile'), 'Tk utility exposes getOpenFile' );
ok ( Tk::Tk86::Tk->can ('chooseColor'), 'Tk utility exposes chooseColor' );

my $system = $mw->windowingsystem;
ok ( defined($system) && length($system), 'tk windowingsystem' );

my $oldScaling = $mw->scaling;
cmp_ok ( $oldScaling, '>', 0, 'tk scaling returns a number' );
$mw->scaling (1.5);
cmp_ok ( abs( $mw->scaling - 1.5 ), '<', 0.01, 'tk scaling can be changed' );
$mw->scaling ($oldScaling);

my $oldApp = $mw->appname;
is ( $mw->appname ('PerlTk86HighLevel'), 'PerlTk86HighLevel', 'tk appname can be changed' );
$mw->appname ($oldApp);

ok ( defined( $mw->useinputmethods ), 'tk useinputmethods query' );

$mw->optionAdd ( '*background', '#123456', 60 );
is ( $mw->optionGet ( 'background', 'Tk86HighLevel' ), '#123456', 'option add/get' );
$mw->optionClear ('*Tk86HighLevel.background');

Tk::Tk86::invoke ( 'event', 'add', '<<Tk86HighLevel>>', '<Control-Key-h>' );
like ( $mw->event ( 'info', '<<Tk86HighLevel>>' ), qr/Control-Key-h/, 'event add/info' );
Tk::Tk86::invoke ( 'event', 'delete', '<<Tk86HighLevel>>' );

my $frame = $mw->Frame ( -width => 40, -height => 30 )->pack;
$mw->updateIdletasks;
ok ( defined( $frame->grabCurrent ), 'grab current' );
$frame->grabSet;
is ( $frame->grabStatus, 'local', 'grab set/status' );
$frame->grabRelease;
is ( $frame->grabStatus, 'none', 'grab release' );

ok ( defined( $frame->focusNext ), 'focusNext returns a widget path' );
ok ( defined( $frame->focusPrev ), 'focusPrev returns a widget path' );

my $top = $mw->Toplevel ( -title => 'High level child' );
isa_ok ( $top, 'Tk::Tk86::Toplevel' );
ok     ( defined( $top->wmStackorder ), 'wm stackorder' );
$top->wmIconphoto ( $mw->Photo );
$top->destroy;

is ( $mw->tk ( 'busy', 'current' ), '', 'tk busy current' );

$mw->destroy;
done_testing;
