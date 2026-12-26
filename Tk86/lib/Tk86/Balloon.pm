package Tk86::Balloon;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk86::Toplevel';
use Tk86        ();
use Tk86::Ev    ();
use Tk86::Label ();
use Tk86::Photo ();

my @BALLOONS;
my $GLOBAL_BUTTON_UP = 0;

my %ARROWS = (
    TL => 'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAINjA0HAEdwLCwMKIQfBQA7',
    TR =>
        'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAIRBGMDwAEQkgAIAAoCABEEuwAAOw==',
    BR => 'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAIPDOHHhYVRAIgIAEISQLELADs=',
    BL => 'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAIPhB1xAUFALCIMKAaAWQAVADs=',
    NO => 'R0lGODlhAQABAJEAANnZ2f///////////yH5BAEAAAAALAAAAAABAAEAAAICRAEAOw==',
);

my %DEFAULT = (
    -installcolormap => 0,
    -initwait        => 350,
    -state           => 'both',
    -statusbar       => undef,
    -statusmsg       => '',
    -balloonmsg      => '',
    -balloonposition => 'widget',
    -postcommand     => undef,
    -cancelcommand   => undef,
    -motioncommand   => undef,
    -background      => '#C0C080',
    -foreground      => undef,
    -font            => '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*',
    -borderwidth     => 1,
    -numscreens      => 1,
);

my %META = (
    '-installcolormap' => [ 'installColormap', 'InstallColormap', 0 ],
    '-initwait'        => [ 'initWait',        'InitWait',        350 ],
    '-state'           => [ 'state',           'State',           'both' ],
    '-statusbar'       => [ 'statusBar',       'StatusBar',       undef ],
    '-statusmsg'       => [ 'statusMsg',       'StatusMsg',       '' ],
    '-balloonmsg'      => [ 'balloonMsg',      'BalloonMsg',      '' ],
    '-balloonposition' => [ 'balloonPosition', 'BalloonPosition', 'widget' ],
    '-postcommand'     => [ 'postCommand',     'PostCommand',     undef ],
    '-cancelcommand'   => [ 'cancelCommand',   'CancelCommand',   undef ],
    '-motioncommand'   => [ 'motionCommand',   'MotionCommand',   undef ],
    '-background'      => [ 'background',      'Background',      '#C0C080' ],
    '-foreground'      => [ 'foreground',      'Foreground',      undef ],
    '-font'            => [ 'font', 'Font', '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*' ],
    '-borderwidth'     => [ 'borderWidth', 'BorderWidth', 1 ],
    '-numscreens'      => [ 'numScreens',  'NumScreens',  1 ],
);

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined $mw;
    my $motion = [
        sub {
            my ( $ewin, $x, $y, $s ) = @_;
            $class->Motion ( $ewin, $x, $y, $s );
            return;
        },
        Tk86::Ev->new ('X'),
        Tk86::Ev->new ('Y'),
        Tk86::Ev->new ('s'),
    ];
    $mw->bindAll ( '<Motion>',        $motion );
    $mw->bindAll ( '<Leave>',         $motion );
    $mw->bindAll ( '<Button>',        sub { $class->ButtonDown; return; } );
    $mw->bindAll ( '<ButtonRelease>', sub { $class->ButtonUp;   return; } );
    return $class;
}

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $name ( keys %DEFAULT ) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    my $initwait =
        exists $custom{-initwait} && defined( $custom{-initwait} )
        ? $custom{-initwait}
        : $DEFAULT{-initwait};
    my $self = $class->SUPER::new ( $parent, -background => 'black', %args );
    $self->overrideredirect (1);
    $self->withdraw;
    $self->{img_tl} = Tk86::Photo->new ( $self, -data => $ARROWS{TL}, -format => 'gif' );
    $self->{img_tr} = Tk86::Photo->new ( $self, -data => $ARROWS{TR}, -format => 'gif' );
    $self->{img_bl} = Tk86::Photo->new ( $self, -data => $ARROWS{BL}, -format => 'gif' );
    $self->{img_br} = Tk86::Photo->new ( $self, -data => $ARROWS{BR}, -format => 'gif' );
    $self->{img_no} = Tk86::Photo->new ( $self, -data => $ARROWS{NO}, -format => 'gif' );
    my $pointer = Tk86::Label->new (
        $self,
        -bd     => 0,
        -relief => 'flat',
        -image  => $self->{img_no},
    );
    my $label = Tk86::Label->new (
        $self,
        -bd      => 0,
        -padx    => 10,
        -pady    => 3,
        -justify => 'left',
        -relief  => 'flat',
    );
    $label->pack (
        -side   => 'top',
        -anchor => 'nw',
        -expand => 1,
        -fill   => 'both',
        -padx   => 0,
        -pady   => 0,
    );
    $self->Advertise ( message => $label );
    $self->Advertise ( pointer => $pointer );
    $self->{pointer}                     = $pointer;
    $self->{_initwait}                   = $initwait;
    $self->{_clients}                    = {};
    $self->{clients}                     = $self->{_clients};
    $self->{_client}                     = undef;
    $self->{client}                      = undef;
    $self->{_after}                      = undef;
    $self->{delay}                       = undef;
    $self->{_subclient}                  = undef;
    $self->{subclient}                   = undef;
    $self->{_shown}                      = 0;
    $self->{_popped}                     = 0;
    $self->{popped}                      = 0;
    $self->{buttonDown}                  = 0;
    $self->{menu_index}                  = 'none';
    $self->{menu_index_over}             = 'none';
    $self->{canvas_tag}                  = '';
    $self->{canvas_tag_over}             = '';
    $self->{current_screen}              = 0;
    $self->{_options}                    = { %DEFAULT, %custom };
    $self->{_options}{-initwait}         = $initwait;
    $self->{_exposed_options}            = { %DEFAULT, %custom };
    $self->{_exposed_options}{-initwait} = $initwait;
    $self->_apply_custom_options;
    push @BALLOONS, $self;
    $self->OnDestroy  ( sub { $self->_destroyed; return } );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub _apply_custom_options ($self) {
    my $label = $self->Subwidget ('message') or return;
    my %options;
    for my $name (qw(-background -foreground -font)) {
        $options{$name} = $self->{_options}{$name}
            if exists $self->{_options}{$name} && defined( $self->{_options}{$name} );
    }
    $label->configure (%options) if %options;
    my $pointer = $self->{pointer};
    if ( $pointer && $pointer->Exists ) {
        my %poptions;
        $poptions{-background} = $self->{_options}{-background}
            if defined( $self->{_options}{-background} );
        $pointer->configure (%poptions) if %poptions;
    }
    if ( defined( $self->{_options}{-borderwidth} ) ) {
        $self->SUPER::configure ( -borderwidth => $self->{_options}{-borderwidth} );
    }
    return;
}

sub _destroyed ($self) {
    @BALLOONS = grep { $_ != $self } @BALLOONS;
    $self->_cancel_after;
    for my $key ( grep { /\Aimg_/ } keys %{$self} ) {
        my $image = delete $self->{$key};
        eval { $image->delete } if ref($image) && eval { $image->can ('delete') };
    }
    return;
}

sub _get_client ( $self, $client ) {
    if ( $client->can ('Subwidget') ) {
        my $scrolled = $client->Subwidget ('scrolled');
        return $scrolled if $scrolled;
    }
    return $client;
}

sub _current_client ($self) {
    return $self->{_client} if defined $self->{_client};
    return $self->{client};
}

sub _set_client ( $self, $client ) {
    $self->{_client} = $client;
    $self->{client}  = $client;
    return $self;
}

sub _set_popped ( $self, $value ) {
    $self->{_popped} = $value;
    $self->{popped}  = $value;
    return $self;
}

sub _set_subclient ( $self, $value ) {
    $self->{_subclient} = $value;
    $self->{subclient}  = $value;
    return $self;
}

sub _set_after ( $self, $id ) {
    $self->{_after} = $id;
    $self->{delay}  = $id;
    return $id;
}

sub _cancel_after ($self) {
    my @ids;
    for my $key (qw(_after delay)) {
        my $value = delete $self->{$key};
        push @ids, $value if defined $value;
    }
    my %seen;
    for my $id (@ids) {
        my $key = ref($id) ? "$id" : "$id";
        next if $seen{$key}++;
        eval { Tk86::afterCancel ($id) };
    }
    return;
}

sub _deref_message ($value) {
    return $$value if ref($value) eq 'SCALAR';
    return $$value if blessed ($value) && eval { $value->isa ('SCALAR') };
    return $value;
}

sub attach ( $self, $client, %args ) {
    $client = $self->_get_client ($client);
    my $msg = delete $args{-msg};
    $args{-balloonmsg}         = $msg unless exists $args{-balloonmsg};
    $args{-statusmsg}          = $msg unless exists $args{-statusmsg};
    $self->{_clients}{$client} = \%args;
    $client->bind ( '<Enter>',       sub { $self->_enter ($client); return } );
    $client->bind ( '<Leave>',       sub { $self->_leave ($client); return } );
    $client->bind ( '<ButtonPress>', sub { $self->hide;             return } );
    $client->OnDestroy ( sub { $self->detach ($client) if $self->Exists; return } );
    $client->bind (
        '<Motion>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return unless $self->{_shown};
                my $current = $self->_current_client;
                return unless defined($current) && $current == $client;
                $self->{_local_motion_client} = $client;
                $self->_call_option ( $client, '-motioncommand', $x, $y );
                return;
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
        ],
    );
    return $self;
}

sub _call_option ( $self, $client, $name, @args ) {
    my $callback = $self->GetOption ( $name, $client );
    return unless defined $callback;
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, $client, @args );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $self, $client, @args );
    }
    if ( ref($callback) && $callback->can ('Call') ) {
        return $callback->Call ( $self, $client, @args );
    }
    return;
}

sub _state_includes ( $self, $state, $part ) {
    return 1 if $state eq 'both';
    return 1 if $state eq $part;
    return 0;
}

sub _enter ( $self, $client ) {
    $self->_set_client ($client);
    my $state = $self->GetOption ( '-state', $client ) // 'both';
    $self->_set_status ( $client, $self->GetOption ( '-statusmsg', $client ) )
        if $self->_state_includes ( $state, 'status' );
    $self->_schedule if $self->_state_includes ( $state, 'balloon' );
    return $self;
}

sub _leave ( $self, $client ) {
    my $state = $self->GetOption ( '-state', $client ) // 'both';
    $self->_set_status ( $client, '' )
        if $self->_state_includes ( $state, 'status' );
    $self->hide;
    return $self;
}

sub _set_status ( $self, $client, $message ) {
    my $statusbar = $self->GetOption ( '-statusbar', $client );
    return unless defined $statusbar && length "$statusbar";
    $message = _deref_message ($message);
    $message //= '';
    if ( ref($statusbar) eq 'CODE' ) {
        $statusbar-> ( $self, $client, $message );
        return;
    }
    my $widget =
        ref($statusbar)
        ? $statusbar
        : eval { $self->MainWindow->_find_widget ("$statusbar") };
    if ( $widget && eval { $widget->Exists } ) {
        my $variable = eval { $widget->cget ('-textvariable') };
        if ( ref($variable) eq 'SCALAR' ) {
            $$variable = $message;
            return;
        }
        eval { $widget->configure ( -text => $message ); 1 };
        return;
    }
    my $path = ref($statusbar) ? $statusbar->PathName : "$statusbar";
    eval { Tk86::invoke ( $path, 'configure', '-text', $message ); 1 };
    return;
}

sub _client_message ( $self, $client, $option, @coords ) {
    if ( ref($client) && eval { $client->can ('BalloonInfo') } ) {
        my @args  = @coords ? @coords : $self->_pointer_xy;
        my $value = eval { $client->BalloonInfo ( $self, @args, $option ) };
        return $value if defined($value) && !$@;
    }
    return $self->GetOption ( $option, $client );
}

sub detach ( $self, $client ) {
    $client = $self->_get_client ($client);
    delete $self->{_clients}{$client};
    if ( $self->Exists ) {
        my $current = $self->_current_client;
        $self->Deactivate if defined($current) && $current == $client;
    }
    return $self;
}

sub GetOption ( $self, $option, $client = undef ) {
    $client = $self->_current_client unless defined $client;
    if ( defined $client ) {
        my $info = $self->{_clients}{$client};
        return $info->{$option} if $info && exists $info->{$option};
    }
    return $self->cget ($option);
}

sub _schedule ($self) {
    my $client = $self->_current_client;
    return $self unless $client;
    my $state = $self->GetOption ( '-state', $client ) // 'both';
    return $self unless $self->_state_includes ( $state, 'balloon' );
    $self->hide;
    $self->_cancel_after;
    my $initwait = $self->GetOption ( '-initwait', $client ) // $self->{_initwait};
    my $id;
    $id = Tk86::after (
        $initwait,
        sub {
            delete $self->{_after}
                if defined( $self->{_after} ) && !ref( $self->{_after} ) && $self->{_after} eq $id;
            delete $self->{delay}
                if defined( $self->{delay} ) && !ref( $self->{delay} ) && $self->{delay} eq $id;
            $self->show if $self->Exists;
            return;
        }
    );
    $self->_set_after ($id);
    return $self;
}

sub _pointer_xy ($self) {
    return (
        Tk86::invoke ( 'winfo', 'pointerx', $self->PathName ),
        Tk86::invoke ( 'winfo', 'pointery', $self->PathName ),
    );
}

sub _balloon_origin ( $self, $client, $width, $height ) {
    my $position      = $self->GetOption ( '-balloonposition', $client ) // 'widget';
    my $screen_width  = $self->screenwidth;
    my $screen_height = $self->screenheight;
    my $postposition  = delete $self->{_clients}{$client}{postposition};
    my ( $x, $y, $raw_x, $raw_y );
    if ( defined($postposition) && ref($postposition) eq 'ARRAY' ) {
        ( $x, $y ) = @{$postposition};
        $raw_x = $x;
        $raw_y = $y;
    }
    elsif ( $position eq 'mouse' || $position eq 'cursor' ) {
        my ( $pointer_x, $pointer_y ) = $self->_pointer_xy;
        $x     = $pointer_x + 10;
        $y     = $pointer_y + 12;
        $raw_x = $x;
        $raw_y = $y;
        $x     = $pointer_x - $width - 10  if $x + $width > $screen_width;
        $y     = $pointer_y - $height - 12 if $y + $height > $screen_height;
    }
    elsif ( $position eq 'widget' ) {
        $x     = $client->rootx;
        $y     = $client->rooty + $client->ReqHeight + 2;
        $raw_x = $x;
        $raw_y = $y;
        $y     = $client->rooty - $height - 2 if $y + $height > $screen_height;
        $x     = $screen_width - $width       if $x + $width > $screen_width;
    }
    else {
        Carp::croak (
            "'$position' is not a valid position for the balloon - it must be one of: 'widget', 'mouse'."
        );
    }
    my $slid       = ( $x != $raw_x || $y != $raw_y ) ? 1 : 0;
    my $numscreens = int( $self->GetOption ( '-numscreens', $client ) // 1 );
    $numscreens = 1 if $numscreens < 1;
    my ( $leftedge, $rightedge ) = ( 0, $screen_width );
    if ( $numscreens > 1 ) {
        my $deltax  = $screen_width / $numscreens;
        my $segment = int( $raw_x / $deltax );
        $segment   = 0               if $segment < 0;
        $segment   = $numscreens - 1 if $segment >= $numscreens;
        $leftedge  = $segment * $deltax;
        $rightedge = $leftedge + $deltax;
    }
    if ( $x + $width > $rightedge ) {
        $x    = $rightedge - $width;
        $slid = 1;
    }
    if ( $x < $leftedge ) {
        $x    = $leftedge;
        $slid = 1;
    }
    $x = 0 if $x < 0;
    $y = 0 if $y < 0;
    if ( $x + $width > $screen_width ) {
        $x    = $screen_width - $width;
        $slid = 1;
    }
    if ( $y + $height > $screen_height ) {
        $y    = $screen_height - $height;
        $slid = 1;
    }
    $x                     = 0 if $x < 0;
    $y                     = 0 if $y < 0;
    $self->{_balloon_slid} = $slid;
    return ( $x, $y );
}

sub _place_pointer ( $self, $client, $bx, $by, $width, $height, $slid = 0 ) {
    my $pointer  = $self->{pointer} or return;
    my $position = $self->GetOption ( '-balloonposition', $client ) // 'widget';
    my ( $tx, $ty );
    if ( $position eq 'mouse' || $position eq 'cursor' ) {
        ( $tx, $ty ) = $self->_pointer_xy;
    }
    else {
        $tx = $client->rootx + int( $client->Width / 2 );
        $ty = $client->rooty + int( $client->Height / 2 );
    }
    my $vertical        = $by >= $ty ? 'bottom' : 'top';
    my $horizontal      = $bx >= $tx ? 'right'  : 'left';
    my $location        = $vertical . $horizontal;
    my %pointer_options = (
        bottomright => [ $self->{img_tl}, 0, 0, 'nw' ],
        bottomleft  => [ $self->{img_tr}, 1, 0, 'ne' ],
        topright    => [ $self->{img_bl}, 0, 1, 'sw' ],
        topleft     => [ $self->{img_br}, 1, 1, 'se' ],
    );
    my ( $image, $relx, $rely, $anchor ) = @{ $pointer_options{$location} };
    $image             = $self->{img_no} if $slid;
    $self->{_location} = $location;
    $self->{location}  = $location;
    $pointer->configure ( -image => $image );
    $pointer->place (
        -relx       => $relx,
        -x          => $relx ? -2 : 2,
        -rely       => $rely,
        -y          => $rely ? -2 : 2,
        -bordermode => 'outside',
        -anchor     => $anchor,
    );
    eval { Tk86::invoke ( 'raise', $pointer->PathName ) };
    return;
}

sub show ($self) {
    my $client = $self->_current_client or return;
    my $state  = $self->GetOption ( '-state', $client ) // 'both';
    return $self unless $self->_state_includes ( $state, 'balloon' );
    my $msg = $self->_client_message ( $client, '-balloonmsg' );
    $msg = _deref_message ($msg);
    return $self unless defined($msg) && length($msg);
    if ( !$self->{_skip_postcommand} ) {
        my $callback = $self->GetOption ( '-postcommand', $client );
        if ( defined($callback) ) {
            my $position = $self->_call_option ( $client, '-postcommand' );
            return $self unless $position;
            if ( defined($position) && $position =~ /^(\d+),(\d+)\z/ ) {
                $self->{_clients}{$client}{postposition} = [ $1, $2 ];
            }
        }
    }
    $self->Subwidget ('message')->configure ( -text => $msg );
    $self->updateIdletasks;
    return $self unless $self->Exists && eval { $client->Exists };
    my $width  = $self->ReqWidth;
    my $height = $self->ReqHeight;
    my ( $x, $y ) = $self->_balloon_origin ( $client, $width, $height );
    $self->geometry ( '+' . $x . '+' . $y );

    if ( $self->GetOption ( '-installcolormap', $client ) ) {
        eval { $self->colormapwindows ( $self->winfo ('toplevel') ) };
    }
    $self->deiconify;
    $self->lift;
    $self->_place_pointer ( $client, $x, $y, $width, $height, $self->{_balloon_slid} );
    $self->{_shown} = 1;
    return $self;
}

sub hide ($self) {
    $self->_cancel_after;
    if ( $self->{_shown} ) {
        my $client = $self->_current_client;
        $self->{_shown} = 0;
        $self->_call_option ( $client, '-cancelcommand' ) if $client;
    }
    $self->_set_popped (0);
    $self->withdraw if $self->Exists;
    return $self;
}

sub Motion {
    my ( $self, $ewin, $x, $y, $s ) = @_;
    if ( !ref($self) || !eval { $self->isa ('Tk86::Balloon') } ) {
        ( $self, $ewin, $x, $y, $s ) = @_;
        return unless defined $ewin;
        my $over = eval { $ewin->Containing ( $x, $y ) };
        return unless defined $ewin;
        for my $balloon (@BALLOONS) {
            next unless $balloon->Exists;
            $balloon->_motion_for ( $ewin, $over, $x, $y );
        }
        return;
    }
    return $self unless defined $ewin;
    my $over = eval { $ewin->Containing ( $x, $y ) };
    return $self if $self->grabBad ($over);
    $self->_motion_for ( $ewin, $over, $x, $y );
    return $self;
}

sub _motion_for ( $self, $ewin, $over, $x, $y ) {
    if ( defined $self->{_local_motion_client} ) {
        delete $self->{_local_motion_client};
        return $self;
    }
    return $self if $self->grabBad ($over);
    if ( defined($over) ) {
        my $top = eval { $over->toplevel };
        return $self if $top && $top == $self;
    }
    my $client = $over;
    while ( defined($client) ) {
        last if exists $self->{_clients}{$client};
        if ( eval { $client->can ('MasterMenu') } ) {
            my $master = eval { $client->MasterMenu };
            if ( $master && exists $self->{_clients}{$master} ) {
                $self->{_clients}{$client} = $self->{_clients}{$master};
                last;
            }
        }
        my $next = eval { $client->can ('parent') ? $client->parent : undef };
        $client = $next;
    }
    if ( defined($client) ) {
        my $state = $self->GetOption ( '-state', $client ) // 'both';
        return $self if $state eq 'none';
        my $deactivate = 0;
        if ( $self->{_button_up} ) {
            $deactivate = 1;
            delete $self->{_button_up};
        }
        if ($GLOBAL_BUTTON_UP) {
            $deactivate       = 1;
            $GLOBAL_BUTTON_UP = 0;
        }
        my $command = $self->GetOption ( '-motioncommand', $client );
        if ( defined($command) ) {
            my $result = $self->_call_option ( $client, '-motioncommand', $x, $y );
            $deactivate = 1 if $result;
        }
        if ($deactivate) {
            $self->Deactivate;
        }
        else {
            my $current = $self->_current_client;
            $self->Deactivate if defined($current) && $current != $client;
            my $msg = eval { $client->BalloonInfo ( $self, $x, $y, '-statusmsg', '-balloonmsg' ); };
            if ( defined($msg) && !$@ ) {
                $self->_cancel_after;
                my $initwait = $self->GetOption ( '-initwait', $client ) // $self->{_initwait};
                $self->_set_client ($client);
                my $id = Tk86::after (
                    $initwait,
                    sub {
                        return unless $self->Exists;
                        $self->SwitchToClient ($client);
                        return;
                    }
                );
                $self->_set_after ($id);
            }
        }
    }
    else {
        $self->Deactivate;
    }
    return $self;
}

sub SwitchToClient ( $self, $client ) {
    return $self unless $self->Exists;
    return $self unless ref($client) && eval { $client->Exists };
    my $current = $self->_current_client;
    return $self unless defined($current) && $current == $client;
    return $self if $self->grabBad ($client);
    my $command = $self->GetOption ( '-postcommand', $client );
    if ( defined($command) ) {
        my $position = $self->_call_option ( $client, '-postcommand' );
        return $self unless $position;
        if ( defined($position) && $position =~ /^(\d+),(\d+)\z/ ) {
            $self->{_clients}{$client}{postposition} = [ $1, $2 ];
        }
    }
    my $state = $self->GetOption ( '-state', $client ) // 'both';
    if ( $state =~ /both|balloon/ ) {
        $self->{_skip_postcommand} = 1;
        $self->Popup;
        delete $self->{_skip_postcommand};
    }
    $self->SetStatus if $state =~ /both|status/;
    $self->_set_popped (1);
    $self->_cancel_after;
    my $repeat = $self->repeat ( 200, [ $self, 'Verify', $client ] );
    $self->_set_after ($repeat);
    return $self;
}

sub Verify {
    my ( $self, $client, @coords ) = @_;
    my ( $x, $y ) = @coords ? @coords : $self->_pointer_xy;
    my $over = eval { $self->Containing ( $x, $y ) };
    return unless defined $over;
    my $top = eval { $over->toplevel };
    return if $top && $top == $self;
    my $current    = $self->_current_client;
    my $deactivate = ( !defined($current) || $current != $client )
        || $self->grabBad ($client);

    if ($deactivate) {
        $self->Deactivate;
    }
    elsif ( ref($client) && eval { $client->can ('BalloonInfo') } ) {
        eval { $client->BalloonInfo ( $self, $x, $y, '-statusmsg', '-balloonmsg' ) };
    }
    return $self;
}

sub grabBad ( $self, $client ) {
    return 0 unless ref($client) && eval { $client->Exists };
    my $grab = eval { $self->grabCurrent };
    return 0 unless defined $grab;
    my $grab_path   = ref($grab) ? $grab->PathName : $grab;
    my $grab_widget = ref($grab) ? $grab : eval { $self->MainWindow->_find_widget ($grab_path) };
    return 0 if $grab_path eq $client->PathName;
    return 0 if $grab_path eq $self->PathName;
    return 0 if $grab_path eq $self->MainWindow->PathName;
    return 0 if $grab_widget && eval { $grab_widget->isa ('Tk86::Menu') };
    return 0 if $client->PathName =~ /^\Q$grab_path\E/;
    return 1;
}

sub Popup ($self) {
    return $self->show;
}

sub ButtonDown {
    my ($self) = @_;
    for my $balloon (@BALLOONS) {
        next unless $balloon->Exists;
        $balloon->Deactivate;
    }
    return ref($self) ? $self : undef;
}

sub ButtonUp {
    my ($self) = @_;
    if ( ref($self) && eval { $self->isa ('Tk86::Balloon') } ) {
        $self->{_button_up} = 1;
        return $self;
    }
    $GLOBAL_BUTTON_UP = 1;
    return;
}

sub SetStatus ($self) {
    my $client = $self->_current_client;
    return $self unless defined $client;
    return $self unless exists $self->{_clients}{$client};
    my $statusbar = $self->GetOption ( '-statusbar', $client );
    return $self unless defined($statusbar) && length "$statusbar";
    my $msg = $self->_client_message ( $client, '-statusmsg' );
    $msg = _deref_message ($msg);
    $self->_set_status ( $client, $msg );
    return $self;
}

sub ClearStatus ($self) {
    my $client = $self->_current_client;
    $self->_set_status ( $client, '' );
    return $self;
}

sub Subclient {
    my ( $self, @args ) = @_;
    if (@args) {
        my $value = $args[0];
        my $old   = $self->_current_subclient;
        $self->Deactivate
            if defined($old) && ( !defined($value) || $old ne $value );
        $self->_set_subclient ($value);
    }
    return $self->{_subclient};
}

sub _current_subclient ($self) {
    return $self->{_subclient} if defined $self->{_subclient};
    return $self->{subclient};
}

sub Deactivate ($self) {
    $self->_cancel_after;
    if ( $self->{_popped} || $self->{popped} || $self->{_shown} ) {
        my $client  = $self->_current_client;
        my $command = $self->GetOption ( '-cancelcommand', $client );
        if ( defined($command) ) {
            my $result = $self->_call_option ( $client, '-cancelcommand' );
            return $self unless $result;
        }
        $self->{_shown} = 0;
        $self->withdraw if $self->Exists;
        $self->ClearStatus;
        $self->_set_popped (0);
        $self->{menu_index} = 'none';
        $self->{canvas_tag} = '';
    }
    $self->_set_client    (undef);
    $self->_set_subclient (undef);
    delete @{$self}{qw(_location location)};
    return $self;
}

sub message ( $self, $text = undef ) {
    $self->Subwidget ('message')->configure ( -text => $text ) if defined($text);
    return $self->Subwidget ('message')->cget ('-text');
}

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    return unless $self->_custom_option_registered ($option);
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = $self->_custom_option_meta ($option);
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %custom = map { $_ => 1 } $self->_custom_option_names;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $custom{ $row->[0] } )
        {
            next if $placed{ $row->[0] }++;
            push @out, $self->_custom_option_row ( $row->[0] );
        }
        else {
            push @out, $row;
        }
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        return [
            $args[0], $args[0], ucfirst( substr( $args[0], 1 ) ),
            undef,    $self->cget ( $args[0] )
            ]
            if exists $self->{_options}{ $args[0] };
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %balloon;
    for my $name ( keys %args ) {
        $balloon{$name} = delete $args{$name}
            if exists $self->{_options}{$name};
    }
    $self->{_options}{$_} = $balloon{$_} for keys %balloon;
    $self->_apply_custom_options    if %balloon;
    $self->SUPER::configure (%args) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -installcolormap -initwait -state -statusbar -statusmsg -balloonmsg
        -balloonposition -postcommand -cancelcommand -motioncommand
        -background -foreground -font -borderwidth -numscreens )
);

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return $self;
    };
}

# Tk86 option cget wrapper
{
    my $tk86_original_cget = \&cget;
    no warnings 'redefine';
    *cget = sub {
        my ( $self, $option ) = @_;
        if ( $self->_custom_option_registered ($option) ) {
            my $value = eval { $self->$tk86_original_cget ($option) };
            return $value unless $@;
            return $self->{_exposed_options}{$option};
        }
        return $self->$tk86_original_cget ($option);
    };
}

1;
