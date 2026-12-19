package Tk86::Tiler;
use v5.44;
use parent 'Tk86::Frame';
use Carp     ();
use Tk86     ();
use Tk86::Ev ();

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    my @bindings = (
        [ '<Configure>', 'QueueLayout', 8 ],
        [ '<FocusIn>',   'FocusIn', () ],
        [ '<Up>',        'scroll', -1, 'units' ],
        [ '<Down>',      'scroll',  1, 'units' ],
        [ '<Prior>',     'scroll', -1, 'pages' ],
        [ '<Next>',      'scroll',  1, 'pages' ],
    );
    for my $spec (@bindings) {
        my ( $sequence, $method, @args ) = @{$spec};
        $mw->bindClass (
            $class,
            $sequence,
            [
                sub {
                    my ( $command, $path ) = @_;
                    my $widget = $mw->_find_widget ($path);
                    $widget->$method (@args) if $widget && $widget->can ($method);
                    return;
                },
                Tk86::Ev->new ('W'),
            ]
        );
    }
    return $class;
}

sub FocusIn ($self) {
    return $self;
}

sub new ( $class, $parent, %args ) {
    my $rows = delete $args{-rows}    // 10;
    my $cols = delete $args{-columns} // 5;
    my $self = $class->_frame_new ( $parent, 'frame', 'tiler', %args );
    $self->{_slaves}      = [];
    $self->{_rows}        = $rows;
    $self->{_columns}     = $cols;
    $self->{_start}       = 0;
    $self->{_need}        = 1;
    $self->{_weight_rows} = 0;
    $self->{_weight_cols} = 0;
    $self->{_options}     = {
        -rows           => $rows,
        -columns        => $cols,
        -propagate      => 1,
        -yscrollcommand => undef,
    };
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub rows ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_rows} = $value;
        $self->{_options}{-rows} = $value;
        $self->_update_weights;
        $self->Layout;
    }
    return $self->{_rows};
}

sub columns ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_columns} = $value;
        $self->{_options}{-columns} = $value;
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

sub ManageGeometry ( $self, $widget ) {
    return $self unless $widget;
    push @{ $self->{_slaves} }, $widget
        unless grep { $_ == $widget } @{ $self->{_slaves} };
    $self->Layout;
    return $self;
}

sub Manage ( $self, @widgets ) {
    for my $widget (@widgets) {
        next if grep { $_ == $widget } @{ $self->{_slaves} };
        push @{ $self->{_slaves} }, $widget;
    }
    $self->Layout;
    return;
}

sub add ( $self, @widgets ) { return $self->Manage (@widgets) }

sub Forget ( $self, @widgets ) {
    for my $widget (@widgets) {
        eval { Tk86::invoke ( 'grid', 'remove', $widget->PathName ) };
        $self->{_slaves} = [ grep { $_ != $widget } @{ $self->{_slaves} } ];
    }
    $self->Layout;
    return $self;
}

sub forget ( $self, @widgets ) { return $self->Forget (@widgets) }

sub SlaveGeometryRequest ( $self, $widget = undef ) {
    $self->Layout;
    return $self;
}

sub change_size ( $self, %args ) {
    $self->Layout;
    return $self;
}

sub FocusChildren ($self) { return wantarray ? () : 0 }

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
    $self->_report_yview;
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

sub _report_yview ($self) {
    my $callback = $self->{_options}{-yscrollcommand};
    return unless defined($callback);
    my ( $first, $last ) = $self->yview;
    if ( ref($callback) eq 'CODE' ) {
        $callback-> ( $first, $last );
    }
    elsif ( ref($callback) eq 'ARRAY' ) {
        my @parts = @{$callback};
        my $head  = shift @parts;
        if ( ref($head) ) {
            my $method = shift @parts;
            $head->$method ( @parts, $first, $last ) if defined($method);
        }
        else {
            eval {
                Tk86::invoke ( $head, map { Tk86::Widget::_tcl_value ($_) } @parts, $first, $last );
            };
        }
    }
    elsif ( !ref($callback) && length($callback) ) {
        eval { Tk86::invoke ( $callback, $first, $last ) };
    }
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my @rows = Tk86::Widget::configure ($self);
        my %have = map { ref($_) eq 'ARRAY' ? ( $_->[0] => 1 ) : () } @rows;
        for my $option ( sort keys %{ $self->{_options} } ) {
            next if $have{$option};
            push @rows, $self->_custom_option_row ($option);
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::list_result ( $self->_custom_option_row ( $args[0] ) )
            if exists $self->{_options}{ $args[0] };
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args    = @args;
    my $rows    = delete $args{-rows};
    my $columns = delete $args{-columns};
    my $prop    = delete $args{-propagate};
    my $yscroll = delete $args{-yscrollcommand};
    $self->rows    ($rows)    if defined($rows);
    $self->columns ($columns) if defined($columns);

    if ( defined($prop) ) {
        $self->{_options}{-propagate} = $prop;
        eval { $self->gridPropagate ( $prop ? 1 : 0 ) };
    }
    if ( exists( $args{-yscrollcommand} ) || defined($yscroll) ) {
        $self->{_options}{-yscrollcommand} = $yscroll;
    }
    $self->SUPER::configure (%args) if %args;
    $self->_report_yview;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -takefocus -highlightthickness -yscrollcommand -columns -rows -propagate ) );

1;
