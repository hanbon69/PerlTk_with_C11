package Tk86::Text::Tag;
use v5.44;
use overload '""' => \&name, fallback => 1;

sub name   { return $_[0][0] }
sub widget { return $_[0][1] }

sub _apply {
    my ( $self, $method, @args ) = @_;
    return $self->widget->tag ( $method => $self->name, @args );
}

sub new {
    my ( $class, $widget, $name, @args ) = @_;
    my $self = bless [ $name, $widget ], $class;
    $self->configure (@args) if @args;
    return $self;
}

sub cget {
    my $self = shift;
    return $self->widget->tag ( 'cget', $self->name, @_ );
}

sub configure {
    my $self = shift;
    return $self->widget->tag ( 'configure', $self->name, @_ );
}

sub bind {
    my $self = shift;
    return $self->widget->tag ( 'bind', $self->name, @_ );
}

sub add {
    my $self = shift;
    return $self->widget->tag ( 'add', $self->name, @_ );
}

1;
