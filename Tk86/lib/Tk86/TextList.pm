package Tk86::TextList;
use v5.44;
use Carp ();
use parent 'Tk86::ReindexedROText';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    $args{-state} //= 'normal';
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_selection} = {};
    $self->bind ( '<ButtonPress-1>', sub { return $self->_button1 } );
    return $self;
}

sub _text ( $self, $method, @args ) {
    return Tk86::Text::_dispatch ( $self, $method, @args );
}

sub _line_count ($self) {
    my $index  = $self->_text ( 'index', 'end-1c' );
    my ($line) = split /\./, $index;
    my $last   = $self->_text ( 'get', "$line.0", "$line.0 lineend" );
    return 0 if $line == 1 && !( defined($last) && length($last) );
    return ( defined($last) && length($last) ) ? $line : $line - 1;
}

sub size ($self) {
    return $self->_line_count;
}

sub insert ( $self, $index, @elements ) {
    Carp::croak ('TextList insert requires an index') unless defined($index);
    my $text = join( "\n", @elements ) . "\n";
    my $at   = $index eq 'end' ? 'end-1c' : ( $index + 1 ) . '.0';
    $self->_text ( 'insert', $at, $text );
    return;
}

sub delete ( $self, $first, $last = undef ) {
    return unless defined($first);
    $last //= $first;
    my $from = $first eq 'end' ? 'end-1c linestart' : ( $first + 1 ) . '.0';
    my $to   = $last eq 'end'  ? 'end'              : ( $last + 1 ) . '.0 lineend + 1 char';
    $self->_text ( 'delete', $from, $to );
    delete $self->{_selection}{$_}
        for grep { $_ >= $first && $_ <= $last } keys %{ $self->{_selection} };
    return;
}

sub get ( $self, $first, $last = undef ) {
    return unless defined($first);
    $last //= $first;
    return $self->_text ( 'get', ( $first + 1 ) . '.0', ( $last + 1 ) . '.0 lineend' );
}

sub index ( $self, $index ) {
    my $value  = $self->_text ( 'index', defined($index) ? ( $index + 1 ) . '.0' : 'insert' );
    my ($line) = split /\./, $value;
    return $line - 1;
}

sub bbox ( $self, $index ) {
    return $self->_text ( 'bbox', ( $index + 1 ) . '.0' );
}

sub see ( $self, $index ) {
    return $self->_text ( 'see', ( $index + 1 ) . '.0' );
}

sub activate ( $self, $index ) {
    my $line = ( $index + 1 ) . '.0';
    $self->_text ( 'tag', 'remove', 'active', '1.0', 'end' );
    $self->_text ( 'tag', 'add',    'active', $line, "$line lineend" );
    $self->{_active} = $index;
    return;
}

sub curselection ($self) {
    my @ranges = Tk86::splitList ( $self->_text ( 'tag', 'ranges', 'sel' ) );
    my %selected;
    while (@ranges) {
        my $first        = shift @ranges;
        my $last         = shift @ranges;
        my ($first_line) = split /\./, $first;
        my ($last_line)  = split /\./, $last;
        $last_line-- if $last =~ /\.0\z/ && $last_line > $first_line;
        $selected{ $_ - 1 } = 1 for $first_line .. $last_line;
    }
    return sort { $a <=> $b } keys %selected;
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->_text ( 'tag', 'remove', 'sel', '1.0', 'end' );
        $self->{_selection} = {};
    }
    elsif ( $operation eq 'set' ) {
        my ( $first, $last ) = @args;
        $last //= $first;
        my $first_line = ( $first + 1 ) . '.0';
        my $last_line  = ( $last + 1 ) . '.0';
        $self->_text ( 'tag', 'remove', 'sel', '1.0',       'end' );
        $self->_text ( 'tag', 'add',    'sel', $first_line, "$last_line lineend" );
        $self->{_selection} = { map { $_ => 1 } $first .. $last };
    }
    elsif ( $operation eq 'includes' ) {
        return $self->{_selection}{ $args[0] } ? 1 : 0;
    }
    elsif ( $operation eq 'get' ) {
        return sort { $a <=> $b } keys %{ $self->{_selection} };
    }
    return;
}

sub selectionSet      ( $self, @args ) { return $self->selection ( 'set', @args ) }
sub selectionClear    ($self)          { return $self->selection ('clear') }
sub selectionIncludes ( $self, @args ) { return $self->selection ( 'includes', @args ) }

sub selectAll ($self) {
    my $size = $self->size;
    $self->selection ( 'set', 0, $size - 1 ) if $size;
    return $self;
}

sub unselectAll ($self) {
    $self->selection ('clear');
    return $self;
}

sub getSelected ($self) {
    my @items = map { $self->get ($_) } $self->selection ('get');
    return wantarray ? @items : ( $items[0] // '' );
}

sub deleteSelected ($self) {
    $self->delete ($_) for reverse $self->selection ('get');
    return $self;
}

sub clipboardCopy ($self) {
    my @items = $self->getSelected;
    return unless @items;
    $self->clipboardSet ( '--', join( "\n", @items ) );
    return;
}

sub clipboardCut ($self) {
    $self->clipboardCopy;
    $self->deleteSelected;
    return;
}

sub clipboardPaste ($self) {
    my $text = eval { $self->clipboardGet };
    return unless defined($text) && length($text);
    $self->insert ( 'end', split /\n/, $text );
    return;
}

sub _button1 ($self) {
    my $index = $self->index ('insert');
    $self->selection ( 'set', $index );
    $self->activate  ($index);
    return;
}

1;
