package Tk86::Xrm;
use v5.44;
use Carp ();
use Tk86 ();

my @RESOURCES;
my $NEXT_SEQUENCE = 0;

my %PRIORITY = (
    widgetdefault => 20,
    startupfile   => 40,
    userdefault   => 60,
    interactive   => 80,
);

sub _priority_value ($priority) {
    $priority //= 'interactive';
    return 0 + $priority if $priority =~ /\A\d+\z/;
    my $key = lc($priority);
    for my $name (qw(widgetdefault startupfile userdefault interactive)) {
        return $PRIORITY{$name}
            if length($key) && index( $name, $key ) == 0;
    }
    Carp::croak ("invalid Tk86 option priority: $priority");
}

sub _pattern_matches ( $pattern, $name, $class_name = undef ) {
    my @parts = grep { length } split /[.*]+/, lc($pattern);
    return 0 unless @parts;
    my $option = pop @parts;
    return 0 unless $option eq lc($name);
    return 1 unless @parts;
    return 0 unless defined($class_name) && length($class_name);
    my $class = lc($class_name);
    return scalar grep { $_ eq $class } @parts;
}

sub get ( $class, $name, $class_name = undef, $default = undef ) {
    my $best;
    for my $resource (@RESOURCES) {
        next unless _pattern_matches ( $resource->{pattern}, $name, $class_name );
        if (
              !$best
            || $resource->{priority} > $best->{priority}
            || (   $resource->{priority} == $best->{priority}
                && $resource->{sequence} > $best->{sequence} )
            )
        {
            $best = $resource;
        }
    }
    return $best->{value} if $best;

    my $query_class = defined($class_name) && length($class_name) ? $class_name : $name;
    my $value       = eval { Tk86::invoke ( 'option', 'get', '.', $name, $query_class ) };
    return defined($value) && length($value) ? $value : $default;
}

sub Get ( $class, @args ) { return $class->get (@args) }

sub add ( $class, $pattern, $value, $priority = undef ) {
    my $numeric = _priority_value ($priority);
    Tk86::invoke ( 'option', 'add', $pattern, $value, $numeric );
    push @RESOURCES,
        {
        pattern  => $pattern,
        value    => $value,
        priority => $numeric,
        sequence => ++$NEXT_SEQUENCE,
        };
    return;
}

sub Add ( $class, @args ) { return $class->add (@args) }

sub clear ( $class, $pattern = undef ) {
    if ( defined($pattern) ) {
        @RESOURCES = grep { $_->{pattern} ne $pattern } @RESOURCES;
    }
    else {
        @RESOURCES = ();
    }
    Tk86::invoke ( 'option', 'clear' );
    for my $resource (@RESOURCES) {
        Tk86::invoke ( 'option', 'add', $resource->{pattern}, $resource->{value},
            $resource->{priority} );
    }
    return $class;
}

1;
