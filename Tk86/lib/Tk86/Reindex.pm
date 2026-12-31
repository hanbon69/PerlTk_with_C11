package Tk86::Reindex;
use v5.44;
use Carp ();

sub import ( $class, $base = undef ) {
    my $target = caller;
    no strict 'refs';
    *{"${target}::_tk86_reindexbase"} = sub { $base };
    *{"${target}::_reindexbase"}      = sub { $base };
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
    my $base =
          $self->can ('_tk86_reindexbase') ? $self->_tk86_reindexbase
        : $self->can ('_reindexbase')      ? $self->_reindexbase
        :                                    undef;
    Carp::croak ('Reindex base class is not configured')
        unless defined($base) && length($base);
    my $code = $base->can ($method)
        or Carp::croak ("Can't locate object method \"$method\" via package \"$base\"");
    return $self->$code (@args);
}

sub Populate ( $w, $args ) {
    $w->_callbase ( 'Populate', $args ) if $w->can ('_callbase');
    my %specs = (
        '-linestart'    => [ 'PASSIVE',  'lineStart',    'LineStart',    0 ],
        '-toindexcmd'   => [ 'CALLBACK', 'toIndexCmd',   'ToIndexCmd',   [ \&to_index,   $w ] ],
        '-fromindexcmd' => [ 'CALLBACK', 'fromIndexCmd', 'FromIndexCmd', [ \&from_index, $w ] ],
    );
    if ( $w->can ('ConfigSpecs') ) {
        my $ok = eval { $w->ConfigSpecs (%specs); 1 };
        return unless $ok;
    }
    return;
}

sub _count_options (@args) {
    my $idx = 0;
    while ( $idx < @args && defined( $args[$idx] ) && $args[$idx] =~ /^-/ ) {
        my $option = $args[ $idx++ ];
        $idx++ if $option =~ /^-(?:count|command)\z/;
        last   if $option eq '--';
    }
    return $idx;
}

sub _find_dump_index (@args) {
    my $idx = _count_options (@args);
    return [ $idx, $idx + 1 ];
}

sub _find_search_index (@args) {
    my $idx = _count_options (@args);
    return [ $idx + 1, $idx + 2 ];
}

sub _find_tag_index (@args) {
    return [1]      if $args[0] eq 'names';
    return [ 2, 3 ] if defined( $args[0] ) && $args[0] =~ /^(?:add|remove|nextrange|prevrange)$/;
    return [-1]     if $args[0] eq 'ranges';
    return [];
}

sub _find_mark_index (@args) {
    return [2] if $args[0] eq 'set';
    return [1] if $args[0] eq 'next' || $args[0] eq 'previous';
    return [];
}

1;
