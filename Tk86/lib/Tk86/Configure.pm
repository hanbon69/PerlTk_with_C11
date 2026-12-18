package Tk86::Configure;
use v5.44;
use Carp ();

sub new ( $class, @args ) {
    unshift @args, 'configure', 'cget' if @args < 3;
    return bless \@args, $class;
}

sub _strip_option_arg ( $fixed, @args ) {
    if ( @{$fixed} && @args >= 1 && defined( $args[0] ) && !ref( $args[0] ) && $args[0] =~ /\A-/ ) {
        shift @args;
    }
    return @args;
}

sub cget ( $alias, @args ) {
    my ( $set, $get, $widget, @fixed ) = @{$alias};
    @args = _strip_option_arg ( \@fixed, @args );
    return $widget->$get ( @fixed, @args );
}

sub configure ( $alias, @args ) {
    my ( $set, $get, $widget, @fixed ) = @{$alias};
    @args = _strip_option_arg ( \@fixed, @args );
    my @result = $widget->$set ( @fixed, @args );
    return wantarray ? @result : $result[0];
}

{
    no warnings 'once';
    *TIESCALAR = \&new;
    *TIEHASH   = \&new;
}

sub FETCH ( $alias, @args ) {
    my ( $set, $get, $widget, @fixed ) = @{$alias};
    return $widget->$get ( @fixed, @args );
}

sub STORE ( $alias, @args ) {
    my ( $set, $get, $widget, @fixed ) = @{$alias};
    $widget->$set ( @fixed, @args );
    return;
}

1;
