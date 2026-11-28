use v5.44;
use Test::More;

use Tk::Tk86;
is ( TkBackendGuard::owner (), 'Tk86', 'Tk86 claims the backend' );

my $loaded = eval { require Tk; 1 };
ok ( !$loaded, 'Tk cannot load after Tk86' );
like (
    $@,
    qr/mutually exclusive: Tk86 is already loaded; cannot load Tk/,
    'clear Tk86-first error'
);

done_testing ();
