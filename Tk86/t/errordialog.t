use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw      = Tk86::MainWindow->new;
my $cleanup = 0;
my $dialog  = $mw->ErrorDialog (
    -cleanupcode     => sub { $cleanup++ },
    -appendtraceback => 0
);
isa_ok ( $dialog, 'Tk86::ErrorDialog' );
isa_ok ( $dialog->Subwidget ('error_dialog'),
    'Tk86::Dialog', 'ErrorDialog owns its message dialog' );

$dialog->Subwidget ('error_dialog')->SelectButton ('Stack trace');
my $answer = Tk86::Error ( $mw, "callback boom\n", "frame one" );
is ( $answer, 'Stack trace', 'ErrorDialog returns the selected action' );
like (
    $dialog->Subwidget ('text')->Get ( '1.0', 'end-1c' ),
    qr/callback boom/,
    'ErrorDialog records the error traceback'
);
is ( $cleanup, 1, 'ErrorDialog invokes its cleanup callback' );
ok ( $dialog->Exists, 'Stack trace window exists after selection' );
$dialog->withdraw;
$dialog->destroy;

my $append_dialog = $mw->ErrorDialog ( -appendtraceback => 1 );
is ( $append_dialog->cget ('-appendtraceback'), 1, 'appendtraceback option' );
for my $answer ( 'OK', 'Skip Messages' ) {
    $mw->after (
        1,
        sub {
            $append_dialog->Subwidget ('error_dialog')->SelectButton ($answer);
            return;
        }
    );
    my $got = Tk86::Error ( $mw, "$answer boom" );
    is ( $got, $answer, "ErrorDialog returns $answer" );
}
my $trace      = $append_dialog->Subwidget ('text')->Get ( '1.0', 'end-1c' );
my $boom_count = () = $trace =~ /boom/g;
is ( $boom_count, 2, 'appendtraceback keeps earlier errors' );

my $cleanup_count = 0;
$append_dialog->configure (
    -appendtraceback => 0,
    -cleanupcode     => sub { $cleanup_count++ },
);
is ( $append_dialog->cget ('-appendtraceback'), 0, 'appendtraceback can be disabled' );
$mw->after ( 1, sub { $append_dialog->Subwidget ('error_dialog')->SelectButton ('OK') } );
is ( Tk86::Error ( $mw, 'single boom' ), 'OK', 'disabled append dialog runs' );
is ( $cleanup_count,                     1,    'configured cleanup callback runs' );
$trace = $append_dialog->Subwidget ('text')->Get ( '1.0', 'end-1c' );
my $single_count = () = $trace =~ /boom/g;
is ( $single_count, 1, 'appendtraceback 0 replaces earlier errors' );
my @error_config = $append_dialog->configure;
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-background' } @error_config ),
    'ErrorDialog configure returns native options' );
my $background_row = $append_dialog->configure ('-background');
is ( ref($background_row), 'ARRAY',       'ErrorDialog single option configure returns a row' );
is ( $background_row->[0], '-background', 'ErrorDialog option row names the option' );
$append_dialog->destroy;

is ( callback_count (), 0, 'ErrorDialog releases dialog and binding callbacks' );
$mw->destroy;
done_testing;
