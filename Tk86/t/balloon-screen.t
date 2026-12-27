use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk86::MainWindow->new;
my $balloon = $mw->Balloon;
my $client  = $mw->Toplevel;
$client->overrideredirect (1);
my $screen_width  = $mw->screenwidth;
my $screen_height = $mw->screenheight;
$client->geometry ( '+' . ( $screen_width - 20 ) . '+' . ( $screen_height - 20 ) );
$client->update;

my $message = 'A wide balloon hint message that must be kept on screen';
$balloon->attach ( $client, -msg => $message );
$balloon->{_client} = $client;
$balloon->Popup;
$mw->updateIdletasks;

my $geometry = $balloon->geometry;
my ( $width, $height, $x, $y ) = $geometry =~ /^(\d+)x(\d+)\+(-?\d+)\+(-?\d+)$/;
ok     ( defined $x, "balloon geometry is readable ($geometry)" );
cmp_ok ( $x + $width,  '<=', $screen_width,  'balloon stays inside the screen width' );
cmp_ok ( $y,           '>=', 0,              'balloon y coordinate is not negative' );
cmp_ok ( $y + $height, '<=', $screen_height, 'balloon stays inside the screen height' );

$balloon->ButtonDown;
is ( $balloon->state,        'withdrawn', 'ButtonDown hides active balloons' );
is ( $balloon->ButtonUp,     1,           'ButtonUp returns 1' );
is ( $balloon->{_button_up}, 1,           'ButtonUp records the release' );
$balloon->hide;
is ( $balloon->state,                'withdrawn', 'hide withdraws the balloon' );
is ( $balloon->Subclient ('sample'), 'sample',    'Subclient stores auxiliary data' );
ok ( !defined $balloon->Subclient, 'Subclient getter clears and returns undef' );

{
    my $statusbar     = $mw->Label ( -text => '', -anchor => 'w' );
    my $status_client = $mw->Label ( -text => 'status target' );
    $status_client->pack;
    $mw->updateIdletasks;
    $balloon->attach ( $status_client, -msg => 'status hint', -statusbar => $statusbar );
    $balloon->_enter ($status_client);
    is ( $statusbar->cget ('-text'), 'status hint', 'Balloon writes the status message on enter' );
    ok ( $balloon->{_after}, 'Balloon schedules the popup on enter' );
    $balloon->ClearStatus;
    is ( $statusbar->cget ('-text'), '', 'ClearStatus empties the statusbar' );
    $balloon->SetStatus;
    is ( $statusbar->cget ('-text'), 'status hint', 'SetStatus restores the status message' );
    $balloon->_leave ($status_client);
    is ( $statusbar->cget ('-text'), '',          'Balloon clears the status message on leave' );
    is ( $balloon->state,            'withdrawn', 'Balloon hides on leave' );
}

{
    my $statusbar     = $mw->Label ( -text => '', -anchor => 'w' );
    my $status_client = $mw->Label ( -text => 'status only' );
    $status_client->pack;
    $mw->updateIdletasks;
    $balloon->configure ( -state => 'status' );
    $balloon->attach (
        $status_client,
        -msg       => 'status only hint',
        -statusbar => $statusbar
    );
    $balloon->_enter ($status_client);
    is ( $statusbar->cget ('-text'), 'status only hint', 'status state updates the statusbar' );
    ok ( !$balloon->{_after}, 'status state does not schedule a popup' );
    $balloon->show;
    is ( $balloon->state, 'withdrawn', 'status state keeps the popup hidden' );
    $balloon->_leave    ($status_client);
    $balloon->configure ( -state => 'both' );
}

{
    my $statusbar      = $mw->Label ( -text => '', -anchor => 'w' );
    my $balloon_client = $mw->Label ( -text => 'balloon only' );
    $balloon_client->pack;
    $mw->updateIdletasks;
    $balloon->configure ( -state => 'balloon' );
    $balloon->attach (
        $balloon_client,
        -msg       => 'balloon only hint',
        -statusbar => $statusbar
    );
    $balloon->_enter ($balloon_client);
    is ( $statusbar->cget ('-text'), '', 'balloon state leaves the statusbar untouched' );
    ok ( $balloon->{_after}, 'balloon state schedules the popup' );
    $balloon->_leave    ($balloon_client);
    $balloon->configure ( -state => 'both' );
}

{
    my $mouse_client = $mw->Label ( -text => 'mouse target' );
    $mouse_client->pack;
    $mw->updateIdletasks;
    $balloon->configure ( -balloonposition => 'mouse' );
    $balloon->attach    ( $mouse_client, -msg => 'mouse hint' );
    $balloon->{_client} = $mouse_client;
    $balloon->show;
    $mw->updateIdletasks;
    my ( $width, $height, $x, $y ) = $balloon->geometry =~ /^(\d+)x(\d+)\+(-?\d+)\+(-?\d+)$/;
    my ( $pointer_x, $pointer_y ) = (
        Tk86::invoke ( 'winfo', 'pointerx', $mw->PathName ),
        Tk86::invoke ( 'winfo', 'pointery', $mw->PathName )
    );
    ok (
        abs( $x - $pointer_x ) <= 20 || abs( $x + $width - $pointer_x ) <= 20,
        'mouse positioning aligns the balloon near the pointer x'
    );
    ok (
        abs( $y - $pointer_y ) <= 24 || abs( $y + $height - $pointer_y ) <= 24,
        'mouse positioning aligns the balloon near the pointer y'
    );
    $balloon->hide;
    $balloon->configure ( -balloonposition => 'widget' );
}

{
    my $motion_x;
    my $motion_y;
    my $cancel_hits = 0;
    my $client      = $mw->Label ( -text => 'motion target' );
    $client->pack;
    $mw->updateIdletasks;
    $balloon->attach (
        $client,
        -msg           => 'motion hint',
        -motioncommand => sub {
            my ( $balloon, $widget, $x, $y ) = @_;
            $motion_x = $x;
            $motion_y = $y;
            return;
        },
        -cancelcommand => sub { $cancel_hits++ },
    );
    $balloon->{_client} = $client;
    $balloon->show;
    for ( 1 .. 40 ) {
        $mw->update;
        last if $client->IsMapped && $balloon->{_shown};
        select undef, undef, undef, 0.002;
    }
    $client->eventGenerate ( '<Motion>', -x => 7, -y => 9, -when => 'now' );
    $mw->update;
    is ( $motion_x, 7, 'Balloon motioncommand receives pointer x' );
    is ( $motion_y, 9, 'Balloon motioncommand receives pointer y' );
    $balloon->hide;
    is ( $cancel_hits, 1, 'Balloon cancelcommand runs when a shown balloon hides' );
    $balloon->show;
    $balloon->hide;
    is ( $cancel_hits, 2, 'cancelcommand runs for each shown-balloon hide' );
}

{
    my $motion_balloon = $mw->Balloon ( -initwait => 0 );
    my $motion_client  = $mw->Label   ( -text => 'public motion target' );
    $motion_client->pack;
    my $motion_status = $mw->Label ( -text => '' );
    $motion_status->pack;
    $mw->update;
    my $motion_hits = 0;
    my $post_hits   = 0;
    $motion_balloon->attach (
        $motion_client,
        -msg           => 'public motion hint',
        -statusmsg     => 'public motion status',
        -statusbar     => $motion_status,
        -motioncommand => sub {
            $motion_hits++;
            return 0;
        },
        -postcommand => sub {
            $post_hits++;
            return '0,0';
        },
    );
    my $client_root_x = $motion_client->rootx + 2;
    my $client_root_y = $motion_client->rooty + 2;
    $motion_balloon->Motion ( $mw, $client_root_x, $client_root_y );
    is ( $motion_balloon->{_client},
        $motion_client, 'Balloon Motion tracks the client under the pointer' );
    ok ( defined $motion_balloon->{_after}, 'Balloon Motion schedules client switching' );
    $motion_balloon->SwitchToClient ($motion_client);
    is ( $post_hits,                 1, 'Balloon SwitchToClient runs postcommand' );
    is ( $motion_balloon->{_popped}, 1, 'Balloon SwitchToClient records the popped state' );
    is (
        $motion_status->cget ('-text'),
        'public motion status',
        'Balloon SwitchToClient sets the status message'
    );
    is ( $motion_balloon->grabBad ($motion_client), 0, 'Balloon grabBad accepts a normal client' );
    is ( $motion_balloon->Verify ( $motion_client, $client_root_x, $client_root_y ),
        $motion_balloon, 'Balloon Verify returns the balloon' );
    $motion_balloon->Deactivate;
    ok ( !defined $motion_balloon->{_client}, 'Balloon Deactivate clears the client' );
    ok ( !$motion_balloon->{_popped},         'Balloon Deactivate clears the popped state' );
    $motion_balloon->attach (
        $motion_client,
        -msg           => 'public motion hint',
        -motioncommand => sub { return 1 },
    );
    $motion_balloon->Motion ( $mw, $client_root_x, $client_root_y );
    $motion_balloon->Motion ( $mw, $client_root_x, $client_root_y );
    ok ( !defined $motion_balloon->{_client},
        'Balloon Motion deactivates when motioncommand returns true' );
}

$mw->destroy;
done_testing ();
