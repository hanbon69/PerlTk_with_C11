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

# DialogBox option, focus, grab, color and callback details
is ( $dialog->Subwidget ('B_Yes')->cget ('-default'),
    'active', 'DialogBox default button is marked active' );
is ( $dialog->Subwidget ('B_No')->cget ('-default'),
    'normal', 'DialogBox non-default button is marked normal' );
ok ( length( Tk86::invoke ( 'bind', $dialog->Subwidget ('B_Yes')->PathName, '<Return>' ) ),
    'DialogBox buttons bind Return' );
$dialog->configure ( -title => 'Renamed' );
is ( $dialog->cget ('-title'), 'Renamed', 'DialogBox title can be reconfigured' );
is ( $dialog->title,           'Renamed', 'DialogBox reconfigured title reaches wm title' );

my $color_label = $dialog->add ( 'Label', -text => 'colored' );
$dialog->configure ( -foreground => '#112233', -background => '#abcdef' );
is ( $dialog->cget ('-foreground'), '#112233', 'DialogBox foreground option' );
is ( $dialog->cget ('-background'), '#abcdef', 'DialogBox background option' );
is ( lc( $dialog->Subwidget ('top')->cget ('-background') ),
    '#abcdef', 'DialogBox background reaches top frame' );
is ( lc( $dialog->Subwidget ('bottom')->cget ('-background') ),
    '#abcdef', 'DialogBox background reaches bottom frame' );
is ( $dialog->Subwidget ('B_Yes')->cget ('-background'),
    '#abcdef', 'DialogBox background reaches buttons' );
is ( $color_label->cget ('-foreground'), '#112233', 'DialogBox foreground reaches added widgets' );
is ( $color_label->cget ('-background'), '#abcdef', 'DialogBox background reaches added widgets' );

my @dialog_warnings;
{
    local $SIG{__WARN__} = sub { push @dialog_warnings, @_ };
    my $bad_buttons = $mw->DialogBox (
        -buttons        => ['A'],
        -default_button => 'Missing',
        -cancel_button  => 'Nope',
    );
    is   ( scalar @dialog_warnings, 2, 'DialogBox warns for missing default and cancel buttons' );
    like ( $dialog_warnings[0], qr/Default button .*Missing/, 'missing default button warning' );
    like ( $dialog_warnings[1], qr/Cancel button .*Nope/,     'missing cancel button warning' );
    $bad_buttons->destroy;
}

{

    package Tk86TestDialogCallback;
    sub new    { return bless { seen => undef }, shift }
    sub record { my ( $self, $value ) = @_; $self->{seen} = $value; return }
}
my $callback_target = Tk86TestDialogCallback->new;
$dialog->configure ( -command => [ $callback_target, 'record' ] );
$mw->after         ( 1, sub { $dialog->SelectButton ('No') } );
is ( $dialog->Show,            'No', 'DialogBox array command callback runs' );
is ( $callback_target->{seen}, 'No', 'DialogBox array callback receives selection' );

my $global_dialog = $mw->DialogBox ( -buttons => ['OK'] );
$mw->after ( 1, sub { $global_dialog->SelectButton ('OK') } );
is ( $global_dialog->Show ('-global'), 'OK', 'DialogBox Show -global completes' );
$global_dialog->destroy;

my $focus_entry = $mw->Entry;
$focus_entry->pack;
$mw->update;
my $focus_seen   = 0;
my $focus_dialog = $mw->DialogBox (
    -buttons     => ['OK'],
    -focus       => $focus_entry,
    -showcommand => sub { $focus_seen++ },
);
is ( $focus_dialog->cget ('-focus'), $focus_entry, 'DialogBox stores the explicit focus widget' );
$mw->after ( 1, sub { $focus_dialog->SelectButton ('OK') } );
is ( $focus_dialog->Show, 'OK', 'DialogBox Show with explicit focus completes' );
is ( $focus_seen,         1,    'DialogBox explicit focus showcommand runs' );
$focus_dialog->destroy;

my $wait_seen   = 0;
my $wait_dialog = $mw->DialogBox (
    -buttons     => ['OK'],
    -showcommand => sub { $wait_seen++ },
);
$wait_dialog->Popup;
$mw->after ( 1, sub { $wait_dialog->SelectButton ('OK') } );
is ( $wait_dialog->Wait, 'OK', 'DialogBox Wait can run directly' );
is ( $wait_seen,         1,    'DialogBox Wait invokes showcommand' );
$wait_dialog->destroy;

$dialog->destroy;
$single->destroy;
$mw->destroy;
done_testing ();
