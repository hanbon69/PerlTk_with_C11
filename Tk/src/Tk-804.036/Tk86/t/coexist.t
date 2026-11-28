use strict;
use warnings;
use Test::More;
use Tk::Tk86;

if ( !$ENV{DISPLAY} ) {
    plan skip_all => 'DISPLAY is required for Tk 8.6';
}

eval { require Tk; 1 } or plan skip_all => "legacy Tk unavailable: $@";

Tk::Tk86::new  ();
Tk::Tk86::eval ('label .label -text {한글 Tk 8.6}; pack .label; update');
cmp_ok ( Tk::Tk86::eval ('winfo width .label'), '>', 0, 'Tk 8.6 works with legacy Tk loaded' );
is ( Tk::Tk86::call ( sub { shift; return join( ':', @_ ) }, 'legacy', 'coexist' ),
    'legacy:coexist', 'callback works with legacy Tk loaded' );
Tk::Tk86::destroy ();
done_testing      ();
