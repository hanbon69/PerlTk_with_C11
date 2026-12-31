package Tk86::Event::IO;
use v5.44;
use utf8;
use Carp;
use Exporter     qw(import);
use Errno        qw(EAGAIN EWOULDBLOCK EINTR);
use Fcntl        qw(F_GETFL O_RDONLY O_WRONLY O_RDWR);
use IO::Handle   ();
use POSIX        ();
use Scalar::Util qw(weaken);
use Symbol       ();
use Tk86         ();

our @EXPORT_OK = qw(READABLE WRITABLE EXCEPTION);

use constant {
    READABLE  => 2,
    WRITABLE  => 4,
    EXCEPTION => 8,
};

my %BY_FD;
my %BY_EVENT_FD;

sub PrintArgs {
    my $func = ( caller(1) )[3];
    return print "$func(", join( ',', @_ ), ")\n";
}

sub _remember ($self) {
    $BY_FD{ $self->{fd} }             = $self;
    $BY_EVENT_FD{ $self->{event_fd} } = $self;
    weaken ( $BY_FD{ $self->{fd} } );
    weaken ( $BY_EVENT_FD{ $self->{event_fd} } );
    return;
}

sub _forget ($self) {
    if ( defined $self->{fd} ) {
        delete $BY_FD{ $self->{fd} } if ( $BY_FD{ $self->{fd} } // $self ) == $self;
    }
    if ( defined $self->{event_fd} ) {
        delete $BY_EVENT_FD{ $self->{event_fd} }
            if ( $BY_EVENT_FD{ $self->{event_fd} } // $self ) == $self;
    }
    return;
}

sub FindByFd ( $class, $fd ) {
    return undef unless defined $fd;
    my $object = $BY_FD{$fd} // $BY_EVENT_FD{$fd};
    return if !$object || $object->{finished};
    return $object;
}

sub ResetAll ($class) {
    my ( %seen, @objects );
    for my $registry ( \%BY_FD, \%BY_EVENT_FD ) {
        for my $object ( values %{$registry} ) {
            next if !$object || $seen{$object}++;
            push @objects, $object;
        }
    }
    for my $object (@objects) {
        $object->_shutdown (0) unless $object->{finished};
        $object->_detach;
    }
    return;
}

sub TIEHANDLE ( $class, $handle, $mask = 0 ) {
    my $fd = fileno($handle);
    croak ('Tk86 fileevent requires an open filehandle') unless defined($fd);
    my $flags = fcntl( $handle, F_GETFL, 0 );
    croak ("cannot get file status: $!") unless defined($flags);
    my $access = $flags & ( O_RDONLY | O_WRONLY | O_RDWR );
    my ( $read, $write );

    if ( $access != O_WRONLY ) {
        open( $read, '<&', $fd ) or croak ("cannot duplicate Tk86 read handle: $!");
    }
    if ( $access != O_RDONLY ) {
        open( $write, '>&', $fd ) or croak ("cannot duplicate Tk86 write handle: $!");
    }

    my $self = bless {
        fd        => $fd,
        event_fd  => fileno( $read // $write ),
        read      => $read,
        write     => $write,
        handle    => $handle,
        mask      => $mask,
        finished  => 0,
        cancelled => 0,
    }, $class;
    weaken ( $self->{handle} );
    $self->_remember;
    return $self;
}

sub _cancel ($self) {
    return if $self->{cancelled};
    $self->{cancelled} = 1;
    Tk86::fileeventCancel ( $self->{event_fd} );
    return;
}

sub unwatch ($self) {
    $self->_cancel;
    return;
}

sub handle ($self) {
    return $self->{handle};
}

sub _shutdown ( $self, $closeOriginal ) {
    return $self->{close_result} // 1 if $self->{finished};
    $self->_cancel;
    $self->_forget;
    close( $self->{read} )  if defined $self->{read};
    close( $self->{write} ) if defined $self->{write};
    undef $self->{read};
    undef $self->{write};

    my $result = 1;
    if ($closeOriginal) {
        $result = POSIX::close ( delete $self->{fd} ) == 0;
    }
    else {
        delete $self->{fd};
    }
    $self->{finished}     = 1;
    $self->{close_result} = $result;
    return $result;
}

sub DESTROY ($self) {
    $self->_shutdown (0) unless $self->{finished};
    return;
}

sub _detach ($self) {
    my $handle = delete $self->{handle};
    return unless $handle;
    my $object = tied(*$handle);
    untie(*$handle) if $object && $object == $self;
    return;
}

sub _untie_if_idle ($self) {
    my $handle = $self->{handle};
    return unless $handle;
    my $fd = $self->_tk86_fd;
    return unless defined($fd);
    my $info = Tk86::fileeventInfo ($fd);
    return if keys %{$info};
    $self->_detach;
    return;
}

sub UNTIE ( $self, $count = 0 ) {
    delete $self->{handle};
    $self->_shutdown (0) unless $self->{finished};
    return;
}

sub CLOSE ($self) {
    my $handle = $self->{handle};
    $self->_shutdown (0);
    $self->_detach;
    my $result = defined($handle) ? close($handle) : 0;
    $self->{close_result} = $result;
    return $result;
}

sub FILENO ($self) {
    return $self->{finished} ? -1 : $self->{fd};
}

sub _tk86_fd ($self) {
    return $self->{finished} ? undef : $self->{event_fd};
}

sub _read_handle ($self) {
    croak ('Tk86 filehandle is closed') if $self->{finished};
    croak ('Tk86 filehandle is not readable') unless defined $self->{read};
    return $self->{read};
}

sub _write_handle ($self) {
    croak ('Tk86 filehandle is closed') if $self->{finished};
    croak ('Tk86 filehandle is not writable') unless defined $self->{write};
    return $self->{write};
}

sub _any_handle ($self) {
    return $self->{read} // $self->{write};
}

sub _ready ( $self, $mask ) {
    return 0 if $self->{finished};
    my ( $read, $write, $exception ) = ( '', '', '' );
    vec( $read,      $self->{fd}, 1 ) = 1 if $mask & READABLE;
    vec( $write,     $self->{fd}, 1 ) = 1 if $mask & WRITABLE;
    vec( $exception, $self->{fd}, 1 ) = 1 if $mask & EXCEPTION;
    my $count = select( $read, $write, $exception, 0 );
    croak ("select failed: $!") if $count < 0;
    return $count > 0;
}

sub is_readable ($self) {
    return $self->_ready (READABLE);
}

sub is_writable ($self) {
    return $self->_ready (WRITABLE);
}

sub has_exception ($self) {
    return $self->_ready (EXCEPTION);
}

sub wait ( $self, $mode ) {
    croak ('invalid Tk86 wait mode') unless $mode == READABLE || $mode == WRITABLE;
    while ( !$self->_ready ($mode) ) {
        Tk86::doOneEvent (Tk86::ALL_EVENTS);
    }
    return;
}

sub _would_block () {
    return $! == EAGAIN || $! == EWOULDBLOCK || $! == EINTR;
}

sub READ {
    my ( $self, $buffer, $length, $offset ) = @_;
    $offset //= 0;
    my $handle = $self->_read_handle;
    for ( 1 .. 2 ) {
        my $count = read( $handle, $_[1], $length, $offset );
        return $count if defined($count);
        return undef unless _would_block;
        $self->wait (READABLE);
    }
    return read( $handle, $_[1], $length, $offset );
}

sub READLINE ($self) {
    my $handle = $self->_read_handle;
    if (wantarray) {
        for ( 1 .. 2 ) {
            my @lines = readline($handle);
            return @lines if @lines;
            return        if eof($handle);
            return () unless _would_block;
            $self->wait (READABLE);
        }
        return readline($handle);
    }
    for ( 1 .. 2 ) {
        my $line = readline($handle);
        return $line if defined($line);
        return undef if eof($handle);
        return undef unless _would_block;
        $self->wait (READABLE);
    }
    return scalar readline($handle);
}

sub WRITE ( $self, $buffer, $length, $offset = 0 ) {
    $self->wait (WRITABLE);
    return syswrite( $self->_write_handle, $buffer, $length, $offset );
}

sub PRINT ( $self, @args ) {
    $self->wait (WRITABLE);
    return print { $self->_write_handle } @args;
}

sub PRINTF ( $self, @args ) {
    $self->wait (WRITABLE);
    return printf { $self->_write_handle } @args;
}

sub GETC ($self) {
    my $handle = $self->_read_handle;
    for ( 1 .. 2 ) {
        my $char = getc($handle);
        return $char if defined($char);
        return undef if eof($handle);
        return undef unless _would_block;
        $self->wait (READABLE);
    }
    return getc($handle);
}

sub EOF ($self) {
    return 1 if $self->{finished};
    my $handle = $self->_read_handle;
    return eof($handle);
}

sub BINMODE ( $self, $layer = undef ) {
    my $result = 1;
    for my $handle ( $self->{read}, $self->{write} ) {
        next unless defined $handle;
        $result &&= binmode( $handle, defined($layer) ? $layer : ':raw' );
    }
    return $result;
}

sub SEEK ( $self, $position, $whence = 0 ) {
    my $handle = $self->_any_handle;
    croak ('Tk86 filehandle is closed') unless defined $handle;
    return seek( $handle, $position, $whence );
}

sub TELL ($self) {
    my $handle = $self->_any_handle;
    croak ('Tk86 filehandle is closed') unless defined $handle;
    return tell($handle);
}

sub SYNC ($self) {
    my $handle = $self->_write_handle;
    return IO::Handle::sync ($handle);
}

sub STAT ($self) {
    my $handle = $self->_any_handle;
    croak ('Tk86 filehandle is closed') unless defined $handle;
    return stat($handle);
}

sub imode ($mode) {
    my %modes = ( readable => READABLE, writable => WRITABLE, exception => EXCEPTION );
    my $value = $modes{$mode};
    croak ("invalid Tk86 fileevent mode: $mode") unless defined $value;
    return $value;
}

sub _callback ($callback) {
    return $callback if ref($callback) eq 'CODE' || ref($callback) eq 'ARRAY';
    if ( ref($callback) && $callback->can ('Call') ) {
        my $target = $callback;
        return sub { return $target->Call (@_) };
    }
    croak ('invalid Tk86 fileevent callback');
}

sub handler ( $self, $mask, $callback = undef ) {
    my %modes = (
        READABLE ()  => 'readable',
        WRITABLE ()  => 'writable',
        EXCEPTION () => 'exception',
    );
    my $mode = $modes{$mask};
    croak ('invalid Tk86 handler mask') unless defined $mode;
    my $fd = $self->_tk86_fd;
    return Tk86::fileevent ( $fd, $mode ) unless defined $callback;
    my $value = $callback eq '' ? '' : _callback ($callback);
    Tk86::fileevent ( $fd, $mode, $value );
    return $value;
}

sub _qualify ( $file, $package ) {
    return $file if ref($file);
    return undef if $file =~ /^\d+$/;
    no strict 'refs';
    my $name = Symbol::qualify ( $file, $package );
    return \*{$name};
}

sub fileevent ( $widget, $file, $mode, $callback = undef ) {
    my $mask   = imode ($mode);
    my $handle = _qualify ( $file, (caller)[0] );
    if ( !defined($handle) ) {
        return Tk86::fileevent ( $file, $mode, $callback );
    }
    my $object = tied(*$handle);
    unless ( $object && $object->isa (__PACKAGE__) ) {
        $object = tie( *$handle, __PACKAGE__, $handle );
    }
    if ( !defined($callback) ) {
        my $result = $object->handler ($mask);
        $object->_untie_if_idle unless $result;
        return $result;
    }
    my $result = $object->handler ( $mask, $callback );
    $object->_untie_if_idle unless $result;
    return;
}

1;
