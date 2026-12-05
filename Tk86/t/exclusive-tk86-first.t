use v5.44;
use Test::More;

sub guarded_module_available ($module) {
    my $file = $module =~ s{::}{/}gr . '.pm';
    for my $dir (@INC) {
        next if ref($dir);
        my $path = "$dir/$file";
        next unless -f $path;
        open( my $fh, '<', $path ) or next;
        local $/;
        my $source = <$fh>;
        close($fh);
        return 1 if defined($source) && $source =~ /TkBackendGuard/;
    }
    return 0;
}

plan skip_all => 'guard-enabled legacy Tk is not installed'
    unless guarded_module_available ('Tk');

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
