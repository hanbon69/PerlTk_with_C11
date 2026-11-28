package Tk::Tk86;
use v5.44;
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

sub splitList ($value) {
    my $list = _split_list ($value);
    return wantarray ? @{$list} : $list;
}

sub busyCurrent () {
    return splitList ( invoke ( 'tk', 'busy', 'current' ) );
}

sub after ( $milliseconds, $callback ) {
    my $command = callback ($callback);
    my $id      = invoke ( 'after', $milliseconds, $command );
    $AFTER_CALLBACKS{$id} = $command;
    return $id;
}

sub afterCancel ($id) {
    invoke ( 'after', 'cancel', $id );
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
    return _main_loop ();
}

sub resetAfterCallbacks () {
    %AFTER_CALLBACKS = ();
    return;
}

XSLoader::load ( __PACKAGE__, $VERSION );
1;
