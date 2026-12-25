package Tk86::Ttk::Style;
use v5.44;
use Carp      ();
use Tk86      ();
use Tk86::Ttk ();

sub new ( $class, $name ) {
    Tk86::Ttk->require_ttk;
    return bless { _name => $name }, $class;
}

sub Name ($self) { return $self->{_name} }

sub configure ( $self, @args ) {
    if ( !@args ) {
        return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'configure', $self->{_name} ) );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::splitList (
            Tk86::invoke ( 'ttk::style', 'configure', $self->{_name}, $args[0] ) );
    }
    Carp::croak  ('odd number of arguments to style configure') if @args % 2;
    Tk86::invoke ( 'ttk::style', 'configure', $self->{_name}, Tk86::Widget::_options (@args) );
    return $self;
}

sub map ( $self, @args ) {
    if ( !@args ) {
        return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'map', $self->{_name} ) );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'map', $self->{_name}, $args[0] ) );
    }
    Carp::croak  ('odd number of arguments to style map') if @args % 2;
    Tk86::invoke ( 'ttk::style', 'map', $self->{_name}, Tk86::Widget::_options (@args) );
    return $self;
}

sub lookup ( $self, $option, $state = undef, $default = undef ) {
    my @args = ( 'ttk::style', 'lookup', $self->{_name}, $option );
    if ( defined($default) ) {
        push @args, Tk86::Widget::_tcl_value ( defined($state) ? $state : '' );
        push @args, Tk86::Widget::_tcl_value ($default);
    }
    elsif ( defined($state) ) {
        push @args, Tk86::Widget::_tcl_value ($state);
    }
    return Tk86::invoke (@args);
}

sub layout ( $self, @args ) {
    if (@args) {
        Tk86::invoke ( 'ttk::style', 'layout', $self->{_name},
            map { Tk86::Widget::_tcl_value ($_) } @args );
        return $self;
    }
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'layout', $self->{_name} ) );
}

sub _parse_layout_tree ($raw) {
    my @tokens = Tk86::splitList ($raw);
    my @rows;
    my $index = 0;
    while ( $index < @tokens ) {
        my @row = ( $tokens[ $index++ ] );
        while ( $index < @tokens && defined( $tokens[$index] ) && $tokens[$index] =~ /\A-/ ) {
            my $option = $tokens[ $index++ ];
            my $value  = $index < @tokens ? $tokens[ $index++ ] : '';
            $value = _parse_layout_tree ($value) if $option eq '-children';
            push @row, $option, $value;
        }
        push @rows, \@row;
    }
    return \@rows;
}

sub layoutTree ($self) {
    my $raw  = Tk86::invoke ( 'ttk::style', 'layout', $self->{_name} );
    my $rows = _parse_layout_tree ($raw);
    return wantarray ? @{$rows} : $rows;
}

sub elementNames ($self) {
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'element', 'names' ) );
}

sub elementCreate ( $self, $name, @args ) {
    Tk86::invoke ( 'ttk::style', 'element', 'create', $name,
        map { Tk86::Widget::_tcl_value ($_) } @args );
    return $name;
}

sub elementConfigure ( $self, $name, @args ) {
    Carp::croak ('ttk element options does not accept option arguments')
        if @args;
    return Tk86::splitList ( Tk86::invoke ( 'ttk::style', 'element', 'options', $name ) );
}

sub elementOptions ( $self, $name, @args ) {
    return $self->elementConfigure ( $name, @args );
}

1;
