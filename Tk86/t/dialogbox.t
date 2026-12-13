use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $command_value;
my $show_seen;
my $dialog = $mw->DialogBox (
    -title          => 'Choose',
    -buttons        => [ 'Yes', 'No' ],
    -default_button => 'Yes',
    -cancel_button  => 'No',
    -command        => sub { $command_value = shift },
    -showcommand    => sub { $show_seen     = $_[0] },
);
isa_ok    ( $dialog, 'Tk86::DialogBox' );
is        ( $dialog->cget ('-default_button'), 'Yes', 'default button option' );
is        ( $dialog->cget ('-cancel_button'),  'No',  'cancel button option' );
is_deeply ( $dialog->cget ('-buttons'), [ 'Yes', 'No' ], 'buttons option is exposed' );
my $button_row = $dialog->configure ('-buttons');
is        ( $button_row->[0], '-buttons', 'configure queries the buttons option' );
is_deeply ( $button_row->[4], [ 'Yes', 'No' ], 'buttons option query returns its value' );
my $command_row = $dialog->configure ('-command');
is ( $command_row->[0],        '-command', 'configure queries the command option' );
is ( ref( $command_row->[4] ), 'CODE',     'command option query returns its callback' );
my $all_rows = $dialog->configure;
is ( scalar( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-default_button' } @{$all_rows} ),
    1, 'configure lists a custom dialog option once' );
is ( scalar( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-buttons' } @{$all_rows} ),
    1, 'configure does not duplicate custom option rows' );
isa_ok ( $dialog->Subwidget ('B_Yes'), 'Tk86::Button', 'Yes button subwidget' );
isa_ok ( $dialog->Subwidget ('B_No'),  'Tk86::Button', 'No button subwidget' );
ok     ( length( Tk86::invoke ( 'bind', $dialog->PathName, '<Return>' ) ), 'Return is bound' );
ok     ( length( Tk86::invoke ( 'bind', $dialog->PathName, '<Escape>' ) ), 'Escape is bound' );

my $label = $dialog->add ( 'Label', -text => 'body' );
isa_ok ( $label, 'Tk86::Label', 'add creates a widget' );
is     ( $dialog->Subwidget ('label'), $label, 'added widget is advertised' );

$mw->after ( 1, sub { $dialog->SelectButton ('No') } );
is ( $dialog->Show,  'No',        'Show returns the selected button' );
is ( $command_value, 'No',        'command receives the selected button' );
is ( $show_seen,     $dialog,     'showcommand receives the dialog' );
is ( $dialog->state, 'withdrawn', 'Show withdraws the dialog' );

$command_value = undef;
$mw->after ( 1, sub { $dialog->Cancel } );
is ( $dialog->Show,  'No', 'Cancel selects the cancel button' );
is ( $command_value, 'No', 'Cancel runs the command callback' );

$dialog->configure ( -command => sub { my $value = shift; $command_value = "changed:$value" } );
$mw->after         ( 1, sub { $dialog->Subwidget ('B_Yes')->invoke } );
is ( $dialog->Show,  'Yes',         'button invoke selects its label' );
is ( $command_value, 'changed:Yes', 'reconfigured command runs' );

my $single = $mw->DialogBox ( -title => 'Single', -buttons => ['OK'] );
is ( $single->cget ('-cancel_button'), 'OK', 'single button becomes the cancel button' );
$mw->after ( 1, sub { $single->Exit } );
is ( $single->Show, 'OK', 'Exit selects the default button' );

$dialog->destroy;
$single->destroy;
$mw->destroy;
done_testing ();
