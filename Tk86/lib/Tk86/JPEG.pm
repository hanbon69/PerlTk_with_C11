package Tk86::JPEG;
use v5.44;
use utf8;
require DynaLoader;
use Tk86 ();

our $VERSION    = '4.003';
our $XS_VERSION = $Tk86::VERSION;
our @ISA        = qw(DynaLoader);

require Tk86::Image;
require Tk86::Photo;

1;

__END__

=head1 NAME

Tk86::JPEG - JPEG loader compatibility module for Tk86::Photo

=head1 SYNOPSIS

  use Tk86;
  use Tk86::JPEG;

  my $image = $widget->Photo ( -format => 'jpeg', -file => 'something.jpg' );

=head1 DESCRIPTION

JPEG reading and writing are provided by C<Tk86::Photo> through the
bundled or system JPEG library.  This module preserves the legacy
C<Tk::JPEG> loader module contract for applications that load the format
module explicitly.

=cut
