use strict;
use warnings;
use Config;
use ExtUtils::MakeMaker;

die "Perl 5.44 or newer is required\n" if $] < 5.044;

my $prefix = $ENV{TK86_PREFIX} || "$ENV{HOME}/.local/tcltk-8.6.18";
die "Tcl/Tk 8.6 prefix not found: $prefix\n"
    unless -f "$prefix/include/tcl.h" && -f "$prefix/include/tk.h";

my $libs =
    "-L$prefix/lib -Wl,-rpath,$prefix/lib " . "-ltk8.6 -ltcl8.6 -lX11 -lXft -lfontconfig -lm";

WriteMakefile (
    NAME      => 'Tk86Probe',
    VERSION   => '0.01',
    XS        => { 'Tk86Probe.xs' => 'Tk86Probe.c' },
    INC       => "-I$prefix/include -I$Config{archlibexp}/CORE",
    LIBS      => [$libs],
    CCFLAGS   => '-std=gnu11 -Wall -O2',
    LDDLFLAGS => '-shared',
);
