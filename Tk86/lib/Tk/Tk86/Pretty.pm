package Tk::Tk86::Pretty;
use v5.44;
use Exporter qw(import);
our @EXPORT = qw(Pretty PrintArgs);

sub pretty_list {
    return join ',', map { Pretty ($_) } @_;
}

sub Pretty {
    return pretty_list (@_) if @_ > 1;
    my $value = shift;
    return 'undef' unless defined($value);
    return $value  unless ref($value);
    my $type = ref($value);
    return '[' . pretty_list ( @{$value} ) . ']' if $type eq 'ARRAY';
    if ( $type eq 'HASH' ) {
        return
            '{'
            . join( ',', map { $_ . '=>' . Pretty ( $value->{$_} ) } sort keys %{$value} ) . '}';
    }
    return '\\' . Pretty ($$value) if $type eq 'SCALAR' || $type eq 'REF';
    return "$value";
}

sub PrintArgs {
    my $name = ( caller(1) )[3];
    print "$name(" . Pretty (@_) . ")\n";
    return;
}

1;
