package Tk86::Table;
use v5.44;
use Carp         ();
use List::Util   qw(max);
use Scalar::Util qw(blessed);
use parent 'Tk86::Frame';
use Tk86            ();
use Tk86::Canvas    ();
use Tk86::Frame     ();
use Tk86::Label     ();
use Tk86::Scrollbar ();

my %DEFAULT = (
    -rows               => 10,
    -columns            => 10,
    -scrollbars         => 'nw',
    -fixedrows          => 0,
    -fixedcolumns       => 0,
    -lazycells          => 0,
    -takefocus          => 1,
    -highlightthickness => 2,
);

my %META = (
    '-scrollbars'         => [ 'scrollbars',         'Scrollbars',         'nw' ],
    '-takefocus'          => [ 'takeFocus',          'TakeFocus',          1 ],
    '-rows'               => [ 'rows',               'Rows',               10 ],
    '-fixedrows'          => [ 'fixedRows',          'FixedRows',          0 ],
    '-columns'            => [ 'columns',            'Columns',            10 ],
    '-fixedcolumns'       => [ 'fixedColumn',        'FixedColumns',       0 ],
    '-lazycells'          => [ 'lazycells',          'Lazycells',          0 ],
    '-highlightthickness' => [ 'highlightThickness', 'HighlightThickness', 2 ],
);

my $MIN_CELL_WIDTH  = 20;
my $MIN_CELL_HEIGHT = 20;

sub _SlaveSize   { return 1 }
sub _SlaveChange { return 2 }
sub _ViewChange  { return 4 }
sub _ConfigEvent { return 8 }
sub _ScrollBars  { return 32 }
sub _RowColCount { return 16 }

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined $mw;
    $mw->bindClass (
        $class,
        '<Configure>',
        sub {
            my ($widget) = @_;
            return unless ref($widget) && eval { $widget->can ('QueueLayout') };
            $widget->QueueLayout (_ConfigEvent);
            return;
        }
    );
    $mw->bindClass    ( $class, '<FocusIn>', sub { return; } );
    $mw->XYscrollBind ($class);
    return $class;
}

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $option ( keys %DEFAULT ) {
        $custom{$option} = delete $args{$option} if exists $args{$option};
    }
    $custom{-rows}               //= $DEFAULT{-rows};
    $custom{-columns}            //= $DEFAULT{-columns};
    $custom{-scrollbars}         //= $DEFAULT{-scrollbars};
    $custom{-fixedrows}          //= $DEFAULT{-fixedrows};
    $custom{-fixedcolumns}       //= $DEFAULT{-fixedcolumns};
    $custom{-lazycells}          //= $DEFAULT{-lazycells};
    $custom{-takefocus}          //= $DEFAULT{-takefocus};
    $custom{-highlightthickness} //= $DEFAULT{-highlightthickness};
    my $self = $class->_frame_new (
        $parent, 'frame', 'table',
        -takefocus          => $custom{-takefocus},
        -highlightthickness => $custom{-highlightthickness},
        %args
    );
    $self->{_options} = {%custom};

    my $body   = Tk86::Frame->new ($self);
    my $canvas = Tk86::Canvas->new (
        $body,
        -bd                 => 0,
        -highlightthickness => 0,
    );
    my $inner  = Tk86::Frame->new ($canvas);
    my $window = $canvas->createWindow ( 0, 0, -anchor => 'nw', -window => $inner );
    $body->pack   ( -side => 'top',  -expand => 1, -fill => 'both' );
    $canvas->pack ( -side => 'left', -expand => 1, -fill => 'both' );

    $self->{_body}     = $body;
    $self->{_canvas}   = $canvas;
    $self->{_inner}    = $inner;
    $self->{_window}   = $window;
    $self->{_cells}    = {};
    $self->{_placed}   = {};
    $self->{_scroll_x} = 0;
    $self->{_scroll_y} = 0;

    my $mask_color = eval { $self->cget ('-background') } // '#d9d9d9';
    $self->{_top_mask}  = Tk86::Frame->new ( $inner, -bd => 0, -background => $mask_color );
    $self->{_left_mask} = Tk86::Frame->new ( $inner, -bd => 0, -background => $mask_color );

    $self->Advertise ( canvas => $canvas );
    $self->Advertise ( body   => $body );
    $canvas->bind    ( '<Configure>', sub { $self->_layout_cells } );
    $self->_init;
    $self->OnDestroy (
        sub {
            if ( my $id = delete $self->{_layout_id} ) {
                eval { Tk86::afterCancel ($id) };
            }
            return;
        }
    );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub sizeN {
    my ( $n, $array ) = @_;
    my $max = 0;
    my $i   = 0;
    my $sum = 0;
    while ( $i < @{$array} && $i < $n ) {
        my $value = $array->[ $i++ ];
        $array->[ $i - 1 ] = $value = 0 unless defined($value);
        $sum += $value;
    }
    $max = $sum if $sum > $max;
    while ( $i < @{$array} ) {
        $sum = $sum - $array->[ $i - $n ] + $array->[$i];
        $max = $sum if $sum > $max;
        $i++;
    }
    return $max;
}

sub total {
    my ($array) = @_;
    my $total = 0;
    $total += $_ for @{$array};
    return $total;
}

sub constrain {
    my ( $scroll, $array, $pixels, $fixed ) = @_;
    my $n     = $$scroll + $fixed;
    my $total = 0;
    $n = @{$array} if $n > @{$array};
    $n = $fixed    if $n < $fixed;
    for ( my $i = 0 ; $i < $fixed ; $i++ ) {
        $total += $array->[$i] if defined( $array->[$i] );
    }
    for ( my $i = $n ; $total < $pixels && $i < @{$array} ; $i++ ) {
        $array->[$i] ||= 0;
        $total += $array->[$i];
    }
    while ( $n > $fixed ) {
        if ( ( $total += $array->[ --$n ] ) > $pixels ) {
            $n++;
            last;
        }
    }
    $$scroll = $n - $fixed;
    return $$scroll;
}

sub _init ($self) {
    $self->{Width}         = [];
    $self->{Height}        = [];
    $self->{Row}           = [];
    $self->{Slave}         = {};
    $self->{Top}           = 0;
    $self->{Left}          = 0;
    $self->{Bottom}        = 0;
    $self->{Right}         = 0;
    $self->{LayoutPending} = 0;
    return 0;
}

sub _sync_compat_cells ($self) {
    my ( @rows, @widths, @heights );
    my %slaves;
    for my $key ( sort keys %{ $self->{_cells} } ) {
        my ( $row, $column ) = split /,/, $key;
        my $widget = $self->{_cells}{$key};
        $rows[$row] //= [];
        $rows[$row][$column] = $widget;
        my ( $width, $height ) = $self->_cell_size ($widget);
        $widths[$column] = $width
            if !defined( $widths[$column] ) || $width > $widths[$column];
        $heights[$row] = $height
            if !defined( $heights[$row] ) || $height > $heights[$row];
        if ( blessed ($widget) && !$widget->can ('is_lazy_cell') ) {
            my $path = eval { $widget->PathName };
            $slaves{$path} = [ $row, $column ] if defined($path) && length($path);
        }
        elsif ( blessed ($widget) && $widget->{widget} ) {
            my $path = eval { $widget->{widget}->PathName };
            $slaves{$path} = [ $row, $column ] if defined($path) && length($path);
        }
    }
    $self->{Row}    = \@rows;
    $self->{Width}  = \@widths;
    $self->{Height} = \@heights;
    $self->{Slave}  = \%slaves;
    return $self;
}

sub _view {
    my ( $self, $scroll, $page, $array, $op, $num, $type ) = @_;
    return unless ref($scroll) eq 'SCALAR' && ref($array) eq 'ARRAY';
    if ( defined($op) && $op eq 'moveto' ) {
        $$scroll = int( @{$array} * ( $num // 0 ) );
    }
    else {
        my $delta = $num // 0;
        $delta   *= ( $page / 2 ) if defined($type) && $type eq 'pages';
        $$scroll += $delta;
    }
    $$scroll = 0 if $$scroll < 0;
    $self->QueueLayout (_ViewChange);
    return $$scroll;
}

sub FocusChildren ($self) {
    return () if $self->cget ('-takefocus');
    return $self->children;
}

sub Layout ($self) {
    return unless eval { $self->Exists };
    $self->{LayoutPending} = 0;
    $self->_ensure_scrollbars;
    $self->_layout_cells;
    return;
}

sub QueueLayout ( $self, $why = 0 ) {
    $self->{LayoutPending} = ( $self->{LayoutPending} // 0 ) | ( $why // 0 );
    my $pending = $self->{LayoutPending};
    return $pending if $self->{_layout_queued};
    $self->{_layout_queued} = 1;
    $self->{_layout_id}     = $self->afterIdle (
        sub {
            delete $self->{_layout_queued};
            delete $self->{_layout_id};
            $self->Layout if !$self->{_destroyed} && eval { $self->Exists };
            return;
        }
    );
    return $pending;
}

sub SlaveGeometryRequest ( $self, $slave = undef ) {
    $self->_sync_compat_cells;
    $self->QueueLayout (_SlaveSize);
    return;
}

sub LostSlave ( $self, $slave ) {
    return unless defined($slave) && blessed ($slave);
    my ( $row, $column );
    my $path = $slave->can ('is_lazy_cell') ? undef : eval { $slave->PathName };
    if ( defined($path) && exists $self->{Slave}{$path} ) {
        ( $row, $column ) = @{ $self->{Slave}{$path} };
    }
    else {
        ( $row, $column ) = $self->Posn ($slave);
    }
    if ( defined($row) ) {
        my $key = _key ( $row, $column );
        delete $self->{_cells}{$key};
        delete $self->{_placed}{$key};
        eval { Tk86::invoke ( 'place', 'forget', $slave->PathName ) }
            if eval { $slave->Exists };
    }
    $self->_sync_compat_cells;
    return $self->QueueLayout (_SlaveChange);
}

sub _key ( $row, $column ) {
    return "$row,$column";
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
}

sub _cell_size ( $self, $widget ) {
    my $width  = eval { $widget->ReqWidth }  || $MIN_CELL_WIDTH;
    my $height = eval { $widget->ReqHeight } || $MIN_CELL_HEIGHT;
    return ( $width, $height );
}

sub _lazy_cells ($self) {
    return $self->{_options}{-lazycells} ? 1 : 0;
}

sub _measure_text ( $self, $text ) {
    my $measure = $self->{_measure} //= Tk86::Label->new ( $self->{_inner} );
    my $old     = $measure->cget ('-text');
    $measure->configure ( -text => defined($text) ? $text : '' );
    $measure->updateIdletasks;
    my $width  = $measure->ReqWidth  || $MIN_CELL_WIDTH;
    my $height = $measure->ReqHeight || $MIN_CELL_HEIGHT;
    $measure->configure ( -text => $old );
    return ( $width, $height );
}

sub _grid_metrics ($self) {
    my ( $max_row, $max_col ) = ( -1, -1 );
    for my $key ( keys %{ $self->{_cells} } ) {
        my ( $row, $col ) = split /,/, $key;
        $max_row = $row if $row > $max_row;
        $max_col = $col if $col > $max_col;
    }
    return ( -1, -1, [], [], [], [] ) if $max_row < 0 || $max_col < 0;
    my @col_width  = map { $MIN_CELL_WIDTH } 0 .. $max_col;
    my @row_height = map { $MIN_CELL_HEIGHT } 0 .. $max_row;
    for my $key ( keys %{ $self->{_cells} } ) {
        my ( $row, $col ) = split /,/, $key;
        my ( $width, $height ) = $self->_cell_size ( $self->{_cells}{$key} );
        $col_width[$col]  = $width  if $width > $col_width[$col];
        $row_height[$row] = $height if $height > $row_height[$row];
    }
    my @x_prefix = (0);
    push @x_prefix, $x_prefix[-1] + $col_width[$_] for 0 .. $#col_width;
    my @y_prefix = (0);
    push @y_prefix, $y_prefix[-1] + $row_height[$_] for 0 .. $#row_height;
    return ( $max_row, $max_col, \@col_width, \@row_height, \@x_prefix, \@y_prefix );
}

sub _fixed_metrics ($self) {
    my ( $max_row, $max_col, $col_width, $row_height, $x_prefix, $y_prefix ) = $self->_grid_metrics;
    return ( 0, 0, 0, 0, 0, 0 ) if $max_row < 0;
    my $fixed_rows = $self->{_options}{-fixedrows}    // 0;
    my $fixed_cols = $self->{_options}{-fixedcolumns} // 0;
    $fixed_rows = $max_row + 1 if $fixed_rows > $max_row + 1;
    $fixed_cols = $max_col + 1 if $fixed_cols > $max_col + 1;
    my $fixed_width  = $fixed_cols > 0 ? $x_prefix->[$fixed_cols] : 0;
    my $fixed_height = $fixed_rows > 0 ? $y_prefix->[$fixed_rows] : 0;
    return ( $fixed_rows, $fixed_cols, $fixed_width, $fixed_height,
        $x_prefix->[-1], $y_prefix->[-1] );
}

sub _layout_cells ($self) {
    my $canvas = $self->{_canvas} // return;
    my $inner  = $self->{_inner}  // return;
    my ( $max_row, $max_col, $col_width, $row_height, $x_prefix, $y_prefix ) = $self->_grid_metrics;
    return unless defined($max_row) && $max_row >= 0;

    my $view_width  = $canvas->Width  || $canvas->ReqWidth  || 1;
    my $view_height = $canvas->Height || $canvas->ReqHeight || 1;
    $canvas->itemconfigure ( $self->{_window}, -width => $view_width, -height => $view_height );

    my ( $fixed_rows, $fixed_cols, $fixed_width, $fixed_height, $total_width, $total_height ) =
        $self->_fixed_metrics;
    my $fixed_cols_width  = $fixed_width;
    my $fixed_rows_height = $fixed_height;

    my $visible_width     = max ( 0, $view_width - $fixed_cols_width );
    my $visible_height    = max ( 0, $view_height - $fixed_rows_height );
    my $scrollable_width  = max ( 0, $total_width - $fixed_cols_width );
    my $scrollable_height = max ( 0, $total_height - $fixed_rows_height );
    my $max_x             = max ( 0, $scrollable_width - $visible_width );
    my $max_y             = max ( 0, $scrollable_height - $visible_height );
    $self->{_scroll_x} = 0      if $self->{_scroll_x} < 0;
    $self->{_scroll_y} = 0      if $self->{_scroll_y} < 0;
    $self->{_scroll_x} = $max_x if $self->{_scroll_x} > $max_x;
    $self->{_scroll_y} = $max_y if $self->{_scroll_y} > $max_y;

    my $top_mask  = $self->{_top_mask};
    my $left_mask = $self->{_left_mask};
    if ( $fixed_rows > 0 ) {
        $top_mask->place (
            -in     => $inner,
            -x      => 0,
            -y      => 0,
            -width  => max ( $view_width, 1 ),
            -height => $fixed_height,
        );
        $top_mask->lift;
    }
    else {
        Tk86::invoke ( 'place', 'forget', $top_mask->PathName );
    }
    if ( $fixed_cols > 0 ) {
        $left_mask->place (
            -in     => $inner,
            -x      => 0,
            -y      => 0,
            -width  => $fixed_width,
            -height => max ( $view_height, 1 ),
        );
        $left_mask->lift;
    }
    else {
        Tk86::invoke ( 'place', 'forget', $left_mask->PathName );
    }

    my $content_left   = $self->{_scroll_x} + $fixed_cols_width;
    my $content_right  = $self->{_scroll_x} + $view_width;
    my $content_top    = $self->{_scroll_y} + $fixed_rows_height;
    my $content_bottom = $self->{_scroll_y} + $view_height;
    for my $key ( sort keys %{ $self->{_cells} } ) {
        my ( $row, $col ) = split /,/, $key;
        my $widget = $self->{_cells}{$key};
        next if !$widget->can ('is_lazy_cell') && !$widget->Exists;
        my $x                    = $x_prefix->[$col];
        my $y                    = $y_prefix->[$row];
        my $horizontally_visible = $col < $fixed_cols
            || ( $x + $col_width->[$col] > $content_left && $x < $content_right );
        my $vertically_visible = $row < $fixed_rows
            || ( $y + $row_height->[$row] > $content_top && $y < $content_bottom );
        if ( $horizontally_visible && $vertically_visible ) {
            $widget->realize if $widget->can ('is_lazy_cell');
            my $draw_x = $x - ( $col >= $fixed_cols ? $self->{_scroll_x} : 0 );
            my $draw_y = $y - ( $row >= $fixed_rows ? $self->{_scroll_y} : 0 );
            $widget->place (
                -in     => $inner,
                -x      => $draw_x,
                -y      => $draw_y,
                -width  => $col_width->[$col],
                -height => $row_height->[$row],
            );
            $self->{_placed}{$key} = 1;
        }
        elsif ( delete $self->{_placed}{$key} ) {
            if ( $widget->can ('is_lazy_cell') ) {
                $widget->unrealize;
            }
            else {
                eval { Tk86::invoke ( 'place', 'forget', $widget->PathName ) };
            }
        }
    }
    for my $key ( sort keys %{ $self->{_placed} } ) {
        my ( $row, $col ) = split /,/, $key;
        next unless $row < $fixed_rows || $col < $fixed_cols;
        $self->{_cells}{$key}->lift;
    }

    $canvas->configure (
        -scrollregion => [ 0, 0, max ( $total_width, 1 ), max ( $total_height, 1 ) ] );
    $self->_update_scrollbars;
    return;
}

sub _scroll_fractions ($self) {
    my ( $max_row, $max_col, $col_width, $row_height, $x_prefix, $y_prefix ) = $self->_grid_metrics;
    return ( 0, 1, 0, 1 ) unless defined($max_row) && $max_row >= 0;
    my $canvas      = $self->{_canvas};
    my $view_width  = $canvas->Width  || $canvas->ReqWidth  || 1;
    my $view_height = $canvas->Height || $canvas->ReqHeight || 1;
    my ( $fixed_rows, $fixed_cols, $fixed_width, $fixed_height, $total_width, $total_height ) =
        $self->_fixed_metrics;
    my $visible_width     = max ( 0, $view_width - $fixed_width );
    my $visible_height    = max ( 0, $view_height - $fixed_height );
    my $scrollable_width  = max ( 0, $total_width - $fixed_width );
    my $scrollable_height = max ( 0, $total_height - $fixed_height );
    my ( $x0, $x1 ) = ( 0, 1 );
    my ( $y0, $y1 ) = ( 0, 1 );

    if ( $scrollable_width > $visible_width && $scrollable_width > 0 ) {
        $x0 = $self->{_scroll_x} / $scrollable_width;
        $x1 = ( $self->{_scroll_x} + $visible_width ) / $scrollable_width;
    }
    if ( $scrollable_height > $visible_height && $scrollable_height > 0 ) {
        $y0 = $self->{_scroll_y} / $scrollable_height;
        $y1 = ( $self->{_scroll_y} + $visible_height ) / $scrollable_height;
    }
    return ( $x0, $x1, $y0, $y1 );
}

sub _update_scrollbars ($self) {
    my ( $x0, $x1, $y0, $y1 ) = $self->_scroll_fractions;
    Tk86::invoke ( $self->{_xbar}->PathName, 'set', $x0, $x1 )
        if $self->{_xbar};
    Tk86::invoke ( $self->{_ybar}->PathName, 'set', $y0, $y1 )
        if $self->{_ybar};
    return;
}

sub _scroll_axis ( $self, $axis, $args ) {
    my ( $max_row, $max_col, $col_width, $row_height, $x_prefix, $y_prefix ) = $self->_grid_metrics;
    return ( 0, 1 ) unless defined($max_row) && $max_row >= 0;
    my $canvas = $self->{_canvas};
    my ( $fixed_rows, $fixed_cols, $fixed_width, $fixed_height, $total_width, $total_height ) =
        $self->_fixed_metrics;
    my ( $scrollable, $visible, $current ) =
        $axis eq 'x'
        ? (
        max ( 0, $total_width - $fixed_width ),
        max ( 0, ( $canvas->Width || 1 ) - $fixed_width ),
        $self->{_scroll_x}
        )
        : (
        max ( 0, $total_height - $fixed_height ),
        max ( 0, ( $canvas->Height || 1 ) - $fixed_height ),
        $self->{_scroll_y}
        );
    my $max = max ( 0, $scrollable - $visible );
    my ( $op, $arg, $unit ) = @{$args};
    if ( defined($op) && $op eq 'moveto' ) {
        $current = int( ( $arg // 0 ) * $scrollable );
    }
    elsif ( defined($op) && $op eq 'scroll' ) {
        my $delta = $arg // 0;
        $delta   *= $visible * 0.9 if defined($unit) && $unit eq 'pages';
        $delta   *= 20             if !defined($unit) || $unit ne 'pages';
        $current += $delta;
    }
    $current = 0    if $current < 0;
    $current = $max if $current > $max;
    if ( $axis eq 'x' ) {
        $self->{_scroll_x} = $current;
    }
    else {
        $self->{_scroll_y} = $current;
    }
    $self->_layout_cells;
    my ( $x0, $x1, $y0, $y1 ) = $self->_scroll_fractions;
    return $axis eq 'x' ? ( $x0, $x1 ) : ( $y0, $y1 );
}

sub xview ( $self, @args ) {
    return $self->_scroll_axis ( 'x', \@args ) if @args;
    my ( $x0, $x1 ) = $self->_scroll_fractions;
    return wantarray ? ( $x0, $x1 ) : "$x0 $x1";
}

sub yview ( $self, @args ) {
    return $self->_scroll_axis ( 'y', \@args ) if @args;
    my ( undef, undef, $y0, $y1 ) = $self->_scroll_fractions;
    return wantarray ? ( $y0, $y1 ) : "$y0 $y1";
}

sub _xview ( $self, @args ) { return $self->_scroll_axis ( 'x', \@args ) }
sub _yview ( $self, @args ) { return $self->_scroll_axis ( 'y', \@args ) }

sub _ensure_scrollbars ($self) {
    my $spec  = $self->{_options}{-scrollbars} // 'se';
    my $needx = $spec =~ /[ns]/ ? 1 : 0;
    my $needy = $spec =~ /[ew]/ ? 1 : 0;

    if ($needx) {
        my $side = $spec =~ /n/ ? 'top' : 'bottom';
        unless ( $self->{_xbar} ) {
            my $bar = Tk86::Scrollbar->new (
                $self,
                -orient  => 'horizontal',
                -command => sub { $self->_xview (@_) },
            );
            $bar->pack ( -side => $side, -fill => 'x' );
            $self->{_xbar} = $bar;
            $self->Advertise ( xscrollbar => $bar );
        }
        else {
            my $path = $self->{_xbar}->PathName;
            my $info = eval { Tk86::invoke ( 'pack', 'info', $path ) } // '';
            if ( $info !~ /(?:^|\s)-side\s+\Q$side\E(?:\s|$)/ ) {
                eval { Tk86::invoke ( 'pack', 'forget', $path ) };
                $self->{_xbar}->pack ( -side => $side, -fill => 'x' );
            }
        }
    }
    elsif ( $self->{_xbar} ) {
        $self->{_xbar}->destroy;
        delete $self->{_xbar};
        delete $self->{_advertised}{xscrollbar};
    }

    if ($needy) {
        my $side = $spec =~ /w/ ? 'left' : 'right';
        unless ( $self->{_ybar} ) {
            my $bar = Tk86::Scrollbar->new (
                $self->{_body},
                -orient  => 'vertical',
                -command => sub { $self->_yview (@_) },
            );
            $bar->pack ( -side => $side, -fill => 'y' );
            $self->{_ybar} = $bar;
            $self->Advertise ( yscrollbar => $bar );
        }
        else {
            my $path = $self->{_ybar}->PathName;
            my $info = eval { Tk86::invoke ( 'pack', 'info', $path ) } // '';
            if ( $info !~ /(?:^|\s)-side\s+\Q$side\E(?:\s|$)/ ) {
                eval { Tk86::invoke ( 'pack', 'forget', $path ) };
                $self->{_ybar}->pack ( -side => $side, -fill => 'y' );
            }
        }
    }
    elsif ( $self->{_ybar} ) {
        $self->{_ybar}->destroy;
        delete $self->{_ybar};
        delete $self->{_advertised}{yscrollbar};
    }
    $self->_update_scrollbars;
    return;
}

sub put ( $self, $row, $column, $value ) {
    my $key = _key ( $row, $column );
    if ( my $existing = $self->{_cells}{$key} ) {
        if ( blessed ($value) ) {
            $existing->destroy if $existing->can ('is_lazy_cell');
            $self->{_cells}{$key} = $value;
        }
        elsif ( $existing->can ('is_lazy_cell') ) {
            $existing->set_value ($value);
        }
        else {
            $existing->configure ( -text => $value );
        }
        $self->_layout_cells;
        $self->_sync_compat_cells;
        $self->QueueLayout (_SlaveChange);
        return $self->{_cells}{$key};
    }
    my $widget;
    if ( blessed ($value) ) {
        $widget = $value;
    }
    elsif ( $self->_lazy_cells ) {
        $widget = Tk86::Table::Cell->_new ( $self, $row, $column, $value );
    }
    else {
        $widget = Tk86::Label->new ( $self->{_inner}, -text => $value );
    }
    $self->{_cells}{$key} = $widget;
    $self->_layout_cells;
    $self->_sync_compat_cells;
    $self->QueueLayout (_SlaveChange);
    return $widget;
}

sub get ( $self, $row, $column ) {
    return $self->{_cells}{ _key ( $row, $column ) };
}

sub visibleCells ($self) {
    my @keys = sort keys %{ $self->{_placed} // {} };
    return wantarray ? @keys : scalar @keys;
}

sub _drop_cells ( $self, $predicate ) {
    for my $key ( keys %{ $self->{_cells} } ) {
        my ( $row, $column ) = split /,/, $key;
        next unless $predicate-> ( $row, $column );
        my $widget = delete $self->{_cells}{$key};
        delete $self->{_placed}{$key};
        if ( $widget && $widget->can ('is_lazy_cell') ) {
            $widget->destroy;
        }
        elsif ( $widget && $widget->Exists ) {
            $widget->destroy;
        }
    }
    $self->_layout_cells;
    $self->_sync_compat_cells;
    return $self;
}

sub scrollbars ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->configure   ( -scrollbars => $value );
        $self->QueueLayout (_ScrollBars);
    }
    return $self->{_options}{-scrollbars};
}

sub rows ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->configure   ( -rows => $value );
        $self->_drop_cells ( sub { $_[0] >= $value } );
        $self->QueueLayout (_RowColCount);
    }
    return $self->{_options}{-rows};
}

sub columns ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->configure   ( -columns => $value );
        $self->_drop_cells ( sub { $_[1] >= $value } );
        $self->QueueLayout (_RowColCount);
    }
    return $self->{_options}{-columns};
}

sub fixedrows ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->configure   ( -fixedrows => $value );
        $self->QueueLayout (_RowColCount);
    }
    return $self->{_options}{-fixedrows};
}

sub fixedcolumns ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->configure   ( -fixedcolumns => $value );
        $self->QueueLayout (_RowColCount);
    }
    return $self->{_options}{-fixedcolumns};
}

sub Create ( $self, $row, $column, $kind, @args ) {
    my $widget = $self->$kind (@args);
    $self->put ( $row, $column, $widget );
    return $widget;
}

sub totalRows ($self) {
    my $max = -1;
    for my $key ( keys %{ $self->{_cells} } ) {
        my ($row) = split /,/, $key;
        $max = $row if $row > $max;
    }
    return $max + 1;
}

sub totalColumns ($self) {
    my $max = -1;
    for my $key ( keys %{ $self->{_cells} } ) {
        my ( undef, $column ) = split /,/, $key;
        $max = $column if $column > $max;
    }
    return $max + 1;
}

sub Posn ( $self, $widget ) {
    return unless defined $widget;
    for my $key ( keys %{ $self->{_cells} } ) {
        my $cell = $self->{_cells}{$key};
        next
            unless $cell == $widget
            || ( $cell->can ('is_lazy_cell')
            && $cell->{widget}
            && $cell->{widget} == $widget );
        my @position = split /,/, $key;
        return wantarray ? @position : \@position;
    }
    return;
}

sub see ( $self, @args ) {
    my ( $row, $column );
    if ( @args >= 2 ) {
        ( $row, $column ) = @args;
    }
    elsif ( @args == 1 && blessed ( $args[0] ) ) {
        ( $row, $column ) = $self->Posn ( $args[0] );
        return unless defined($row);
    }
    else {
        return;
    }
    $self->_layout_cells;
    my ( $max_row, $max_col, $col_width, $row_height, $x_prefix, $y_prefix ) = $self->_grid_metrics;
    return unless defined($max_row) && $row <= $max_row && $column <= $max_col;
    my ( $fixed_rows, $fixed_cols, $fixed_width, $fixed_height, $total_width, $total_height ) =
        $self->_fixed_metrics;
    my $canvas      = $self->{_canvas};
    my $view_width  = $canvas->Width  || $canvas->ReqWidth  || 1;
    my $view_height = $canvas->Height || $canvas->ReqHeight || 1;
    my $old_x       = $self->{_scroll_x} // 0;
    my $old_y       = $self->{_scroll_y} // 0;

    if ( $column >= $fixed_cols ) {
        my $x = $x_prefix->[$column];
        my $w = $col_width->[$column];
        $self->{_scroll_x} = $x - $fixed_width
            if $x - $self->{_scroll_x} < $fixed_width;
        $self->{_scroll_x} = $x + $w - $view_width
            if $x + $w - $self->{_scroll_x} > $view_width;
    }
    if ( $row >= $fixed_rows ) {
        my $y = $y_prefix->[$row];
        my $h = $row_height->[$row];
        $self->{_scroll_y} = $y - $fixed_height
            if $y - $self->{_scroll_y} < $fixed_height;
        $self->{_scroll_y} = $y + $h - $view_height
            if $y + $h - $self->{_scroll_y} > $view_height;
    }
    $self->_layout_cells;
    my $new_x = $self->{_scroll_x} // 0;
    my $new_y = $self->{_scroll_y} // 0;
    return ( $old_x == $new_x && $old_y == $new_y ) ? 1 : 0;
}

sub clear ($self) {
    for my $widget ( values %{ $self->{_cells} } ) {
        if ( $widget->can ('is_lazy_cell') ) {
            $widget->destroy;
        }
        elsif ( $widget->Exists ) {
            $widget->destroy;
        }
    }
    $self->{_cells}    = {};
    $self->{_placed}   = {};
    $self->{_scroll_x} = 0;
    $self->{_scroll_y} = 0;
    Tk86::invoke ( 'place', 'forget', $self->{_top_mask}->PathName );
    Tk86::invoke ( 'place', 'forget', $self->{_left_mask}->PathName );
    $self->{_canvas}->configure ( -scrollregion => [ 0, 0, 1, 1 ] );
    $self->_init;
    $self->_sync_compat_cells;
    $self->QueueLayout (_SlaveSize);
    $self->_update_scrollbars;
    return 1;
}

sub update ($self) {
    $self->_ensure_scrollbars;
    $self->_layout_cells;
    return $self->SUPER::update;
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
        my $native = Tk86::Widget::configure ($self);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        my @out;
        my %have;
        for my $row (@rows) {
            if (   ref($row) eq 'ARRAY'
                && defined( $row->[0] )
                && exists $META{ $row->[0] } )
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
    if ( @args == 1 ) {
        my $option = $args[0];
        return Tk86::list_result ( $self->_custom_option_row ($option) )
            if exists $self->{_options}{$option};
        return $self->SUPER::configure ($option);
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %custom;
    for my $name ( keys %args ) {
        $custom{$name} = delete $args{$name} if exists $self->{_options}{$name};
    }
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    my %native_custom;
    for my $name (qw(-takefocus -highlightthickness)) {
        $native_custom{$name} = $custom{$name} if exists $custom{$name};
    }
    $self->_ensure_scrollbars if exists $custom{-scrollbars};
    $self->_layout_cells
        if grep { exists $custom{$_} } qw(-fixedrows -fixedcolumns -rows -columns);
    Tk86::Widget::configure ( $self, %native_custom ) if %native_custom;
    $self->SUPER::configure (%args)                   if %args;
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
    qw( -scrollbars -takefocus -rows -fixedrows -columns -fixedcolumns -lazycells -highlightthickness )
);

package Tk86::Table::Cell;
use v5.44;

our $AUTOLOAD;

sub _new ( $class, $table, $row, $column, $value ) {
    my ( $width, $height ) = $table->_measure_text ($value);
    return bless {
        table      => $table,
        row        => $row,
        column     => $column,
        value      => $value,
        req_width  => $width,
        req_height => $height,
        widget     => undef,
        destroyed  => 0,
    }, $class;
}

sub is_lazy_cell { return 1 }
sub table        { return $_[0]->{table} }
sub row          { return $_[0]->{row} }
sub column       { return $_[0]->{column} }
sub text         { return $_[0]->{value} }

sub set_value ( $self, $value ) {
    $self->{value} = $value;
    my ( $width, $height ) = $self->{table}->_measure_text ($value);
    $self->{req_width}  = $width;
    $self->{req_height} = $height;
    $self->{widget}->configure ( -text => $value ) if $self->{widget};
    return $self;
}

sub realize ($self) {
    return $self if $self->{destroyed} || $self->{widget};
    my $widget = Tk86::Label->new ( $self->{table}{_inner}, -text => $self->{value}, );
    $self->{widget} = $widget;
    $self->{table}{_realized}{ $self->{row} . ',' . $self->{column} } = $self;
    return $self;
}

sub unrealize ($self) {
    return $self unless $self->{widget};
    my $widget = $self->{widget};
    $self->{req_width}  = $widget->ReqWidth  || $self->{req_width};
    $self->{req_height} = $widget->ReqHeight || $self->{req_height};
    $widget->destroy if $widget->Exists;
    delete $self->{table}{_realized}{ $self->{row} . ',' . $self->{column} };
    $self->{widget} = undef;
    return $self;
}

sub widget ($self) {
    $self->realize;
    return $self->{widget};
}

sub PathName ($self) { return $self->widget->PathName }
sub Exists   ($self) { return $self->widget->Exists }

sub manager ($self) {
    return $self->{widget} ? $self->{widget}->manager : '';
}

sub place ( $self, @args ) {
    $self->realize;
    return $self->{widget}->place (@args);
}

sub placeForget ($self) {
    return $self->unrealize;
}

sub configure ( $self, @args ) {
    $self->realize;
    return $self->{widget}->configure (@args);
}

sub cget ( $self, @args ) {
    $self->realize;
    return $self->{widget}->cget (@args);
}

sub ReqWidth ($self) {
    return $self->{widget}->ReqWidth if $self->{widget};
    return $self->{req_width};
}

sub ReqHeight ($self) {
    return $self->{widget}->ReqHeight if $self->{widget};
    return $self->{req_height};
}

sub destroy ($self) {
    $self->unrealize;
    $self->{destroyed} = 1;
    return;
}

sub AUTOLOAD {
    my $self   = shift;
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->widget->$method (@_);
}

sub DESTROY { return }

1;
