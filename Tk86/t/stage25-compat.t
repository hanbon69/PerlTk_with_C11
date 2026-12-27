use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86::Balloon;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub bind_script {
    my ( $tag, $sequence ) = @_;
    my $script = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    return defined($script) ? $script : '';
}

sub native_cget {
    my ( $widget, $option ) = @_;
    return Tk86::invoke ( $widget->PathName, 'cget', $option );
}

# 1. Balloon defaults, option metadata, propagation, and ClassInit bindings.
{
    my $balloon = $mw->Balloon;
    is ( $balloon->cget ('-installcolormap'), 0,         'Balloon installcolormap default' );
    is ( $balloon->cget ('-initwait'),        350,       'Balloon initwait default' );
    is ( $balloon->cget ('-state'),           'both',    'Balloon state default' );
    is ( $balloon->cget ('-statusbar'),       undef,     'Balloon statusbar default' );
    is ( $balloon->cget ('-statusmsg'),       '',        'Balloon statusmsg default' );
    is ( $balloon->cget ('-balloonmsg'),      '',        'Balloon balloonmsg default' );
    is ( $balloon->cget ('-balloonposition'), 'widget',  'Balloon balloonposition default' );
    is ( $balloon->cget ('-postcommand'),     undef,     'Balloon postcommand default' );
    is ( $balloon->cget ('-cancelcommand'),   undef,     'Balloon cancelcommand default' );
    is ( $balloon->cget ('-motioncommand'),   undef,     'Balloon motioncommand default' );
    is ( $balloon->cget ('-background'),      '#C0C080', 'Balloon background default' );
    is ( $balloon->cget ('-foreground'),      undef,     'Balloon foreground default' );
    is (
        $balloon->cget ('-font'),
        '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*',
        'Balloon font default'
    );
    is ( $balloon->cget ('-borderwidth'), 1, 'Balloon borderwidth default' );
    is ( $balloon->cget ('-numscreens'),  1, 'Balloon numscreens default' );

    is     ( $balloon->{popped},         0,               'Balloon starts unpopped' );
    is     ( $balloon->{buttonDown},     0,               'Balloon starts without button down' );
    is     ( $balloon->{menu_index},     'none',          'Balloon menu_index initialized' );
    is     ( $balloon->{canvas_tag},     '',              'Balloon canvas_tag initialized' );
    is     ( $balloon->{current_screen}, 0,               'Balloon current_screen initialized' );
    is     ( $balloon->{clients},   $balloon->{_clients}, 'Balloon clients hash aliases _clients' );
    is     ( $balloon->{client},    undef,                'Balloon client field initialized' );
    is     ( $balloon->{delay},     undef,                'Balloon delay field initialized' );
    is     ( $balloon->{location},  undef,                'Balloon location field initialized' );
    is     ( $balloon->{subclient}, undef,                'Balloon subclient field initialized' );
    isa_ok ( $balloon->Subwidget ('message'), 'Tk86::Label', 'Balloon message subwidget' );
    isa_ok ( $balloon->Subwidget ('pointer'), 'Tk86::Label', 'Balloon pointer subwidget' );

    for my $key (qw(img_tl img_tr img_bl img_br img_no)) {
        ok ( ref( $balloon->{$key} ) && $balloon->{$key}->isa ('Tk86::Photo'),
            "Balloon creates arrow image $key" );
    }

    my $initwait_row = $balloon->configure ('-initwait');
    is ( $initwait_row->[0], '-initwait', 'Balloon configure row option name' );
    is ( $initwait_row->[1], 'initWait',  'Balloon configure row database name' );
    is ( $initwait_row->[2], 'InitWait',  'Balloon configure row class name' );
    is ( $initwait_row->[3], 350,         'Balloon configure row default value' );
    is ( $initwait_row->[4], 350,         'Balloon configure row current value' );

    my $font_row = $balloon->configure ('-font');
    is (
        $font_row->[3],
        '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*',
        'Balloon configure font row default'
    );
    is (
        $font_row->[4],
        '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*',
        'Balloon configure font row current'
    );

    my $background_row = $balloon->configure ('-background');
    is ( $background_row->[3], '#C0C080', 'Balloon configure background row default' );
    is ( $background_row->[4], '#C0C080', 'Balloon configure background row current' );

    my $statusbar_row = $balloon->configure ('-statusbar');
    is ( $statusbar_row->[1], 'statusBar', 'Balloon configure statusbar database name' );
    is ( $statusbar_row->[2], 'StatusBar', 'Balloon configure statusbar class name' );
    is ( $statusbar_row->[3], undef,       'Balloon configure statusbar row default' );

    my @rows      = $balloon->configure;
    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    is (
        $by_option{'-font'}->[3],
        '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*',
        'Balloon configure list exposes font default'
    );
    is (
        $by_option{'-font'}->[4],
        '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*',
        'Balloon configure list exposes font value'
    );
    is ( $by_option{'-background'}->[4],
        '#C0C080', 'Balloon configure list exposes background value' );
    is ( $by_option{'-statusbar'}->[4], undef, 'Balloon configure list exposes statusbar value' );
    ok ( exists $by_option{'-numscreens'}, 'Balloon configure list exposes numscreens' );

    my $statusbar = $mw->Label ( -text => '' );
    $balloon->configure (
        -state           => 'status',
        -initwait        => 12,
        -statusbar       => $statusbar,
        -background      => '#112233',
        -foreground      => '#445566',
        -font            => 'TkFixedFont',
        -borderwidth     => 3,
        -numscreens      => 2,
        -balloonposition => 'mouse',
        -balloonmsg      => 'balloon option',
        -statusmsg       => 'status option',
    );
    is ( $balloon->cget ('-state'),           'status',      'Balloon state configures' );
    is ( $balloon->cget ('-initwait'),        12,            'Balloon initwait configures' );
    is ( $balloon->cget ('-statusbar'),       $statusbar,    'Balloon statusbar configures' );
    is ( $balloon->cget ('-background'),      '#112233',     'Balloon background configures' );
    is ( $balloon->cget ('-foreground'),      '#445566',     'Balloon foreground configures' );
    is ( $balloon->cget ('-font'),            'TkFixedFont', 'Balloon font configures' );
    is ( $balloon->cget ('-borderwidth'),     3,             'Balloon borderwidth configures' );
    is ( $balloon->cget ('-numscreens'),      2,             'Balloon numscreens configures' );
    is ( $balloon->cget ('-balloonposition'), 'mouse',       'Balloon balloonposition configures' );
    is ( $balloon->cget ('-balloonmsg'),      'balloon option', 'Balloon balloonmsg configures' );
    is ( $balloon->cget ('-statusmsg'),       'status option',  'Balloon statusmsg configures' );
    is ( $balloon->Subwidget ('message')->cget ('-background'),
        '#112233', 'Balloon background reaches message label' );
    is ( $balloon->Subwidget ('message')->cget ('-foreground'),
        '#445566', 'Balloon foreground reaches message label' );
    is ( $balloon->Subwidget ('message')->cget ('-font'),
        'TkFixedFont', 'Balloon font reaches message label' );
    is ( $balloon->Subwidget ('pointer')->cget ('-background'),
        '#112233', 'Balloon background reaches pointer label' );
    is ( native_cget ( $balloon, '-borderwidth' ),
        3, 'Balloon borderwidth reaches the native toplevel' );
    is ( native_cget ( $balloon, '-background' ),
        'black', 'Balloon container background remains black' );

    is ( Tk86::Balloon->ClassInit ($mw), 'Tk86::Balloon', 'Balloon ClassInit returns the class' );
    for my $sequence (qw(<Motion> <Leave> <Button> <ButtonRelease>)) {
        ok ( length( bind_script ( 'all', $sequence ) ), "Balloon ClassInit binds all $sequence" );
    }

    my $custom = $mw->Balloon (
        -initwait        => 5,
        -state           => 'balloon',
        -background      => '#223344',
        -foreground      => '#556677',
        -font            => 'TkFixedFont',
        -borderwidth     => 2,
        -numscreens      => 3,
        -balloonposition => 'mouse',
        -balloonmsg      => 'ctor balloon',
        -statusmsg       => 'ctor status',
    );
    is ( $custom->cget ('-initwait'),        5,             'Balloon constructor initwait' );
    is ( $custom->cget ('-state'),           'balloon',     'Balloon constructor state' );
    is ( $custom->cget ('-background'),      '#223344',     'Balloon constructor background' );
    is ( $custom->cget ('-foreground'),      '#556677',     'Balloon constructor foreground' );
    is ( $custom->cget ('-font'),            'TkFixedFont', 'Balloon constructor font' );
    is ( $custom->cget ('-borderwidth'),     2,             'Balloon constructor borderwidth' );
    is ( $custom->cget ('-numscreens'),      3,             'Balloon constructor numscreens' );
    is ( $custom->cget ('-balloonposition'), 'mouse',       'Balloon constructor balloonposition' );
    is ( $custom->cget ('-balloonmsg'),      'ctor balloon', 'Balloon constructor balloonmsg' );
    is ( $custom->cget ('-statusmsg'),       'ctor status',  'Balloon constructor statusmsg' );
    is ( native_cget ( $custom, '-borderwidth' ),
        2, 'Balloon constructor borderwidth reaches toplevel' );
    $custom->destroy;
    $balloon->destroy;
}

# 2. attach/GetOption existence semantics and detach lifecycle.
{
    my $balloon = $mw->Balloon;
    my $client  = $mw->Label ( -text => 'attach client' );
    $client->pack;
    $mw->update;

    $balloon->attach (
        $client,
        -msg        => 'fallback message',
        -balloonmsg => undef,
        -statusmsg  => 'explicit status',
    );
    is ( $balloon->GetOption ( '-balloonmsg', $client ),
        undef, 'Balloon GetOption honors an explicit undef client option' );
    is (
        $balloon->GetOption ( '-statusmsg', $client ),
        'explicit status',
        'Balloon GetOption honors an explicit status option'
    );

    $balloon->attach ( $client, -msg => 'both messages' );
    is (
        $balloon->GetOption ( '-balloonmsg', $client ),
        'both messages',
        'Balloon -msg fills balloonmsg when absent'
    );
    is (
        $balloon->GetOption ( '-statusmsg', $client ),
        'both messages',
        'Balloon -msg fills statusmsg when absent'
    );

    $balloon->attach ( $client, -statusmsg => '' );
    is ( $balloon->GetOption ( '-statusmsg', $client ),
        '', 'Balloon explicit empty statusmsg overrides balloonmsg' );
    is ( $balloon->GetOption ( '-balloonmsg', $client ),
        undef, 'Balloon attach records an explicit undef balloonmsg when -msg is absent' );

    ok ( exists $balloon->{_clients}{$client}, 'Balloon attach records the client' );
    $balloon->detach ($client);
    ok ( !exists $balloon->{_clients}{$client}, 'Balloon detach removes the client' );

    my $destroy_client = $mw->Label ( -text => 'destroy client' );
    $destroy_client->pack;
    $mw->update;
    $balloon->attach ( $destroy_client, -msg => 'destroy hint' );
    $destroy_client->destroy;
    ok (
        !exists $balloon->{_clients}{$destroy_client},
        'Balloon detaches a client when it is destroyed'
    );
    $balloon->destroy;
}

# 3. Global Balloon bindings, Motion behavior, and button release suppression.
{
    my $other = $mw->Label ( -text => 'other widget' );
    $other->pack;
    $mw->update;

    my $balloon = $mw->Balloon ( -initwait => 0 );
    my $client  = $mw->Label   ( -text => 'event client' );
    $client->pack;
    $mw->update;
    $balloon->attach ( $client, -msg => 'event hint' );
    $balloon->{_client} = $client;
    $balloon->show;
    $mw->updateIdletasks;
    is ( $balloon->state, 'normal', 'Balloon event fixture is shown' );

    $other->eventGenerate ( '<ButtonPress-1>', -x => 1, -y => 1, -when => 'now' );
    $mw->update;
    is ( $balloon->state, 'withdrawn', 'global <Button> deactivates active balloons' );
    ok ( !defined $balloon->{_client}, 'global <Button> clears the active client' );

    $balloon->attach ( $client, -msg => 'event hint' );
    $balloon->{_client} = $client;
    $balloon->show;
    $mw->updateIdletasks;
    $other->eventGenerate ( '<ButtonRelease-1>', -x => 1, -y => 1, -when => 'now' );
    $mw->update;
    Tk86::Balloon->Motion ( $mw, $client->rootx + 2, $client->rooty + 2, 0 );
    ok ( !defined $balloon->{_client}, 'global <ButtonRelease> makes the next Motion deactivate' );
    is ( $balloon->state, 'withdrawn', 'ButtonRelease motion deactivation hides the balloon' );

    my $none = $mw->Balloon ( -initwait => 0, -state => 'none' );
    $none->attach ( $client, -msg => 'disabled hint' );
    Tk86::Balloon->Motion ( $mw, $client->rootx + 2, $client->rooty + 2, 0 );
    ok ( !defined $none->{_client}, 'Balloon Motion ignores clients when state is none' );
    ok ( !defined $none->{_after},  'Balloon Motion does not schedule when state is none' );
    $none->destroy;

    my ( $motion_x, $motion_y );
    my $command_balloon = $mw->Balloon ( -initwait => 0 );
    $command_balloon->attach (
        $client,
        -msg           => 'motion command hint',
        -motioncommand => sub {
            my ( $balloon, $widget, $x, $y ) = @_;
            ( $motion_x, $motion_y ) = ( $x, $y );
            return 1;
        },
    );
    my $root_x = $client->rootx + 3;
    my $root_y = $client->rooty + 4;
    Tk86::Balloon->Motion ( $mw, $root_x, $root_y, 0 );
    is ( $motion_x, $root_x, 'Balloon Motion passes root x to motioncommand' );
    is ( $motion_y, $root_y, 'Balloon Motion passes root y to motioncommand' );
    ok ( !defined $command_balloon->{_client},
        'Balloon Motion deactivates when motioncommand returns true' );
    $command_balloon->destroy;

    $balloon->attach ( $client, -msg => 'self motion hint' );
    $balloon->{_client} = $client;
    $balloon->show;
    $mw->updateIdletasks;
    Tk86::Balloon->Motion ( $mw, $balloon->rootx + 2, $balloon->rooty + 2, 0 );
    is ( $balloon->{_client}, $client,  'Balloon Motion ignores events over the balloon itself' );
    is ( $balloon->state,     'normal', 'Balloon stays shown when pointer is over the balloon' );
    $balloon->hide;

    $balloon->{_client} = $client;
    $balloon->show;
    $mw->updateIdletasks;
    is ( $balloon->ButtonUp,     1, 'Balloon instance ButtonUp returns 1' );
    is ( $balloon->{_button_up}, 1, 'Balloon instance ButtonUp records the release' );
    Tk86::Balloon->Motion ( $mw, $client->rootx + 2, $client->rooty + 2, 0 );
    ok ( !defined $balloon->{_client}, 'Balloon ButtonUp makes the next Motion deactivate' );

    $balloon->destroy;
    $other->destroy;
}

# 4. Popup/show edge cases, positioning, and pointer arrow selection.
{
    my $empty = $mw->Balloon ( -initwait => 0 );
    my $ec    = $mw->Label   ( -text => 'empty client' );
    $ec->pack;
    $mw->update;
    $empty->attach ( $ec, -msg => '' );
    $empty->{_client} = $ec;
    $empty->show;
    is ( $empty->state, 'withdrawn', 'Balloon does not show an empty message' );
    $empty->destroy;

    my $scalar_balloon = $mw->Balloon ( -initwait => 0 );
    my $scalar_text    = 'scalar balloon hint';
    my $scalar_ref     = \$scalar_text;
    my $sc             = $mw->Label ( -text => 'scalar client' );
    $sc->pack;
    $mw->update;
    $scalar_balloon->attach ( $sc, -balloonmsg => $scalar_ref, -statusmsg => $scalar_ref );
    $scalar_balloon->{_client} = $sc;
    $scalar_balloon->show;
    $mw->updateIdletasks;
    is (
        $scalar_balloon->message,
        'scalar balloon hint',
        'Balloon Popup dereferences a scalar reference message'
    );
    is ( $scalar_balloon->state, 'normal', 'Balloon shows scalar reference message' );
    $scalar_balloon->hide;
    $scalar_balloon->destroy;

    my $bad = $mw->Balloon ( -initwait => 0, -balloonposition => 'bogus' );
    my $bc  = $mw->Label   ( -text => 'bad position client' );
    $bc->pack;
    $mw->update;
    $bad->attach ( $bc, -msg => 'bad position' );
    $bad->{_client} = $bc;
    my $ok = eval { $bad->show; 1 };
    ok   ( !$ok, 'Balloon rejects an invalid balloonposition' );
    like ( $@, qr/not a valid position/, 'Balloon invalid balloonposition croaks' );
    $bad->destroy;

    my $post_balloon = $mw->Balloon ( -initwait => 0 );
    my $pc           = $mw->Label   ( -text => 'post client' );
    $pc->pack;
    $mw->update;
    my $post_hits = 0;
    $post_balloon->attach (
        $pc,
        -msg         => 'positioned hint',
        -postcommand => sub { $post_hits++; return '11,22' },
    );
    $post_balloon->{_client} = $pc;
    $post_balloon->show;
    $mw->updateIdletasks;
    is ( $post_hits, 1, 'Balloon show invokes postcommand once' );
    like ( $post_balloon->geometry, qr/^(\d+)x(\d+)\+11\+22$/,
        'Balloon postcommand position is honored' );
    $post_balloon->hide;
    $post_balloon->destroy;

    my $edge = $mw->Toplevel;
    $edge->overrideredirect (1);
    my $sw = $mw->screenwidth;
    my $sh = $mw->screenheight;
    $edge->geometry ( '+' . ( $sw - 20 ) . '+' . ( $sh - 20 ) );
    $edge->update;
    my $edge_balloon = $mw->Balloon ( -initwait => 0 );
    $edge_balloon->attach ( $edge,
        -msg => 'A wide balloon hint message that must be slid inside the screen' );
    $edge_balloon->{_client} = $edge;
    $edge_balloon->show;
    $mw->updateIdletasks;
    is (
        $edge_balloon->Subwidget ('pointer')->cget ('-image'),
        $edge_balloon->{img_no}->Name,
        'Balloon uses the no-arrow image when the balloon is slid inside the screen'
    );
    like (
        $edge_balloon->{location},
        qr/^(?:bottom|top)(?:left|right)$/,
        'Balloon records its corner location'
    );
    my $geom = $edge_balloon->geometry;
    my ( $gw, $gh, $gx, $gy ) = $geom =~ /^(\d+)x(\d+)\+(-?\d+)\+(-?\d+)$/;
    ok     ( defined $gx, "Balloon edge geometry is readable ($geom)" );
    cmp_ok ( $gx + $gw, '<=', $sw, 'slid balloon stays inside screen width' );
    cmp_ok ( $gy + $gh, '<=', $sh, 'slid balloon stays inside screen height' );
    $edge_balloon->hide;
    $edge_balloon->destroy;
    $edge->destroy;
}

# 5. Status, cancelcommand, Deactivate, Subclient, Verify, and SwitchToClient.
{
    my $status_text = '';
    my $statusbar   = $mw->Label ( -textvariable => \$status_text );
    my $client      = $mw->Label ( -text         => 'status client' );
    $client->pack;
    $mw->update;

    my $balloon = $mw->Balloon ( -initwait => 0 );
    $balloon->attach ( $client, -msg => 'status hint', -statusbar => $statusbar );
    $balloon->_enter ($client);
    is ( $status_text, 'status hint', 'Balloon enter writes statusbar textvariable' );
    $balloon->ClearStatus;
    is ( $status_text, '', 'Balloon ClearStatus clears statusbar textvariable' );
    $balloon->SetStatus;
    is ( $status_text, 'status hint', 'Balloon SetStatus restores statusbar textvariable' );
    $balloon->_leave ($client);
    is ( $status_text,    '',          'Balloon leave clears statusbar textvariable' );
    is ( $balloon->state, 'withdrawn', 'Balloon leave withdraws the balloon' );

    my $ref_text = 'scalar status';
    my $ref      = \$ref_text;
    $balloon->attach (
        $client,
        -balloonmsg => 'ignored',
        -statusmsg  => $ref,
        -statusbar  => $statusbar
    );
    $balloon->_enter ($client);
    is ( $status_text, 'scalar status', 'Balloon SetStatus dereferences scalar status message' );
    $balloon->ClearStatus;
    $balloon->_leave ($client);
    $balloon->destroy;

    my $cancel_calls = 0;
    my $cancel_ok    = 0;
    my $cb           = $mw->Balloon ( -initwait => 0 );
    my $cc           = $mw->Label   ( -text => 'cancel client' );
    $cc->pack;
    $mw->update;
    $cb->attach (
        $cc,
        -msg           => 'cancel hint',
        -cancelcommand => sub { $cancel_calls++; return $cancel_ok },
    );
    $cb->{_client} = $cc;
    $cb->{_popped} = 1;
    $cb->{popped}  = 1;
    $cb->show;
    $mw->updateIdletasks;
    $cancel_ok = 0;
    $cb->Deactivate;
    is ( $cancel_calls, 1,        'Balloon Deactivate invokes cancelcommand' );
    is ( $cb->state,    'normal', 'Balloon Deactivate aborts when cancelcommand returns false' );
    is ( $cb->{popped}, 1,        'Balloon Deactivate preserves popped on cancel abort' );
    $cancel_ok = 1;
    $cb->Deactivate;
    is ( $cancel_calls, 2,           'Balloon Deactivate retries cancelcommand' );
    is ( $cb->state,    'withdrawn', 'Balloon Deactivate withdraws when cancelcommand succeeds' );
    is ( $cb->{popped}, 0,           'Balloon Deactivate clears popped' );
    ok ( !defined $cb->{_client},   'Balloon Deactivate clears client' );
    ok ( !defined $cb->{subclient}, 'Balloon Deactivate clears subclient' );
    ok ( !defined $cb->{location},  'Balloon Deactivate clears location' );
    $cb->destroy;

    my $sub_balloon = $mw->Balloon ( -initwait => 0 );
    my $sub_client  = $mw->Label   ( -text => 'subclient target' );
    $sub_client->pack;
    $mw->update;
    $sub_balloon->attach ( $sub_client, -msg => 'sub hint' );
    $sub_balloon->{_client} = $sub_client;
    $sub_balloon->show;
    $mw->updateIdletasks;
    is ( $sub_balloon->Subclient ('alpha'), 'alpha', 'Balloon Subclient stores a value' );
    is ( $sub_balloon->{subclient},         'alpha', 'Balloon Subclient mirrors the field' );
    $sub_balloon->Subclient ('beta');
    is ( $sub_balloon->state, 'withdrawn', 'Balloon Subclient change deactivates the balloon' );
    ok ( !defined $sub_balloon->{_client}, 'Balloon Subclient change clears client' );
    is ( $sub_balloon->{subclient}, 'beta', 'Balloon Subclient stores the new value' );
    ok ( !defined $sub_balloon->Subclient, 'Balloon Subclient getter returns undef' );
    $sub_balloon->destroy;

    my $verify_balloon = $mw->Balloon ( -initwait => 0 );
    my $verify_client  = $mw->Label   ( -text => 'verify client' );
    $verify_client->pack;
    $mw->update;
    $verify_balloon->attach ( $verify_client, -msg => 'verify hint' );
    $verify_balloon->{_client} = $verify_client;
    $verify_balloon->show;
    $mw->updateIdletasks;
    ok ( !defined $verify_balloon->Verify ( $verify_client, -1000, -1000 ),
        'Balloon Verify returns undef outside any widget' );
    ok (
        !defined $verify_balloon->Verify (
            $verify_client,
            $verify_balloon->rootx + 2,
            $verify_balloon->rooty + 2
        ),
        'Balloon Verify returns undef over the balloon itself'
    );
    is (
        $verify_balloon->Verify (
            $verify_client,
            $verify_client->rootx + 2,
            $verify_client->rooty + 2
        ),
        $verify_balloon,
        'Balloon Verify returns the balloon over its client'
    );
    $verify_balloon->Deactivate;
    ok ( !defined $verify_balloon->{_client}, 'Balloon Verify fixture deactivates cleanly' );
    $verify_balloon->destroy;

    my $switch_balloon = $mw->Balloon ( -initwait => 0 );
    my $switch_client  = $mw->Label   ( -text => 'switch client' );
    $switch_client->pack;
    $mw->update;
    my $allow_post = 0;
    $switch_balloon->attach (
        $switch_client,
        -msg         => 'switch hint',
        -postcommand => sub { return $allow_post ? '1,2' : 0 },
    );
    $switch_balloon->{_client} = $switch_client;
    $switch_balloon->SwitchToClient ($switch_client);
    is ( $switch_balloon->{popped},
        0, 'Balloon SwitchToClient aborts when postcommand returns false' );
    is ( $switch_balloon->state, 'withdrawn',
        'Balloon SwitchToClient keeps the balloon hidden on postcommand abort' );
    $allow_post = 1;
    $switch_balloon->SwitchToClient ($switch_client);
    is ( $switch_balloon->{popped}, 1, 'Balloon SwitchToClient records popped' );
    ok ( defined $switch_balloon->{delay},  'Balloon SwitchToClient stores delay' );
    ok ( defined $switch_balloon->{_after}, 'Balloon SwitchToClient stores compatibility after' );
    $switch_balloon->Deactivate;
    ok ( !defined $switch_balloon->{_after}, 'Balloon Deactivate cancels the verify timer' );
    ok ( !defined $switch_balloon->{delay},  'Balloon Deactivate clears delay' );
    $switch_balloon->destroy;

    my $grab_balloon = $mw->Balloon;
    my $grab_client  = $mw->Label ( -text => 'grab client' );
    my $grab_other   = $mw->Label ( -text => 'grab other' );
    $grab_client->pack;
    $grab_other->pack;
    $mw->update;
    is ( $grab_balloon->grabBad ($grab_client), 0, 'Balloon grabBad accepts an ungrab client' );
    $grab_other->grab;
    is ( $grab_balloon->grabBad ($grab_client),
        1, 'Balloon grabBad rejects a client held by another grab' );
    $grab_other->grabRelease;
    is ( $grab_balloon->grabBad ($grab_client), 0, 'Balloon grabBad accepts after grab release' );
    $grab_balloon->destroy;
    $grab_client->destroy;
    $grab_other->destroy;
}

# 6. Destruction cancels timers and deletes arrow images.
{
    my $balloon = $mw->Balloon ( -initwait => 0 );
    my $client  = $mw->Label   ( -text => 'destroy balloon client' );
    $client->pack;
    $mw->update;
    $balloon->attach ( $client, -msg => 'destroy balloon hint' );
    $balloon->{_client} = $client;
    $balloon->show;
    $mw->updateIdletasks;
    my $image_name = $balloon->{img_tl}->Name;
    $balloon->destroy;
    ok ( !exists $balloon->{img_tl}, 'Balloon destruction deletes arrow image fields' );
    my @image_names = Tk86::splitList ( Tk86::invoke ( 'image', 'names' ) );
    ok (
        !( grep { $_ eq $image_name } @image_names ),
        'Balloon destruction deletes the underlying photo image'
    );
    ok ( !defined $balloon->{_after}, 'Balloon destruction clears after field' );
    ok ( !defined $balloon->{delay},  'Balloon destruction clears delay field' );
    $client->destroy;
}

$mw->destroy;
done_testing ();
