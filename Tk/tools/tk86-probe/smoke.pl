#!/usr/bin/env perl
use v5.44;
use utf8;
use Tk86Probe;

my $prefix = $ENV{TK86_PREFIX} // "$ENV{HOME}/.local/tcltk-8.6.18";
$ENV{TK_LIBRARY}  //= "$prefix/lib/tk8.6";
$ENV{TCL_LIBRARY} //= "$prefix/lib/tcl8.6";

Tk86Probe::new ();
my $version = Tk86Probe::eval ('info patchlevel');
die "unexpected Tcl version: $version\n" unless $version =~ /^8\.6\.\d+$/;

Tk86Probe::eval ('label .label -text {한글 Tk 8.6} -font {D2Coding 12}; pack .label; update');
my $width = Tk86Probe::eval ('winfo width .label');
die "label was not realized\n" unless $width > 0;

my $reply = Tk86Probe::callback ( sub ($command) { return "callback-$command" } );
die "callback failed: $reply\n" unless $reply eq 'callback-perl-callback';

Tk86Probe::destroy ();
say "TK86 PROBE OK: Tcl $version, width=$width, callback=$reply";
