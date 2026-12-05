package Tk::Tk86::Ttk::Widget;
use v5.44;
use Carp;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86      ();
use Tk::Tk86::Ttk ();

sub new ( $class, $parent, %args ) {
    croak ("parent must be a Tk::Tk86::Widget")
        unless blessed ($parent) && $parent->isa ('Tk::Tk86::Widget');
    Tk::Tk86::Ttk->require_ttk;
    my ($name)   = $class =~ /([^:]+)$/;
    my $command  = 'ttk::' . lcfirst($name);
    my $pathName = 'ttk' . $name;
    return $class->_create ( $parent, $command, $pathName, %args );
}

sub state ( $self, @args ) {
    return $self->_invoke_parts ( 'state', @args );
}

sub instate ( $self, @args ) {
    return $self->_invoke_parts ( 'instate', @args );
}

sub identify ( $self, @args ) {
    return $self->_invoke_parts ( 'identify', @args );
}

1;
