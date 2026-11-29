package Tk::Tk86::IO;
use v5.44;
use utf8;
use Carp;
use Errno qw(EAGAIN EWOULDBLOCK EINTR);
use parent 'IO::Handle';
use Tk::Tk86 ();

sub new ( $class, %args ) {
    my $fh = $class->SUPER::new;
    %{*$fh} = ();
    ${*$fh} = '';
    @{*$fh} = ();
    $fh->configure (%args);
    return $fh;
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
    return $fh;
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

sub readable ($fh) {
    my $count = sysread( $fh, ${*$fh}, 1, length( ${*$fh} ) );
    if ( !defined($count) ) {
        return if $! == EAGAIN || $! == EWOULDBLOCK || $! == EINTR;
        if ( defined ${*$fh}{-errorcommand} ) {
            $fh->_invoke_callback ( '-errorcommand', $! );
        }
        else {
            warn "Cannot read $fh: $!";
            $fh->close;
        }
        return;
    }

    if ($count) {
        while ( ( my $eol = index( ${*$fh}, "\n" ) ) >= 0 ) {
            my $line = substr( ${*$fh}, 0, $eol + 1 );
            substr( ${*$fh}, 0, $eol + 1 ) = '';
            $fh->_invoke_callback ( '-linecommand', $line );
        }
        return;
    }

    $fh->close;
    return;
}

sub pid ($fh) {
    return ${*$fh}{-pid};
}

sub command ($fh) {
    my $command = ${*$fh}{-exec} // [];
    return wantarray ? @{$command} : $command;
}

sub exec ( $fh, @command ) {
    croak ('Tk::Tk86::IO requires a command') unless @command;
    croak ('Tk::Tk86::IO child is still running') if defined( $fh->pid );
    croak ('Tk::Tk86::IO requires -linecommand')
        unless defined ${*$fh}{-linecommand};
    $fh->_check_callback ('-linecommand');

    my $pid = open( $fh, '-|' );
    croak ("cannot start Tk86 IO child: $!") unless defined($pid);
    if ($pid) {
        ${*$fh}        = '';
        ${*$fh}{-exec} = [@command];
        ${*$fh}{-pid}  = $pid;
        delete ${*$fh}{-status};
        my $ok = eval {
            Tk::Tk86::fileevent ( $fh, 'readable', [ $fh, 'readable' ] );
            1;
        };
        if ( !$ok ) {
            my $error = $@;
            CORE::kill( 'TERM', $pid );
            close($fh);
            CORE::waitpid( $pid, 0 );
            delete ${*$fh}{-pid};
            delete ${*$fh}{_readable};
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
        Tk::Tk86::doOneEvent (Tk::Tk86::ALL_EVENTS) until defined($code);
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
    CORE::kill( $signal, $pid ) || croak "Cannot kill($signal,$pid):$!";
    return;
}

sub killpg ( $fh, $signal ) {
    my $pid = $fh->pid;
    croak ('No child') unless defined $pid;
    CORE::kill( $signal, -$pid );
    return;
}

sub close ($fh) {
    my $code;
    if ( defined fileno($fh) ) {
        if ( delete ${*$fh}{_readable} ) {
            Tk::Tk86::fileeventCancel ($fh);
        }
        $code = close($fh);
        ${*$fh}{-status} = $?;
        delete ${*$fh}{-pid};
        $fh->_invoke_callback ( '-childcommand', $?, $fh )
            if defined ${*$fh}{-childcommand};
    }
    return $code;
}

1;
