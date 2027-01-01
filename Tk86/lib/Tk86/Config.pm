package Tk86::Config;
use v5.44;
use parent 'Exporter';

our $VERSION = '0.01';
our ( $inc, $define, $xlib, $xinc, $gccopt, $win_arch );
@Tk86::Config::EXPORT = qw($VERSION $inc $define $xlib $xinc $gccopt $win_arch);
$inc                  = '';
$define               = '';
$xlib                 = '';
$xinc                 = '';
$gccopt               = '';
$win_arch             = 'x';

1;
