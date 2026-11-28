package Tk::Tk86;
use v5.44;
use XSLoader;

our $VERSION = '0.01';

BEGIN {
    require TkBackendGuard;
    TkBackendGuard::claim ('Tk86');
    if ( my $prefix = $ENV{TK86_PREFIX} ) {
        $ENV{TK_LIBRARY}  //= "$prefix/lib/tk8.6";
        $ENV{TCL_LIBRARY} //= "$prefix/lib/tcl8.6";
    }
}

XSLoader::load ( __PACKAGE__, $VERSION );
1;
