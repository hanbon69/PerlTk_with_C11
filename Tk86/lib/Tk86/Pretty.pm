package Tk86::Pretty;
use v5.44;
use Exporter qw(import);
our @EXPORT = qw(Pretty PrintArgs);

sub pretty_list {
    return join ',', map { Pretty ($_) } @_;
}

sub Pretty {
    return pretty_list (@_) if @_ > 1;
    my $obj = shift;
    return 'undef' unless defined($obj);
    my $type = "$obj";
    return $type
        if $type =~ /=HASH/
        && ref($obj)
        && exists $obj->{"_Tcl_CmdInfo_\0"};
    my $result = '';
    if ( ref($obj) ) {
        my $class;
        if ( $type =~ /^([^=]+)=(.*)$/ ) {
            $class = $1;
            $type  = $2;
            $result .= 'bless(';
        }
        if ( $type =~ /^ARRAY/ ) {
            $result .= '[' . pretty_list ( @{$obj} ) . ']';
        }
        elsif ( $type =~ /^HASH/ ) {
            $result .= '{';
            if ( %{$obj} ) {
                $result .= join ',', map { $_ . '=>' . Pretty ( $obj->{$_} ) } sort keys %{$obj};
            }
            $result .= '}';
        }
        elsif ( $type =~ /^REF/ ) {
            $result .= '\\' . Pretty ($$obj);
        }
        elsif ( $type =~ /^SCALAR/ ) {
            $result .= Pretty ($$obj);
        }
        else {
            $result .= $type;
        }
        $result .= ",$class)" if defined($class);
    }
    else {
        if (   $obj =~ /^-?[0-9]+(.[0-9]*(e[+-][0-9]+)?)?$/
            || $obj =~ /^[A-Z_][A-Za-z_0-9]*$/
            || $obj =~ /^[a-z_][A-Za-z_0-9]*[A-Z_][A-Za-z_0-9]*$/ )
        {
            $result .= $obj;
        }
        else {
            $result .= "'" . $obj . "'";
        }
    }
    return $result;
}

sub PrintArgs {
    my $name = ( caller(1) )[3];
    print "$name(" . Pretty (@_) . ")\n";
    return;
}

1;
