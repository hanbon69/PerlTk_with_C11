use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 safe grab' );

my $top = $mw->Toplevel ( -title => 'Unmapped' );
$top->withdraw;
my $ok = eval { $top->safeGrab; 1 };
is ( $@, '', 'safeGrab does not die for an unmapped toplevel' );
ok ( $ok, 'safeGrab returns normally' );
$ok = eval { $top->safeGrabRelease; 1 };
is ( $@, '', 'safeGrabRelease does not die' );
ok ( $ok, 'safeGrabRelease returns normally' );
$top->destroy;

my $dialog_selected;
my $dialog = $mw->Dialog (
    -title   => 'Safe grab dialog',
    -text    => 'Proceed?',
    -buttons => [ 'OK', 'Cancel' ],
);
$mw->after ( 1, sub { $dialog->SelectButton ('OK') } );
my $answer = eval { $dialog->Show };
is ( $@,      '',   'Dialog Show completes after an automated selection' );
is ( $answer, 'OK', 'Dialog Show returns the selected button' );
$dialog->destroy;

$mw->destroy;
done_testing;
