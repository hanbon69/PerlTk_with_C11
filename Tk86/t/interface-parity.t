use v5.44;
use Test::More;
use Tk86;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

ok ( MainWindow->can ('new'), 'bare MainWindow entry point is available' );
ok ( defined &Ev,             'Ev is exported' );
ok ( defined &Exists,         'Exists is exported' );
ok ( defined &DoOneEvent,     'DoOneEvent is exported' );

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 interface parity' );
isa_ok ( $mw, 'Tk86::MainWindow', 'Tk86::MainWindow class' );

my $button = $mw->Button ( -text => 'created through MainWindow' );
isa_ok ( $button, 'Tk86::Button', 'widget factory returns Tk86::Button' );

require Tk86::Button;
my $direct_button = Tk86::Button->new ( $mw, -text => 'direct' );
isa_ok ( $direct_button, 'Tk86::Button', 'Tk86::Button loads directly' );
is     ( $direct_button->cget ('-text'), 'direct', 'direct widget methods work' );

require Tk86::Ttk::Button;
my $ttk_button = Tk86::Ttk::Button->new ( $mw, -text => 'ttk' );
isa_ok ( $ttk_button, 'Tk86::Ttk::Button', 'Tk86::Ttk::Button loads directly' );
is     ( $ttk_button->cget ('-text'), 'ttk', 'ttk widget methods work' );

my $ev = Ev ('x');
isa_ok ( $ev, 'Tk86::Ev', 'Ev export creates an event object' );
ok     ( Exists ($mw), 'Exists export sees the main window' );

$mw->destroy;
ok ( !Exists ($mw), 'Exists reports a destroyed window' );
done_testing;
