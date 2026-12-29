package Tk86;
use v5.44;
use Carp;
use Symbol ();
use XSLoader;
use Exporter     qw(import);
use Scalar::Util qw(blessed);
use Time::HiRes  ();
use Tk86::Binary ();

our $BOOT_TIME = Time::HiRes::time ();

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
    return Tk86::Ev->new (@_);
}

sub Exists {
    my $widget = shift;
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

sub splitList (@values) {
    if ( @values == 1 ) {
        my $value = $values[0];
        if ( !defined($value) || ( !ref($value) && $value eq '' ) ) {
            my $empty = [];
            return wantarray ? @{$empty} : $empty;
        }
        if ( ref($value) eq 'ARRAY' ) {
            return wantarray ? @{$value} : $value;
        }
        my $list = eval { _split_list ($value) };
        if ( !$list ) {
            my $error = $@;
            if ( $error =~ /interpreter is not initialized/ ) {
                my @parts = _perl_split_list ($value);
                return wantarray ? @parts : \@parts;
            }
            die $error;
        }
        return wantarray ? @{$list} : $list;
    }
    if ( !@values ) {
        my $empty = [];
        return wantarray ? @{$empty} : $empty;
    }
    return wantarray ? @values : \@values;
}

sub _perl_backslash_char ($char) {
    return chr(10) if $char eq 'n';
    return chr(9)  if $char eq 't';
    return chr(13) if $char eq 'r';
    return chr(12) if $char eq 'f';
    return chr(11) if $char eq 'v';
    return chr(7)  if $char eq 'a';
    return chr(8)  if $char eq 'b';
    return $char;
}

sub _perl_split_list ($text) {
    return () if !defined($text) || $text eq '';
    my @parts;
    my $length = length($text);
    my $index  = 0;
    while ( $index < $length ) {
        $index++ while $index < $length && substr( $text, $index, 1 ) =~ /\s/;
        last if $index >= $length;
        my $part = '';
        my $char = substr( $text, $index, 1 );
        if ( $char eq '{' ) {
            my $depth = 0;
            my $start = ++$index;
            while ( $index < $length ) {
                my $current = substr( $text, $index, 1 );
                if ( $current eq '{' ) {
                    $depth++;
                    $index++;
                    next;
                }
                if ( $current eq '}' ) {
                    last if $depth == 0;
                    $depth--;
                    $index++;
                    next;
                }
                $index++;
            }
            $part = substr( $text, $start, $index - $start );
            $index++ if $index < $length && substr( $text, $index, 1 ) eq '}';
        }
        elsif ( $char eq '"' ) {
            $index++;
            while ( $index < $length ) {
                my $current = substr( $text, $index, 1 );
                if ( $current eq '"' ) {
                    $index++;
                    last;
                }
                if ( $current eq '\\' && $index + 1 < $length ) {
                    $part .= _perl_backslash_char ( substr( $text, $index + 1, 1 ) );
                    $index += 2;
                    next;
                }
                $part .= $current;
                $index++;
            }
        }
        else {
            while ( $index < $length ) {
                my $current = substr( $text, $index, 1 );
                last if $current =~ /\s/;
                if ( $current eq '\\' && $index + 1 < $length ) {
                    $part .= _perl_backslash_char ( substr( $text, $index + 1, 1 ) );
                    $index += 2;
                    next;
                }
                $part .= $current;
                $index++;
            }
        }
        push @parts, $part;
    }
    return @parts;
}

sub invoke_list {
    my $result = Tk86::invoke_list_obj (@_);
    if ( ref($result) eq 'ARRAY' ) {
        return wantarray ? @{$result} : ( @{$result} ? $result : undef );
    }
    return wantarray ? ($result) : $result;
}

sub list_result ($value) {
    if ( ref($value) eq 'ARRAY' ) {
        if ( !@{$value} ) {
            return wantarray ? () : undef;
        }
        return wantarray ? @{$value} : $value;
    }
    if ( !defined($value) || ( !ref($value) && $value eq '' ) ) {
        return wantarray ? () : undef;
    }
    return wantarray ? ($value) : $value;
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

sub _after_callback ( $widget, $callback, @args ) {
    return $callback-> (@args) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my @callback = @{$callback};
        return unless @callback;
        if ( @callback >= 2 && ref( $callback[0] ) && eval { $callback[0]->can ( $callback[1] ) } )
        {
            my ( $target, $method, @extra ) = @callback;
            return $target->$method ( @extra, @args );
        }
        my $method = shift @callback;
        if ( ref($method) eq 'CODE' ) {
            return $method-> ( @callback, @args );
        }
        if ( @callback && ref( $callback[0] ) && eval { $callback[0]->can ($method) } ) {
            my ( $target, @extra ) = @callback;
            return $target->$method ( @extra, @args );
        }
        if ( ref($widget) && eval { $widget->can ($method) } ) {
            return $widget->$method ( @callback, @args );
        }
        return;
    }
    if ( ref($callback) && eval { $callback->can ('Call') } ) {
        return $callback->Call (@args);
    }
    return;
}

sub after ( $milliseconds, $callback = undef, @args ) {
    _prune_after_callbacks ();
    if ( !defined($callback) ) {
        return invoke ( 'after', $milliseconds );
    }
    if ( !ref($callback) && defined($callback) && $callback eq 'cancel' ) {
        afterCancel ($_) for @args;
        return;
    }
    my $id;
    my $command;
    my $wrapped = sub {
        delete $AFTER_CALLBACKS{$id} if defined($id);
        return _after_callback ( undef, $callback, @args );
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
    if ( ref($id) && eval { $id->can ('cancel') } ) {
        $id->cancel;
        return;
    }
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

sub fontChooser (@args) {
    require Tk86::FontChooser;
    return Tk86::FontChooser->new (@args);
}

sub mainLoop () {
    _main_loop ();
    return;
}

sub MainLoop {
    return mainLoop ();
}

sub NoOp { return }

sub lsearch ( $array, $value ) {
    return -1 unless ref($array) eq 'ARRAY';
    my $wanted = defined($value) ? "$value" : '';
    for my $index ( 0 .. $#{$array} ) {
        my $item = defined( $array->[$index] ) ? "$array->[$index]" : '';
        return $index if $item eq $wanted;
    }
    return -1;
}

sub catch {
    my ($code) = @_;
    my $result;
    my $ok = eval {
        local $SIG{__DIE__};
        $result = $code-> ();
        1;
    };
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

sub SplitString {
    my $text  = shift;
    my @parts = splitList ( defined($text) ? $text : '' );
    return wantarray ? @parts : $parts[-1];
}

sub TranslateFileName {
    my $path = shift // '';
    my $home = $ENV{HOME}
        || (
           defined( $ENV{HOMEDRIVE} )
        && defined( $ENV{HOMEPATH} )
        ? $ENV{HOMEDRIVE} . $ENV{HOMEPATH}
        : ''
        );
    $home =~ s#\\#/#g;
    $home .= '/' unless $home =~ m#/$#;
    $path =~ s#~/#$home#g;
    return $path;
}

sub findINC {
    my $file = join '/', @_;
    $file =~ s{::}{/}g;
    for my $dir (@INC) {
        my $path = "$dir/$file";
        return $path if -e $path;
    }
    return undef;
}

our %font_encoding = (
    'jis0208' => 'jis0208-raw',
    'jis0212' => 'jis0212-raw',
    'ksc5601' => 'ksc5601-raw',
    'gb2312'  => 'gb2312-raw',
    'unicode' => 'ucs-2le',
);

sub getEncoding {
    my ( $class, $name ) = @_;
    if ( @_ == 1 ) {
        $name  = $class;
        $class = __PACKAGE__;
    }
    return undef unless defined $name && length $name;
    my $lookup = $font_encoding{$name} // $name;
    my $loaded = eval { require Encode; 1 };
    if ($loaded) {
        my $encoding = Encode::find_encoding ($lookup);
        unless ($encoding) {
            my $stripped = $lookup;
            $encoding = Encode::find_encoding ($stripped)
                if $stripped =~ s/[-_]\d+\z//;
        }
        return $encoding if $encoding;
    }
    require Tk86::DummyEncode;
    return Tk86::DummyEncode->getEncoding ($name);
}

sub ImageNames {
    require Tk86::Image;
    my $result = Tk86::invoke ( 'image', 'names' );
    return wantarray ? splitList ($result) : $result;
}

sub ImageTypes {
    require Tk86::Image;
    my $result = Tk86::invoke ( 'image', 'types' );
    return wantarray ? splitList ($result) : $result;
}

sub Time_So_Far {
    return Time::HiRes::time () - $BOOT_TIME;
}

sub break {
    die "_TK_BREAK_\n";
}

sub updateWidgets {
    my ($widget) = @_;
    while ( doOneEvent ( DONT_WAIT | IDLE_EVENTS | WINDOW_EVENTS ) ) {
    }
    return $widget;
}

sub interps {
    my $widget = shift;
    my @names  = splitList ( Tk86::invoke ( 'winfo', 'interps', '-displayof', $widget->PathName ) );
    return wantarray ? @names : \@names;
}

sub idletasks {
    my $widget = shift;
    if ( $widget->can ('updateIdletasks') ) {
        $widget->updateIdletasks;
        return;
    }
    Tk86::invoke ( 'update', 'idletasks' );
    return;
}

sub _backTrace {
    return 0;
}

sub __DIE__ {
    return;
}

sub BackTrace {
    my $widget = shift;
    return unless @_ || $@;
    my $message = @_ ? shift : "$@";
    chomp $message;
    die "$message\n";
}

sub backtrace {
    my ( $self, $message, $level ) = @_;
    $level = 1 if @_ < 3;
    $message //= '';
    while (1) {
        my ( $package, $file, $line, $sub ) = caller( $level++ );
        last unless defined $sub;
        $message .= "\n $sub at $file line $line";
    }
    return "$message\n";
}

sub die_with_trace {
    my ( $self, $message ) = @_;
    die $self->backtrace ( $message, 1 );
}

sub Receive {
    my $widget = shift;
    warn 'Receive(' . join( ',', @_ ) . ')';
    die 'Tk86 rejects send(' . join( ',', @_ ) . ")\n";
}

sub send {
    my $first = shift;
    if ( blessed ($first) && $first->isa ('Tk86::Widget') ) {
        return $first->send (@_);
    }
    return Tk86::invoke ( 'send', map { defined($_) ? $_ : '' } ( $first, @_ ) );
}

sub Methods {
    my ($package) = caller;
    no strict 'refs';
    for my $method (@_) {
        *{ $package . "::$method" } = sub {
            my $self = shift;
            return $self->WidgetMethod ( $method, @_ )
                if $self->can ('WidgetMethod');
            return $self->_dispatch ( $method, @_ );
        };
    }
    return;
}

sub InitClass {
    my ( $package, $parent ) = @_;
    Carp::croak ("Unexpected type of parent") unless ref($parent);
    Carp::croak ("$parent is not a widget")
        unless $parent->isa ('Tk86::Widget');
    my $mw   = $parent->MainWindow;
    my $hash = $mw->TkHash ('_ClassInit_');
    unless ( exists $hash->{$package} ) {
        $package->Install ($mw)                       if $package->can ('Install');
        $hash->{$package} = $package->ClassInit ($mw) if $package->can ('ClassInit');
    }
    return;
}

sub Selection {
    my ( $widget, $command ) = @_;
    Carp::croak ('Use SelectionOwn/SelectionOwner') if $command eq 'own';
    Carp::croak ( "Use Selection" . ucfirst($command) );
}

sub SelectionOwn {
    my $widget = shift;
    return $widget->SelectionOwn (@_) if blessed ($widget) && $widget->can ('SelectionOwn');
    return Tk86::invoke ( 'selection', 'own', @_ );
}

sub SelectionOwner {
    my $widget = shift;
    return $widget->SelectionOwner (@_) if blessed ($widget) && $widget->can ('SelectionOwner');
    return Tk86::invoke ( 'selection', 'own', @_ );
}

sub SelectionClear {
    my $widget = shift;
    return $widget->SelectionClear (@_) if blessed ($widget) && $widget->can ('SelectionClear');
    return Tk86::invoke ( 'selection', 'clear', @_ );
}

sub SelectionExists {
    my $widget = shift;
    return $widget->SelectionExists (@_) if blessed ($widget) && $widget->can ('SelectionExists');
    my $selection = @_ == 1 && $_[0] !~ /\A-/ ? $_[0] : 'PRIMARY';
    my $owner     = Tk86::x11_selection_owner ( '.', $selection );
    return defined($owner) && $owner ? 0 + $owner : undef;
}

sub SelectionHandle {
    my $widget = shift;
    return $widget->SelectionHandle (@_) if blessed ($widget) && $widget->can ('SelectionHandle');
    my $command = pop;
    return Tk86::invoke ( 'selection', 'handle', @_, $command );
}

sub FocusChildren {
    my $widget = shift;
    return $widget->children;
}

sub getNextFocus {
    my $widget  = shift;
    my $current = $widget;
    while (1) {
        my $parent   = $current;
        my @children = $current->FocusChildren;
        my $index    = -1;
        while (1) {
            $index++;
            if ( $index < @children ) {
                $current = $children[$index];
                next if $current->toplevel == $current;
                last;
            }
            $current = $parent;
            last if $current->toplevel == $current;
            $parent   = $parent->parent;
            @children = $parent->FocusChildren;
            $index    = lsearch ( \@children, $current );
        }
        return $current if $current == $widget || $current->FocusOK;
    }
}

sub getPrevFocus {
    my $widget  = shift;
    my $current = $widget;
    my @children;
    my $index;
    my $parent;
    while (1) {
        if ( $current->toplevel == $current ) {
            $parent   = $current;
            @children = $current->FocusChildren;
            $index    = scalar @children;
        }
        else {
            $parent   = $current->parent;
            @children = $parent->FocusChildren;
            $index    = lsearch ( \@children, $current );
        }
        while ( $index > 0 ) {
            $index--;
            $current = $children[$index];
            next if $current->toplevel == $current;
            $parent   = $current;
            @children = $parent->FocusChildren;
            $index    = scalar @children;
        }
        $current = $parent;
        return $current if $current == $widget || $current->FocusOK;
    }
}

sub focusNext {
    my $widget = shift;
    my $next   = $widget->getNextFocus;
    $next->tabFocus if $next;
    return;
}

sub focusPrev {
    my $widget = shift;
    my $prev   = $widget->getPrevFocus;
    $prev->tabFocus if $prev;
    return;
}

sub FocusOK {
    my $widget = shift;
    my $value;
    eval { $value = $widget->cget ('-takefocus') };
    if ( !$@ && defined $value ) {
        return 0 if $value eq '0';
        return $widget->winfo ('viewable') ? 1 : 0 if $value eq '1';
        if ($value) {
            my $result = eval { $widget->$value () };
            return $result if defined $result;
        }
    }
    return 0 unless $widget->winfo ('viewable');
    eval { $value = $widget->cget ('-state') };
    return 0 if !$@ && defined $value && $value eq 'disabled';
    my $bindings = '';
    $bindings .= eval { Tk86::invoke ( 'bind', $widget->PathName ) } // '';
    $bindings .= "\n" . ( eval { Tk86::invoke ( 'bind', ref($widget) ) } // '' );
    return scalar grep { /Key|Focus/ } split /\n/, $bindings;
}

sub EnterFocus {
    my $widget = shift;
    return unless $widget;
    my $event = $widget->XEvent;
    return unless $event;
    my $detail = eval { $event->d } // ( ref($event) eq 'HASH' ? $event->{d} : '' );
    $widget->tabFocus
        if defined($detail)
        && ( $detail eq 'NotifyAncestor'
        || $detail eq 'NotifyNonlinear'
        || $detail eq 'NotifyInferior' );
    return;
}

sub tabFocus {
    my $widget = shift;
    return $widget->tabFocus;
}

sub focusFollowsMouse {
    my $widget = shift;
    $widget->bindAll (
        '<Enter>',
        sub {
            my ($target) = @_;
            $target->EnterFocus if ref($target);
            return;
        }
    );
    return;
}

sub _adapt_path_to_os {
    my %args = @_;
    for my $option (qw(-initialfile -initialdir)) {
        next unless defined $args{$option};
        $args{$option} =~ s#\\#/#g if $^O ne 'MSWin32';
    }
    return %args;
}

sub DialogWrapper {
    my ( $method, $kind, %args ) = @_;
    my $created = 0;
    my $parent  = delete $args{-parent};
    if ( defined $parent ) {
        $args{-popover} = $parent;
    }
    else {
        require Tk86::MainWindow;
        $parent = Tk86::MainWindow->new;
        $parent->withdraw;
        $created = 1;
    }
    my $mw    = $parent->toplevel;
    my $class = "Tk86::$method";
    require "Tk86/$method.pm";
    my $dialog = $mw->{$kind};
    if ( defined($dialog) && eval { $dialog->Exists } ) {
        $dialog->configure (%args) if %args;
    }
    else {
        $mw->{$kind} = $dialog = $class->new ( $mw, %args );
    }
    my $want = wantarray;
    my ( @result, $scalar );
    my $ok = eval {
        if   ($want) { @result = $dialog->Show }
        else         { $scalar = $dialog->Show }
        1;
    };
    my $error = $@;
    delete $mw->{$kind}
        if defined $kind && !eval { $dialog->Exists };
    eval { $parent->destroy } if $created && eval { $parent->Exists };
    die $error unless $ok;
    return $want ? @result : $scalar;
}

sub ColorDialog {
    my ( $kind, %args ) = @_;
    return DialogWrapper ( 'ColorDialog', $kind, %args );
}

sub DirDialog {
    my ( $kind, %args ) = @_;
    return DialogWrapper ( 'DirTreeDialog', $kind, %args );
}

sub FDialog {
    my ( $kind, %args ) = @_;
    require Tk86::FBox;
    return Tk86::FBox::FDialog ( $kind, %args );
}

sub MessageBox {
    my ( $kind, %args ) = @_;
    my $parent = delete $args{-parent};
    $args{-icon}    = delete $args{-bitmap} if exists $args{-bitmap} && !exists $args{-icon};
    $args{-message} = delete $args{-text}   if exists $args{-text}   && !exists $args{-message};
    my $type = delete $args{-type};
    if ( defined $type ) {
        my $normalized = lc $type;
        $normalized = 'okcancel' if $normalized eq 'okcancel' || $normalized eq 'ok_cancel';
        $normalized = 'yesno'    if $normalized eq 'yesno'    || $normalized eq 'yes_no';
        $normalized = 'yesnocancel'
            if $normalized eq 'yesnocancel' || $normalized eq 'yes_no_cancel';
        $normalized = 'retrycancel' if $normalized eq 'retrycancel';
        $args{-type} = $normalized
            if $normalized =~ /\A(?:ok|okcancel|yesno|yesnocancel|retrycancel|abortretryignore)\z/;
    }
    $args{-default} = lc $args{-default} if defined $args{-default};
    $parent ||= Tk86::MainWindow->new;
    my $box    = $parent->MsgBox (%args);
    my $answer = $box->Show;
    $box->destroy if $box && eval { $box->Exists };
    return $answer;
}

sub messageBox {
    my ( $widget, %args ) = @_;
    $args{-message} = delete $args{-text} if exists $args{-text} && !exists $args{-message};
    $args{-type}    = lc( $args{-type} // 'ok' );
    $args{-default} = lc $args{-default} if exists $args{-default};
    require Tk86::Tk;
    my $result = Tk86::Tk->messageBox ( -parent => $widget, %args );
    return ucfirst $result;
}

sub getOpenFile {
    my ( $widget, %args ) = @_;
    require Tk86::Tk;
    return Tk86::Tk->getOpenFile ( -parent => $widget, %args );
}

sub getSaveFile {
    my ( $widget, %args ) = @_;
    require Tk86::Tk;
    return Tk86::Tk->getSaveFile ( -parent => $widget, %args );
}

sub chooseColor {
    my ( $widget, %args ) = @_;
    require Tk86::Tk;
    return Tk86::Tk->chooseColor ( -parent => $widget, %args );
}

sub chooseDirectory {
    my ( $widget, %args ) = @_;
    require Tk86::Tk;
    return Tk86::Tk->chooseDirectory ( -parent => $widget, %args );
}

*Tk86::MotifFDialog = \&FDialog;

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
