package Tk::Tk86::Reindex;
use v5.44;
use Carp ();

sub import ( $class, $base = undef ) {
    my $target = caller;
    no strict 'refs';
    *{"${target}::_tk86_reindexbase"} = sub { $base }
        if defined($base);
    return;
}

sub to_index ( $self, @indices ) {
    my $offset = ( $self->cget ('-linestart') // 0 ) + 1;
    for my $index (@indices) {
        $index =~ s/\A(\d+)(?=\.)/ $1 + $offset /e if defined($index);
    }
    return @indices;
}

sub from_index ( $self, @indices ) {
    my $offset = ( $self->cget ('-linestart') // 0 ) + 1;
    for my $index (@indices) {
        $index =~ s/\A(\d+)(?=\.)/ $1 - $offset /e if defined($index);
    }
    return @indices;
}

sub _callbase ( $self, $method, @args ) {
    return $self->$method (@args);
}

1;
