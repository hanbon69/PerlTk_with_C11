use v5.44;
use Test::More;

use Tk::Tk86;
my $loaded = eval { require Tk::Event; 1 };
ok   ( !$loaded, 'legacy Event cannot load after Tk86' );
like ( $@, qr/mutually exclusive/, 'direct Event load is guarded' );

done_testing ();
