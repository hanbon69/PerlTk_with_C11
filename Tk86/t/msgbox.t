use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $box = $mw->MsgBox (
    -icon    => 'question',
    -type    => 'okcancel',
    -title   => 'Question',
    -message => 'Proceed?',
    -detail  => 'Some details',
);
isa_ok ( $box, 'Tk86::MsgBox' );
is     ( $box->cget ('-message'), 'Proceed?',     'message option' );
is     ( $box->cget ('-detail'),  'Some details', 'detail option' );
is     ( $box->cget ('-title'),   'Question',     'title option' );
is     ( $box->cget ('-type'),    'okcancel',     'type option' );
is     ( $box->state,             'withdrawn',    'dialog starts withdrawn' );

$mw->after ( 1, sub { $box->Subwidget ('ok')->invoke } );
is     ( $box->Show, 'ok', 'Show returns the selected button' );
isa_ok ( $box->Subwidget ('ok'),     'Tk86::Button', 'ok button' );
isa_ok ( $box->Subwidget ('cancel'), 'Tk86::Button', 'cancel button' );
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

my $styled = $mw->MsgBox (
    -type       => 'ok',
    -message    => 'Styled',
    -separator  => 1,
    -justify    => 'center',
    -wraplength => '2i',
);
is ( $styled->cget ('-separator'),  1,        'separator option' );
is ( $styled->cget ('-justify'),    'center', 'justify option' );
is ( $styled->cget ('-wraplength'), '2i',     'wraplength option' );
$mw->after ( 1, sub { $styled->Subwidget ('ok')->invoke } );
is     ( $styled->Show, 'ok', 'styled dialog runs' );
isa_ok ( $styled->Subwidget ('separator'), 'Tk86::Frame', 'separator subwidget' );
is ( $styled->Subwidget ('message')->cget ('-justify'),    'center', 'message justify is applied' );
is ( $styled->Subwidget ('message')->cget ('-wraplength'), '2i', 'message wraplength is applied' );

my $plain = $mw->MsgBox ( -type => 'ok', -message => 'Plain', -separator => 0 );
is ( $plain->cget ('-separator'), 0, 'separator can be disabled' );
$mw->after ( 1, sub { $plain->Subwidget ('ok')->invoke } );
is ( $plain->Show, 'ok', 'plain dialog runs' );
ok ( !defined $plain->Subwidget ('separator'), 'no separator subwidget when disabled' );

$styled->configure ( -separator => 0, -justify => 'left' );
is ( $styled->cget ('-separator'), 0,      'separator can be reconfigured' );
is ( $styled->cget ('-justify'),   'left', 'justify can be reconfigured' );

# MsgBox button details, case normalization, accelerators and lifecycle
my $upper = $mw->MsgBox ( -type => 'OKCANCEL', -message => 'Upper' );
is ( $upper->cget ('-type'), 'okcancel', 'MsgBox type is case-insensitive' );
$mw->after ( 1, sub { $upper->Subwidget ('ok')->invoke } );
is ( $upper->Show, 'ok', 'MsgBox normalized uppercase type runs' );
$upper->configure ( -type => 'YESNO' );
is ( $upper->cget ('-type'), 'yesno', 'MsgBox configure type is case-insensitive' );
$mw->after ( 1, sub { $upper->Subwidget ('no')->invoke } );
is ( $upper->Show, 'no', 'MsgBox reconfigured uppercase type runs' );
$upper->destroy;

is ( $default_box->Subwidget ('no')->cget ('-default'),
    'active', 'MsgBox default button is marked active' );
is ( $default_box->Subwidget ('yes')->cget ('-default'),
    'normal', 'MsgBox non-default button is marked normal' );
ok ( length( Tk86::invoke ( 'bind', $default_box->PathName, '<Alt-Key>' ) ),
    'MsgBox binds Alt-Key accelerators' );
ok ( length( Tk86::invoke ( 'bind', $default_box->Subwidget ('no')->PathName, '<Return>' ) ),
    'MsgBox buttons bind Return' );

my $closing = $mw->MsgBox ( -type => 'okcancel', -message => 'Closing' );
$mw->after ( 1, sub { $closing->destroy } );
is ( $closing->Show, 'cancel', 'MsgBox destroyed during Show returns the cancel action' );

$mw->destroy;
done_testing ();
