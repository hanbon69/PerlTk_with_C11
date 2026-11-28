package Tk::Tk86;
use v5.44;
use Carp;
use XSLoader;
use Tk::Tk86::Binary ();

our $VERSION = '0.01';
my %AFTER_CALLBACKS;
my %FILE_EVENTS;
my %FILE_MODE_INDEX = ( readable => 0, writable => 1, exception => 2 );

use constant {
    DONT_WAIT     => 2,
    WINDOW_EVENTS => 4,
    FILE_EVENTS   => 8,
    TIMER_EVENTS  => 16,
    IDLE_EVENTS   => 32,
    ALL_EVENTS    => ~2,
};

BEGIN {
    require TkBackendGuard;
    TkBackendGuard::claim ('Tk86');
    if ( my $prefix = $ENV{TK86_PREFIX} ) {
        $ENV{TK_LIBRARY}  //= "$prefix/lib/tk8.6";
        $ENV{TCL_LIBRARY} //= "$prefix/lib/tcl8.6";
    }
}

sub binary ($value) {
    return Tk::Tk86::Binary->new ($value);
}

sub variable ($target) {
    require Tk::Tk86::Variable;
    return Tk::Tk86::Variable->new ($target);
}

sub splitList ($value) {
    my $list = _split_list ($value);
    return wantarray ? @{$list} : $list;
}

sub busyCurrent () {
    return splitList ( invoke ( 'tk', 'busy', 'current' ) );
}

sub _file_descriptor ($file) {
    my $fd = ref($file) ? fileno($file) : $file;
    croak ("Tk86 fileevent requires an open filehandle or file descriptor")
        unless defined($fd) && $fd =~ /^\d+$/ && $fd >= 0;
    return 0 + $fd;
}

sub _file_callback ($callback) {
    return $callback if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @args ) = @{$callback};
        croak ("invalid Tk86 fileevent callback") unless $method;
        return sub { return $target->$method (@args) };
    }
    croak ("invalid Tk86 fileevent callback");
}

sub fileevent ( $file, $mode, $callback = undef ) {
    my $index = $FILE_MODE_INDEX{$mode};
    croak ("invalid Tk86 fileevent mode: $mode") unless defined($index);
    my $fd = _file_descriptor ($file);

    if ( !defined($callback) ) {
        return ''
            unless defined( fileeventGet ( $fd, $index ) );
        return $FILE_EVENTS{$fd}{$mode}[1] // '';
    }
    if ( $callback eq '' ) {
        fileeventSet ( $fd, $index, '' );
        if ( my $old = delete $FILE_EVENTS{$fd}{$mode} ) {
            callbackDelete ( $old->[0] );
        }
        return '';
    }

    my $command = callback ( _file_callback ($callback) );
    my $ok      = eval { fileeventSet ( $fd, $index, $command ); 1 };
    if ( !$ok ) {
        my $error = $@;
        callbackDelete ($command);
        croak          ($error);
    }
    if ( my $old = delete $FILE_EVENTS{$fd}{$mode} ) {
        callbackDelete ( $old->[0] );
    }
    $FILE_EVENTS{$fd}{$mode} = [ $command, $callback ];
    return '';
}

sub fileeventCancel ( $file, $mode = undef ) {
    my $fd = _file_descriptor ($file);
    if ( defined($mode) ) {
        fileevent ( $file, $mode, '' );
        return;
    }
    _fileevent_cancel_fd ($fd);
    if ( my $events = delete $FILE_EVENTS{$fd} ) {
        callbackDelete ( $_->[0] ) for values %{$events};
    }
    return;
}

sub fileeventInfo ($file) {
    my $fd = _file_descriptor ($file);
    my %info;
    for my $mode ( keys %FILE_MODE_INDEX ) {
        my $index = $FILE_MODE_INDEX{$mode};
        $info{$mode} = $FILE_EVENTS{$fd}{$mode}[1]
            if defined( fileeventGet ( $fd, $index ) );
    }
    return \%info;
}

sub resetFileEvents () {
    fileeventCancelAll ();
    for my $events ( values %FILE_EVENTS ) {
        callbackDelete ( $_->[0] ) for values %{$events};
    }
    %FILE_EVENTS = ();
    return;
}

sub doOneEvent ( $flags = ALL_EVENTS ) {
    return _do_one_event ($flags);
}

sub call ( $cv, @args ) {
    my $command = callback ($cv);
    my $result;
    my $ok    = eval { $result = invoke ( $command, @args ); 1 };
    my $error = $@;
    callbackDelete ($command);
    croak          ($error) if !$ok;
    return $result;
}

sub after ( $milliseconds, $callback ) {
    my $id;
    my $command;
    my $wrapped = sub {
        delete $AFTER_CALLBACKS{$id} if defined($id);
        return $callback-> (@_);
    };
    $command = callbackOnce ($wrapped);
    my $ok = eval { $id = invoke ( 'after', $milliseconds, $command ); 1 };
    if ( !$ok ) {
        my $error = $@;
        callbackDelete ($command);
        croak          ($error);
    }
    $AFTER_CALLBACKS{$id} = $command;
    return $id;
}

sub afterCancel ($id) {
    if ( afterInfo ($id) ne '' ) {
        invoke ( 'after', 'cancel', $id );
    }
    if ( my $command = delete( $AFTER_CALLBACKS{$id} ) ) {
        callbackDelete ($command);
    }
    return;
}

sub afterInfo ( $id = undef ) {
    return invoke ( 'after', 'info' ) if !defined($id);
    my $info = eval { invoke ( 'after', 'info', $id ) };
    return $@ ? '' : $info;
}

sub fontChooser (%args) {
    require Tk::Tk86::FontChooser;
    return Tk::Tk86::FontChooser->new (%args);
}

sub mainLoop () {
    _main_loop ();
    return;
}

sub resetAfterCallbacks () {
    %AFTER_CALLBACKS = ();
    return;
}

sub resetVariables () {
    require Tk::Tk86::Variable;
    Tk::Tk86::Variable->ResetAll;
    return;
}

sub destroy () {
    resetFileEvents     ();
    resetVariables      ();
    resetAfterCallbacks ();
    _destroy ();
    return;
}

XSLoader::load ( __PACKAGE__, $VERSION );
1;
