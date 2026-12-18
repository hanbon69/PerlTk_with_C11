use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $command_value;
my $dialog = $mw->Dialog (
    -title          => 'Message',
    -text           => 'Hello',
    -bitmap         => 'questhead',
    -buttons        => [ 'Yes', 'No' ],
    -default_button => 'Yes',
    -command        => sub { $command_value = shift },
);
isa_ok ( $dialog, 'Tk86::Dialog' );
is     ( $dialog->cget ('-text'),   'Hello',     'text option' );
is     ( $dialog->cget ('-bitmap'), 'questhead', 'bitmap option' );
isa_ok ( $dialog->Subwidget ('message'), 'Tk86::Label', 'message subwidget' );
isa_ok ( $dialog->Subwidget ('bitmap'),  'Tk86::Label', 'bitmap subwidget' );
is ( $dialog->Subwidget ('message')->cget ('-text'), 'Hello', 'message label receives the text' );

$mw->after ( 1, sub { $dialog->SelectButton ('No') } );
is ( $dialog->Show,  'No', 'Dialog returns the selected button' );
is ( $command_value, 'No', 'Dialog command receives the selected button' );

my $font = $mw->Font ( -family => 'Courier', -size => 10 );
$dialog->configure ( -text => 'Updated', -font => $font );
is ( $dialog->cget ('-text'), 'Updated', 'text can be reconfigured' );
is ( $dialog->Subwidget ('message')->cget ('-text'),
    'Updated', 'reconfigured text reaches the label' );
is (
    $dialog->Subwidget ('message')->cget ('-font'),
    scalar $font->Name,
    'font reaches the message label'
);

my $photo = $mw->Photo ( -width => 16, -height => 16 );
$dialog->configure ( -image => $photo );
is ( $dialog->cget ('-image'),                       $photo->Name, 'image option is exposed' );
is ( $dialog->Subwidget ('bitmap')->cget ('-image'), $photo->Name, 'image reaches the icon label' );

$mw->after ( 1, sub { $dialog->Subwidget ('B_Yes')->invoke } );
is ( $dialog->Show,  'Yes', 'button invoke selects its label' );
is ( $command_value, 'Yes', 'button invoke runs the command' );

# Dialog icon and message layout options
is ( $dialog->iconname, 'Dialog', 'Dialog sets the default icon name' );
my $layout_dialog = $mw->Dialog (
    -title      => 'Layout',
    -text       => 'Wrapped message',
    -justify    => 'center',
    -wraplength => '2i',
    -anchor     => 'n',
    -buttons    => ['OK'],
);
is ( $layout_dialog->cget ('-justify'),    'center', 'Dialog justify option' );
is ( $layout_dialog->cget ('-wraplength'), '2i',     'Dialog wraplength option' );
is ( $layout_dialog->cget ('-anchor'),     'n',      'Dialog anchor option' );
is ( $layout_dialog->Subwidget ('message')->cget ('-justify'),
    'center', 'Dialog justify reaches the message label' );
is ( $layout_dialog->Subwidget ('message')->cget ('-wraplength'),
    '2i', 'Dialog wraplength reaches the message label' );
$layout_dialog->configure ( -justify => 'right', -wraplength => '3i', -anchor => 's' );
is ( $layout_dialog->cget ('-justify'),    'right', 'Dialog justify can be reconfigured' );
is ( $layout_dialog->cget ('-wraplength'), '3i',    'Dialog wraplength can be reconfigured' );
is ( $layout_dialog->cget ('-anchor'),     's',     'Dialog anchor can be reconfigured' );
$layout_dialog->destroy;

$dialog->destroy;
$mw->destroy;
done_testing ();
