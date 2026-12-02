package Tk::Tk86::Table;
use v5.44;
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Frame     ();
use Tk::Tk86::Label     ();
use Tk::Tk86::Scrollbar ();

sub new ( $class, $parent, %args ) {
    my $rows    = delete $args{-rows}    // 0;
    my $columns = delete $args{-columns} // 0;
    delete @args{qw(-fixedrows -fixedcolumns -scrollbars -takefocus)};
    my $self  = $class->_create ( $parent, 'frame', 'table', %args );
    my $inner = Tk::Tk86::Frame->new ($self);
    $inner->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_inner}   = $inner;
    $self->{_cells}   = {};
    $self->{_rows}    = $rows;
    $self->{_columns} = $columns;
    return $self;
}

sub _key ( $row, $column ) {
    return "$row,$column";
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

sub see ( $self, @args ) {
    if ( @args == 2 ) {
        my ( $row, $column ) = @args;
        my $widget = $self->get ( $row, $column );
        $widget->update if $widget;
    }
    elsif ( @args == 1 && blessed ( $args[0] ) ) {
        $args[0]->update;
    }
    return;
}

sub clear ($self) {
    for my $widget ( values %{ $self->{_cells} } ) {
        $widget->destroy if $widget->Exists;
    }
    $self->{_cells} = {};
    return;
}

sub _ensure_scrollbars ($self) {
    return if $self->{_scrollbars_created};
    $self->{_scrollbars_created} = 1;
    my $x = Tk::Tk86::Scrollbar->new ( $self, -orient => 'horizontal' );
    my $y = Tk::Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    $x->pack         ( -side => 'bottom', -fill => 'x' );
    $y->pack         ( -side => 'right',  -fill => 'y' );
    $self->Advertise ( xscrollbar => $x );
    $self->Advertise ( yscrollbar => $y );
    return;
}

sub update ($self) {
    $self->_ensure_scrollbars;
    return $self->SUPER::update;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -scrollbars -takefocus -rows -fixedrows -columns -fixedcolumns -highlightthickness ) );

1;
