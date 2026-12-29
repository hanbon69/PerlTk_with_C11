package Tk86::IO;
use v5.44;
use utf8;
use Carp;
use Errno        qw(EAGAIN EWOULDBLOCK EINTR);
use Scalar::Util qw(refaddr weaken);
use parent 'IO::Handle';
use Tk86 ();

use constant { TCL_READABLE => 2 };

my %IO_OBJECTS;

sub new ( $class, %args ) {
    my $fh = $class->SUPER::new;
    %{*$fh} = ();
    ${*$fh} = '';
    @{*$fh} = ();
    $fh->configure (%args);
    $IO_OBJECTS{ refaddr ($fh) } = $fh;
    weaken ( $IO_OBJECTS{ refaddr ($fh) } );
    return $fh;
}

sub ResetAll ($class) {
    my @objects = grep { defined($_) } values %IO_OBJECTS;
    for my $fh (@objects) {
        my $channel     = delete ${*$fh}{-channel};
        my $commandName = delete ${*$fh}{-channelcommand};
        delete ${*$fh}{_readable};
        if ( defined($channel) ) {
            eval { Tk86::invoke ( 'fileevent', $channel, 'readable', '' ) };
            eval { Tk86::invoke ( 'close', $channel ) };
        }
        Tk86::callbackDelete ($commandName) if defined($commandName);
    }
    return;
}

sub _forget ($fh) {
    delete $IO_OBJECTS{ refaddr ($fh) };
    return;
}

sub pending ($fh) {
    return ${*$fh};
}

sub cget ( $fh, $key ) {
    return ${*$fh}{$key};
}

sub _check_callback ( $fh, $key ) {
    my $callback = ${*$fh}{$key};
    return unless defined($callback);
    return if ref($callback) eq 'CODE' || ref($callback) eq 'ARRAY';
    return if ref($callback) && $callback->can ('Call');
    croak ("invalid Tk86 IO callback: $key");
}

sub configure ( $fh, %args ) {
    for my $key ( keys %args ) {
        ${*$fh}{$key} = $args{$key};
        $fh->_check_callback ($key) if $key =~ /command\z/;
    }
    return '';
}

sub _invoke_callback ( $fh, $key, @args ) {
    my $callback = ${*$fh}{$key};
    return unless defined $callback;
    return $callback-> (@args) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @args );
    }
    return $callback->Call (@args) if $callback->can ('Call');
    croak ("invalid Tk86 IO callback: $key");
}

sub _cleanup_failed_read ( $fh, $error ) {
    my $channel     = delete ${*$fh}{-channel};
    my $commandName = delete ${*$fh}{-channelcommand};
    my $pid         = delete ${*$fh}{-pid};
    delete ${*$fh}{_readable};
    ${*$fh} = '';
    Tk86::callbackDelete ($commandName) if defined($commandName);
    if ( defined($channel) ) {
        eval { Tk86::invoke ( 'fileevent', $channel, 'readable', '' ) };
        eval { Tk86::invoke ( 'close', $channel ) };
    }
    if ( defined($pid) ) {
        CORE::kill( 'TERM', $pid );
        my $waited = CORE::waitpid( $pid, 0 );
        ${*$fh}{-status} = $? if $waited == $pid;
    }
    if ( defined fileno($fh) ) {
        eval { CORE::close($fh) };
    }
    $fh->_forget;
    return;
}

sub _dispatch_lines ($fh) {
    my $ok = eval {
        while ( ( my $eol = index( ${*$fh}, "\n" ) ) >= 0 ) {
            my $line = substr( ${*$fh}, 0, $eol + 1 );
            substr( ${*$fh}, 0, $eol + 1 ) = '';
            $fh->_invoke_callback ( '-linecommand', $line );
        }
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $fh->_cleanup_failed_read ($error);
        die $error;
    }
    return;
}

sub _read_error ( $fh, $error ) {
    if ( defined ${*$fh}{-errorcommand} ) {
        $fh->_invoke_callback ( '-errorcommand', $error );
    }
    else {
        warn "Cannot read $fh: $error";
        $fh->close;
    }
    return;
}

sub _read_channel ($fh) {
    my $channel = ${*$fh}{-channel};
    my $char;
    my $ok = eval { $char = Tk86::binaryInvoke ( 'read', $channel, 4096 ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $error =~ s/\s+\z//;
        $fh->_read_error ($error);
        return;
    }
    my $eof;
    my $eofOk = eval { $eof = Tk86::invoke ( 'eof', $channel ); 1 };
    if ( !$eofOk ) {
        my $error = $@;
        $error =~ s/\s+\z//;
        $fh->_read_error ($error);
        return;
    }
    return if $char eq '' && !$eof;
    if ( $char eq '' ) {
        $fh->close;
        return;
    }
    ${*$fh} .= $char;
    $fh->_dispatch_lines;
    return;
}

sub readable ($fh) {
    return unless ${*$fh}{_readable};
    return $fh->_read_channel if defined ${*$fh}{-channel};

    my $count = sysread( $fh, ${*$fh}, 4096, length( ${*$fh} ) );
    if ( !defined($count) ) {
        return if $! == EAGAIN || $! == EWOULDBLOCK || $! == EINTR;
        $fh->_read_error ($!);
        return;
    }

    if ($count) {
        $fh->_dispatch_lines;
        return;
    }

    $fh->close;
    return;
}

sub pid ($fh) {
    return ${*$fh}{-pid};
}

sub command ($fh) {
    my $command = ${*$fh}{-exec};
    return unless defined $command;
    return wantarray ? @{$command} : $command;
}

sub channel ($fh) {
    return ${*$fh}{-channel};
}

sub channelConfigure ( $fh, %args ) {
    my $channel = $fh->channel;
    croak ('Tk86::IO channel is not open') unless defined($channel);
    return Tk86::invoke ( 'chan', 'configure', $channel, %args );
}

sub channelCget ( $fh, $option ) {
    my $channel = $fh->channel;
    croak ('Tk86::IO channel is not open') unless defined($channel);
    return Tk86::invoke ( 'chan', 'configure', $channel, $option );
}

sub exec ( $fh, @command ) {
    croak ('Tk86::IO requires a command') unless @command;
    croak ('Tk86::IO child is still running') if defined( $fh->pid );
    croak ('Tk86::IO requires -linecommand')
        unless defined ${*$fh}{-linecommand};
    $fh->_check_callback ('-linecommand');

    my $pid = open( $fh, '-|' );
    croak ("cannot start Tk86 IO child: $!") unless defined($pid);
    if ($pid) {
        ${*$fh}        = '';
        ${*$fh}{-exec} = [@command];
        ${*$fh}{-pid}  = $pid;
        delete ${*$fh}{-status};
        my ( $channel, $commandName );
        my $ok = eval {
            $channel = Tk86::_channel_from_fd ( fileno($fh), TCL_READABLE );
            Tk86::invoke (
                'chan', 'configure',    $channel, '-blocking', 0, '-buffering',
                'none', '-translation', 'binary'
            );
            $commandName = Tk86::callback ( sub { return $fh->readable } );
            Tk86::invoke ( 'fileevent', $channel, 'readable', $commandName );
            ${*$fh}{-channel}        = $channel;
            ${*$fh}{-channelcommand} = $commandName;
            1;
        };
        if ( !$ok ) {
            my $error = $@;
            Tk86::callbackDelete ($commandName)         if defined($commandName);
            eval { Tk86::invoke ( 'close', $channel ) } if defined($channel);
            CORE::kill( 'TERM', $pid );
            close($fh);
            CORE::waitpid( $pid, 0 );
            delete ${*$fh}{-pid};
            delete ${*$fh}{_readable};
            delete ${*$fh}{-channel};
            delete ${*$fh}{-channelcommand};
            croak ($error);
        }
        ${*$fh}{_readable} = 1;
        return $pid;
    }

    setpgrp;
    exec(@command) || die 'Cannot exec ' . join( ' ', @command ) . ":$!";
}

sub wait ($fh) {
    return ${*$fh}{-status} if defined ${*$fh}{-status};
    croak ('No child') unless defined( $fh->pid );
    my $code;
    my $previous = delete ${*$fh}{-childcommand};
    ${*$fh}{-childcommand} = sub { $code = shift; return };
    my $ok = eval {
        Tk86::doOneEvent (Tk86::ALL_EVENTS) until defined($code);
        1;
    };
    my $error = $@;
    if ( defined($previous) ) {
        ${*$fh}{-childcommand} = $previous;
    }
    else {
        delete ${*$fh}{-childcommand};
    }
    croak ($error)           unless $ok;
    $code = ${*$fh}{-status} unless defined($code);
    $fh->_invoke_callback ( '-childcommand', $code, $fh ) if defined $previous;
    return $code;
}

sub kill ( $fh, $signal ) {
    my $pid = $fh->pid;
    croak ('No child') unless defined $pid;
    my $count = CORE::kill( $signal, $pid )
        || croak "Cannot kill($signal,$pid):$!";
    return $count;
}

sub killpg ( $fh, $signal ) {
    my $pid = $fh->pid;
    croak ('No child') unless defined $pid;
    my $count = CORE::kill( $signal, -$pid );
    return $count;
}

sub close ($fh) {
    $fh->_forget;
    my $code;
    if ( defined fileno($fh) ) {
        my $channel     = delete ${*$fh}{-channel};
        my $commandName = delete ${*$fh}{-channelcommand};
        if ( delete ${*$fh}{_readable} ) {
            if ( defined($channel) ) {
                eval { Tk86::invoke ( 'fileevent', $channel, 'readable', '' ) };
                Tk86::callbackDelete ($commandName) if defined($commandName);
                eval { Tk86::invoke ( 'close', $channel ) };
            }
            else {
                Tk86::fileeventCancel ($fh);
            }
        }
        $code = close($fh);
        ${*$fh}{-status} = $?;
        delete ${*$fh}{-pid};
        $fh->_invoke_callback ( '-childcommand', $?, $fh )
            if defined ${*$fh}{-childcommand};
    }
    return $code;
}

sub DESTROY ($fh) {
    $fh->_forget;
    return;
}

1;
