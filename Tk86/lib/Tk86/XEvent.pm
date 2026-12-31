package Tk86::XEvent;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use overload '""' => 'as_string', fallback => 1;

our $AUTOLOAD;

sub new ( $class, $fields, $mainwindow = undef ) {
    Carp::croak ('XEvent requires an event field hash')
        unless ref($fields) eq 'HASH';
    return bless { fields => { %{$fields} }, mainwindow => $mainwindow }, $class;
}

sub fields ($self) {
    return $self->{fields};
}

sub Info ( $self, $code ) {
    return undef unless defined $code;
    $code =~ s/^%//;
    if ( $code eq 'xy' || $code eq '@' ) {
        my $x = $self->Info ('x');
        my $y = $self->Info ('y');
        return undef unless defined($x) && defined($y);
        return "\@$x,$y";
    }
    return undef unless length($code) == 1;
    my $value = $self->{fields}{$code};
    if ( $code eq 'W' && defined($value) && !ref($value) && $value =~ /^\./ ) {
        my $main   = $self->{mainwindow};
        my $widget = $main ? eval { $main->_find_widget ($value) } : undef;
        return $widget if blessed ($widget);
    }
    return $value;
}

sub xy ($self) {
    return $self->Info ('xy');
}

sub widget ($self) {
    return $self->Info ('W');
}

sub as_string ( $self, @ignored ) {
    my $widget = $self->Info ('W');
    return '' unless defined $widget;
    return $widget->PathName
        if blessed ($widget) && $widget->can ('PathName');
    return "$widget";
}

sub AUTOLOAD {
    my $self = shift;
    my $name = $AUTOLOAD;
    $name =~ s/.*:://;
    return if $name eq 'DESTROY';
    return $self->Info ($name);
}

1;
