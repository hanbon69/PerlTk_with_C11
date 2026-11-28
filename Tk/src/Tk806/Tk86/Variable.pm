package Tk::Tk86::Variable;
use v5.44;
use utf8;
use Carp;
use Scalar::Util qw(refaddr weaken);
use Tk::Tk86     ();

my %VARIABLES;
my %NAMES;
my $NEXT_ID = 0;

sub new ( $class, $target ) {
    croak ("Tk86 variable target must be a scalar reference")
        unless ref($target) eq 'SCALAR';

    my $key = refaddr ($target);
    if ( my $existing = $VARIABLES{$key} ) {
        return $existing->Acquire if !$existing->{_destroyed};
    }

    my $name = '::perlVar' . $NEXT_ID++;
    my $self = tie( $$target, $class, $target, $name );
    my $ok   = eval { Tk::Tk86::variableCreate ( $name, $$target, $self ); 1 };
    if ( !$ok ) {
        my $error = $@;
        untie($$target) if defined( tied($$target) );
        delete( $NAMES{$name} );
        croak ($error);
    }
    $VARIABLES{$key} = $self;
    weaken ( $VARIABLES{$key} );
    return $self->Acquire;
}

sub Lookup ( $class, $name ) {
    return $NAMES{$name};
}

sub TIESCALAR ( $class, $target, $name ) {
    my $self = bless {
        _target    => $target,
        _name      => $name,
        _value     => $$target,
        _refs      => 0,
        _syncing   => 0,
        _destroyed => 0,
    }, $class;
    $NAMES{$name} = $self;
    weaken ( $NAMES{$name} );
    return $self;
}

sub FETCH ($self) {
    return $self->{_value};
}

sub STORE ( $self, $value ) {
    return $value if $self->{_syncing} || $self->{_destroyed};
    my $previous = $self->{_value};
    $self->{_value}   = $value;
    $self->{_syncing} = 1;
    my $ok    = eval { Tk::Tk86::variableSet ( $self->{_name}, $value ); 1 };
    my $error = $@;
    $self->{_syncing} = 0;
    if ( !$ok ) {
        $self->{_value} = $previous;
        croak ($error);
    }
    return $value;
}

sub _store_from_tcl ( $self, $value ) {
    return if $self->{_syncing} || $self->{_destroyed};
    $self->{_value} = $value;
    return;
}

sub Acquire ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    $self->{_refs}++;
    return $self;
}

sub Release ($self) {
    return if $self->{_destroyed};
    if ( --$self->{_refs} > 0 ) {
        return;
    }
    if ( $self->{_refs} < 0 ) {
        $self->{_refs} = 0;
        croak ("Tk86 variable released too many times");
    }

    my $target = $self->{_target};
    {
        no warnings 'untie';
        untie($$target);
    }
    $$target = $self->{_value};
    Tk::Tk86::variableDestroy ( $self->{_name}, $self );
    delete( $NAMES{ $self->{_name} } );
    delete( $VARIABLES{ refaddr ($target) } );
    $self->{_destroyed} = 1;
    $self->{_target}    = undef;
    return;
}

sub Name ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    return $self->{_name};
}

sub Ref ($self) {
    croak ("Tk86 variable is destroyed") if $self->{_destroyed};
    return $self->{_target};
}

sub Get ($self) {
    return $self->FETCH;
}

sub Set ( $self, $value ) {
    ${ $self->{_target} } = $value;
    return $value;
}

sub DESTROY ($self) { return }

1;
