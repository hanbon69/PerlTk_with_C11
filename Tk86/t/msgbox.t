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

my $bad_default = eval { $mw->MsgBox ( -type => 'yesno', -default => 'bogus' ); 1 };
ok   ( !$bad_default, 'invalid default button is rejected' );
like ( $@, qr/bad -default value/, 'invalid default reports the value' );

my $default_box = $mw->MsgBox ( -type => 'yesno', -default => 'no' );
is ( $default_box->cget ('-default'), 'no', 'default button option' );
$mw->after ( 1, sub { $default_box->Subwidget ('no')->invoke } );
is ( $default_box->Show, 'no', 'default button can be selected' );

is ( $box->Subwidget ('icon')->cget ('-bitmap'),  'question', 'builtin icon uses a Tk bitmap' );
is ( $box->Subwidget ('ok')->cget ('-underline'), 0, 'buttons expose a keyboard underline' );

my $image     = $mw->Photo  ( -width => 16, -height => 16 );
my $image_box = $mw->MsgBox ( -icon => $image, -message => 'Image icon' );
$mw->after ( 1, sub { $image_box->Subwidget ('ok')->invoke } );
is ( $image_box->Show, 'ok', 'image icon dialog runs' );
is ( $image_box->Subwidget ('icon')->cget ('-image'),
    $image->Name, 'image icon uses the supplied image' );

$box->configure ( -icon => 'warning', -type => 'okcancel' );
is ( $box->cget ('-icon'), 'warning',  'icon can be reconfigured' );
is ( $box->cget ('-type'), 'okcancel', 'type can be reconfigured' );
$mw->after ( 1, sub { $box->Subwidget ('cancel')->invoke } );
is ( $box->Show,                                 'cancel',  'reconfigured dialog runs' );
is ( $box->Subwidget ('icon')->cget ('-bitmap'), 'warning', 'reconfigured bitmap is applied' );

my $bad_type = eval { $box->configure ( -type => 'bogus' ); 1 };
ok ( !$bad_type, 'invalid type is rejected on configure' );

$mw->destroy;
done_testing ();
