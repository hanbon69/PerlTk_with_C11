package Tk86::NBFrame;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86         ();
use Tk86::Button ();
use Tk86::Frame  ();

my %DEFAULT = (
    -font               => 'TkDefaultFont',
    -gap                => 1,
    -underline          => undef,
    -dynamiclayout      => 0,
    -tabscroll          => 0,
    -takefocus          => 1,
    -backpagecolor      => '#d9d9d9',
    -disabledforeground => '#a3a3a3',
    -focuscolor         => 'Black',
    -foreground         => 'Black',
    -inactivebackground => '#c3c3c3',
    -slave              => 1,
    -tabpadx            => 6,
    -tabpady            => 5,
);

my %META = (
    '-font'               => [ 'font',               'Font',               'TkDefaultFont' ],
    '-gap'                => [ 'gap',                'Gap',                1 ],
    '-underline'          => [ 'underline',          'Underline',          undef ],
    '-dynamiclayout'      => [ 'dynamiclayout',      'Dynamiclayout',      0 ],
    '-tabscroll'          => [ 'tabscroll',          'Tabscroll',          0 ],
    '-takefocus'          => [ 'takeFocus',          'TakeFocus',          1 ],
    '-backpagecolor'      => [ 'backPageColor',      'BackPageColor',      '#d9d9d9' ],
    '-disabledforeground' => [ 'disabledForeground', 'DisabledForeground', '#a3a3a3' ],
    '-focuscolor'         => [ 'focusColor',         'FocusColor',         'Black' ],
    '-foreground'         => [ 'foreground',         'Foreground',         'Black' ],
    '-inactivebackground' => [ 'inactiveBackground', 'Background',         '#c3c3c3' ],
    '-slave'              => [ 'slave',              'Slave',              1 ],
    '-tabpadx'            => [ 'tabPadX',            'Pad',                6 ],
    '-tabpady'            => [ 'tabPadY',            'Pad',                5 ],
    '-borderwidth'        => [ 'borderWidth',        'BorderWidth',        2 ],
    '-relief'             => [ 'relief',             'Relief',             'sunken' ],
);

my @TAB_OPTIONS = qw(-label -underline -state -anchor -bitmap -image -justify -wraplength);

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $name ( keys %DEFAULT ) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~
            /\A-(?:background|borderwidth|relief|width|height|cursor|highlightbackground|highlightcolor|highlightthickness)\z/;
    }
    $frame_args{-borderwidth} = 2        unless exists $frame_args{-borderwidth};
    $frame_args{-relief}      = 'sunken' unless exists $frame_args{-relief};
    $frame_args{-takefocus}   = 1        unless exists $frame_args{-takefocus};
    my $self = $class->_create ( $parent, 'frame', 'nbFrame', %frame_args );
    my $tabs = Tk86::Frame->new ($self);
    my $body = Tk86::Frame->new ($self);
    $tabs->pack ( -side => 'top', -fill => 'x' );
    $body->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $leftscroll = Tk86::Button->new (
        $tabs,
        -text      => '<',
        -padx      => 2,
        -pady      => 0,
        -takefocus => 0,
        -command   => sub { $self->_scroll_tabs (-1); return },
    );
    my $rightscroll = Tk86::Button->new (
        $tabs,
        -text      => '>',
        -padx      => 2,
        -pady      => 0,
        -takefocus => 0,
        -command   => sub { $self->_scroll_tabs (1); return },
    );
    $self->{_tabs}        = $tabs;
    $self->{_body}        = $body;
    $self->{_leftscroll}  = $leftscroll;
    $self->{_rightscroll} = $rightscroll;
    $self->{_taboffset}   = 0;
    $self->{_pages}       = {};
    $self->{_order}       = [];
    $self->{_active}      = undef;
    $self->{_options}     = { %DEFAULT, %custom };
    $self->{_options}{$_} = $args{$_} for keys %args;
    $self->_apply_style;
    $tabs->bind ( '<Configure>', sub { $self->_layout_tabs } );
    return $self;
}

sub _configure_tab ( $self, $tab, %args ) {
    return unless $tab;
    for my $name ( keys %args ) {
        next unless defined( $args{$name} );
        eval { $tab->configure ( $name => $args{$name} ); 1 };
    }
    return;
}

sub _apply_style ($self) {
    my $body = $self->{_body} or return;
    if ( defined( $self->{_options}{-backpagecolor} ) ) {
        $body->configure ( -background => $self->{_options}{-backpagecolor} );
    }
    for my $name ( @{ $self->{_order} // [] } ) {
        my $tab = $self->{_pages}{$name}{tab} or next;
        my %args;
        $args{-font}       = $self->{_options}{-font} if defined( $self->{_options}{-font} );
        $args{-foreground} = $self->{_options}{-foreground}
            if defined( $self->{_options}{-foreground} );
        $args{-disabledforeground} = $self->{_options}{-disabledforeground}
            if defined( $self->{_options}{-disabledforeground} );
        $args{-background} = $self->{_options}{-inactivebackground}
            if defined( $self->{_options}{-inactivebackground} );
        $args{-highlightcolor} = $self->{_options}{-focuscolor}
            if defined( $self->{_options}{-focuscolor} );
        $args{-padx} = $self->{_options}{-tabpadx}
            if defined( $self->{_options}{-tabpadx} );
        $args{-pady} = $self->{_options}{-tabpady}
            if defined( $self->{_options}{-tabpady} );
        $self->_configure_tab ( $tab, %args );
    }
    return;
}

sub add ( $self, $name, %args ) {
    Carp::croak ("page $name already exists") if exists $self->{_pages}{$name};
    my $label    = delete $args{-label} // $name;
    my $state    = delete $args{-state} // 'normal';
    my $page     = Tk86::Frame->new ( $self->{_body}, -relief => 'raised' );
    my %tab_args = (
        -text      => $label,
        -underline =>
            ( defined( $self->{_options}{-underline} ) ? $self->{_options}{-underline} : 0 ),
        -command => sub { $self->activate ($name) },
        -state   => $state eq 'disabled' ? 'disabled' : 'normal',
    );
    $tab_args{-font} = $self->{_options}{-font} if defined( $self->{_options}{-font} );
    my $tab = Tk86::Button->new ( $self->{_tabs}, %tab_args );
    $tab->pack ( -side => 'left', -padx => $self->{_options}{-gap} );
    $self->{_pages}{$name} = {
        page  => $page,
        tab   => $tab,
        label => $label,
        state => $state,
        args  => {%args},
    };
    my %tab_options = %args;
    delete $tab_options{-label};
    delete $tab_options{-state};
    $self->_configure_tab ( $tab, %tab_options ) if %tab_options;
    push @{ $self->{_order} }, $name;
    $self->_apply_style;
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
    my $key   = $option =~ s/\A-//r;
    return $entry->{state} if $key eq 'state';
    return $entry->{label} if $key eq 'label';
    my $tab_option = $key eq 'label' ? '-text' : $option;
    my $value      = eval { $entry->{tab}->cget ($tab_option) };
    return $value if defined($value) && !$@;
    return $entry->{args}{$option};
}

sub _page_option_row ( $self, $name, $option ) {
    my $entry = $self->{_pages}{$name} or return;
    my $key   = $option =~ s/\A-//r;
    return [ $option, $key, ucfirst($key), undef, $self->pagecget ( $name, $option ) ];
}

sub pageconfigure ( $self, $name, @args ) {
    my $entry = $self->{_pages}{$name} or return $self;
    if ( !@args ) {
        my @rows = map { $self->_page_option_row ( $name, $_ ) } @TAB_OPTIONS;
        return Tk86::list_result ( \@rows );
    }
    return Tk86::list_result ( $self->_page_option_row ( $name, $args[0] ) ) if @args == 1;
    Carp::croak ('odd number of arguments to pageconfigure') if @args % 2;
    my %args = @args;
    if ( exists $args{-label} ) {
        $entry->{label} = $args{-label};
        $entry->{tab}->configure ( -text => $args{-label} );
        $self->_layout_tabs;
    }
    if ( exists $args{-state} ) {
        $entry->{state} = $args{-state};
        $entry->{tab}->configure ( -state => $args{-state} eq 'disabled' ? 'disabled' : 'normal' );
    }
    my %tab_args = %args;
    delete @tab_args{qw(-label -state)};
    $self->_configure_tab ( $entry->{tab}, %tab_args ) if %tab_args;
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
    for my $button ( $self->{_leftscroll}, $self->{_rightscroll} ) {
        next unless $button;
        eval { Tk86::invoke ( 'place', 'forget', $button->PathName ) };
    }
    return;
}

sub _tab_metrics ( $self, $total, $bar_width ) {
    my $left  = $self->{_leftscroll};
    my $right = $self->{_rightscroll};
    my $width = $left ? $left->ReqWidth : 0;
    $width = 16 if $width < 1;
    my $other = $right ? $right->ReqWidth : 0;
    $width = $other if $other > $width;
    my $reserved  = $total > $bar_width ? $width * 2 : 0;
    my $available = $bar_width - $reserved;
    $available = 1 if $available < 1;
    my $max = $total - $available;
    $max = 0 if $max < 0;
    return ( $width, $available, $max );
}

sub _scroll_tabs ( $self, $direction ) {
    return $self unless $self->{_options}{-tabscroll};
    my $bar_width = $self->{_tabs}->Width;
    $bar_width = 1 if !$bar_width || $bar_width <= 1;
    my ( $width, $available, $max ) =
        $self->_tab_metrics ( $self->{_tabtotal} // 0, $bar_width );
    my $step = int( $available / 2 );
    $step = 1 if $step < 1;
    my $offset = ( $self->{_taboffset} // 0 ) + $direction * $step;
    $offset             = 0    if $offset < 0;
    $offset             = $max if $offset > $max;
    $self->{_taboffset} = $offset;
    $self->_layout_tabs;
    return $self;
}

sub _layout_tabs ($self) {
    return if $self->{_laying_out};
    my @names = @{ $self->{_order} };
    return unless @names;
    $self->{_laying_out} = 1;
    my $gap = $self->{_options}{-gap} // 1;
    $self->_forget_tabs;
    if ( !$self->{_options}{-dynamiclayout} && !$self->{_options}{-tabscroll} ) {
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
    if ( $self->{_options}{-tabscroll} ) {
        $self->{_tabtotal} = $total;
        my ( $button_width, $usable, $max ) = $self->_tab_metrics ( $total, $available );
        $self->{_taboffset} = $max
            if ( $self->{_taboffset} // 0 ) > $max;
        $self->{_taboffset} = 0 if ( $self->{_taboffset} // 0 ) < 0;
        my $offset = $self->{_taboffset} // 0;
        my $x      = $total > $available ? $button_width : 0;
        for my $index ( 0 .. $#names ) {
            my $tab = $self->{_pages}{ $names[$index] }{tab};
            $tab->place (
                -x      => $x - $offset,
                -y      => 0,
                -width  => $natural[$index],
                -height => $height,
            );
            $x += $natural[$index] + $spacing;
        }
        $self->{_tabs}->configure ( -height => $height )
            if ( $self->{_tabs}->Height || 0 ) != $height;
        if ( $total > $available ) {
            my $left  = $self->{_leftscroll};
            my $right = $self->{_rightscroll};
            $left->place (
                -x      => 0,
                -y      => 0,
                -width  => $button_width,
                -height => $height,
            );
            $right->place (
                -x      => $available - $button_width,
                -y      => 0,
                -width  => $button_width,
                -height => $height,
            );
            $left->lift;
            $right->lift;
            $left->configure  ( -state => $offset > 0    ? 'normal' : 'disabled' );
            $right->configure ( -state => $offset < $max ? 'normal' : 'disabled' );
        }
        delete $self->{_laying_out};
        return;
    }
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

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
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
        return Tk86::list_result ( $self->_custom_option_row ($option) )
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
    $self->_apply_style if %custom;
    $self->_layout_tabs
        if grep { exists $custom{$_} }
        qw(-font -gap -underline -dynamiclayout -tabscroll -tabpadx -tabpady);
    Tk86::Widget::configure ( $self, %args ) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return Tk86::Widget::cget ( $self, $option );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -font -gap -underline -dynamiclayout -tabscroll -takefocus -backpagecolor -disabledforeground -focuscolor -foreground -inactivebackground -slave -tabpadx -tabpady -borderwidth -relief )
);

1;
