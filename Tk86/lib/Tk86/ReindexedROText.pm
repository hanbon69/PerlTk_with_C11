package Tk86::ReindexedROText;
use v5.44;
use parent 'Tk86::ReindexedText';
use Tk86 ();

sub _option_meta ($self) {
    my $meta = $self->SUPER::_option_meta;
    return {
        %{$meta},
        '-background' => [ undef, undef, undef ],
        '-foreground' => [ undef, undef, undef ],
    };
}

sub new ( $class, $parent, %args ) {
    $args{-state} //= 'disabled';
    return $class->SUPER::new ( $parent, %args );
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    require Tk86::ROText;
    return Tk86::ROText::ClassInit ( $class, $mw );
}

sub clipEvents ($self) {
    require Tk86::ROText;
    return Tk86::ROText::clipEvents ($self);
}

sub menu ( $self, @args ) {
    require Tk86::ROText;
    return Tk86::ROText::menu ( $self, @args );
}

1;
