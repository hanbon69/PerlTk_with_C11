package Tk::Tk86::Configure;
use v5.44;
use Carp ();

sub new ( $class, @args ) {
    unshift @args, 'configure', 'cget' if @args < 3;
    return bless \@args, $class;
}

sub cget ( $alias, @args ) {
    my ( $set, $get, $widget, @fixed ) = @{$alias};
    return $widget->$get ( @fixed, @args );
}

sub configure ( $alias, @args ) {
    my ( $set, $get, $widget, @fixed ) = @{$alias};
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
