package Tk::Tk86::WidgetOptions;
use v5.44;
use Carp ();

my %OPTIONS;

sub register {
    my ( $class, @names ) = @_;
    for my $name (@names) {
        Carp::croak ("widget option must start with -: '$name'") unless $name =~ /\A-/;
        $OPTIONS{$class}{$name} = 1;
    }
    return $class;
}

sub names {
    my ($class) = @_;
    my %seen;
    my @names;
    my @queue = ($class);
    while (@queue) {
        my $current = shift @queue;
        for my $name ( sort keys %{ $OPTIONS{$current} // {} } ) {
            push @names, $name unless $seen{$name}++;
        }
        no strict 'refs';
        push @queue, @{"${current}::ISA"};
    }
    return @names;
}

sub registered ( $class, $name ) {
    return scalar grep { $_ eq $name } names ($class);
}

1;
