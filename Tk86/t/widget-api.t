use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $button_hits = 0;
my $button      = $mw->Button (
    -text    => 'Invoke',
    -command => sub { $button_hits++ },
);
$button->Invoke;
is ( $button_hits, 1, 'Button Invoke calls the command' );
$button->invoke;
is ( $button_hits, 2, 'Button invoke remains available' );

my $checked = 0;
my $check   = $mw->Checkbutton ( -variable => \$checked );
$check->Invoke;
is ( $checked, 1, 'Checkbutton Invoke toggles its variable' );
$check->Invoke;
is ( $checked, 0, 'Checkbutton Invoke toggles back' );

my $radio_value = 'a';
my $radio_a     = $mw->Radiobutton ( -variable => \$radio_value, -value => 'a' );
my $radio_b     = $mw->Radiobutton ( -variable => \$radio_value, -value => 'b' );
$radio_b->Invoke;
is ( $radio_value, 'b', 'Radiobutton Invoke selects its value' );
$radio_a->Invoke;
is ( $radio_value, 'a', 'Radiobutton Invoke can select another value' );

$mw->destroy;
done_testing ();
