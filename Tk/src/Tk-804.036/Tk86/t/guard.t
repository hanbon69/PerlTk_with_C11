use v5.44;
use Test::More;
use TkBackendGuard;

ok ( TkBackendGuard::claim ('Tk86'), 'first claim succeeds' );
ok ( TkBackendGuard::claim ('Tk86'), 'same backend may be claimed again' );
is ( TkBackendGuard::owner (), 'Tk86', 'owner remains Tk86' );

my $claimed = eval { TkBackendGuard::claim ('Tk'); 1 };
ok   ( !$claimed, 'different backend is rejected' );
like ( $@, qr/mutually exclusive/, 'guard error is explicit' );

done_testing ();
