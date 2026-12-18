package Tk86::Balloon;
use v5.44;
use Carp ();
use parent 'Tk86::Toplevel';
use Tk86        ();
use Tk86::Label ();
use Tk86::Photo ();

my @BALLOONS;

my %ARROWS = (
    TL => 'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAINjA0HAEdwLCwMKIQfBQA7',
    TR =>
        'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAIRBGMDwAEQkgAIAAoCABEEuwAAOw==',
    BR => 'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAIPDOHHhYVRAIgIAEISQLELADs=',
    BL => 'R0lGODlhBgAGAJEAANnZ2QAAAP///////yH5BAEAAAAALAAAAAAGAAYAAAIPhB1xAUFALCIMKAaAWQAVADs=',
    NO => 'R0lGODlhAQABAJEAANnZ2f///////////yH5BAEAAAAALAAAAAABAAEAAAICRAEAOw==',
);

sub new ( $class, $parent, %args ) {
    my %defaults = (
        -state           => 'both',
        -statusmsg       => '',
        -balloonmsg      => '',
        -balloonposition => 'widget',
        -postcommand     => undef,
        -cancelcommand   => undef,
        -motioncommand   => undef,
        -installcolormap => 0,
        -initwait        => 350,
        -numscreens      => 1,
        -background      => '#C0C080',
        -foreground      => undef,
        -font            => undef,
        -borderwidth     => 1,
    );
    my %custom;
    for my $name ( keys %defaults ) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    my $initwait = delete $custom{-initwait} // $defaults{-initwait};
    my $self     = $class->SUPER::new ( $parent, -background => 'black', %args );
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
    $label->pack     ( -expand => 1, -fill => 'both' );
    $self->Advertise ( message => $label );
    $self->Advertise ( pointer => $pointer );
    $self->{pointer}             = $pointer;
    $self->{_initwait}           = $initwait;
    $self->{_clients}            = {};
    $self->{_client}             = undef;
    $self->{_after}              = undef;
    $self->{_options}            = { %defaults, %custom };
    $self->{_options}{-initwait} = $initwait;
    $self->_apply_custom_options;
    push @BALLOONS, $self;
    $self->OnDestroy ( sub { $self->_destroyed; return } );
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
    return;
}

sub _destroyed ($self) {
    @BALLOONS = grep { $_ != $self } @BALLOONS;
    if ( my $after = delete $self->{_after} ) {
        eval { Tk86::afterCancel ($after) };
    }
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

sub attach ( $self, $client, %args ) {
    $client = $self->_get_client ($client);
    my $msg = delete $args{-msg};
    $args{-balloonmsg} //= $msg;
    $args{-statusmsg}  //= $msg;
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
                return unless $self->{_client} && $self->{_client} == $client;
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
    $self->{_client} = $client;
    my $state = $self->GetOption ( '-state', $client ) // 'both';
    $self->_set_status ( $client, $self->GetOption ( '-statusmsg', $client ) )
        if $self->_state_includes ( $state, 'status' );
    $self->_schedule if $self->_state_includes ( $state, 'balloon' );
    return;
}

sub _leave ( $self, $client ) {
    my $state = $self->GetOption ( '-state', $client ) // 'both';
    $self->_set_status ( $client, '' )
        if $self->_state_includes ( $state, 'status' );
    $self->hide;
    return;
}

sub _set_status ( $self, $client, $message ) {
    my $statusbar = $self->GetOption ( '-statusbar', $client );
    return unless defined $statusbar && length "$statusbar";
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
    return unless $self->Exists;
    $client = $self->_get_client ($client);
    delete $self->{_clients}{$client};
    $self->Deactivate if $self->{_client} && $self->{_client} == $client;
    return;
}

sub GetOption ( $self, $option, $client = undef ) {
    $client //= $self->{_client};
    if ( $client && $self->{_clients}{$client} ) {
        my $value = $self->{_clients}{$client}{$option};
        return $value if defined($value);
    }
    return $self->cget ($option);
}

sub _schedule ($self) {
    return unless $self->{_client};
    my $state = $self->GetOption ( '-state', $self->{_client} ) // 'both';
    return unless $self->_state_includes ( $state, 'balloon' );
    $self->hide;
    $self->{_after} = Tk86::after (
        $self->{_initwait},
        sub {
            delete $self->{_after};
            $self->show;
            return;
        }
    );
    return;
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
    if ( defined($postposition) && ref($postposition) eq 'ARRAY' ) {
        return @{$postposition};
    }
    my ( $x, $y );
    if ( $position eq 'mouse' || $position eq 'cursor' ) {
        my ( $pointer_x, $pointer_y ) = $self->_pointer_xy;
        $x = $pointer_x + 10;
        $y = $pointer_y + 12;
        $x = $pointer_x - $width - 10  if $x + $width > $screen_width;
        $y = $pointer_y - $height - 12 if $y + $height > $screen_height;
    }
    else {
        $x = $client->rootx;
        $y = $client->rooty + $client->ReqHeight + 2;
        $y = $client->rooty - $height - 2 if $y + $height > $screen_height;
        $x = $screen_width - $width       if $x + $width > $screen_width;
    }
    $x = 0                        if $x < 0;
    $y = 0                        if $y < 0;
    $x = $screen_width - $width   if $x + $width > $screen_width;
    $y = $screen_height - $height if $y + $height > $screen_height;
    return ( $x, $y );
}

sub _place_pointer ( $self, $client, $bx, $by, $width, $height ) {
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
    $self->{_location} = $location;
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
    my $client = $self->{_client} or return;
    my $state  = $self->GetOption ( '-state', $client ) // 'both';
    return unless $self->_state_includes ( $state, 'balloon' );
    my $msg = $self->_client_message ( $client, '-balloonmsg' );
    return unless defined($msg) && length($msg);
    if ( !$self->{_skip_postcommand} ) {
        my $callback = $self->GetOption ( '-postcommand', $client );
        if ( defined($callback) ) {
            my $position = $self->_call_option ( $client, '-postcommand' );
            return unless $position;
            if ( defined($position) && $position =~ /^(\d+),(\d+)\z/ ) {
                $self->{_clients}{$client}{postposition} = [ $1, $2 ];
            }
        }
    }
    $self->Subwidget ('message')->configure ( -text => $msg );
    $self->updateIdletasks;
    my $width  = $self->ReqWidth;
    my $height = $self->ReqHeight;
    my ( $x, $y ) = $self->_balloon_origin ( $client, $width, $height );
    $self->geometry ( '+' . $x . '+' . $y );
    if ( $self->GetOption ( '-installcolormap', $client ) ) {
        eval { $self->colormapwindows ( $self->winfo ('toplevel') ) };
    }
    $self->deiconify;
    $self->lift;
    $self->_place_pointer ( $client, $x, $y, $width, $height );
    $self->{_shown} = 1;
    return;
}

sub hide ($self) {
    if ( my $after = delete $self->{_after} ) {
        Tk86::afterCancel ($after);
    }
    if ( $self->{_shown} ) {
        my $client = $self->{_client};
        $self->{_shown} = 0;
        $self->_call_option ( $client, '-cancelcommand' ) if $client;
    }
    $self->{_popped} = 0;
    $self->withdraw if $self->Exists;
    return;
}

sub Motion {
    my ( $self, $ewin, $x, $y ) = @_;
    return $self unless defined $ewin;
    my $over = eval { $ewin->Containing ( $x, $y ) };
    return $self if $self->grabBad ($over);
    my $client = $over;
    while ($client) {
        last if exists $self->{_clients}{$client};
        if ( eval { $client->can ('MasterMenu') } ) {
            my $master = eval { $client->MasterMenu };
            if ( $master && exists $self->{_clients}{$master} ) {
                $self->{_clients}{$client} = $self->{_clients}{$master};
                last;
            }
        }
        last unless eval { $client->can ('parent') };
        my $next = eval { $client->parent };
        last if !$next || $next == $client;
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
        my $command = $self->GetOption ( '-motioncommand', $client );
        if ( defined($command) ) {
            my $result = $self->_call_option ( $client, '-motioncommand', $x, $y );
            $deactivate = 1 if $result;
        }
        if ($deactivate) {
            $self->Deactivate;
        }
        else {
            $self->Deactivate
                if defined( $self->{_client} ) && $self->{_client} != $client;
            my $msg = eval { $client->BalloonInfo ( $self, $x, $y, '-statusmsg', '-balloonmsg' ); };
            if ( defined($msg) ) {
                if ( my $after = delete $self->{_after} ) {
                    Tk86::afterCancel ($after);
                }
                my $initwait = $self->GetOption ( '-initwait', $client ) // $self->{_initwait};
                $self->{_client} = $client;
                $self->{_after}  = Tk86::after (
                    $initwait,
                    sub {
                        delete $self->{_after};
                        $self->SwitchToClient ($client) if $self->Exists;
                        return;
                    }
                );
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
    return $self unless ref($client)                && eval { $client->Exists };
    return $self unless defined( $self->{_client} ) && $self->{_client} == $client;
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
    $self->{_popped} = 1;
    if ( my $after = delete $self->{_after} ) {
        Tk86::afterCancel ($after);
    }
    $self->{_after} = Tk86::after (
        200,
        sub {
            delete $self->{_after};
            $self->Verify ($client) if $self->Exists;
            return;
        }
    );
    return $self;
}

sub Verify {
    my ( $self, $client, @coords ) = @_;
    my ( $x, $y ) = @coords ? @coords : $self->_pointer_xy;
    my $over = eval { $self->Containing ( $x, $y ) };
    return $self unless defined($over);
    my $top = eval { $over->toplevel };
    return $self if $top && $top == $self;
    my $deactivate = ( defined( $self->{_client} ) && $self->{_client} != $client )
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
    return 0 unless defined($grab) && length($grab);
    return 0 if $grab eq $client->PathName;
    return 0 if $grab eq $self->PathName;
    return 0 if $grab eq $self->MainWindow->PathName;
    my $grab_widget = eval { $self->MainWindow->_find_widget ($grab) };
    return 0 if $grab_widget && eval { $grab_widget->isa ('Tk86::Menu') };
    return 0 if $client->PathName =~ /^\Q$grab\E/;
    return 1;
}

sub Popup ($self) {
    return $self->show;
}

sub ButtonDown ($self) {
    for my $balloon (@BALLOONS) {
        next unless $balloon->Exists;
        $balloon->hide;
    }
    return $self;
}

sub ButtonUp ($self) {
    $self->{_button_up} = 1;
    return $self;
}

sub SetStatus ($self) {
    my $client = $self->{_client} or return;
    $self->_set_status ( $client, $self->_client_message ( $client, '-statusmsg' ) );
    return;
}

sub ClearStatus ($self) {
    my $client = $self->{_client} or return;
    $self->_set_status ( $client, '' );
    return;
}

sub Subclient ( $self, @args ) {
    if (@args) {
        my $value = $args[0];
        $self->Deactivate
            if defined( $self->{_subclient} )
            && ( !defined($value) || $self->{_subclient} ne $value );
        $self->{_subclient} = $value;
    }
    return $self->{_subclient};
}

sub Deactivate ($self) {
    $self->hide;
    $self->{_client}    = undef;
    $self->{_subclient} = undef;
    delete $self->{_location};
    return;
}

sub message ( $self, $text = undef ) {
    $self->Subwidget ('message')->configure ( -text => $text ) if defined($text);
    return $self->Subwidget ('message')->cget ('-text');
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
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -installcolormap -initwait -state -statusbar -statusmsg -balloonmsg -balloonposition -postcommand -cancelcommand -motioncommand -background -foreground -font -borderwidth -numscreens )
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
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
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
