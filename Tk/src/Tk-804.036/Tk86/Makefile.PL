use v5.44;
use Config;
use ExtUtils::MakeMaker;

die "Perl 5.44 or newer is required\n" if $] < 5.044;

my $prefix = $ENV{TK86_PREFIX}
    or die "TK86_PREFIX must point to a Tcl/Tk 8.6 development prefix\n";
die "Tcl/Tk 8.6 prefix not found: $prefix\n"
    unless -f "$prefix/include/tcl.h" && -f "$prefix/include/tk.h";

my $libs =
    "-L$prefix/lib -Wl,-rpath,$prefix/lib " . "-ltk8.6 -ltcl8.6 -lX11 -lXft -lfontconfig -lm";

WriteMakefile (
    NAME    => 'Tk::Tk86',
    VERSION => '0.01',
    XS      => { 'Tk86.xs' => 'Tk86.c' },
    PM      => {
        '../TkBackendGuard.pm' => '$(INST_LIB)/TkBackendGuard.pm',
        'Tk86.pm'              => '$(INST_LIB)/Tk/Tk86.pm',
    },
    INC       => "-I$prefix/include -I$Config{archlibexp}/CORE",
    LIBS      => [$libs],
    CCFLAGS   => '-std=gnu11 -Wall -O2',
    LDDLFLAGS => '-shared',
    PREREQ_PM => { 'TkBackendGuard' => 0 },
);
