package Tk::Tk86::Table;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Canvas    ();
use Tk::Tk86::Frame     ();
use Tk::Tk86::Label     ();
use Tk::Tk86::Scrollbar ();

my %DEFAULT = (
    -rows               => 0,
    -columns            => 0,
    -scrollbars         => 'se',
    -fixedrows          => 0,
    -fixedcolumns       => 0,
    -takefocus          => 1,
    -highlightthickness => 0,
);

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $option ( keys %DEFAULT ) {
        $custom{$option} = delete $args{$option} if exists $args{$option};
    }
    $custom{-rows}         //= $DEFAULT{-rows};
    $custom{-columns}      //= $DEFAULT{-columns};
    $custom{-scrollbars}   //= $DEFAULT{-scrollbars};
    $custom{-fixedrows}    //= $DEFAULT{-fixedrows};
    $custom{-fixedcolumns} //= $DEFAULT{-fixedcolumns};
    my $self = $class->_create ( $parent, 'frame', 'table', %args );
    $self->{_options} = {%custom};

    my $body   = Tk::Tk86::Frame->new ($self);
    my $canvas = Tk::Tk86::Canvas->new (
        $body,
        -bd                 => 0,
        -highlightthickness => 0,
    );
    my $inner  = Tk::Tk86::Frame->new ($canvas);
    my $window = $canvas->createWindow ( 0, 0, -anchor => 'nw', -window => $inner );
    $body->pack   ( -side => 'top',  -expand => 1, -fill => 'both' );
    $canvas->pack ( -side => 'left', -expand => 1, -fill => 'both' );
    $self->{_body}   = $body;
    $self->{_canvas} = $canvas;
    $self->{_inner}  = $inner;
    $self->{_window} = $window;
    $self->{_cells}  = {};
    $self->Advertise ( canvas => $canvas );
    $self->Advertise ( body   => $body );
    $canvas->bind    ( '<Configure>', sub { $self->_sync_scrollregion } );
    return $self;
}

sub _key ( $row, $column ) {
    return "$row,$column";
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
}

sub _sync_scrollregion ($self) {
    my $canvas = $self->{_canvas} // return;
    my $inner  = $self->{_inner}  // return;
    my $width  = $inner->ReqWidth  || 1;
    my $height = $inner->ReqHeight || 1;
    $canvas->itemconfigure ( $self->{_window}, -width => $width, -height => $height );
    $canvas->configure     ( -scrollregion => [ 0, 0, $width, $height ] );
    return;
}

sub _ensure_scrollbars ($self) {
    my $spec  = $self->{_options}{-scrollbars} // 'se';
    my $needx = $spec =~ /[ns]/ ? 1 : 0;
    my $needy = $spec =~ /[ew]/ ? 1 : 0;

    if ($needx) {
        unless ( $self->{_xbar} ) {
            my $bar = Tk::Tk86::Scrollbar->new ( $self, -orient => 'horizontal' );
            $bar->pack ( -side => $spec =~ /n/ ? 'top' : 'bottom', -fill => 'x' );
            $self->{_xbar} = $bar;
            $self->Advertise ( xscrollbar => $bar );
        }
        $self->{_canvas}->configure ( -xscrollcommand => [ 'set',   $self->{_xbar} ] );
        $self->{_xbar}->configure   ( -command        => [ 'xview', $self->{_canvas} ] );
    }
    elsif ( $self->{_xbar} ) {
        $self->{_canvas}->configure ( -xscrollcommand => '' );
        $self->{_xbar}->destroy;
        delete $self->{_xbar};
        delete $self->{_advertised}{xscrollbar};
    }

    if ($needy) {
        unless ( $self->{_ybar} ) {
            my $bar = Tk::Tk86::Scrollbar->new ( $self->{_body}, -orient => 'vertical' );
            $bar->pack ( -side => $spec =~ /w/ ? 'left' : 'right', -fill => 'y' );
            $self->{_ybar} = $bar;
            $self->Advertise ( yscrollbar => $bar );
        }
        $self->{_canvas}->configure ( -yscrollcommand => [ 'set',   $self->{_ybar} ] );
        $self->{_ybar}->configure   ( -command        => [ 'yview', $self->{_canvas} ] );
    }
    elsif ( $self->{_ybar} ) {
        $self->{_canvas}->configure ( -yscrollcommand => '' );
        $self->{_ybar}->destroy;
        delete $self->{_ybar};
        delete $self->{_advertised}{yscrollbar};
    }
    return;
}

sub put ( $self, $row, $column, $value ) {
    my $key = _key ( $row, $column );
    if ( my $existing = $self->{_cells}{$key} ) {
        if ( blessed ($value) ) {
            $self->{_cells}{$key} = $value;
            $value->grid (
                -in     => $self->{_inner},
                -row    => $row,
                -column => $column,
                -sticky => 'nsew'
            );
        }
        else {
            $existing->configure ( -text => $value );
        }
        $self->_sync_scrollregion;
        return $existing;
    }
    my $widget;
    if ( blessed ($value) ) {
        $widget = $value;
        $widget->grid (
            -in     => $self->{_inner},
            -row    => $row,
            -column => $column,
            -sticky => 'nsew'
        );
    }
    else {
        $widget = Tk::Tk86::Label->new ( $self->{_inner}, -text => $value );
        $widget->grid ( -row => $row, -column => $column, -sticky => 'nsew' );
    }
    $self->{_cells}{$key} = $widget;
    $self->_sync_scrollregion;
    return $widget;
}

sub get ( $self, $row, $column ) {
    return $self->{_cells}{ _key ( $row, $column ) };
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
    for my $key ( keys %{ $self->{_cells} } ) {
        next unless $self->{_cells}{$key} == $widget;
        return split /,/, $key;
    }
    return;
}

sub _scroll_to ( $self, $widget ) {
    return unless $widget;
    $self->_sync_scrollregion;
    my $canvas = $self->{_canvas};
    my @region = Tk::Tk86::splitList ( $canvas->cget ('-scrollregion') );
    return unless @region == 4;
    my $scroll_width  = $region[2] - $region[0];
    my $scroll_height = $region[3] - $region[1];
    return unless $scroll_width > 0 && $scroll_height > 0;
    my $view_width  = $canvas->Width  || $canvas->ReqWidth  || 1;
    my $view_height = $canvas->Height || $canvas->ReqHeight || 1;
    my ( $vx, $vy ) = Tk::Tk86::splitList ( $canvas->xview );
    my ( $hx, $hy ) = Tk::Tk86::splitList ( $canvas->yview );
    my $view_x = $vx * $scroll_width;
    my $view_y = $hy * $scroll_height;
    my $x      = $widget->x;
    my $y      = $widget->y;
    my $w      = $widget->Width;
    my $h      = $widget->Height;
    $view_x = $x                            if $x < $view_x;
    $view_x = $x + $w - $view_width         if $x + $w - $view_x > $view_width;
    $view_y = $y                            if $y < $view_y;
    $view_y = $y + $h - $view_height        if $y + $h - $view_y > $view_height;
    $view_x = 0                             if $view_x < 0;
    $view_y = 0                             if $view_y < 0;
    $view_x = $scroll_width - $view_width   if $view_x > $scroll_width - $view_width;
    $view_y = $scroll_height - $view_height if $view_y > $scroll_height - $view_height;
    $view_x = 0                             if $view_x < 0;
    $view_y = 0                             if $view_y < 0;
    $canvas->xview ( 'moveto', $view_x / $scroll_width );
    $canvas->yview ( 'moveto', $view_y / $scroll_height );
    return;
}

sub see ( $self, @args ) {
    if ( @args >= 2 ) {
        my ( $row, $column ) = @args;
        my $widget = $self->get ( $row, $column );
        $self->_scroll_to ($widget) if $widget;
    }
    elsif ( @args == 1 && blessed ( $args[0] ) ) {
        $self->_scroll_to ( $args[0] );
    }
    return;
}

sub clear ($self) {
    for my $widget ( values %{ $self->{_cells} } ) {
        $widget->destroy if $widget->Exists;
    }
    $self->{_cells} = {};
    $self->_sync_scrollregion;
    $self->{_canvas}->xview ( 'moveto', 0 );
    $self->{_canvas}->yview ( 'moveto', 0 );
    return;
}

sub update ($self) {
    $self->_ensure_scrollbars;
    $self->_sync_scrollregion;
    return $self->SUPER::update;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = Tk::Tk86::Widget::configure ($self);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        my %have   = map { $_->[0] => 1 } @rows;
        for my $option ( sort keys %{ $self->{_options} } ) {
            next if $have{$option};
            push @rows, $self->_custom_option_row ($option);
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return $self->_custom_option_row ($option)
            if exists $self->{_options}{$option};
        return Tk::Tk86::Widget::configure ( $self, $option );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %custom;
    for my $name ( keys %args ) {
        $custom{$name} = delete $args{$name} if exists $self->{_options}{$name};
    }
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    $self->_ensure_scrollbars                    if exists $custom{-scrollbars};
    Tk::Tk86::Widget::configure ( $self, %args ) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return Tk::Tk86::Widget::cget ( $self, $option );
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -scrollbars -takefocus -rows -fixedrows -columns -fixedcolumns -highlightthickness ) );

1;
