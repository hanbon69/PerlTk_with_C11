use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk::Tk86::MainWindow->new;
my $box = $mw->MsgBox (
    -icon    => 'question',
    -type    => 'okcancel',
    -title   => 'Question',
    -message => 'Proceed?',
    -detail  => 'Some details',
);
isa_ok ( $box, 'Tk::Tk86::MsgBox' );
is     ( $box->cget ('-message'), 'Proceed?',     'message option' );
is     ( $box->cget ('-detail'),  'Some details', 'detail option' );
is     ( $box->cget ('-title'),   'Question',     'title option' );
is     ( $box->cget ('-type'),    'okcancel',     'type option' );
is     ( $box->state,             'withdrawn',    'dialog starts withdrawn' );

$mw->after ( 1, sub { $box->Subwidget ('ok')->invoke } );
is     ( $box->Show, 'ok', 'Show returns the selected button' );
isa_ok ( $box->Subwidget ('ok'),     'Tk::Tk86::Button', 'ok button' );
isa_ok ( $box->Subwidget ('cancel'), 'Tk::Tk86::Button', 'cancel button' );
is     ( $box->state, 'withdrawn', 'Show withdraws the dialog' );

$mw->after ( 1, sub { $box->Subwidget ('cancel')->invoke } );
is ( $box->Show, 'cancel', 'Show can return another button' );

my $yesno = $mw->MsgBox ( -type => 'yesno', -message => 'Continue?' );
$mw->after ( 1, sub { $yesno->Subwidget ('yes')->invoke } );
is ( $yesno->Show, 'yes', 'yes/no type creates its buttons' );

my $bad = eval { $mw->MsgBox ( -icon => 'bogus' ); 1 };
ok ( !$bad, 'invalid icon is rejected' );

$mw->destroy;
done_testing ();
