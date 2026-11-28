use strict;
use warnings;
use Test::More;
use Tk::Tk86;

if ( !$ENV{DISPLAY} ) {
    plan skip_all => 'DISPLAY is required for Tk 8.6';
}

Tk::Tk86::new  ();
is             ( Tk::Tk86::eval ('info patchlevel'), '8.6.18', 'upstream Tcl version' );
Tk::Tk86::eval ('label .label -text {한글 Tk 8.6}; pack .label; update');
cmp_ok         ( Tk::Tk86::eval ('winfo width .label'), '>', 0, 'Tk label realized' );
is (
    Tk::Tk86::call ( sub { shift; return join( ':', @_ ) }, 'one', 'two', '한글' ),
    'one:two:한글',
    'Perl callback argument and result conversion'
);
Tk::Tk86::destroy ();
done_testing      ();
