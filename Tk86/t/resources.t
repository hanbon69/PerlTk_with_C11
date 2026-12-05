use v5.44;
use Test::More;
use Tk86::Resources ();

my $image = Tk86::Resources::image_path ('tk86-icon.gif');
ok   ( -f $image, 'image resource is packaged' );
like ( $image, qr{/images/tk86-icon\.gif\z}, 'image resource path ends with its file name' );

my $demo = Tk86::Resources::demo_path ('tk86-demo.pl');
ok   ( -f $demo, 'demo resource is packaged' );
like ( $demo, qr{/demos/tk86-demo\.pl\z}, 'demo resource path ends with its file name' );

ok   ( !eval { Tk86::Resources::image_path ('../outside.gif') }, 'image path rejects directories' );
like ( $@, qr/requires a file name/, 'invalid image path reports an error' );

done_testing ();
