package Tk::Tk86::Xrm;
use v5.44;
use Tk::Tk86 ();

my %RESOURCES;

sub get ( $class, $name, $class_name = undef, $default = undef ) {
    if ( defined($class_name) && exists $RESOURCES{ lc("$class_name.$name") } ) {
        return $RESOURCES{ lc("$class_name.$name") };
    }
    my @args = ( 'option', 'get', 'Tk::Tk86', $name );
    push @args, $class_name if defined($class_name);
    my $value = eval { Tk::Tk86::invoke (@args) };
    return defined($value) && length($value) ? $value : $default;
}

sub Get ( $class, @args ) { return $class->get (@args) }

sub add ( $class, $pattern, $value, $priority = 20 ) {
    if ( $pattern =~ /\A\*?([A-Za-z0-9_]+)\.([A-Za-z0-9_]+)\z/ ) {
        $RESOURCES{ lc("$1.$2") } = $value;
    }
    Tk::Tk86::invoke ( 'option', 'add', $pattern, $value, $priority );
    return;
}

sub Add ( $class, @args ) { return $class->add (@args) }

sub clear ( $class, $pattern = undef ) {
    Tk::Tk86::invoke ( 'option', 'clear', defined($pattern) ? $pattern : () );
    return;
}

1;
