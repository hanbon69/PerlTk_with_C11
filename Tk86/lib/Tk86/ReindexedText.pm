package Tk86::ReindexedText;
use v5.44;
use Carp ();
use parent 'Tk86::Text';
use Tk86::Reindex ();

sub new ( $class, $parent, %args ) {
    my $linestart  = delete $args{-linestart};
    my $to         = delete $args{-toindexcmd};
    my $from       = delete $args{-fromindexcmd};
    my %normalized = $class->_normalize_text_args (%args);
    my $self       = $class->_create ( $parent, 'text', 'text', %normalized );
    $self->{_linestart}    = defined($linestart) ? $linestart : 0;
    $self->{_toindexcmd}   = $to;
    $self->{_fromindexcmd} = $from;
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    return $class if $class->isa ('Tk86::TextList');
    my $readonly = $class->isa ('Tk86::ReindexedROText') ? 1 : 0;
    return Tk86::Text::_bind_text_class_actions ( $class, $mw, $readonly );
}

sub _reindex_row ( $self, $option ) {
    my %info = (
        '-linestart'    => [ '-linestart',    'lineStart',    'LineStart',    0 ],
        '-toindexcmd'   => [ '-toindexcmd',   'toIndexCmd',   'ToIndexCmd',   undef ],
        '-fromindexcmd' => [ '-fromindexcmd', 'fromIndexCmd', 'FromIndexCmd', undef ],
    );
    return unless exists $info{$option};
    my $row = $info{$option};
    return [ $row->[0], $row->[1], $row->[2], $row->[3], $self->cget ($option) ];
}

sub cget ( $self, $option ) {
    return $self->{_linestart}    if $option eq '-linestart';
    return $self->{_toindexcmd}   if $option eq '-toindexcmd';
    return $self->{_fromindexcmd} if $option eq '-fromindexcmd';
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my @rows = $self->SUPER::configure (@args);
        return
            wantarray
            ? ( @rows, map { $self->_reindex_row ($_) } qw(-linestart -toindexcmd -fromindexcmd) )
            : [ @rows, map { $self->_reindex_row ($_) } qw(-linestart -toindexcmd -fromindexcmd) ];
    }
    if ( @args == 1 ) {
        return $self->_reindex_row ( $args[0] )
            if $args[0] =~ /\A-(?:linestart|toindexcmd|fromindexcmd)\z/;
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    for my $key (qw(-linestart -toindexcmd -fromindexcmd)) {
        if ( exists $args{$key} ) {
            ( my $slot = $key ) =~ s/\A-//;
            $self->{"_$slot"} = delete $args{$key};
        }
    }
    $self->SUPER::configure (%args) if %args;
    return wantarray ? () : [];
}

sub to_index   { return Tk86::Reindex::to_index (@_) }
sub from_index { return Tk86::Reindex::from_index (@_) }

sub _call_reindex ( $self, $direction, @indices ) {
    my $callback = $direction eq 'to' ? $self->{_toindexcmd} : $self->{_fromindexcmd};
    return $direction eq 'to'
        ? Tk86::Reindex::to_index ( $self, @indices )
        : Tk86::Reindex::from_index ( $self, @indices )
        unless defined $callback;
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, @indices );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $head, @extra ) = @{$callback};
        if ( ref($head) eq 'CODE' ) {
            return $head-> ( $self, @extra, @indices );
        }
        if ( ref($head) ) {
            my $method = shift @extra;
            return $head->$method ( @extra, $self, @indices );
        }
        if ( defined($head) ) {
            if ( @extra && ref( $extra[0] ) && eval { $extra[0]->can ($head) } ) {
                my $target = shift @extra;
                return $target->$head ( @extra, $self, @indices );
            }
            return $self->$head ( @extra, @indices ) if $self->can ($head);
        }
    }
    if ( ref($callback) && eval { $callback->can ('Call') } ) {
        return $callback->Call ( $self, @indices );
    }
    return Tk86::call ( $callback, @indices );
}

my %REINDEX_ARGS = (
    bbox      => [0],
    compare   => [ 0, 2 ],
    delete    => [ 0, 1 ],
    dlineinfo => [0],
    dump      => sub { return Tk86::Reindex::_find_dump_index (@_) },
    get       => [  0, 1 ],
    index     => [ -1, 0 ],
    insert    => [0],
    mark      => sub { return Tk86::Reindex::_find_mark_index (@_) },
    search    => sub { return Tk86::Reindex::_find_search_index (@_) },
    see       => [0],
    tag       => sub { return Tk86::Reindex::_find_tag_index (@_) },
    window    => [1],
    image     => [1],
);

for my $method ( sort keys %REINDEX_ARGS ) {
    my $spec   = $REINDEX_ARGS{$method};
    my $argsub = ref($spec) eq 'CODE' ? $spec : sub { return @{$spec} };
    no strict 'refs';
    *{$method} = sub {
        my ( $self, @args ) = @_;
        my @found = $argsub-> (@args);
        my @positions =
            ( @found == 1 && ref( $found[0] ) eq 'ARRAY' )
            ? @{ $found[0] }
            : @found;
        @positions = grep { $_ <= $#args } @positions;
        my $returns_index = 0;
        if ( @positions && $positions[0] == -1 ) {
            $returns_index = 1;
            shift @positions;
        }
        my @translated = @args;
        if (@positions) {
            my @values = @translated[@positions];
            my @mapped = $self->_call_reindex ( 'to', @values );
            @translated[@positions] = @mapped;
        }
        my $super = Tk86::Text->can ($method)
            or Carp::croak ("missing Tk86::Text method '$method'");
        my @result = $super-> ( $self, @translated );
        if ($returns_index) {
            @result = $self->_call_reindex ( 'from', @result );
        }
        return wantarray ? @result : $result[0];
    };
}

1;
