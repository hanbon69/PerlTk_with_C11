package Tk86::NoteBook;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86           ();
use Tk86::Button   ();
use Tk86::Callback ();
use Tk86::Ev       ();
use Tk86::Frame    ();

my %DEFAULT = (
    -backpagecolor      => '#d9d9d9',
    -disabledforeground => '#a3a3a3',
    -focuscolor         => 'Black',
    -font               => 'TkDefaultFont',
    -inactivebackground => '#c3c3c3',
    -ipadx              => 0,
    -ipady              => 0,
    -slave              => 1,
    -tabpadx            => 6,
    -tabpady            => 5,
    -dynamicgeometry    => 0,
);

my %META = (
    '-ipadx'              => [ 'ipadX',              'Pad',                0 ],
    '-ipady'              => [ 'ipadY',              'Pad',                0 ],
    '-takefocus'          => [ 'takeFocus',          'TakeFocus',          0 ],
    '-dynamicgeometry'    => [ 'dynamicGeometry',    'DynamicGeometry',    0 ],
    '-backpagecolor'      => [ 'backPageColor',      'BackPageColor',      '#d9d9d9' ],
    '-disabledforeground' => [ 'disabledForeground', 'DisabledForeground', '#a3a3a3' ],
    '-focuscolor'         => [ 'focusColor',         'FocusColor',         'Black' ],
    '-font'               => [ 'font',               'Font',               'TkDefaultFont' ],
    '-inactivebackground' => [ 'inactiveBackground', 'Background',         '#c3c3c3' ],
    '-slave'              => [ 'slave',              'Slave',              1 ],
    '-tabpadx'            => [ 'tabPadX',            'Pad',                6 ],
    '-tabpady'            => [ 'tabPadY',            'Pad',                5 ],
    '-borderwidth'        => [ 'borderWidth',        'BorderWidth',        2 ],
    '-relief'             => [ 'relief',             'Relief',             'sunken' ],
);

my @TAB_OPTIONS = qw(
    -anchor -bitmap -image -justify -label -state -underline -wraplength
);

my %TAB_DEFAULTS = (
    '-anchor'     => 'center',
    '-bitmap'     => undef,
    '-image'      => '',
    '-justify'    => 'center',
    '-label'      => '',
    '-state'      => 'normal',
    '-underline'  => -1,
    '-wraplength' =>  0,
);

my %TAB_ROW_DEFAULTS = (
    '-anchor'     => 'c',
    '-bitmap'     => undef,
    '-image'      => '',
    '-justify'    => 'center',
    '-label'      => undef,
    '-state'      => 'normal',
    '-underline'  => -1,
    '-wraplength' =>  0,
);

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    my @bindings = (
        [ '<ButtonPress-1>',   'MouseDown',     1 ],
        [ '<ButtonRelease-1>', 'MouseUp',       1 ],
        [ '<B1-Motion>',       'MouseDown',     1 ],
        [ '<Left>',            'FocusNext',     'prev' ],
        [ '<Right>',           'FocusNext',     'next' ],
        [ '<Return>',          'SetFocusByKey', 0 ],
        [ '<space>',           'SetFocusByKey', 0 ],
    );
    for my $spec (@bindings) {
        my ( $sequence, $method, $needs_xy ) = @{$spec};
        my $callback = sub {
            my ( $command, $path, @args ) = @_;
            my $widget = $mw->_find_widget ($path);
            if ($widget) {
                if ( $method eq 'FocusNext' ) {
                    $widget->FocusNext ( $args[0] // 'next' );
                }
                elsif ( $method eq 'MouseDown' || $method eq 'MouseUp' ) {
                    $widget->$method ( $args[0], $args[1] )
                        if defined( $args[0] ) && defined( $args[1] );
                }
                else {
                    $widget->$method;
                }
            }
            return;
        };
        my @subs = ( Tk86::Ev->new ('W') );
        push @subs, Tk86::Ev->new ('x'), Tk86::Ev->new ('y') if $needs_xy;
        if ( $method eq 'FocusNext' ) {
            my $dir = $spec->[2];
            $callback = sub {
                my ( $command, $path ) = @_;
                my $widget = $mw->_find_widget ($path);
                $widget->FocusNext ($dir) if $widget;
                return;
            };
            @subs = ( Tk86::Ev->new ('W') );
        }
        $mw->bindClass ( $class, $sequence, [ $callback, @subs ] );
    }
    return $class;
}

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $name ( keys %DEFAULT ) {
        $custom{$name} = delete $args{$name} if exists $args{$name};
    }
    $args{-borderwidth} = 2        unless exists $args{-borderwidth} || exists $args{-bd};
    $args{-relief}      = 'raised' unless exists $args{-relief};
    $args{-takefocus}   = 1        unless exists $args{-takefocus};
    my $self = $class->_frame_new ( $parent, 'frame', 'noteBook', %args );
    my $tabs = Tk86::Frame->new ($self);
    my $body = Tk86::Frame->new ($self);
    $tabs->pack ( -side => 'top', -fill => 'x' );
    $body->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_tabs}      = $tabs;
    $self->{_body}      = $body;
    $self->{_pages}     = {};
    $self->{_order}     = [];
    $self->{_active}    = undef;
    $self->{_meta}      = {};
    $self->{_tab_names} = {};
    $self->{_options}   = { %DEFAULT, %custom };
    $tabs->bind ( '<Configure>', sub { $self->_layout_tabs } );
    $self->_apply_style;
    $self->{resize}   = 0;
    $self->{counter}  = 0;
    $self->{'pad-x1'} = undef;
    $self->{'pad-x2'} = undef;
    $self->{'pad-y1'} = undef;
    $self->{'pad-y2'} = undef;
    $self->{minW}     = 1;
    $self->{minH}     = 1;
    $self->bind ( '<Configure>', sub { $self->MasterGeomProc; return } );
    $self->OnDestroy (
        sub {
            if ( my $id = delete $self->{_resize_id} ) {
                eval { Tk86::afterCancel ($id) };
            }
            return;
        }
    );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub _apply_style ($self) {
    my $body = $self->{_body} or return;
    if ( defined( $self->{_options}{-backpagecolor} ) ) {
        $body->configure ( -background => $self->{_options}{-backpagecolor} );
    }
    my $foreground = eval { $self->cget ('-foreground') };
    for my $name ( @{ $self->{_order} // [] } ) {
        my $tab = $self->{_meta}{$name}{tab} or next;
        my %args;
        $args{-font}               = $self->{_options}{-font} if defined $self->{_options}{-font};
        $args{-foreground}         = $foreground              if defined $foreground;
        $args{-disabledforeground} = $self->{_options}{-disabledforeground}
            if defined $self->{_options}{-disabledforeground};
        $args{-background} = $self->{_options}{-inactivebackground}
            if defined $self->{_options}{-inactivebackground};
        $args{-highlightcolor} = $self->{_options}{-focuscolor}
            if defined $self->{_options}{-focuscolor};
        $args{-padx} = $self->{_options}{-tabpadx}
            if defined $self->{_options}{-tabpadx};
        $args{-pady} = $self->{_options}{-tabpady}
            if defined $self->{_options}{-tabpady};
        eval { $tab->configure (%args); 1 };
    }
    return;
}

sub add ( $self, $name, %args ) {
    Carp::croak ("$name already exists") if exists $self->{_pages}{$name};
    my %tab_options = %TAB_DEFAULTS;
    my $label       = delete $args{-label};
    my $underline   = delete $args{-underline};
    my $state       = delete $args{-state};
    for my $option (@TAB_OPTIONS) {
        next if $option eq '-underline' || $option eq '-label' || $option eq '-state';
        next unless exists $args{$option};
        $tab_options{$option} = delete $args{$option};
    }
    $label               = $name    unless defined($label);
    $state               = 'normal' unless defined($state);
    $tab_options{-label} = $label;
    $tab_options{-state} = $state;
    $tab_options{-underline} =
          defined($underline)                      ? $underline
        : defined( $self->{_options}{-underline} ) ? $self->{_options}{-underline}
        :                                            $TAB_DEFAULTS{-underline};
    my $createcmd = delete $args{-createcmd};
    my $raisecmd  = delete $args{-raisecmd};
    my $page      = Tk86::Frame->new ( $self->{_body}, -relief => 'raised' );
    my %tab_args  = (
        -text      => $label,
        -underline => $tab_options{-underline},
        -command   => sub {
            return if $self->{_tab_press};
            $self->raise ($name);
        },
        -cursor => 'hand2',
        -state  => $state eq 'disabled' ? 'disabled' : 'normal',
    );
    for my $option (qw(-anchor -justify -wraplength)) {
        $tab_args{$option} = $tab_options{$option}
            if defined $tab_options{$option};
    }
    $tab_args{-bitmap} = $tab_options{-bitmap}
        if defined $tab_options{-bitmap};
    $tab_args{-image} = $tab_options{-image}
        if defined( $tab_options{-image} ) && length( $tab_options{-image} );
    my $tab = Tk86::Button->new ( $self->{_tabs}, %tab_args );
    $page->bind ( '<Configure>', sub { $self->ClientGeomProc ( '-configure', $page ); return } );
    $self->{_pages}{$name} = $page;
    $self->{_meta}{$name}  = {
        label       => $label,
        underline   => $tab_options{-underline},
        state       => $state,
        tab         => $tab,
        createcmd   => defined($createcmd) ? Tk86::Callback->new ($createcmd) : undef,
        raisecmd    => defined($raisecmd)  ? Tk86::Callback->new ($raisecmd)  : undef,
        tab_options => \%tab_options,
    };
    push @{ $self->{_order} }, $name;
    $self->{_tab_names}{ $tab->PathName } = $name;
    $self->_bind_tab_keys ($tab);
    $self->_bind_tab_drag ( $tab, $name );
    $self->_bind_keys unless $self->{_keys_bound};
    $self->_apply_style;
    $self->_layout_tabs;
    $self->_sync_geometry;
    $self->QueueResize;
    return $page;
}

sub _callback ( $self, $callback, $page ) {
    return undef unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, $page );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $page );
    }
    if ( ref($callback) && $callback->can ('Call') ) {
        return $callback->Call ( $self, $page );
    }
    return undef;
}

sub _bind_keys ($self) {
    $self->{_keys_bound} = 1;
    $self->_bind_tab_keys ($_) for $self, $self->{_tabs};
    $self->_bind_tab_keys ( $_->{tab} ) for values %{ $self->{_meta} };
    return;
}

sub _bind_tab_keys ( $self, $widget ) {
    $widget->bind ( '<Control-Tab>',          sub { $self->Next } );
    $widget->bind ( '<Control-ISO_Left_Tab>', sub { $self->Prev } );
    $widget->bind ( '<Control-Next>',         sub { $self->Next } );
    $widget->bind ( '<Control-Prior>',        sub { $self->Prev } );
    $widget->bind ( '<Left>',                 sub { $self->Prev } );
    $widget->bind ( '<Right>',                sub { $self->Next } );
    $widget->bind ( '<Return>',               sub { $self->raise ( $self->{_active} // '' ) } );
    $widget->bind ( '<space>',                sub { $self->raise ( $self->{_active} // '' ) } );
    return;
}

sub _bind_tab_drag ( $self, $tab, $name ) {
    my @where = ( Tk86::Ev->new ('X'), Tk86::Ev->new ('Y') );
    $tab->bind (
        '<ButtonPress-1>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                $self->_tab_drag_start ( $name, $x, $y );
            },
            @where
        ]
    );
    $tab->bind (
        '<B1-Motion>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                $self->_tab_drag_motion ( $x, $y );
            },
            @where
        ]
    );
    $tab->bind (
        '<ButtonRelease-1>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                $self->_tab_drag_end ( $x, $y );
            },
            @where
        ]
    );
    return;
}

sub _tab_at_root ( $self, $root_x, $root_y ) {
    for my $name ( @{ $self->{_order} } ) {
        my $tab = $self->{_meta}{$name}{tab} or next;
        next unless $tab->IsMapped;
        my $x = $tab->rootx;
        my $y = $tab->rooty;
        return $name
            if $root_x >= $x
            && $root_x < $x + $tab->Width
            && $root_y >= $y
            && $root_y < $y + $tab->Height;
    }
    return;
}

sub _tab_drag_start ( $self, $name, $root_x, $root_y ) {
    return unless exists $self->{_meta}{$name};
    $self->{_tab_press}     = 1;
    $self->{_tab_drag}      = $name;
    $self->{_tab_drag_used} = 0;
    return;
}

sub _tab_drag_motion ( $self, $root_x, $root_y ) {
    my $name   = $self->{_tab_drag}                       or return;
    my $target = $self->_tab_at_root ( $root_x, $root_y ) or return;
    return if $target eq $name;
    my $target_tab     = $self->{_meta}{$target}{tab} or return;
    my @others         = grep { $_ ne $name } @{ $self->{_order} };
    my ($target_index) = grep { $others[$_] eq $target } 0 .. $#others;
    return unless defined($target_index);
    my $insert = $target_index;
    $insert++ if $root_x > $target_tab->rootx + $target_tab->Width / 2;
    $self->_reorder_tab ( $name, $insert );
    $self->{_tab_drag_used} = 1;
    return;
}

sub _tab_drag_end ( $self, $root_x, $root_y ) {
    my $name = delete $self->{_tab_drag};
    my $used = delete $self->{_tab_drag_used};
    delete $self->{_tab_press};
    if ( defined($name) && !$used ) {
        $self->raise ($name);
    }
    return;
}

sub _reorder_tab ( $self, $name, $insert ) {
    my @order = @{ $self->{_order} };
    my ($old) = grep { $order[$_] eq $name } 0 .. $#order;
    return unless defined($old);
    splice @order, $old, 1;
    $insert = 0      if $insert < 0;
    $insert = @order if $insert > @order;
    splice @order, $insert, 0, $name;
    $self->{_order} = \@order;
    $self->_layout_tabs;
    return $self;
}

sub move_page ( $self, $name, $index ) {
    return $self->_reorder_tab ( $name, $index );
}

sub _layout_tabs ($self) {
    return if $self->{_laying_out};
    my @names = @{ $self->{_order} };
    return unless @names;
    $self->{_laying_out} = 1;
    my $ipadx   = $self->cget ('-ipadx') // 1;
    my $gap     = 2 + 2 * $ipadx;
    my @natural = map { $self->{_meta}{$_}{tab}->ReqWidth } @names;
    my @heights = map { $self->{_meta}{$_}{tab}->ReqHeight } @names;
    my $height  = 1;

    for my $tab_height (@heights) {
        $height = $tab_height if $tab_height > $height;
    }
    my $total = $gap * @names;
    $total += $_ for @natural;
    my $available = $self->{_tabs}->Width;
    $available = $total if !$available || $available <= 1;
    my @widths = @natural;

    if ( $total > $available ) {
        my $usable = $available - $gap * @names;
        $usable = 1 if $usable < 1;
        my $sum = 0;
        $sum += $_ for @natural;
        $sum = 1 if $sum < 1;
        my $scale = $usable / $sum;
        @widths = map { my $w = int( $_ * $scale ); $w < 1 ? 1 : $w } @natural;
    }
    my $x = 0;
    for my $index ( 0 .. $#names ) {
        my $tab = $self->{_meta}{ $names[$index] }{tab};
        $tab->place (
            -x      => $x,
            -y      => 0,
            -width  => $widths[$index],
            -height => $height,
        );
        $x += $widths[$index] + $gap;
    }
    $self->{_tabs}->configure ( -height => $height )
        if ( $self->{_tabs}->Height || 0 ) != $height;
    delete $self->{_laying_out};
    return;
}

sub Next ($self) {
    return $self->_step (1);
}

sub Prev ($self) {
    return $self->_step (-1);
}

sub _step ( $self, $direction ) {
    my @pages = @{ $self->{_order} };
    return unless @pages;
    my $active = $self->{_active};
    my $index  = defined($active) ? ( grep { $pages[$_] eq $active } 0 .. $#pages )[0] : -1;
    $index = 0 if !defined $index;
    for ( 1 .. @pages ) {
        $index = ( $index + $direction ) % @pages;
        my $name = $pages[$index];
        next if $self->{_meta}{$name}{state} eq 'disabled';
        return $self->raise ($name);
    }
    return;
}

sub pages ($self) {
    return @{ $self->{_order} };
}

sub raised ($self) {
    return $self->{_active};
}

sub page_widget ( $self, @args ) {
    if (@args) {
        my $name = shift @args;
        if (@args) {
            my $widget = shift @args;
            if ( defined($widget) ) {
                $self->{_pages}{$name} = $widget;
            }
            else {
                return delete $self->{_pages}{$name};
            }
        }
        return $self->{_pages}{$name};
    }
    return values %{ $self->{_pages} };
}

sub _validate_side ( $self, $side ) {
    return 1 if defined($side) && $side eq 'acrosstop';
    return 1 if defined($side) && $side =~ /\A(?:top|bottom|left|right)\z/;
    Carp::croak (qq{bad side "$side": must be top, bottom, left, or right});
}

sub raise ( $self, $name ) {
    return '' unless defined($name) && exists $self->{_pages}{$name};
    my $meta = $self->{_meta}{$name} or return '';
    return '' if ( $meta->{state} // 'normal' ) eq 'disabled';
    my $page = $self->{_pages}{$name};
    $_->packForget for values %{ $self->{_pages} };
    $page->pack ( -expand => 1, -fill => 'both' );
    $self->{_active}    = $name;
    $self->{_nb_active} = $name;
    $self->{_focus}     = $name;
    my $result;

    if ( defined( $meta->{createcmd} ) ) {
        my $create = delete $meta->{createcmd};
        $result = $self->_callback ( $create, $page );
    }
    my $raise_result = $self->_callback ( $meta->{raisecmd}, $page );
    $result = $raise_result if defined($raise_result);
    $self->_sync_geometry;
    return defined($result) ? $result : '';
}

sub _sync_geometry ($self) {
    return unless $self->{_body} && $self->{_body}->Exists;
    if ( $self->cget ('-dynamicgeometry') ) {
        eval { $self->{_body}->packPropagate (1) };
        eval { $self->{_body}->configure ( -width => 0, -height => 0 ) };
        return;
    }
    my ( $width, $height ) = ( 1, 1 );
    for my $name ( @{ $self->{_order} } ) {
        my $page        = $self->{_pages}{$name} or next;
        my $page_width  = eval { $page->ReqWidth }  || 0;
        my $page_height = eval { $page->ReqHeight } || 0;
        $width  = $page_width  if $page_width > $width;
        $height = $page_height if $page_height > $height;
    }
    eval { $self->{_body}->packPropagate (0) };
    eval { $self->{_body}->configure ( -width => $width, -height => $height ) };
    return;
}

sub _tab_option ( $self, $meta, $option ) {
    my $key = $option =~ /\A-/ ? $option : "-$option";
    return $meta->{label}     if $key eq '-label';
    return $meta->{state}     if $key eq '-state';
    return $meta->{createcmd} if $key eq '-createcmd';
    return $meta->{raisecmd}  if $key eq '-raisecmd';
    Carp::croak (qq{unknown option "$option"}) unless exists $TAB_DEFAULTS{$key};
    my $entry_options = $meta->{tab_options} || {};
    if ( $key eq '-image' ) {
        my $value = eval { $meta->{tab}->cget ('-image') };
        return defined($value) ? $value : '';
    }
    if ( $key eq '-underline' ) {
        my $value = eval { $meta->{tab}->cget ('-underline') };
        return defined($value) ? $value : $TAB_DEFAULTS{-underline};
    }
    if ( exists $entry_options->{$key} && defined $entry_options->{$key} ) {
        my $value = eval { $meta->{tab}->cget ($key) };
        return $value if defined($value) && !$@;
        return $entry_options->{$key};
    }
    my $value = eval { $meta->{tab}->cget ($key) };
    return $value                 if defined($value) && !$@;
    return $entry_options->{$key} if exists $entry_options->{$key};
    return $TAB_DEFAULTS{$key};
}

sub _configure_tab ( $self, $tab, %args ) {
    return unless $tab;
    for my $name ( keys %args ) {
        next unless defined( $args{$name} );
        eval { $tab->configure ( $name => $args{$name} ); 1 };
    }
    return;
}

sub pagecget ( $self, $name, $option ) {
    my $meta = $self->{_meta}{$name};
    if ( !defined $meta ) {
        Carp::carp (qq{page $name does not exist});
        return undef;
    }
    return $self->_tab_option ( $meta, $option );
}

sub _page_option_row ( $self, $name, $option ) {
    my $meta = $self->{_meta}{$name};
    if ( !defined $meta ) {
        Carp::carp (qq{page $name does not exist});
        return undef;
    }
    my $key = $option =~ /\A-/ ? $option : "-$option";
    return [ $key, undef, undef, $TAB_ROW_DEFAULTS{$key}, $self->_tab_option ( $meta, $key ) ]
        if exists $TAB_DEFAULTS{$key};
    return [ $key, undef, undef, undef, $self->_tab_option ( $meta, $key ) ]
        if $key eq '-createcmd' || $key eq '-raisecmd';
    Carp::croak (qq{unknown option "$option"});
}

sub _apply_pageconfigure ( $self, $name, %args ) {
    my $meta = $self->{_meta}{$name} or return undef;
    for my $option ( keys %args ) {
        my $key = $option =~ /\A-/ ? $option : "-$option";
        Carp::croak (qq{Bad option `$option'})
            unless exists $TAB_DEFAULTS{$key};
    }
    my %tab_args;
    for my $option ( keys %args ) {
        my $key   = $option =~ /\A-/ ? $option : "-$option";
        my $value = $args{$option};
        if ( $key eq '-label' ) {
            $meta->{label} = $value;
            $meta->{tab_options}{-label} = $value;
            $meta->{tab}->configure ( -text => $value ) if defined $value;
            $self->_layout_tabs;
        }
        elsif ( $key eq '-state' ) {
            $meta->{state} = $value;
            $meta->{tab_options}{-state} = $value;
            $meta->{tab}->configure (
                -state => ( $value // 'normal' ) eq 'disabled' ? 'disabled' : 'normal' );
        }
        elsif ( $key eq '-underline' ) {
            $meta->{underline} = $value;
            $meta->{tab_options}{-underline} = $value;
            $meta->{tab}->configure ( -underline => $value ) if defined $value;
        }
        else {
            $meta->{tab_options}{$key} = $value;
            $tab_args{$key} = $value if defined($value);
        }
    }
    if (%tab_args) {
        $self->_apply_style;
        $self->_configure_tab ( $meta->{tab}, %tab_args );
        $self->_layout_tabs;
    }
    return undef;
}

sub pageconfigure ( $self, $name, @rest ) {
    my $meta = $self->{_meta}{$name};
    return ''                                                if !defined $meta;
    return undef                                             if @rest == 1;
    Carp::croak ('odd number of arguments to pageconfigure') if @rest % 2;
    my %args = @rest;
    my $ccmd = delete $args{-createcmd};
    my $rcmd = delete $args{-raisecmd};
    $meta->{createcmd} = Tk86::Callback->new ($ccmd) if defined($ccmd);
    $meta->{raisecmd}  = Tk86::Callback->new ($rcmd) if defined($rcmd);

    if ( keys %args ) {
        $self->_apply_pageconfigure ( $name, %args );
    }
}

sub delete ( $self, $name, $destroy = 0 ) {
    my $page = delete $self->{_pages}{$name};
    my $meta = delete $self->{_meta}{$name};
    if ( !defined($page) || !defined($meta) ) {
        Carp::carp (qq{page $name does not exist}) unless $destroy;
        return $destroy ? undef : 1;
    }
    $meta->{tab}->destroy if $meta->{tab};
    $page->destroy        if $destroy || $page->Exists;
    @{ $self->{_order} } = grep { $_ ne $name } @{ $self->{_order} };
    delete $self->{_tab_names}{ $meta->{tab}->PathName } if $meta->{tab};
    $self->_layout_tabs;
    $self->{_focus}     = undef if ( $self->{_focus}     // '' ) eq $name;
    $self->{_nb_active} = undef if ( $self->{_nb_active} // '' ) eq $name;

    if ( defined( $self->{_active} ) && $self->{_active} eq $name ) {
        $self->{_active}    = undef;
        $self->{_nb_active} = undef;
        $self->{_focus}     = undef;
        if ( @{ $self->{_order} } ) {
            $self->raise ( $self->{_order}[0] );
        }
    }
    $self->_sync_geometry;
    return '';
}

sub FindPage ( $self, $char ) {
    return unless defined($char) && length($char);
    for my $name ( @{ $self->{_order} } ) {
        my $meta = $self->{_meta}{$name};
        next if $meta->{state} eq 'disabled';
        my $label = $meta->{label} // '';
        my $index = $meta->{underline};
        my $target =
            defined($index) && length($label) > $index
            ? substr( $label, $index, 1 )
            : substr( $label, 0,      1 );
        return $name if defined($target) && lc($target) eq lc($char);
    }
    return;
}

sub NoteBookFind ( $self, $char ) {
    return $self->FindPage ($char);
}

sub FindMenu ( $self, $char ) {
    my $name = $self->FindPage ($char);
    return unless defined($name);
    $self->raise ($name);
    return $self;
}

sub info ( $self, @args ) {
    return undef unless @args;
    my $subcommand = shift @args;
    if ( !@args ) {
        if ( $subcommand eq 'pages' ) {
            return Tk86::list_result ( [ @{ $self->{_order} } ] );
        }
        if ( $subcommand eq 'active' ) {
            return $self->{_nb_active};
        }
        if ( $subcommand eq 'focus' ) {
            return $self->{_focus};
        }
        if ( $subcommand eq 'focusnext' ) {
            my $focus = $self->{_focus};
            return undef unless defined($focus);
            my @order = @{ $self->{_order} };
            my ($index) = grep { $order[$_] eq $focus } 0 .. $#order;
            return undef unless defined($index) && @order;
            return $order[ ( $index + 1 ) % @order ];
        }
        if ( $subcommand eq 'focusprev' ) {
            my @order = @{ $self->{_order} };
            return undef unless @order;
            my $focus = $self->{_focus};
            return $order[-1] unless defined($focus);
            my ($index) = grep { $order[$_] eq $focus } 0 .. $#order;
            return undef unless defined($index);
            return $order[ $index == 0 ? $#order : $index - 1 ];
        }
    }
    if ( exists $self->{_pages}{$subcommand} ) {
        return $self->pagecget ( $subcommand, $args[0] ) if @args;
        return $self->{_pages}{$subcommand};
    }
    Carp::croak ('wrong number of arguments or unknown option');
}

sub focus ( $self, @args ) {
    return $self->{_focus} unless @args;
    my $name = $args[0];
    if ( !defined($name) || $name eq '' ) {
        $self->{_focus} = undef;
        return undef;
    }
    Carp::croak ( qq{unknown tab "} . $self->PathName . qq{"} )
        unless exists $self->{_pages}{$name};
    $self->{_focus} = $name;
    return undef;
}

sub activate ( $self, $name = undef ) {
    if ( !defined($name) || $name eq '' ) {
        $self->{_nb_active} = undef;
        $self->{_focus}     = undef;
        return undef;
    }
    Carp::croak ( qq{unknown tab "} . $self->PathName . qq{"} )
        unless exists $self->{_pages}{$name};
    $self->{_nb_active} = $name;
    $self->{_focus}     = $name;
    return undef;
}

sub identify ( $self, $x, $y ) {
    $self->_require_alive;
    return undef unless defined($x) && defined($y);
    my $base_x = $self->rootx;
    my $base_y = $self->rooty;
    for my $name ( @{ $self->{_order} } ) {
        my $tab = $self->{_meta}{$name}{tab} or next;
        next unless $tab->IsMapped;
        my $tab_x = $tab->rootx - $base_x;
        my $tab_y = $tab->rooty - $base_y;
        return $name
            if $x >= $tab_x
            && $x < $tab_x + $tab->Width
            && $y >= $tab_y
            && $y < $tab_y + $tab->Height;
    }
    return undef;
}

sub _page_at_root ( $self, $root_x, $root_y ) {
    return undef unless defined($root_x) && defined($root_y);
    for my $name ( @{ $self->{_order} } ) {
        my $tab = $self->{_meta}{$name}{tab} or next;
        next unless $tab->IsMapped;
        my $tab_x = $tab->rootx;
        my $tab_y = $tab->rooty;
        return $name
            if $root_x >= $tab_x
            && $root_x < $tab_x + $tab->Width
            && $root_y >= $tab_y
            && $root_y < $tab_y + $tab->Height;
    }
    return undef;
}

sub MouseDown ( $self, $x, $y ) {
    $self->_require_alive;
    my $name = $self->identify ( $x, $y );
    $self->{_focus} = $name if defined($name);
    $self->{_down}  = $name;
    return $self;
}

sub MouseUp ( $self, $x, $y ) {
    $self->_require_alive;
    my $name = $self->identify ( $x, $y );
    if (   defined($name)
        && defined( $self->{_down} )
        && $name eq $self->{_down}
        && ( $self->pagecget ( $name, '-state' ) // 'normal' ) eq 'normal' )
    {
        $self->{_focus} = $name;
        $self->raise ($name);
    }
    elsif ( defined($name) ) {
        $self->{_focus} = $name;
    }
    delete $self->{_down};
    return $self;
}

sub FocusNext ( $self, $direction = 'next' ) {
    $self->_require_alive;
    my $name = $self->{_focus};
    if ( !defined($name) ) {
        $name = $self->{_active} // $self->{_order}[0];
        $self->{_focus} = $name if defined($name);
        return $self;
    }
    my @order = @{ $self->{_order} };
    return $self unless @order;
    my ($index) = grep { $order[$_] eq $name } 0 .. $#order;
    return $self unless defined($index);
    $index += ( $direction // 'next' ) eq 'prev' ? -1 : 1;
    $index += @order while $index < 0;
    $index -= @order while $index >= @order;
    $self->{_focus} = $order[$index];
    return $self;
}

sub SetFocusByKey ($self) {
    $self->_require_alive;
    my $name = $self->{_focus} // $self->{_active};
    return $self unless defined($name);
    return $self unless ( $self->pagecget ( $name, '-state' ) // 'normal' ) eq 'normal';
    $self->raise ($name);
    return $self;
}

sub BalloonInfo ( $self, $balloon, $x = undef, $y = undef, @options ) {
    $self->_require_alive;
    my $page = $self->_page_at_root ( $x, $y );
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        next if $@;
        if ( $option =~ /\A-(?:statusmsg|balloonmsg)\z/ && ref($info) eq 'HASH' ) {
            if ( !defined($page) ) {
                eval { $balloon->Deactivate };
                return undef;
            }
            $balloon->Subclient ($page);
            return exists( $info->{$page} ) ? $info->{$page} : '';
        }
        return $info if defined($info);
    }
    return undef;
}

sub TraverseToNoteBook ( $self, $char = undef ) {
    return $self->FindMenu ($char) if defined($char) && length($char);
    return $self;
}

sub MasterGeomProc ($self) {
    return $self unless eval { $self->Exists };
    $self->{resize} //= 0;
    $self->QueueResize;
    return $self;
}

sub SlaveGeometryRequest ( $self, $slave = undef ) {
    $self->QueueResize if eval { $self->Exists };
    return $self;
}

sub LostSlave ( $self, $slave = undef ) {
    if ( $slave && eval { $slave->Exists } && $slave->can ('packForget') ) {
        eval { $slave->packForget };
    }
    return $self;
}

sub ClientGeomProc ( $self, $flag, $client = undef ) {
    $self->QueueResize if eval { $self->Exists };
    if ( defined($flag) && $flag =~ /-lostslave/ ) {
        my $target = defined($client) ? "$client" : '';
        Carp::carp (
            "Geometry Management Error: Another geometry manager has taken control of $target. This error is usually caused because a widget has been created in the wrong frame: it should have been created inside $target instead of $self"
        );
    }
    return $self;
}

sub QueueResize ($self) {
    return $self unless eval { $self->Exists };
    $self->{resize} //= 0;
    unless ( $self->{resize}++ ) {
        $self->{_resize_id} = $self->afterIdle (
            sub {
                delete $self->{_resize_id};
                $self->Resize if !$self->{_destroyed} && eval { $self->Exists };
                return;
            }
        );
    }
    return $self;
}

sub Resize ($self) {
    $self->{resize} = 0;
    return $self unless eval { $self->Exists };
    return $self unless @{ $self->{_order} // [] };
    $self->InitTabSize;
    $self->_layout_tabs;
    $self->_sync_geometry;
    $self->{resize}  = 0;
    $self->{counter} = 0;
    return $self;
}

sub InitTabSize ($self) {
    my $tabs  = $self->{_tabs};
    my $tH    = $tabs ? ( eval { $tabs->Height } || eval { $tabs->ReqHeight } || 0 ) : 0;
    my $ipadx = $self->cget ('-ipadx') // 0;
    my $gap   = 2 + 2 * $ipadx;
    my $tW    = 0;
    for my $name ( @{ $self->{_order} // [] } ) {
        my $tab   = $self->{_meta}{$name}{tab} or next;
        my $width = eval { $tab->Width } || eval { $tab->ReqWidth } || 0;
        $tW += $width + $gap;
    }
    $self->{'pad-x1'} = 2;
    $self->{'pad-x2'} = 2;
    $self->{'pad-y1'} = $tH + $ipadx + 1;
    $self->{'pad-y2'} = 2;
    $self->{minW}     = $tW > 0 ? $tW : 1;
    $self->{minH}     = $tH > 0 ? $tH : 1;
    return $self;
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
        my $native = $self->SUPER::configure;
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        return wantarray ? @rows : \@rows;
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
    $self->SUPER::configure (%args) if %args;
    my $style = %custom || exists $args{-foreground} || exists $args{-fg};
    $self->_apply_style if $style;
    $self->_layout_tabs
        if grep { exists $custom{$_} } qw(-font -tabpadx -tabpady -ipadx);
    $self->_sync_geometry if exists $custom{-dynamicgeometry};
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -ipadx -ipady -takefocus -dynamicgeometry -backpagecolor
        -disabledforeground -focuscolor -font -inactivebackground -slave
        -tabpadx -tabpady -borderwidth -relief )
);

1;
