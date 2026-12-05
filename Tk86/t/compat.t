use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;
use Tk::Tk86::Configure;
use Tk::Tk86::Submethods;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $entry = $mw->Entry ( -text => 'initial' );
my $alias = Tk::Tk86::Configure->new ( $entry, '-text' );
is ( $alias->cget, 'initial', 'Configure cget delegates to the target' );
$alias->configure ('changed');
is ( $entry->cget ('-text'), 'changed', 'Configure delegates setting' );

is ( $entry->winfoClass,   'Entry', 'generated winfoClass method' );
is ( $entry->winfoManager, '',      'generated winfoManager method' );
$entry->pack;
is     ( $entry->winfoManager, 'pack', 'winfo submethod sees the manager' );
cmp_ok ( $entry->winfoWidth, '>=', 0, 'winfoWidth returns a number' );

{

    package Local::Tk86Submethods;
    use Tk::Tk86::Submethods ( target => [qw(alpha beta)] );

    sub target {
        my $self = shift;
        return join ':', @_;
    }
}

my $local = bless {}, 'Local::Tk86Submethods';
is ( $local->targetAlpha (1), 'alpha:1', 'Submethods generates methods in the caller package' );
is ( $local->targetBeta (2),  'beta:2',  'Submethods handles multiple suffixes' );

$mw->destroy;
done_testing ();
