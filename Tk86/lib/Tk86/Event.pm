package Tk86::Event;
use v5.44;
use utf8;
use Exporter qw(import);
use Tk86     ();

our $VERSION    = '4.040';
our $XS_VERSION = '80600';

our @EXPORT_OK = qw(
    $XS_VERSION DONT_WAIT WINDOW_EVENTS FILE_EVENTS
    TIMER_EVENTS IDLE_EVENTS ALL_EVENTS
);

use constant {
    DONT_WAIT     => 2,
    WINDOW_EVENTS => 4,
    FILE_EVENTS   => 8,
    TIMER_EVENTS  => 16,
    IDLE_EVENTS   => 32,
    ALL_EVENTS    => ~2,
};

require Tk86::Event::IO;

1;
