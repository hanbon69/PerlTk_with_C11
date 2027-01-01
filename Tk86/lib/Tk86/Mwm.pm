package Tk86::Mwm;
use v5.44;
use utf8;
use Carp         ();
use Scalar::Util qw(blessed);
use Tk86         ();

my $DECOR_ALL      = 1;
my $DECOR_BORDER   = 2;
my $DECOR_RESIZEH  = 4;
my $DECOR_TITLE    = 8;
my $DECOR_MENU     = 16;
my $DECOR_MINIMIZE = 32;
my $DECOR_MAXIMIZE = 64;
my $DECOR_EVERYTHING =
    $DECOR_BORDER | $DECOR_RESIZEH | $DECOR_TITLE | $DECOR_MENU | $DECOR_MINIMIZE | $DECOR_MAXIMIZE;

my $HINTS_DECORATIONS = 2;

my @DECOR_OPTIONS = qw(
    -border -resizeh -title -menu -minimize -maximize
);

my %DECOR_NAME = (
    '-all'      => $DECOR_ALL,
    '-border'   => $DECOR_BORDER,
    '-resizeh'  => $DECOR_RESIZEH,
    '-title'    => $DECOR_TITLE,
    '-menu'     => $DECOR_MENU,
    '-minimize' => $DECOR_MINIMIZE,
    '-maximize' => $DECOR_MAXIMIZE,
);

my @DECOR_LOOKUP = qw(-all -border -resizeh -title -menu -minimize -maximize);

sub _require_toplevel ($widget) {
    $widget->_require_alive;
    my $path = $widget->PathName;
    my $top  = Tk86::invoke ( 'winfo', 'toplevel', $path );
    Carp::croak ("$path is not a toplevel window.") if !defined($top) || $top ne $path;
    return $widget;
}

sub _decor_flag ($name) {
    $name = '' unless defined $name;
    for my $candidate (@DECOR_LOOKUP) {
        return $DECOR_NAME{$candidate}
            if index( $candidate, $name ) == 0;
    }
    Carp::croak (qq{unknown decoration "$name"});
}

sub _boolean ($value) {
    return 1
        if defined($value)
        && !ref($value)
        && $value =~ /\A(?:1|true|t|yes|y|on)\z/i;
    return 0
        if defined($value)
        && !ref($value)
        && $value =~ /\A(?:0|false|f|no|n|off)\z/i;
    my $shown = defined($value) ? $value : '';
    Carp::croak (qq{expected boolean value but got "$shown"});
}

sub _read_decorations ($widget) {
    my @prop = eval { $widget->property ( 'get', '_MOTIF_WM_HINTS' ) };
    if ( !$@ && @prop >= 5 && defined( $prop[0] ) && $prop[0] eq '_MOTIF_WM_HINTS' ) {
        return 0 + ( $prop[3] // $DECOR_EVERYTHING );
    }
    return $DECOR_EVERYTHING;
}

sub _write_decorations ( $widget, $decorations ) {
    my $functions = 0;
    my $input     = 0;
    my @prop      = eval { $widget->property ( 'get', '_MOTIF_WM_HINTS' ) };
    if ( !$@ && @prop >= 5 && defined( $prop[0] ) && $prop[0] eq '_MOTIF_WM_HINTS' ) {
        $functions = 0 + ( $prop[2] // 0 );
        $input     = 0 + ( $prop[4] // 0 );
    }
    $widget->property ( 'set', '_MOTIF_WM_HINTS', '_MOTIF_WM_HINTS', 32,
        [ $HINTS_DECORATIONS, $functions, 0 + $decorations, $input ],
    );
    return;
}

sub decorations ( $widget, @args ) {
    _require_toplevel ($widget);
    if ( !@args ) {
        my $decorations = _read_decorations ($widget);
        my @result;
        for my $option (@DECOR_OPTIONS) {
            my $flag = $DECOR_NAME{$option};
            push @result, "$option " . ( ( $decorations & $flag ) ? 1 : 0 );
        }
        return Tk86::list_result ( \@result );
    }
    if ( @args == 1 ) {
        my $flag = _decor_flag ( $args[0] );
        return ( _read_decorations ($widget) & $flag ) ? 1 : 0;
    }
    Carp::croak ( 'value missing for option "' . $args[-1] . '"' ) if @args % 2;
    my $decorations = _read_decorations ($widget);
    for ( my $index = 0 ; $index < @args ; $index += 2 ) {
        my $flag  = _decor_flag ( $args[$index] );
        my $value = _boolean ( $args[ $index + 1 ] );
        if ($value) {
            $decorations |= $flag;
            $decorations |= $DECOR_EVERYTHING if $flag == $DECOR_ALL;
        }
        else {
            $decorations &= ~$flag;
            $decorations &= ~$DECOR_EVERYTHING if $flag == $DECOR_ALL;
        }
    }
    _write_decorations ( $widget, $decorations );
    return;
}

sub ismwmrunning ($widget) {
    _require_toplevel ($widget);
    my @prop = eval { $widget->propertyRoot ( 'get', '_MOTIF_WM_INFO' ) };
    return 0 if $@ || @prop < 3;
    return 0 unless defined( $prop[0] ) && $prop[0] eq '_MOTIF_WM_INFO';
    my $wm_window = 0 + ( $prop[2] // 0 );
    return $wm_window ? 1 : 0;
}

sub _protocol_entries ($widget) {
    $widget->{_mwm_protocols} //= [];
    return $widget->{_mwm_protocols};
}

sub _find_protocol ( $widget, $name ) {
    for my $entry ( @{ _protocol_entries ($widget) } ) {
        return $entry if $entry->{name} eq $name;
    }
    return;
}

sub _sync_protocol_properties ($widget) {
    my $entries = _protocol_entries ($widget);
    my @active  = map { $_->{name} } grep { $_->{active} } @{$entries};
    $widget->property ( 'set', '_MOTIF_WM_MESSAGES', 'ATOM', 32, \@active );
    my $menu = '';
    for my $entry ( @{$entries} ) {
        my $atom = eval { 0 + $widget->atom ( $entry->{name} ) };
        $atom = 0 unless defined($atom);
        $menu .= ( $entry->{message} // '' ) . " f.send_msg $atom\n";
    }
    $widget->property ( 'set', '_MOTIF_WM_MENU', '_MOTIF_WM_MENU', 8, $menu );
    return;
}

sub protocol ( $widget, @args ) {
    _require_toplevel ($widget);
    if ( !@args ) {
        my @names = map { $_->{name} } @{ _protocol_entries ($widget) };
        return Tk86::list_result ( \@names );
    }
    my $option = $args[0];
    if ( defined($option) && $option eq 'add' && @args == 3 ) {
        my ( undef, $name, $message ) = @args;
        my $entry = _find_protocol ( $widget, $name );
        if ($entry) {
            $entry->{message} = $message;
            $entry->{active}  = 1;
        }
        else {
            push @{ _protocol_entries ($widget) },
                { name => $name, message => $message, active => 1 };
        }
        _sync_protocol_properties ($widget);
        return;
    }
    if (   defined($option)
        && @args == 2
        && $option =~ /\A(?:activate|deactivate|delete)\z/ )
    {
        my ( undef, $name ) = @args;
        my $entries = _protocol_entries ($widget);
        my $entry   = _find_protocol ( $widget, $name );
        if ( defined($entry) ) {
            if ( $option eq 'activate' ) {
                $entry->{active} = 1;
            }
            elsif ( $option eq 'deactivate' ) {
                $entry->{active} = 0;
            }
            else {
                @{$entries} = grep { $_ != $entry } @{$entries};
            }
            _sync_protocol_properties ($widget);
        }
        return;
    }
    my $shown = defined($option) ? $option : '';
    Carp::croak (qq{unknown option "$shown" should be add, activate, deactivate or delete});
}

sub transientfor ( $widget, @args ) {
    _require_toplevel ($widget);
    return                       if !@args;
    Carp::croak ('wrong # args') if @args != 1;
    my $master = $args[0];
    my $target;
    if ( blessed ($master) && eval { $master->isa ('Tk86::Widget') } ) {
        $target = $master;
    }
    else {
        my $name = defined($master) ? "$master" : '';
        $target = $widget->MainWindow->_find_widget ($name);
        if ( !$target && length($name) && $name =~ /\A0x[0-9a-fA-F]+\z/ ) {
            $target = $widget->MainWindow->_find_widget ( hex $name );
        }
    }
    Carp::croak ( qq{bad window path name "} . ( defined($master) ? $master : '' ) . '"' )
        unless $target;
    my $id = $target->winfo ('id');
    $id = hex($id) if defined($id) && $id =~ /\A0x[0-9a-fA-F]+\z/;
    $widget->property ( 'set', 'WM_TRANSIENT_FOR', 'WINDOW', 32, [ 0 + ( $id // 0 ) ] );
    return;
}

sub mwm ( $widget, $subcommand, @args ) {
    _require_toplevel ($widget);
    my $name = defined($subcommand) ? $subcommand : '';
    if ( length($name) && index( 'decorations', $name ) == 0 ) {
        return decorations ( $widget, @args );
    }
    if ( length($name) && index( 'ismwmrunning', $name ) == 0 ) {
        return ismwmrunning ($widget);
    }
    if ( length($name) && index( 'protocol', $name ) == 0 ) {
        return protocol ( $widget, @args );
    }
    if ( length($name) && index( 'transientfor', $name ) == 0 ) {
        return transientfor ( $widget, @args );
    }
    Carp::croak (
        qq{unknown or ambiguous option "$name": must be decorations, ismwmrunning, protocol, or transientfor}
    );
}

{
    no warnings qw(redefine once);
    *Tk86::Widget::mwm            = \&mwm;
    *Tk86::Widget::mwmDecorations = sub {
        my $self = shift;
        return $self->mwm ( 'decorations', @_ );
    };
    *Tk86::Widget::mwmIsmwmrunning = sub {
        my $self = shift;
        return $self->mwm ('ismwmrunning');
    };
    *Tk86::Widget::mwmProtocol = sub {
        my $self = shift;
        return $self->mwm ( 'protocol', @_ );
    };
    *Tk86::Widget::mwmTransientfor = sub {
        my $self = shift;
        return $self->mwm ( 'transientfor', @_ );
    };
}

1;
