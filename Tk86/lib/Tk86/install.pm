package Tk86::install;
use v5.44;
use parent 'Exporter';
use Config;

our $VERSION = '4.004';
our @EXPORT  = qw(installbin);

sub installbin {
    my $prog  = shift @ARGV;
    my $start = $Config{startperl};
    $start =~ s/\Q$Config{perl}\E\z/$prog/ if defined $Config{perl};
    while (@ARGV) {
        my $src = shift @ARGV;
        my $dst = shift @ARGV;
        last unless defined($src) && defined($dst);
        open( my $in, '<', $src ) or die "Cannot open $src:$!";
        my $line = <$in>;
        if ( defined($line) ) {
            $line =~ s/^#!\s*\S+/$start/;
        }
        warn $line          if defined $line;
        chmod( 0755, $dst ) if -f $dst;
        open( my $out, '>', $dst ) or die "Cannot open $dst:$!";
        print "installbin $src => $dst\n";
        while ( defined($line) ) {
            print {$out} $line;
            $line = <$in>;
        }
        close($in);
        close($out);
        chmod( 0555, $dst );
    }
    return;
}

1;
