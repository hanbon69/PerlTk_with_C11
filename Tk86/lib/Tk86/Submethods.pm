package Tk86::Submethods;
use v5.44;

sub import ( $class, @spec ) {
    my $package = caller(0);
    while (@spec) {
        my $method = shift @spec;
        my $subs   = shift @spec;
        my $full   = $package . '::' . $method;
        for my $sub ( @{$subs} ) {
            my ($suffix) = $sub =~ /(\w+)\z/;
            no strict 'refs';
            my $generated = $full . ucfirst($suffix);
            next if defined &{$generated};
            *{$generated} = sub { shift->$full ( $sub, @_ ) };
        }
    }
    return;
}

sub Direct ( $class, @spec ) {
    my $package = caller(0);
    while (@spec) {
        my $method = shift @spec;
        my $subs   = shift @spec;
        my $full   = $package . '::' . $method;
        for my $sub ( @{$subs} ) {
            no strict 'refs';
            my $generated = $package . '::' . $sub;
            next if defined &{$generated};
            *{$generated} = sub { shift->$full ( $sub, @_ ) };
        }
    }
    return;
}

1;
