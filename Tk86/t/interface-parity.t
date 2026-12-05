use v5.44;
use Test::More;
use Tk86;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

ok ( MainWindow->can ('new'), 'bare MainWindow alias is available' );
ok ( defined &Ev,             'Ev is exported' );
ok ( defined &Exists,         'Exists is exported' );
ok ( defined &DoOneEvent,     'DoOneEvent is exported' );

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 interface parity' );
isa_ok ( $mw, 'Tk86::MainWindow',     'Tk86::MainWindow alias' );
isa_ok ( $mw, 'Tk::Tk86::MainWindow', 'alias inherits Tk::Tk86::MainWindow' );

my $button = $mw->Button ( -text => 'created through MainWindow' );
isa_ok ( $button, 'Tk::Tk86::Button', 'widget factory keeps the Tk::Tk86 class' );

require Tk86::Button;
my $alias_button = Tk86::Button->new ( $mw, -text => 'alias' );
isa_ok ( $alias_button, 'Tk86::Button',     'Tk86::Button alias loads' );
isa_ok ( $alias_button, 'Tk::Tk86::Button', 'Tk86::Button alias inherits the backend class' );
is     ( $alias_button->cget ('-text'), 'alias', 'alias widget methods work' );

require Tk86::Ttk::Button;
my $ttk_alias = Tk86::Ttk::Button->new ( $mw, -text => 'ttk alias' );
isa_ok ( $ttk_alias, 'Tk86::Ttk::Button',     'Tk86::Ttk::Button alias loads' );
isa_ok ( $ttk_alias, 'Tk::Tk86::Ttk::Button', 'ttk alias inherits the backend class' );
is     ( $ttk_alias->cget ('-text'), 'ttk alias', 'ttk alias methods work' );

my $ev = Ev ('x');
isa_ok ( $ev, 'Tk::Tk86::Ev', 'Ev export creates an event object' );
ok     ( Exists ($mw), 'Exists export sees the main window' );

$mw->destroy;
ok ( !Exists ($mw), 'Exists reports a destroyed window' );
done_testing;
