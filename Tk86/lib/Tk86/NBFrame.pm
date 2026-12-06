package Tk86::NBFrame;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86         ();
use Tk86::Button ();
use Tk86::Frame  ();

sub new ( $class, $parent, %args ) {
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~ /\A-(?:background|borderwidth|relief|width|height)\z/;
    }
    my $self = $class->_create ( $parent, 'frame', 'nbFrame', %frame_args );
    my $tabs = Tk86::Frame->new ($self);
    my $body = Tk86::Frame->new ($self);
    $tabs->pack ( -side => 'top', -fill => 'x' );
    $body->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_tabs}    = $tabs;
    $self->{_body}    = $body;
    $self->{_pages}   = {};
    $self->{_order}   = [];
    $self->{_active}  = undef;
    $self->{_options} = {
        -font          => undef,
        -gap           => 1,
        -underline     => undef,
        -dynamiclayout => 0,
        -takefocus     => 0,
    };
    $self->{_options}{$_} = $args{$_} for keys %args;
    $tabs->bind ( '<Configure>', sub { $self->_layout_tabs } );
    return $self;
}

sub add ( $self, $name, %args ) {
    Carp::croak ("page $name already exists") if exists $self->{_pages}{$name};
    my $label    = delete $args{-label} // $name;
    my $page     = Tk86::Frame->new ( $self->{_body}, -relief => 'raised' );
    my %tab_args = (
        -text      => $label,
        -underline => ( defined $self->{_options}{-underline} ? $self->{_options}{-underline} : 0 ),
        -command   => sub { $self->activate ($name) },
    );
    $tab_args{-font} = $self->{_options}{-font}
        if defined $self->{_options}{-font};
    my $tab = Tk86::Button->new ( $self->{_tabs}, %tab_args );
    $tab->pack ( -side => 'left', -padx => $self->{_options}{-gap} );
    $self->{_pages}{$name} = {
        page  => $page,
        tab   => $tab,
        label => $label,
        state => 'normal',
        args  => {%args},
    };
    push @{ $self->{_order} }, $name;
    $self->_layout_tabs;
    $self->activate ($name) unless defined $self->{_active};
    return $page;
}

sub pages ($self) { return @{ $self->{_order} } }

sub activate ( $self, $name ) {
    my $entry = $self->{_pages}{$name} or return;
    $_->{page}->packForget for values %{ $self->{_pages} };
    $entry->{page}->pack ( -expand => 1, -fill => 'both' );
    $self->{_active} = $name;
    return $entry->{page};
}

sub delete ( $self, $name, $destroy = 0 ) {
    my $entry = delete $self->{_pages}{$name} or return;
    $entry->{tab}->destroy;
    $entry->{page}->destroy if $destroy;
    @{ $self->{_order} } = grep { $_ ne $name } @{ $self->{_order} };
    $self->_layout_tabs;
    if ( ( $self->{_active} // '' ) eq $name ) {
        $self->{_active} = undef;
        $self->activate ( $self->{_order}[0] ) if @{ $self->{_order} };
    }
    return;
}

sub pagecget ( $self, $name, $option ) {
    my $entry = $self->{_pages}{$name} or return;
    $option =~ s/\A-//;
    return $entry->{state} if $option eq 'state';
    return $entry->{$option};
}

sub pageconfigure ( $self, $name, %args ) {
    my $entry = $self->{_pages}{$name} or return $self;
    if ( exists $args{-label} ) {
        $entry->{label} = $args{-label};
        $entry->{tab}->configure ( -text => $args{-label} );
        $self->_layout_tabs;
    }
    if ( exists $args{-underline} ) {
        $entry->{tab}->configure ( -underline => $args{-underline} );
    }
    if ( exists $args{-state} ) {
        $entry->{state} = $args{-state};
        my $state = $args{-state} eq 'disabled' ? 'disabled' : 'normal';
        $entry->{tab}->configure ( -state => $state );
    }
    @{ $entry->{args} }{ keys %args } = values %args;
    return $self;
}

sub move ( $self, $name, $before = undef ) {
    my @order = grep { $_ ne $name } @{ $self->{_order} };
    my $index = 0;
    if ( defined($before) ) {
        for my $i ( 0 .. $#order ) {
            if ( $order[$i] eq $before ) {
                $index = $i;
                last;
            }
        }
    }
    splice @order, $index, 0, $name;
    $self->{_order} = \@order;
    $self->_layout_tabs;
    return $self;
}

sub _forget_tabs ($self) {
    for my $name ( @{ $self->{_order} } ) {
        my $tab = $self->{_pages}{$name}{tab} or next;
        eval { Tk86::invoke ( 'pack',  'forget', $tab->PathName ) };
        eval { Tk86::invoke ( 'place', 'forget', $tab->PathName ) };
    }
    return;
}

sub _layout_tabs ($self) {
    return if $self->{_laying_out};
    my @names = @{ $self->{_order} };
    return unless @names;
    $self->{_laying_out} = 1;
    my $gap = $self->{_options}{-gap} // 1;
    $self->_forget_tabs;
    if ( !$self->{_options}{-dynamiclayout} ) {
        for my $name (@names) {
            $self->{_pages}{$name}{tab}->pack ( -side => 'left', -padx => $gap );
        }
        delete $self->{_laying_out};
        return;
    }
    my @natural = map { $self->{_pages}{$_}{tab}->ReqWidth } @names;
    my @heights = map { $self->{_pages}{$_}{tab}->ReqHeight } @names;
    my $height  = 1;
    for my $tab_height (@heights) {
        $height = $tab_height if $tab_height > $height;
    }
    my $spacing = 2 * $gap;
    my $total   = $spacing * @names;
    $total += $_ for @natural;
    my $available = $self->{_tabs}->Width;
    $available = $total if !$available || $available <= 1;
    my @widths = @natural;
    if ( $total > $available ) {
        my $usable = $available - $spacing * @names;
        $usable = 1 if $usable < 1;
        my $sum = 0;
        $sum += $_ for @natural;
        $sum = 1 if $sum < 1;
        my $scale = $usable / $sum;
        @widths = map { my $width = int( $_ * $scale ); $width < 1 ? 1 : $width } @natural;
    }
    my $x = 0;
    for my $index ( 0 .. $#names ) {
        my $tab = $self->{_pages}{ $names[$index] }{tab};
        $tab->place (
            -x      => $x,
            -y      => 0,
            -width  => $widths[$index],
            -height => $height,
        );
        $x += $widths[$index] + $spacing;
    }
    $self->{_tabs}->configure ( -height => $height )
        if ( $self->{_tabs}->Height || 0 ) != $height;
    delete $self->{_laying_out};
    return;
}

sub info ( $self, @args ) {
    if ( !@args ) {
        return map { ( $_ => $self->{_pages}{$_}{label} ) } @{ $self->{_order} };
    }
    my $name = shift @args;
    return unless exists $self->{_pages}{$name};
    return $self->pagecget ( $name, $args[0] ) if @args;
    return $self->{_pages}{$name}{page};
}

sub geometryinfo ($self) {
    return $self->{_tabs}->Height || $self->{_tabs}->ReqHeight;
}

sub identify ( $self, $x, $y ) {
    return undef unless defined $x && defined $y && $y >= 0;
    for my $name ( @{ $self->{_order} } ) {
        my $tab = $self->{_pages}{$name}{tab};
        my $tx  = $tab->x;
        my $ty  = $tab->y;
        return $name
            if $x >= $tx
            && $x <= $tx + $tab->Width
            && $y >= $ty
            && $y <= $ty + $tab->Height;
    }
    return undef;
}

sub focus ( $self, $name = undef ) {
    return $self->{_active} unless defined($name);
    $self->{_active} = $name if exists $self->{_pages}{$name};
    return $self->{_active};
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = Tk86::Widget::configure ($self);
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
        return Tk86::Widget::configure ( $self, $option );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %custom;
    for my $name ( keys %args ) {
        $custom{$name} = delete $args{$name} if exists $self->{_options}{$name};
    }
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    for my $name ( @{ $self->{_order} } ) {
        my $tab = $self->{_pages}{$name}{tab};
        $tab->configure ( -font      => $custom{-font} ) if exists $custom{-font};
        $tab->configure ( -underline => $custom{-underline} )
            if exists $custom{-underline};
    }
    $self->_layout_tabs
        if grep { exists $custom{$_} } qw(-font -gap -underline -dynamiclayout);
    Tk86::Widget::configure ( $self, %args ) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return Tk86::Widget::cget ( $self, $option );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -font -gap -underline -dynamiclayout -takefocus ) );

1;
