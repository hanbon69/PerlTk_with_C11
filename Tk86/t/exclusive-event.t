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

plan skip_all => 'guard-enabled legacy Tk::Event is not installed'
    unless guarded_module_available ('Tk::Event');

use Tk::Tk86;
my $loaded = eval { require Tk::Event; 1 };
ok   ( !$loaded, 'legacy Event cannot load after Tk86' );
like ( $@, qr/mutually exclusive/, 'direct Event load is guarded' );

done_testing ();
