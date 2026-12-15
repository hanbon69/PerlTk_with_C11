package Tk86::Balloon;
use v5.44;
use Carp ();
use parent 'Tk86::Toplevel';
use Tk86        ();
use Tk86::Label ();

my @BALLOONS;

sub new ( $class, $parent, %args ) {
    my $initwait = delete $args{-initwait} // 350;
    my $self     = $class->SUPER::new ( $parent, -background => 'black', %args );
    $self->overrideredirect (1);
    $self->withdraw;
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
    $self->{_initwait} = $initwait;
    $self->{_clients}  = {};
    $self->{_client}   = undef;
    $self->{_after}    = undef;
    $self->{_options}  = {
        -state           => 'both',
        -statusmsg       => '',
        -balloonmsg      => '',
        -balloonposition => 'widget',
        -postcommand     => undef,
        -cancelcommand   => undef,
        -motioncommand   => undef,
        -installcolormap => 0,
        -numscreens      => 1,
    };
    push @BALLOONS, $self;
    return $self;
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
        $callback-> ( $self, $client, @args );
    }
    elsif ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        $target->$method ( @extra, $self, $client, @args );
    }
    elsif ( ref($callback) && $callback->can ('Call') ) {
        $callback->Call ( $self, $client, @args );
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
    my $path = ref($statusbar) ? $statusbar->PathName : "$statusbar";
    eval { Tk86::invoke ( $path, 'configure', '-text', $message ); 1 };
    return;
}

sub detach ( $self, $client ) {
    $client = $self->_get_client ($client);
    delete $self->{_clients}{$client};
    $self->hide if $self->{_client} && $self->{_client} == $client;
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

sub show ($self) {
    my $client = $self->{_client} or return;
    my $state  = $self->GetOption ( '-state', $client ) // 'both';
    return unless $self->_state_includes ( $state, 'balloon' );
    my $msg = $self->GetOption ( '-balloonmsg', $client );
    return unless defined($msg) && length($msg);
    my $callback = $self->GetOption ( '-postcommand', $client );
    $callback-> ( $self, $client ) if ref($callback) eq 'CODE';
    $self->Subwidget ('message')->configure ( -text => $msg );
    $self->updateIdletasks;
    my $width  = $self->ReqWidth;
    my $height = $self->ReqHeight;
    my ( $x, $y ) = $self->_balloon_origin ( $client, $width, $height );
    $self->geometry ( '+' . $x . '+' . $y );
    $self->deiconify;
    $self->lift;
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
    $self->withdraw if $self->Exists;
    return;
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
    $self->_set_status ( $client, $self->GetOption ( '-statusmsg', $client ) );
    return;
}

sub ClearStatus ($self) {
    my $client = $self->{_client} or return;
    $self->_set_status ( $client, '' );
    return;
}

sub Subclient ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->Deactivate
            if defined( $self->{_subclient} )
            && ( !defined($value) || $self->{_subclient} ne $value );
        $self->{_subclient} = $value;
    }
    return $self->{_subclient};
}

sub Deactivate ($self) {
    $self->hide;
    $self->{_client} = undef;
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
                return $row;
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
