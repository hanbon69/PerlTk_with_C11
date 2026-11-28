use v5.44;
use utf8;
use Test::More;
use Tk::Tk86;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

Tk::Tk86::new ();
my $version = Tk::Tk86::eval ('info patchlevel');
like           ( $version, qr/^8\.6\.\d+$/, 'upstream Tcl 8.6.x version' );
Tk::Tk86::eval ('label .label -text {한글 Tk 8.6}; pack .label; update');
cmp_ok         ( Tk::Tk86::eval ('winfo width .label'), '>', 0, 'Tk label realized' );
my $reply =
    Tk::Tk86::call ( sub ( $command, @args ) { return join( ':', @args ) }, 'one', 'two', '한글', );
is                ( $reply, 'one:two:한글', 'Perl callback argument and result conversion' );
Tk::Tk86::destroy ();
done_testing      ();
