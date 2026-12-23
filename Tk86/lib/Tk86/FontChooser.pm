package Tk86::FontChooser;
use v5.44;
use utf8;
use Carp         ();
use Scalar::Util qw(blessed);
use Tk86         ();

sub new ( $class, @args ) {
    my $parent;
    if ( @args && blessed ( $args[0] ) && $args[0]->isa ('Tk86::Widget') ) {
        $parent = shift @args;
    }
    Carp::croak ('Tk86 font chooser options must be key/value pairs') if @args % 2;
    my %args = @args;
    $args{-parent} = $parent if defined($parent) && !exists $args{-parent};
    my $self = bless {
        _destroyed     => 0,
        _command_token => undef,
        _command_def   => undef,
    }, $class;
    my $ok = eval {
        $self->configure (%args) if %args;
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_command_token;
        die $error;
    }
    return $self;
}

sub _require_alive ($self) {
    Carp::croak ("cannot operate on a destroyed font chooser") if $self->{_destroyed};
    return;
}

sub _delete_command_token ($self) {
    my $token = delete $self->{_command_token};
    delete $self->{_command_def};
    Tk86::callbackDelete ($token) if defined $token;
    return;
}

sub _prune_owned_command ($self) {
    my $token = $self->{_command_token};
    return unless defined $token;
    my $current = eval { Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-command' ) };
    if ( !defined($current) || $current ne $token ) {
        $self->_delete_command_token;
    }
    return;
}

sub _convert_option_value ( $self, $option, $value ) {
    if ( $option eq '-command' ) {
        if (   defined($value)
            && defined( $self->{_command_token} )
            && $value eq $self->{_command_token} )
        {
            require Tk86::Callback;
            return Tk86::Callback->new ( $self->{_command_def} );
        }
    }
    return $value;
}

sub _raw_options ($self) {
    my @items = Tk86::splitList ( Tk86::invoke ( 'tk', 'fontchooser', 'configure' ) );
    my %options;
    for ( my $index = 0 ; $index + 1 < @items ; $index += 2 ) {
        $options{ $items[$index] } = $items[ $index + 1 ];
    }
    return %options;
}

sub _native_preserves_unspecified_options ($self) {
    my $body = eval { Tk86::eval ('info body ::tk::fontchooser::Configure') };
    return 0 unless defined $body;
    return $body =~ /DONTSETDEFAULTS/ ? 1 : 0;
}

sub _restore_raw_options ( $self, $before ) {
    my @restore;
    if ( !$self->_native_preserves_unspecified_options ) {
        for my $option (qw(-parent -title -font -command)) {
            push @restore, $option, $before->{$option} // '';
        }
    }
    else {
        my %current = $self->_raw_options;
        for my $option (qw(-parent -title -font -command)) {
            my $want = $before->{$option} // '';
            my $have = $current{$option}  // '';
            next if $want eq $have;
            push @restore, $option, $want;
        }
    }
    eval { Tk86::invoke ( 'tk', 'fontchooser', 'configure', @restore ) } if @restore;
    return;
}

sub _invoke_callable ( $callback, @args ) {
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> (@args);
    }
    if ( blessed ($callback) && $callback->can ('Call') ) {
        return $callback->Call (@args);
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my @parts = @{$callback};
        return unless @parts;
        my $first = $parts[0];
        if ( ref($first) eq 'CODE' ) {
            my $code = shift @parts;
            return $code-> ( @parts, @args );
        }
        if ( blessed ($first) ) {
            if ( @parts >= 2 && !ref( $parts[1] ) && length( $parts[1] // '' ) ) {
                my ( $target, $method, @rest ) = @parts;
                return $target->$method ( @rest, @args );
            }
            if ( $first->can ('Call') ) {
                return $first->Call ( @parts[ 1 .. $#parts ], @args );
            }
        }
        if ( !ref($first) && @parts >= 2 && blessed ( $parts[1] ) ) {
            my ( $method, $target, @rest ) = @parts;
            return $target->$method ( @rest, @args );
        }
    }
    return;
}

sub _prepare_command ( $self, $value ) {
    if ( !defined($value) || ( !ref($value) && $value eq '' ) ) {
        return { tcl => '', token => undef, def => undef };
    }
    if (   ref($value) eq 'CODE'
        || ref($value) eq 'ARRAY'
        || ( blessed ($value) && $value->can ('Call') ) )
    {
        my $token = Tk86::callback (
            sub {
                my ( $command, @args ) = @_;
                return _invoke_callable ( $value, @args );
            }
        );
        return { tcl => $token, token => $token, def => $value };
    }
    return { tcl => Tk86::Widget::_tcl_value ($value), token => undef, def => undef };
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    $self->_prune_owned_command;
    if ( !@args ) {
        my @items = Tk86::splitList ( Tk86::invoke ( 'tk', 'fontchooser', 'configure' ) );
        for ( my $index = 0 ; $index + 1 < @items ; $index += 2 ) {
            if ( $items[$index] eq '-command' ) {
                $items[ $index + 1 ] =
                    $self->_convert_option_value ( '-command', $items[ $index + 1 ] );
            }
        }
        return wantarray ? @items : \@items;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        my $value  = Tk86::invoke ( 'tk', 'fontchooser', 'configure', $option );
        return $self->_convert_option_value ( $option, $value );
    }
    Carp::croak ('Tk86 font chooser configure requires option/value pairs') if @args % 2;
    my %before = $self->_raw_options;
    my %specified;
    my @tcl_args;
    my ( $has_command, $new_token, $new_def ) = ( 0, undef, undef );
    my $ok = eval {
        while (@args) {
            my ( $option, $value ) = splice @args, 0, 2;
            $specified{$option} = 1;
            if ( $option eq '-command' ) {
                if ( defined $new_token ) {
                    Tk86::callbackDelete ($new_token);
                    $new_token = undef;
                }
                my $prepared = $self->_prepare_command ($value);
                $has_command = 1;
                $new_token   = $prepared->{token};
                $new_def     = $prepared->{def};
                push @tcl_args, $option, $prepared->{tcl};
            }
            else {
                push @tcl_args, $option, Tk86::Widget::_tcl_value ($value);
            }
        }
        if ( !$self->_native_preserves_unspecified_options ) {
            for my $option (qw(-parent -title -font -command)) {
                next if $specified{$option};
                push @tcl_args, $option, $before{$option} // '';
            }
        }
        Tk86::invoke ( 'tk', 'fontchooser', 'configure', @tcl_args );
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_restore_raw_options ( \%before );
        Tk86::callbackDelete ($new_token) if defined $new_token;
        Carp::croak          ($error);
    }
    if ($has_command) {
        $self->_delete_command_token;
        $self->{_command_token} = $new_token;
        $self->{_command_def}   = $new_def;
    }
    return $self;
}

sub cget ( $self, $option ) {
    return $self->configure ($option);
}

sub show ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', 'fontchooser', 'show' );
}

sub hide ($self) {
    $self->_require_alive;
    eval { Tk86::invoke ( 'tk', 'fontchooser', 'hide' ) };
    return;
}

sub destroy ($self) {
    return if $self->{_destroyed};
    eval { $self->hide };
    my $token = $self->{_command_token};
    if ( defined($token) ) {
        my $current = eval { Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-command' ) };
        if ( defined($current) && $current eq $token ) {
            eval { Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-command', '' ) };
        }
    }
    $self->_delete_command_token;
    $self->{_destroyed} = 1;
    return;
}

sub DESTROY ($self) { return }

1;
