use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Button      ();
use Tk86::Label       ();
use Tk86::Checkbutton ();
use Tk86::Radiobutton ();
use Tk86::Message     ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. Button return contracts.
{
    my $hits   = 0;
    my $button = $mw->Button (
        -text    => 'Push',
        -command => sub { $hits++; return 'clicked' },
    );
    isa_ok ( $button, 'Tk86::Button', 'Button class' );
    is     ( $button->invoke, 'clicked', 'Button invoke returns callback result' );
    is     ( $hits,           1,         'Button invoke calls callback' );
    is     ( $button->Invoke, 'clicked', 'Button Invoke alias returns callback result' );
    is     ( $hits,           2,         'Button Invoke alias calls callback' );
    is     ( $button->flash,  undef,     'Button flash returns undef' );

    is ( ref( $button->configure ( -text => 'Changed' ) ),
        '', 'Button configure setter returns empty scalar' );
    my @configure_result = $button->configure ( -text => 'Push' );
    is ( scalar(@configure_result), 0,      'Button configure setter returns empty list' );
    is ( $button->cget ('-text'),   'Push', 'Button configure updates text' );
    ok ( !eval { $button->cget ('-nosuch'); 1 }, 'Button cget unknown option errors' );
    $button->destroy;

    my $plain = $mw->Button ( -text => 'Plain' );
    is ( $plain->invoke, undef, 'Button invoke without command returns undef' );
    $plain->destroy;
}

# 2. Checkbutton return contracts and variable synchronization.
{
    my $variable     = 0;
    my $command_hits = 0;
    my $check        = $mw->Checkbutton (
        -text     => 'Check',
        -variable => \$variable,
        -command  => sub { $command_hits++; return 'checked' },
    );
    isa_ok ( $check, 'Tk86::Checkbutton', 'Checkbutton class' );
    is     ( $check->invoke,   'checked', 'Checkbutton invoke returns callback result' );
    is     ( $variable,        1,         'Checkbutton invoke toggles variable' );
    is     ( $command_hits,    1,         'Checkbutton invoke calls callback' );
    is     ( $check->select,   undef,     'Checkbutton select returns undef' );
    is     ( $variable,        1,         'Checkbutton select sets variable' );
    is     ( $check->deselect, undef,     'Checkbutton deselect returns undef' );
    is     ( $variable,        0,         'Checkbutton deselect clears variable' );
    is     ( $check->toggle,   undef,     'Checkbutton toggle returns undef' );
    is     ( $variable,        1,         'Checkbutton toggle flips variable' );

    is ( ref( $check->configure ( -text => 'Check2' ) ),
        '', 'Checkbutton configure setter returns empty scalar' );
    my @configure_result = $check->configure ( -text => 'Check' );
    is ( scalar(@configure_result), 0,       'Checkbutton configure setter returns empty list' );
    is ( $check->cget ('-text'),    'Check', 'Checkbutton configure updates text' );
    ok ( !eval { $check->cget ('-nosuch'); 1 }, 'Checkbutton cget unknown option errors' );
    $check->destroy;
}

# 3. Radiobutton return contracts.
{
    my $variable = 'a';
    my $radio    = $mw->Radiobutton (
        -text     => 'A',
        -variable => \$variable,
        -value    => 'a',
        -command  => sub { return 'selected-a' },
    );
    my $radio_b = $mw->Radiobutton (
        -text     => 'B',
        -variable => \$variable,
        -value    => 'b',
    );
    isa_ok ( $radio, 'Tk86::Radiobutton', 'Radiobutton class' );
    is     ( $radio->invoke,   'selected-a', 'Radiobutton invoke returns callback result' );
    is     ( $variable,        'a',          'Radiobutton invoke selects value' );
    is     ( $radio_b->invoke, undef,        'Radiobutton invoke without command returns undef' );
    is     ( $variable,        'b',          'Radiobutton without command still selects value' );
    is     ( $radio->Invoke,   'selected-a', 'Radiobutton Invoke alias returns callback result' );
    is     ( $variable,        'a',          'Radiobutton Invoke selects value' );

    is ( ref( $radio->configure ( -text => 'A2' ) ),
        '', 'Radiobutton configure setter returns empty scalar' );
    my @configure_result = $radio->configure ( -text => 'A' );
    is ( scalar(@configure_result), 0,   'Radiobutton configure setter returns empty list' );
    is ( $radio->cget ('-text'),    'A', 'Radiobutton configure updates text' );
    ok ( !eval { $radio->cget ('-nosuch'); 1 }, 'Radiobutton cget unknown option errors' );
    $radio->destroy;
    $radio_b->destroy;
}

# 4. Label and Message configure/cget return contracts.
{
    my $label = $mw->Label ( -text => 'Label' );
    isa_ok ( $label, 'Tk86::Label', 'Label class' );
    is ( ref( $label->configure ( -text => 'Renamed' ) ),
        '', 'Label configure setter returns empty scalar' );
    my @label_result = $label->configure ( -text => 'Label' );
    is ( scalar(@label_result),  0,       'Label configure setter returns empty list' );
    is ( $label->cget ('-text'), 'Label', 'Label configure updates text' );
    ok ( !eval { $label->cget ('-nosuch'); 1 }, 'Label cget unknown option errors' );
    $label->destroy;

    my $message = $mw->Message ( -text => 'Hello' );
    isa_ok ( $message, 'Tk86::Message', 'Message class' );
    is     ( $message->cget ('-text'), 'Hello', 'Message text cget' );
    is     ( ref( $message->configure ( -text => 'Bye' ) ),
        '', 'Message configure setter returns empty scalar' );
    my @message_result = $message->configure ( -text => 'Hello' );
    is ( scalar(@message_result),  0,       'Message configure setter returns empty list' );
    is ( $message->cget ('-text'), 'Hello', 'Message configure updates text' );
    ok ( !eval { $message->cget ('-nosuch'); 1 }, 'Message cget unknown option errors' );
    $message->destroy;
}

$mw->destroy;
done_testing ();
