package Tk86::Scrolled;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Widget';
use Tk86 ();

our $AUTOLOAD;

my %META = (
    '-scrollbars'   => [ 'scrollbars',   'Scrollbars',   'sw' ],
    '-autohidetime' => [ 'autoHideTime', 'AutoHideTime', 0 ],
    '-background'   => [ 'background',   'Background',   undef ],
    '-foreground'   => [ 'foreground',   'Foreground',   undef ],
    '-fg'           => [ 'foreground',   'Foreground',   undef ],
);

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

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $meta{ $row->[0] } )
        {
            next if $placed{ $row->[0] }++;
            push @out, $self->_custom_option_row ( $row->[0] );
        }
        else {
            $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
            push @out, $row;
        }
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub new ( $class, $parent, $type, %args ) {
    my $scrollbars   = delete $args{-scrollbars}   // 'se';
    my $autohidetime = delete $args{-autohidetime} // 0;
    my $self         = $class->_create ( $parent, 'frame', 'scrolled' );
    my $file         = "Tk86/$type.pm";
    require $file;
    my $widgetClass = "Tk86::$type";
    my $widget      = $widgetClass->new ( $self, %args );
    require Tk86::Scrollbar;
    require Tk86::Frame;
    my $scrollbarClass = 'Tk86::Scrollbar';
    my $xscrollbar =
        $scrollbarClass->new ( $self, -orient => 'horizontal', -command => [ 'xview', $widget ] );
    my $yscrollbar =
        $scrollbarClass->new ( $self, -orient => 'vertical', -command => [ 'yview', $widget ] );
    my $corner = Tk86::Frame->new (
        $self,
        -bd                 => 0,
        -highlightthickness => 0,
        -relief             => 'raised',
    );
    my $corner_color = eval { $widget->cget ('-background') };
    $corner->configure ( -background => $corner_color ) if defined($corner_color);
    $self->{_corner}       = $corner;
    $self->{_corner_color} = $corner_color;
    $self->{_scrolled}     = $widget;
    $self->{_xscrollbar}   = $xscrollbar;
    $self->{_yscrollbar}   = $yscrollbar;
    $self->{_scrollbars}   = $scrollbars;
    $self->{_autohidetime} = $autohidetime;
    $self->{_needed}       = { x => 1,     y => 1 };
    $self->{_hide_after}   = { x => undef, y => undef };
    $self->{_in_layout}    = 0;
    $self->Advertise ( 'scrolled'   => $widget );
    $self->Advertise ( lc($type)    => $widget );
    $self->Advertise ( 'xscrollbar' => $xscrollbar );
    $self->Advertise ( 'yscrollbar' => $yscrollbar );
    $self->Advertise ( 'corner'     => $corner );
    $self->bind      ( '<Configure>', sub { $self->_place_corner } );
    $self->_layout;
    return $self;
}

sub Advertise ( $self, $name, $widget = undef ) {
    if ( defined($widget) ) {
        $self->{_advertised}{$name} = $widget;
    }
    return $self->{_advertised}{$name};
}

sub Subwidget ( $self, $name ) {
    return $self->{_advertised}{$name};
}

sub _forget ( $self, $widget ) {
    Tk86::invoke ( 'pack', 'forget', $widget->PathName );
    return;
}

sub _scrollbar_set ( $self, $axis, @args ) {
    my $scrollbar = $axis eq 'x' ? $self->{_xscrollbar} : $self->{_yscrollbar};
    Tk86::invoke ( $scrollbar->PathName, 'set', @args );
    my ( $first, $last ) = @args;
    my $needed = 1;
    if ( defined($first) && defined($last) && $first <= 0 && $last >= 1 ) {
        $needed = 0;
    }
    $self->{_needed}{$axis} = $needed;
    $self->_apply_visibility unless $self->{_in_layout};
    $self->_place_corner     unless $self->{_in_layout};
    return;
}

sub _pack_scrollbar ( $self, $axis ) {
    my $option = $self->{_scrollbars};
    if ( $axis eq 'x' ) {
        $self->{_xscrollbar}->pack (
            -side => ( $option =~ /n/ ? 'top' : 'bottom' ),
            -fill => 'x'
        );
    }
    else {
        $self->{_yscrollbar}->pack (
            -side => ( $option =~ /w/ ? 'left' : 'right' ),
            -fill => 'y'
        );
    }
    return;
}

sub _cancel_hide ( $self, $axis ) {
    if ( my $after = delete $self->{_hide_after}{$axis} ) {
        Tk86::afterCancel ($after);
    }
    return;
}

sub _schedule_hide ( $self, $axis ) {
    $self->_cancel_hide ($axis);
    my $scrollbar = $axis eq 'x' ? $self->{_xscrollbar} : $self->{_yscrollbar};
    return unless $scrollbar && ( $scrollbar->manager // '' ) eq 'pack';
    my $delay = $self->{_autohidetime} // 0;
    if ( $delay > 0 ) {
        $self->{_hide_after}{$axis} = Tk86::after (
            $delay,
            sub {
                delete $self->{_hide_after}{$axis};
                return if $self->{_needed}{$axis};
                return unless ( $scrollbar->manager // '' ) eq 'pack';
                $self->_forget ($scrollbar);
                $self->_place_corner;
                return;
            }
        );
        return;
    }
    $self->_forget ($scrollbar);
    return;
}

sub _apply_visibility ($self) {
    return if $self->{_in_layout};
    my $option     = $self->{_scrollbars};
    my $horizontal = $option =~ /[ns]/;
    my $vertical   = $option =~ /[ew]/;
    my $autohide   = $option =~ /o/;
    my $xsb        = $self->{_xscrollbar};
    my $ysb        = $self->{_yscrollbar};
    for my $spec ( [ 'x', $horizontal, $xsb ], [ 'y', $vertical, $ysb ] ) {
        my ( $axis, $enabled, $scrollbar ) = @{$spec};
        next unless $enabled;
        my $wanted  = !$autohide || $self->{_needed}{$axis};
        my $managed = $scrollbar->manager;
        if ($wanted) {
            $self->_cancel_hide    ($axis);
            $self->_pack_scrollbar ($axis) if ( $managed // '' ) ne 'pack';
        }
        elsif ( ( $managed // '' ) eq 'pack' ) {
            $self->_schedule_hide ($axis);
        }
    }
    return;
}

sub _place_corner ($self) {
    my $corner = $self->{_corner} // return;
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    if (   !$xsb
        || !$ysb
        || ( $xsb->manager // '' ) ne 'pack'
        || ( $ysb->manager // '' ) ne 'pack' )
    {
        Tk86::invoke ( 'place', 'forget', $corner->PathName )
            if ( $corner->manager // '' ) eq 'place';
        return;
    }
    my $option = $self->{_scrollbars} // '';
    my $width  = $ysb->ReqWidth  || $ysb->Width  || 1;
    my $height = $xsb->ReqHeight || $xsb->Height || 1;
    my %place  = (
        -in     => $self,
        -width  => $width,
        -height => $height,
    );
    if ( $option =~ /n/ ) {
        $place{-rely} = 0;
        $place{-y}    = 0;
    }
    else {
        $place{-rely} = 1;
        $place{-y}    = -$height;
    }
    if ( $option =~ /w/ ) {
        $place{-relx} = 0;
        $place{-x} = 0;
    }
    else {
        $place{-relx} = 1;
        $place{-x} = -$width;
    }
    $corner->place (%place);
    $corner->lift;
    return;
}

sub _layout ($self) {
    my $widget = $self->{_scrolled};
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    my $option = $self->{_scrollbars};
    $self->{_in_layout} = 1;
    $self->_forget ($_) for ( $widget, $xsb, $ysb );
    my $horizontal = $option =~ /[ns]/;
    my $vertical   = $option =~ /[ew]/;
    my $autohide   = $option =~ /o/;
    $widget->pack ( -side => 'top', -fill => 'both', -expand => 1 );

    if ($horizontal) {
        $self->_pack_scrollbar ('x');
        $widget->configure (
            -xscrollcommand => $autohide
            ? sub { my (@args) = @_; $self->_scrollbar_set ( 'x', @args ) }
            : [ 'set', $xsb ]
        );
    }
    else {
        $widget->configure ( -xscrollcommand => '' );
    }
    if ($vertical) {
        $self->_pack_scrollbar ('y');
        $widget->configure (
            -yscrollcommand => $autohide
            ? sub { my (@args) = @_; $self->_scrollbar_set ( 'y', @args ) }
            : [ 'set', $ysb ]
        );
    }
    else {
        $widget->configure ( -yscrollcommand => '' );
    }
    $self->{_in_layout} = 0;
    $self->{_needed}    = { x => 1, y => 1 };
    $self->_apply_visibility;
    $self->_place_corner;
    return;
}

sub scrollbars ( $self, $option = undef ) {
    if ( defined($option) ) {
        croak ('invalid Tk86 scrollbar placement') unless $option =~ /\A[nsweo]*\z/;
        $self->{_scrollbars} = $option;
        $self->_layout;
    }
    return $self->{_scrollbars};
}

sub cornerBackground ( $self, $color = undef ) {
    if ( defined($color) ) {
        $self->{_corner_color} = $color;
        $self->{_corner}->configure ( -background => $color );
    }
    return $self->{_corner_color};
}

sub sync_corner_color ($self) {
    my $color = eval { $self->{_scrolled}->cget ('-background') };
    $color //= eval { $self->cget ('-background') };
    $self->cornerBackground ($color) if defined($color);
    return $self->{_corner_color};
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        $self->_require_alive;
        my @rows  = $self->{_scrolled}->configure;
        my %have  = map { ref($_) eq 'ARRAY' ? ( $_->[0] => 1 ) : () } @rows;
        my $frame = Tk86::Widget::configure ($self);
        for my $row ( @{ ref($frame) eq 'ARRAY' ? $frame : [] } ) {
            my $option = ref($row) eq 'ARRAY' ? $row->[0] : undef;
            next if defined($option) && $have{$option}++;
            push @rows, $row;
        }
        return @rows;
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        if ( exists $META{ $args[0] } ) {
            return Tk86::list_result ( $self->_custom_option_row ( $args[0] ) );
        }
        return $self->{_scrolled}->configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    $self->_require_alive;
    my $scrollbars   = delete $args{-scrollbars};
    my $autohidetime = delete $args{-autohidetime};
    my $background   = exists $args{-background} ? $args{-background} : undef;
    $self->{_scrolled}->configure (%args) if %args;
    $self->cornerBackground ($background) if exists $args{-background};
    $self->scrollbars       ($scrollbars) if defined($scrollbars);
    $self->{_autohidetime} = $autohidetime if defined($autohidetime);
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    return $self->scrollbars      if $option eq '-scrollbars';
    return $self->{_autohidetime} if $option eq '-autohidetime';
    my $value = eval { $self->{_scrolled}->cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_scrolled}->$method (@args);
}

sub DESTROY ($self) { return }

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, qw( -scrollbars -autohidetime ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return wantarray ? () : [];
    };
}

# Tk86 option cget wrapper
{
    my $tk86_original_cget = \&cget;
    no warnings 'redefine';
    *cget = sub {
        my ( $self, $option ) = @_;
        if ( $self->_custom_option_registered ($option) ) {
            my $value = eval { $self->$tk86_original_cget ($option) };
            return $value unless $@;
            return $self->{_exposed_options}{$option};
        }
        return $self->$tk86_original_cget ($option);
    };
}

1;
