package Tk86::Tiler;
use v5.44;
use parent 'Tk86::Frame';
use Carp     ();
use Tk86     ();
use Tk86::Ev ();

my %META = (
    '-takefocus'          => [ 'takeFocus',          'TakeFocus',          1 ],
    '-highlightthickness' => [ 'highlightThickness', 'HighlightThickness', 2 ],
    '-yscrollcommand'     => [ undef,                undef,                undef ],
    '-columns'            => [ 'columns',            'Columns',            5 ],
    '-rows'               => [ 'rows',               'Rows',               10 ],
    '-propagate'          => [ 'propagate',          'Propagate',          1 ],
);

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    my @bindings = ( [ '<Configure>', 'QueueLayout', 8 ], [ '<FocusIn>', 'FocusIn', () ], );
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
    $mw->YscrollBind ($class);
    return $class;
}

sub FocusIn ($self) {
    return 1;
}

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $name (qw(-rows -columns -propagate -yscrollcommand -takefocus -highlightthickness)) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    my $rows      = exists $custom{-rows}               ? $custom{-rows}               : 10;
    my $cols      = exists $custom{-columns}            ? $custom{-columns}            : 5;
    my $propagate = exists $custom{-propagate}          ? $custom{-propagate}          : 1;
    my $yscroll   = exists $custom{-yscrollcommand}     ? $custom{-yscrollcommand}     : undef;
    my $takefocus = exists $custom{-takefocus}          ? $custom{-takefocus}          : 1;
    my $highlight = exists $custom{-highlightthickness} ? $custom{-highlightthickness} : 2;
    my $self      = $class->_frame_new (
        $parent, 'frame', 'tiler',
        -takefocus          => $takefocus,
        -highlightthickness => $highlight,
        %args
    );
    $self->{_slaves}        = [];
    $self->{_rows}          = $rows;
    $self->{_columns}       = $cols;
    $self->{_start}         = 0;
    $self->{_need}          = 1;
    $self->{_weight_rows}   = 0;
    $self->{_weight_cols}   = 0;
    $self->{_row_weights}   = {};
    $self->{_col_weights}   = {};
    $self->{LayoutPending}  = 0;
    $self->{_layout_queued} = 0;
    $self->{_options}       = {
        -rows               => $rows,
        -columns            => $cols,
        -propagate          => $propagate,
        -yscrollcommand     => $yscroll,
        -takefocus          => $takefocus,
        -highlightthickness => $highlight,
    };
    eval { $self->gridPropagate ( $propagate ? 1 : 0 ) };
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
    my $rows        = $self->{_rows}    || 1;
    my $cols        = $self->{_columns} || 1;
    my $row_weights = $self->{_row_weights} ||= {};
    my $col_weights = $self->{_col_weights} ||= {};
    my $max_rows    = $rows;
    for my $row ( keys %{$row_weights} ) {
        $max_rows = $row + 1 if $row + 1 > $max_rows;
    }
    my $max_cols = $cols;
    for my $column ( keys %{$col_weights} ) {
        $max_cols = $column + 1 if $column + 1 > $max_cols;
    }
    for my $row ( 0 .. $max_rows - 1 ) {
        my $weight = $row < $rows ? 1 : 0;
        next if ( $row_weights->{$row} // 0 ) == $weight && exists $row_weights->{$row};
        Tk86::invoke ( 'grid', 'rowconfigure', $self->{_path}, $row, '-weight', $weight );
        $row_weights->{$row} = $weight;
    }
    for my $column ( 0 .. $max_cols - 1 ) {
        my $weight = $column < $cols ? 1 : 0;
        next if ( $col_weights->{$column} // 0 ) == $weight && exists $col_weights->{$column};
        Tk86::invoke ( 'grid', 'columnconfigure', $self->{_path}, $column, '-weight', $weight );
        $col_weights->{$column} = $weight;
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
    my $pending = $self->QueueLayout (3);
    $self->Layout;
    return $pending;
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
    return undef;
}

sub FocusChildren ($self) { return wantarray ? () : 0 }

sub LostSlave ( $self, $widget ) {
    $self->{_slaves} = [ grep { $_ != $widget } @{ $self->{_slaves} } ];
    my $pending = $self->QueueLayout (2);
    $self->Layout;
    return $pending;
}

sub QueueLayout ( $self, $why = 0 ) {
    $self->{LayoutPending} = ( $self->{LayoutPending} // 0 ) | ( $why // 0 );
    return $self->{LayoutPending} if $self->{_layout_queued};
    $self->{_layout_queued} = 1;
    $self->{_layout_after}  = $self->afterIdle (
        sub {
            delete $self->{_layout_queued};
            delete $self->{_layout_after};
            return if $self->{_destroyed} || !eval { $self->Exists };
            $self->Layout;
            return;
        }
    );
    return $self->{LayoutPending};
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
    $self->{LayoutPending} = 0;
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
    my $pending = $self->QueueLayout (4);
    $self->Layout;
    return $pending;
}

sub scroll ( $self, $delta, $type = 'units' ) {
    my $rows = $self->{_rows} || 1;
    $delta *= $rows / 2 if $type eq 'pages';
    $self->{_start} += $delta;
    my $pending = $self->QueueLayout (4);
    $self->Layout;
    return $pending;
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

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
    return [ $option, $db, $class, $default, $value ];
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my @rows = Tk86::Widget::configure ($self);
        my @out;
        my %have;
        for my $row (@rows) {
            if (   ref($row) eq 'ARRAY'
                && defined( $row->[0] )
                && exists $self->{_options}{ $row->[0] } )
            {
                next if $have{ $row->[0] }++;
                push @out, $self->_custom_option_row ( $row->[0] );
            }
            else {
                $have{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
                push @out, $row;
            }
        }
        for my $option ( sort keys %{ $self->{_options} } ) {
            next if $have{$option}++;
            push @out, $self->_custom_option_row ($option);
        }
        return wantarray ? @out : \@out;
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::list_result ( $self->_custom_option_row ( $args[0] ) )
            if exists $self->{_options}{ $args[0] };
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %custom;
    for my $name (qw(-takefocus -highlightthickness)) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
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
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    $self->SUPER::configure (%args)            if %args;
    Tk86::Widget::configure ( $self, %custom ) if %custom;
    $self->_report_yview;
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -takefocus -highlightthickness -yscrollcommand -columns -rows -propagate ) );

1;
