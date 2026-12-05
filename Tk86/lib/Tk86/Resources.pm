package Tk86::Resources;
use v5.44;
use Carp           ();
use File::Basename qw(dirname);
use File::Spec;

sub share_dir () {
    my $module = $INC{'Tk86/Resources.pm'}
        or Carp::croak ('Tk86::Resources is not loaded from a file');
    my $directory  = dirname ( File::Spec->rel2abs ($module) );
    my @candidates = ($directory);
    push @candidates, dirname ( $candidates[-1] ) for 1 .. 5;
    for my $candidate (@candidates) {
        for my $root ( $candidate, File::Spec->catdir ( $candidate, 'Tk86' ) ) {
            my $images = File::Spec->catdir ( $root, 'images' );
            my $demos  = File::Spec->catdir ( $root, 'demos' );
            return $root if -d $images && -d $demos;
        }
    }
    return $directory;
}

sub image_path ($name) {
    Carp::croak ('Tk86 image resource requires a file name')
        unless defined($name) && length($name) && $name !~ m{[/\\]};
    return File::Spec->catfile ( share_dir (), 'images', $name );
}

sub demo_path ($name) {
    Carp::croak ('Tk86 demo resource requires a file name')
        unless defined($name) && length($name) && $name !~ m{[/\\]};
    return File::Spec->catfile ( share_dir (), 'demos', $name );
}

1;
