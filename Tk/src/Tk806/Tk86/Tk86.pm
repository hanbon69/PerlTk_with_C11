package Tk::Tk86;
use v5.44;
use Carp;
use XSLoader;
use Tk::Tk86::Binary ();

our $VERSION = '0.01';
my %AFTER_CALLBACKS;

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
    resetVariables      ();
    resetAfterCallbacks ();
    _destroy ();
    return;
}

XSLoader::load ( __PACKAGE__, $VERSION );
1;
