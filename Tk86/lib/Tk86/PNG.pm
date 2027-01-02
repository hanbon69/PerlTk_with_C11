package Tk86::PNG;
use v5.44;
use utf8;
require DynaLoader;
use Tk86 ();

our $VERSION = '4.004';
our @ISA     = qw(DynaLoader);

require Tk86::Image;
require Tk86::Photo;

1;

__END__

=head1 NAME

Tk86::PNG - PNG loader compatibility module for Tk86::Photo

=head1 SYNOPSIS

  use Tk86;
  use Tk86::PNG;

  my $image = $widget->Photo ( -format => 'png', -file => 'something.png' );

=head1 DESCRIPTION

PNG reading and writing are provided by C<Tk86::Photo> through the Tcl/Tk
PNG image support.  This module preserves the legacy C<Tk::PNG> loader
module contract for applications that load the format module explicitly.

=cut
