use v5.44;
use Test::More;

require Tk;
is ( TkBackendGuard::owner (), 'Tk', 'Tk claims the backend' );

my $loaded = eval { require Tk::Tk86; 1 };
ok   ( !$loaded, 'Tk86 cannot load after Tk' );
like ( $@, qr/mutually exclusive: Tk is already loaded; cannot load Tk86/, 'clear Tk-first error' );

done_testing ();
