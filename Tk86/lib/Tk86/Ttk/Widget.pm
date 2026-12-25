package Tk86::Ttk::Widget;
use v5.44;
use Carp;
use parent 'Tk86::Widget';
use Tk86      ();
use Tk86::Ttk ();

sub new ( $class, $parent, %args ) {
    croak ("parent must be a Tk86::Widget")
        unless blessed ($parent) && $parent->isa ('Tk86::Widget');
    Tk86::Ttk->require_ttk;
    my ($name)   = $class =~ /([^:]+)$/;
    my $command  = 'ttk::' . lcfirst($name);
    my $pathName = 'ttk' . $name;
    return $class->_create ( $parent, $command, $pathName, %args );
}

sub state ( $self, @args ) {
    return Tk86::splitList ( $self->_invoke_parts ( 'state', @args ) );
}

sub instate ( $self, $statespec, @script ) {
    if ( @script && ref( $script[0] ) eq 'CODE' ) {
        my $command = Tk86::callback ( $script[0] );
        my ( $result, $error );
        my $ok = eval {
            $result =
                $self->_invoke_parts ( 'instate', $statespec, $command, @script[ 1 .. $#script ] );
            1;
        };
        $error = $@ unless $ok;
        Tk86::callbackDelete ($command);
        die $error if !$ok;
        return $result;
    }
    return $self->_invoke_parts ( 'instate', $statespec, @script );
}

sub identify ( $self, @args ) {
    return $self->_invoke_parts ( 'identify', @args );
}

1;
