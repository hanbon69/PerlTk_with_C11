package Tk86::Tiler;
use v5.44;
use parent 'Tk86::Frame';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $rows = delete $args{-rows}    // 10;
    my $cols = delete $args{-columns} // 5;
    my $self = $class->_create ( $parent, 'frame', 'tiler', %args );
    $self->{_slaves}      = [];
    $self->{_rows}        = $rows;
    $self->{_columns}     = $cols;
    $self->{_start}       = 0;
    $self->{_need}        = 1;
    $self->{_weight_rows} = 0;
    $self->{_weight_cols} = 0;
    return $self;
}

sub rows ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_rows} = $value;
        $self->_update_weights;
        $self->Layout;
    }
    return $self->{_rows};
}

sub columns ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_columns} = $value;
        $self->_update_weights;
        $self->Layout;
    }
    return $self->{_columns};
}

sub _update_weights ($self) {
    my $rows = $self->{_rows}    || 1;
    my $cols = $self->{_columns} || 1;
    for my $row ( 0 .. $self->{_weight_rows} - 1 ) {
        next if $row < $rows;
        Tk86::invoke ( 'grid', 'rowconfigure', $self->{_path}, $row, '-weight', 0 );
    }
    for my $column ( 0 .. $self->{_weight_cols} - 1 ) {
        next if $column < $cols;
        Tk86::invoke ( 'grid', 'columnconfigure', $self->{_path}, $column, '-weight', 0 );
    }
    for my $row ( 0 .. $rows - 1 ) {
        Tk86::invoke ( 'grid', 'rowconfigure', $self->{_path}, $row, '-weight', 1 );
    }
    for my $column ( 0 .. $cols - 1 ) {
        Tk86::invoke ( 'grid', 'columnconfigure', $self->{_path}, $column, '-weight', 1 );
    }
    $self->{_weight_rows} = $rows;
    $self->{_weight_cols} = $cols;
    return $self;
}

sub Manage ( $self, @widgets ) {
    for my $widget (@widgets) {
        push @{ $self->{_slaves} }, $widget;
    }
    $self->Layout;
    return;
}

sub add ( $self, @widgets ) { return $self->Manage (@widgets) }

sub ManageGeometry       ($self) { return }
sub SlaveGeometryRequest ($self) { return }
sub change_size          ($self) { return }
sub FocusChildren        ($self) { return wantarray ? () : 0 }

sub LostSlave ( $self, $widget ) {
    $self->{_slaves} = [ grep { $_ != $widget } @{ $self->{_slaves} } ];
    $self->Layout;
    return;
}

sub QueueLayout ($self) {
    $self->Layout;
    return;
}

sub _visible_slice ($self) {
    my $rows  = $self->{_rows}    || 1;
    my $cols  = $self->{_columns} || 1;
    my $count = scalar @{ $self->{_slaves} };
    my $need  = int( ( $count + $cols - 1 ) / $cols ) || 1;
    $self->{_need} = $need;
    my $maxStart = $need > $rows ? $need - $rows : 0;
    $self->{_start} = $maxStart if $self->{_start} > $maxStart;
    $self->{_start} = 0         if $self->{_start} < 0;
    return ( $self->{_start} * $cols, $rows * $cols );
}

sub Layout ($self) {
    $self->_update_weights;
    my $cols = $self->{_columns} || 1;
    my ( $first, $limit ) = $self->_visible_slice;
    for my $index ( 0 .. $#{ $self->{_slaves} } ) {
        my $widget = $self->{_slaves}[$index];
        if ( $index < $first || $index >= $first + $limit ) {
            Tk86::invoke ( 'grid', 'remove', $widget->PathName );
            next;
        }
        my $offset = $index - $first;
        $widget->grid (
            -row    => int( $offset / $cols ),
            -column => $offset % $cols,
            -sticky => 'nsew',
        );
    }
    return;
}

sub moveto ( $self, $fraction ) {
    my $cols  = $self->{_columns} || 1;
    my $count = scalar @{ $self->{_slaves} };
    my $need  = int( ( $count + $cols - 1 ) / $cols ) || 1;
    $self->{_start} = int( $need * $fraction );
    $self->Layout;
    return;
}

sub scroll ( $self, $delta, $type = 'units' ) {
    my $rows = $self->{_rows} || 1;
    $delta *= $rows / 2 if $type eq 'pages';
    $self->{_start} += $delta;
    $self->Layout;
    return;
}

sub yview ( $self, @args ) {
    if (@args) {
        my $command = shift @args;
        return $self->moveto ( $args[0] ) if $command eq 'moveto';
        return $self->scroll (@args)      if $command eq 'scroll';
    }
    my $need = $self->{_need} || 1;
    my $rows = $self->{_rows} || 1;
    return ( $self->{_start} / $need, ( $self->{_start} + $rows ) / $need );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -takefocus -highlightthickness -yscrollcommand -columns -rows ) );

1;
