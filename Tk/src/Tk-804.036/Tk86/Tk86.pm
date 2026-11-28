package Tk::Tk86;
use strict;
use warnings;
use XSLoader;

our $VERSION = '0.01';

BEGIN {
    if ( my $prefix = $ENV{TK86_PREFIX} ) {
        $ENV{TK_LIBRARY}  //= "$prefix/lib/tk8.6";
        $ENV{TCL_LIBRARY} //= "$prefix/lib/tcl8.6";
    }
}

XSLoader::load ( __PACKAGE__, $VERSION );
1;
