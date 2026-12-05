use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk::Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk::Tk86::MainWindow->new;

my $fired   = 0;
my $code    = sub { $fired++ };
my $command = Tk::Tk86::callback ($code);
is ( callback_count (),           1,   'callback command is registered' );
is ( Tk::Tk86::invoke ($command), '0', 'callback command runs' );
is ( $fired,                      1,   'callback body ran' );

Tk::Tk86::invoke ( 'rename', $command, '' );
is ( callback_count (), 0, 'external delete releases the callback registry entry' );
is ( Tk::Tk86::callbackDelete ($command), 0, 'callbackDelete after external delete is a no-op' );

my $renamed         = 0;
my $renamed_command = Tk::Tk86::callback ( sub { $renamed++ } );
Tk::Tk86::invoke ( 'rename', $renamed_command, '::renamedCallback' );
is ( Tk::Tk86::invoke ('::renamedCallback'), '0', 'renamed callback command still runs' );
is ( $renamed,                               1,   'renamed callback body ran' );
is ( Tk::Tk86::callbackDelete ($renamed_command),
    1, 'callbackDelete finds the renamed command through its token' );
is ( callback_count (), 0, 'callbackDelete releases the renamed command' );
my $gone = eval { Tk::Tk86::invoke ('::renamedCallback'); 1 };
ok ( !$gone, 'renamed callback command is gone after callbackDelete' );

my $after_fired = 0;
my $after_id    = Tk::Tk86::after ( 60000, sub { $after_fired++ } );
is               ( callback_count (), 1, 'after registers one callback command' );
Tk::Tk86::invoke ( 'after', 'cancel', $after_id );
is ( Tk::Tk86::afterInfo ($after_id), '', 'external after cancel removes the timer' );
is ( callback_count (),               0,  'external after cancel prunes the callback command' );
is ( $after_fired,                    0,  'externally cancelled after does not run' );

my $late = 0;
Tk::Tk86::after ( 1, sub { $late++ } );
$mw->update;
is ( $late,             1, 'new after callbacks still run' );
is ( callback_count (), 0, 'new after callback is released after firing' );

$mw->destroy;
done_testing;
