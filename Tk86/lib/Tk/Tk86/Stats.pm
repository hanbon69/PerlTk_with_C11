package Tk::Tk86::Stats;
use v5.44;
use Time::HiRes ();

my ( $LAST_USER, $LAST_SYSTEM ) = ( 0, 0 );

sub stats {
    my ($label) = @_;
    my @times   = Time::HiRes::gettimeofday ();
    my $now     = $times[0] + $times[1] / 1_000_000;
    my ( $user, $system ) = ( $now, 0 );
    my $delta = $now - ( $LAST_USER + $LAST_SYSTEM );
    ( $LAST_USER, $LAST_SYSTEM ) = ( $user, $system );
    print sprintf( ' dt=%4.2f', $delta ) . ' ' . ( $label // '' ) . "\n";
    return;
}

sub import {
    stats ( $_[1] );
    return;
}

1;
