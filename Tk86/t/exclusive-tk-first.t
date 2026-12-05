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

require Tk;
is ( TkBackendGuard::owner (), 'Tk', 'Tk claims the backend' );

my $loaded = eval { require Tk::Tk86; 1 };
ok   ( !$loaded, 'Tk86 cannot load after Tk' );
like ( $@, qr/mutually exclusive: Tk is already loaded; cannot load Tk86/, 'clear Tk-first error' );

done_testing ();
