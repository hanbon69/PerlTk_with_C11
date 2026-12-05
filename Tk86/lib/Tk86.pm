package Tk86;
use v5.44;
use Carp;
use Symbol ();
use XSLoader;
use Exporter     qw(import);
use Scalar::Util qw(blessed);
use Tk86::Binary ();

our $VERSION            = '0.01';
our $BACKEND_GENERATION = 0;
our @EXPORT             = qw(Ev Exists exit MainLoop DoOneEvent tkinit);
our @EXPORT_OK          = qw(
    MainLoop tkinit NoOp after lsearch catch
    DONT_WAIT WINDOW_EVENTS FILE_EVENTS TIMER_EVENTS IDLE_EVENTS ALL_EVENTS
    NORMAL_BG ACTIVE_BG SELECT_BG SELECT_FG TROUGH INDICATOR DISABLED BLACK WHITE
);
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
    return Tk86::Binary->new ($value);
}

sub Ev {
    require Tk86::Ev;
    return 'Tk86::Ev' unless @_;
    my $arg = shift;
    return Tk86::Ev->new ($arg);
}

sub Exists ($widget) {
    return 0 unless blessed ($widget);
    return eval { $widget->Exists } ? 1 : 0;
}

sub DoOneEvent ( $flags = ALL_EVENTS ) {
    return doOneEvent ($flags);
}

sub exit ( $status = 0 ) {
    CORE::exit($status);
}

sub variable ($target) {
    require Tk86::Variable;
    return Tk86::Variable->new ($target);
}

sub splitList ($value) {
    my $list = _split_list ($value);
    return wantarray ? @{$list} : $list;
}

sub busyCurrent () {
    return splitList ( invoke ( 'tk', 'busy', 'current' ) );
}

sub _file_reference ( $file, $package ) {
    return $file if ref($file);
    return undef if $file =~ /^\d+$/;
    no strict 'refs';
    $package = 'main' if $file =~ /^(?:STDIN|STDOUT|STDERR|ARGV|DATA)\z/;
    my $name = Symbol::qualify ( $file, $package );
    return \*{$name};
}

sub _file_descriptor ($file) {
    if ( ref($file) ) {
        my $object = tied(*$file);
        if ( $object && $object->isa ('Tk86::Event::IO') ) {
            my $fd = $object->_tk86_fd;
            croak ("Tk86 fileevent requires an open filehandle or file descriptor")
                unless defined($fd);
            return $fd;
        }

        my $fd = fileno($file);
        croak ("Tk86 fileevent requires an open filehandle or file descriptor")
            unless defined($fd) && $fd =~ /^\d+$/ && $fd >= 0;
        $fd = 0 + $fd;
        return $fd if $FILE_EVENTS{$fd};

        require Tk86::Event::IO;
        $object = tie( *$file, 'Tk86::Event::IO', $file );
        return $object->_tk86_fd;
    }

    my $fd = $file;
    croak ("Tk86 fileevent requires an open filehandle or file descriptor")
        unless defined($fd) && $fd =~ /^\d+$/ && $fd >= 0;
    $fd = 0 + $fd;
    require Tk86::Event::IO;
    if ( my $object = Tk86::Event::IO->FindByFd ($fd) ) {
        return $object->_tk86_fd;
    }
    return $fd;
}

sub _untie_if_idle ( $file, $fd ) {
    return if !ref($file) || $FILE_EVENTS{$fd};
    my $object = tied(*$file);
    untie(*$file) if $object && $object->isa ('Tk86::Event::IO');
    return;
}

sub _prune_file_event ( $file, $fd, $mode, $index ) {
    return if defined fileeventGet ( $fd, $index );
    if ( my $old = delete $FILE_EVENTS{$fd}{$mode} ) {
        callbackDelete ( $old->[0] );
    }
    delete $FILE_EVENTS{$fd} if !%{ $FILE_EVENTS{$fd} // {} };
    _untie_if_idle ( $file, $fd );
    return;
}

sub _file_callback ($callback) {
    return $callback if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @args ) = @{$callback};
        croak ("invalid Tk86 fileevent callback") unless $method;
        return sub { return $target->$method (@args) };
    }
    if ( ref($callback) && $callback->can ('Call') ) {
        my $target = $callback;
        return sub { return $target->Call (@_) };
    }
    croak ("invalid Tk86 fileevent callback");
}

sub fileevent ( $file, $mode, $callback = undef ) {
    my $index = $FILE_MODE_INDEX{$mode};
    croak ("invalid Tk86 fileevent mode: $mode") unless defined($index);
    my $handle = _file_reference ( $file, (caller)[0] );
    my $fd     = _file_descriptor ( defined($handle) ? $handle : $file );

    if ( !defined($callback) ) {
        if ( defined( fileeventGet ( $fd, $index ) ) ) {
            return $FILE_EVENTS{$fd}{$mode}[1] // '';
        }
        _prune_file_event ( $handle, $fd, $mode, $index );
        return '';
    }
    if ( $callback eq '' ) {
        fileeventSet ( $fd, $index, '' );
        if ( my $old = delete $FILE_EVENTS{$fd}{$mode} ) {
            callbackDelete ( $old->[0] );
        }
        delete $FILE_EVENTS{$fd} if !%{ $FILE_EVENTS{$fd} // {} };
        _untie_if_idle ( $handle, $fd );
        return '';
    }

    my $command = callback ( _file_callback ($callback) );
    my $ok      = eval { fileeventSet ( $fd, $index, $command ); 1 };
    if ( !$ok ) {
        my $error = $@;
        callbackDelete ($command);
        _untie_if_idle ( $handle, $fd );
        croak ($error);
    }
    if ( my $old = delete $FILE_EVENTS{$fd}{$mode} ) {
        callbackDelete ( $old->[0] );
    }
    $FILE_EVENTS{$fd}{$mode} = [ $command, $callback ];
    return '';
}

sub fileeventCancel ( $file, $mode = undef ) {
    my $handle = _file_reference ( $file, (caller)[0] );
    my $fd     = _file_descriptor ( defined($handle) ? $handle : $file );
    if ( defined($mode) ) {
        fileevent ( defined($handle) ? $handle : $file, $mode, '' );
        return;
    }
    _fileevent_cancel_fd ($fd);
    if ( my $events = delete $FILE_EVENTS{$fd} ) {
        callbackDelete ( $_->[0] ) for values %{$events};
    }
    _untie_if_idle ( $handle, $fd );
    return;
}

sub fileeventInfo ($file) {
    my $handle = _file_reference ( $file, (caller)[0] );
    my $fd     = _file_descriptor ( defined($handle) ? $handle : $file );
    my %info;
    for my $mode ( keys %FILE_MODE_INDEX ) {
        my $index = $FILE_MODE_INDEX{$mode};
        $info{$mode} = $FILE_EVENTS{$fd}{$mode}[1]
            if defined( fileeventGet ( $fd, $index ) );
        _prune_file_event ( $handle, $fd, $mode, $index );
    }
    _untie_if_idle ( $handle, $fd );
    return \%info;
}

sub resetFileEvents () {
    fileeventCancelAll ();
    for my $events ( values %FILE_EVENTS ) {
        callbackDelete ( $_->[0] ) for values %{$events};
    }
    %FILE_EVENTS = ();
    require Tk86::Event::IO;
    Tk86::Event::IO->ResetAll;
    require Tk86::IO;
    Tk86::IO->ResetAll;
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

sub _prune_after_callbacks () {
    return unless %AFTER_CALLBACKS;
    my %live = map { $_ => 1 } splitList ( invoke ( 'after', 'info' ) );
    for my $id ( keys %AFTER_CALLBACKS ) {
        next if $live{$id};
        my $command = delete $AFTER_CALLBACKS{$id};
        callbackDelete ($command) if defined($command);
    }
    return;
}

sub after ( $milliseconds, $callback ) {
    _prune_after_callbacks ();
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

sub afterIdle ($callback) {
    _prune_after_callbacks ();
    my $id;
    my $command;
    my $wrapped = sub {
        delete $AFTER_CALLBACKS{$id} if defined($id);
        return $callback-> (@_);
    };
    $command = callbackOnce ($wrapped);
    my $ok = eval { $id = invoke ( 'after', 'idle', $command ); 1 };
    if ( !$ok ) {
        my $error = $@;
        callbackDelete ($command);
        croak          ($error);
    }
    $AFTER_CALLBACKS{$id} = $command;
    return $id;
}

sub afterCancel ($id) {
    _prune_after_callbacks ();
    if ( afterInfo ($id) ne '' ) {
        invoke ( 'after', 'cancel', $id );
    }
    if ( my $command = delete( $AFTER_CALLBACKS{$id} ) ) {
        callbackDelete ($command);
    }
    return;
}

sub afterInfo ( $id = undef ) {
    _prune_after_callbacks ();
    return invoke ( 'after', 'info' ) if !defined($id);
    my $info = eval { invoke ( 'after', 'info', $id ) };
    return $@ ? '' : $info;
}

sub fontChooser (%args) {
    require Tk86::FontChooser;
    return Tk86::FontChooser->new (%args);
}

sub mainLoop () {
    _main_loop ();
    return;
}

sub MainLoop {
    return mainLoop ();
}

sub NoOp { return }

sub lsearch ( $pattern, $list ) {
    my @items = ref($list) eq 'ARRAY' ? @{$list} : split /\s+/, ( defined($list) ? $list : '' );
    for my $index ( 0 .. $#items ) {
        return $index if $items[$index] =~ /\Q$pattern\E/;
    }
    return -1;
}

sub catch {
    my ($code) = @_;
    my $result;
    my $ok = eval { $result = $code-> (); 1 };
    return $ok ? $result : undef;
}

sub tkinit {
    require Tk86::MainWindow;
    return Tk86::MainWindow->new (@_);
}

package MainWindow;

sub new {
    shift;
    require Tk86::MainWindow;
    return Tk86::MainWindow->new (@_);
}

package Tk86;

sub resetAfterCallbacks () {
    %AFTER_CALLBACKS = ();
    return;
}

sub resetVariables () {
    require Tk86::Variable;
    Tk86::Variable->ResetAll;
    return;
}

sub destroy () {
    resetFileEvents     ();
    resetVariables      ();
    resetAfterCallbacks ();
    _destroy ();
    return;
}

require Tk86::MainWindow;

XSLoader::load ( __PACKAGE__, $VERSION );
1;

__END__

=encoding utf8

=head1 NAME

Tk86 - Tcl/Tk 8.6 기반의 독립 Perl GUI 패키지

=head1 SYNOPSIS

    use v5.44;
    use Tk86;

    my $mw = Tk86::MainWindow->new ( -title => 'Tk86' );
    my $button = $mw->Button ( -text => '확인' )->pack;
    MainLoop;

=head1 DESCRIPTION

C<Tk86>은 Tcl/Tk 8.6 계열을 기반으로 하는 독립 Perl GUI 배포판이다.
기존 C<Tk> 배포판과 같은 Perl 설치본에 공존할 수 있지만, 두 백엔드는
서로 다른 프로세스에서 각각 사용해야 한다. 같은 프로세스에서 C<Tk>와
C<Tk86>을 함께 로드하는 것은 지원하지 않는다.

C<use Tk86;>은 C<Tk86::MainWindow>와 기본 위젯 클래스를 로드하고,
C<MainWindow>, C<MainLoop>, C<DoOneEvent>, C<Exists>, C<Ev>, C<tkinit>를
내보낸다. 기존 C<Tk> 코드는 패키지 이름을 C<Tk86>으로 바꾸는 방식으로
이식할 수 있다.

    use Tk;                       # 기존 Tk
    my $mw = Tk::MainWindow->new;

    use Tk86;                     # Tk86
    my $mw = Tk86::MainWindow->new;
    my $mw = MainWindow->new;     # Tk86 진입점에서도 동작

=head1 ENVIRONMENT

=over 4

=item C<TK86_PREFIX>

Tcl/Tk 8.6 개발 프리픽스 경로. 설정하면 C<TK_LIBRARY>와 C<TCL_LIBRARY>의
기본값을 각각 C<$TK86_PREFIX/lib/tk8.6>, C<$TK86_PREFIX/lib/tcl8.6>으로
지정한다.

=item C<DISPLAY>

Unix/X11에서 GUI를 표시할 때 필요한 X11 디스플레이 이름.

=back

=head1 RESOURCES

배포판에는 C<demos/>와 C<images/> 자원이 포함된다. 설치 후에는
C<Tk86::Resources>를 사용해 경로를 구할 수 있다.

    use Tk86::Resources ();

    my $icon = Tk86::Resources::image_path ('tk86-icon.gif');
    my $demo = Tk86::Resources::demo_path  ('tk86-demo.pl');

=head1 SEE ALSO

L<Tk86::TixGrid>, L<Tk86::Resources>, L<Tk86::MainWindow>

=head1 LICENSE

Perl과 동일한 조건으로 사용할 수 있다.

=cut
