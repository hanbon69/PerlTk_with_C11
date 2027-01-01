package Tk86::TixGrid;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86            ();
use Tk86::Canvas    ();
use Tk86::Entry     ();
use Tk86::Ev        ();
use Tk86::Font      ();
use Tk86::Scrollbar ();

my %PASSIVE = map { $_ => 1 } qw(
    -bordercolor -browsecmd -command -dragcmd -dragcommand -dropcmd -dropcommand
    -editdonecmd -editnotifycmd -formatcmd -gridded -selectmode -selectunit
    -state -anchor -width -height -font -foreground -leftmargin -topmargin
);

my %DEFAULT = (
    -selectunit        => 'row',
    -selectmode        => 'single',
    -state             => 'normal',
    -gridded           => 1,
    -bordercolor       => 'black',
    -font              => 'Helvetica -12 bold',
    -foreground        => 'Black',
    -formatcmd         => undef,
    -leftmargin        => 1,
    -topmargin         => 1,
    -selectbackground  => '#ececec',
    -selectforeground  => 'Black',
    -selectborderwidth => 1,
    -itemtype          => 'text',
    -floatingcols      => 0,
    -floatingrows      => 0,
    -sizecmd           => undef,
    -browsecmd         => undef,
    -command           => undef,
    -width             => 4,
    -height            => 10,
    -xscrollcommand    => undef,
    -yscrollcommand    => undef,
    -dragcmd           => undef,
    -dragcommand       => undef,
    -dropcmd           => undef,
    -dropcommand       => undef,
    -editnotifycmd     => undef,
    -editstartcmd      => undef,
    -editclass         => 'Entry',
    -editdonecmd       => undef,
    -xdndcommand       => undef,
    -xdndexport        => 0,
);

my %META = (
    '-background'          => [ 'background',          'Background',    '#d9d9d9' ],
    '-bd'                  => [ 'borderWidth',         'BorderWidth',   2 ],
    '-bg'                  => [ 'background',          'Background',    '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',   2 ],
    '-browsecmd'           => [ 'browseCmd',           'BrowseCmd',     '' ],
    '-command'             => [ 'command',             'Command',       '' ],
    '-cursor'              => [ 'cursor',              'Cursor',        '' ],
    '-editdonecmd'         => [ 'editDoneCmd',         'EditDoneCmd',   '' ],
    '-editnotifycmd'       => [ 'editNotifyCmd',       'EditNotifyCmd', '' ],
    '-fg'                  => [ 'foreground',          'Foreground',    'Black' ],
    '-floatingcols'        => [ 'floatingCols',        'FloatingCols',  0 ],
    '-floatingrows'        => [ 'floatingRows',        'FloatingRows',  0 ],
    '-font'                => [ 'font',                'Font',          'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',    'Black' ],
    '-formatcmd'           => [ 'formatCmd',           'FormatCmd',     '' ],
    '-height'              => [ 'height',              'Height',        10 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  2 ],
    '-itemtype'            => [ 'itemType',            'ItemType',            'text' ],
    '-leftmargin'          => [ 'leftMargin',          'LeftMargin',          1 ],
    '-padx'                => [ 'padX',                'Pad',                 2 ],
    '-pady'                => [ 'padY',                'Pad',                 2 ],
    '-relief'              => [ 'relief',              'Relief',              'sunken' ],
    '-selectbackground'    => [ 'selectBackground',    'Foreground',          '#ececec' ],
    '-selectborderwidth'   => [ 'selectBorderWidth',   'BorderWidth',         1 ],
    '-selectforeground'    => [ 'selectForeground',    'Background',          'Black' ],
    '-selectmode'          => [ 'selectMode',          'SelectMode',          'single' ],
    '-selectunit'          => [ 'selectUnit',          'SelectUnit',          'row' ],
    '-sizecmd'             => [ 'sizeCmd',             'SizeCmd',             '' ],
    '-state'               => [ undef,                 undef,                 'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           1 ],
    '-topmargin'           => [ 'topMargin',           'TopMargin',           1 ],
    '-width'               => [ 'width',               'Width',               4 ],
    '-xscrollcommand'      => [ 'xScrollCommand',      'ScrollCommand',       '' ],
    '-yscrollcommand'      => [ 'yScrollCommand',      'ScrollCommand',       '' ],
    '-gridded'             => [ 'gridded',             'Gridded',             1 ],
    '-bordercolor'         => [ 'bordercolor',         'Bordercolor',         'black' ],
    '-dragcmd'             => [ 'dragCmd',             'DragCmd',             undef ],
    '-dragcommand'         => [ 'dragCommand',         'DragCommand',         undef ],
    '-dropcmd'             => [ 'dropCmd',             'DropCmd',             undef ],
    '-dropcommand'         => [ 'dropCommand',         'DropCommand',         undef ],
    '-editstartcmd'        => [ 'editStartCmd',        'EditStartCmd',        undef ],
    '-editclass'           => [ 'editClass',           'EditClass',           'Entry' ],
    '-xdndcommand'         => [ 'xdndCommand',         'XdndCommand',         undef ],
    '-xdndexport'          => [ 'xdndExport',          'XdndExport',          0 ],
);

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    if ( $option eq '-bd' ) {
        return $self->_custom_option_row ('-borderwidth');
    }
    if ( $option eq '-bg' ) {
        return $self->_custom_option_row ('-background');
    }
    if ( $option eq '-format' ) {
        return $self->_custom_option_row ('-formatcmd');
    }
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    $value = undef if $option eq '-cursor' && defined($value) && $value eq '';
    my ( $db, $class, $default ) = @{ $META{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if ( ref($row) eq 'ARRAY' && defined( $row->[0] ) ) {
            my $option = $row->[0];
            if ( $option eq '-bd' ) {
                next if $placed{'-bd'}++;
                my $value = eval { $self->cget ('-borderwidth') };
                push @out, [ '-bd', 'borderWidth', 'BorderWidth', 2, $value ];
                next;
            }
            if ( $option eq '-bg' ) {
                next if $placed{'-bg'}++;
                my $value = eval { $self->cget ('-background') };
                push @out, [ '-bg', 'background', 'Background', '#d9d9d9', $value ];
                next;
            }
            if ( $meta{$option} ) {
                next if $placed{$option}++;
                push @out, $self->_custom_option_row ($option);
                next;
            }
        }
        $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
        push @out, $row;
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub new ( $class, $parent, %args ) {
    if ( exists $args{-bd} && !exists $args{-borderwidth} ) {
        $args{-borderwidth} = delete $args{-bd};
    }
    else {
        delete $args{-bd};
    }
    if ( exists $args{-bg} && !exists $args{-background} ) {
        $args{-background} = delete $args{-bg};
    }
    else {
        delete $args{-bg};
    }
    if ( exists $args{-fg} && !exists $args{-foreground} ) {
        $args{-foreground} = delete $args{-fg};
    }
    else {
        delete $args{-fg};
    }
    if ( exists $args{-format} && !exists $args{-formatcmd} ) {
        $args{-formatcmd} = delete $args{-format};
    }
    else {
        delete $args{-format};
    }
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~
            /\A-(?:background|borderwidth|relief|takefocus|cursor|padx|pady|highlightthickness|highlightbackground|highlightcolor)\z/;
    }
    my %frame_defaults = (
        -borderwidth        => 2,
        -relief             => 'sunken',
        -padx               => 2,
        -pady               => 2,
        -highlightthickness => 2,
        -highlightcolor     => 'Black',
        -takefocus          => 1,
    );
    for my $name ( keys %frame_defaults ) {
        $frame_args{$name} = $frame_defaults{$name}
            unless exists $frame_args{$name};
    }
    my $self      = $class->_create ( $parent, 'frame', 'tixGrid', %frame_args );
    my $margin_bg = eval { $self->cget ('-background') } // '#d9d9d9';
    my $canvas    = Tk86::Canvas->new (
        $self,
        -width              => 400,
        -height             => 200,
        -background         => $margin_bg,
        -highlightthickness => 0,
    );
    my $xsb                = Tk86::Scrollbar->new ( $self, -orient => 'horizontal' );
    my $ysb                = Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    my $left_margin_canvas = Tk86::Canvas->new (
        $canvas,
        -width              => 1,
        -height             => 1,
        -borderwidth        => 0,
        -highlightthickness => 0,
        -takefocus          => 0,
        -xscrollincrement   => 1,
        -yscrollincrement   => 1,
        -background         => $margin_bg,
    );
    my $top_margin_canvas = Tk86::Canvas->new (
        $canvas,
        -width              => 1,
        -height             => 1,
        -borderwidth        => 0,
        -highlightthickness => 0,
        -takefocus          => 0,
        -xscrollincrement   => 1,
        -yscrollincrement   => 1,
        -background         => $margin_bg,
    );
    $canvas->pack ( -side => 'top',    -expand => 1, -fill => 'both' );
    $ysb->pack    ( -side => 'right',  -fill   => 'y' );
    $xsb->pack    ( -side => 'bottom', -fill   => 'x' );
    $canvas->configure (
        -xscrollcommand => sub {
            my (@args) = @_;
            $xsb->set (@args);
            $self->_call ( $self->{_options}{-xscrollcommand}, @args )
                if $self->{_options};
            return;
        },
        -yscrollcommand => sub {
            my (@args) = @_;
            $ysb->set (@args);
            $self->_call ( $self->{_options}{-yscrollcommand}, @args )
                if $self->{_options};
            return;
        },
    );
    $xsb->configure (
        -command => sub {
            $canvas->xview (@_);
            $self->_sync_margin_views;
        }
    );
    $ysb->configure (
        -command => sub {
            $canvas->yview (@_);
            $self->_sync_margin_views;
        }
    );
    $self->Advertise ( canvas => $canvas );
    $self->Advertise ( hsb    => $xsb );
    $self->Advertise ( vsb    => $ysb );
    $self->{_grid_canvas}        = $canvas;
    $self->{_left_margin_canvas} = $left_margin_canvas;
    $self->{_top_margin_canvas}  = $top_margin_canvas;
    $self->{_margin_left_active} = 0;
    $self->{_margin_top_active}  = 0;
    $self->{_format}             = {};
    $self->{_cells}              = {};
    $self->{_sizes}              = {
        column => { default => { -size => 'default', -pad0 => 2, -pad1 => 2 } },
        row    => { default => { -size => 'default', -pad0 => 2, -pad1 => 2 } },
    };
    $self->{_selection}   = {};
    $self->{_anchor}      = undef;
    $self->{_options}     = {%DEFAULT};
    $self->{_options}{$_} = $args{$_} for keys %args;
    $self->_sync_xdnd;
    $canvas->bind (
        '<Double-Button-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Double_1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Button-1>',
        [
            sub {
                my ( $widget, $x, $y, $state ) = @_;
                return $self->Button_1 ( $x, $y, $state );
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
            Tk86::Ev->new ('s')
        ]
    );
    $canvas->bind (
        '<Shift-ButtonPress-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Shift_Button_1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Control-ButtonPress-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Control_Button_1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<B1-Motion>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Button_Motion ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Control-B1-Motion>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Control_Button_Motion ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<ButtonRelease-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->ButtonRelease_1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<B1-Leave>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Button_Leave ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<B1-Enter>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->B1_Enter ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Control-B1-Leave>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Control_Button_Leave ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Control-B1-Enter>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Control_B1_Enter ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );

    for my $binding (
        [ '<<Copy>>',  'CopyCell' ],
        [ '<<Cut>>',   'CutCell' ],
        [ '<<Paste>>', 'PasteCell' ],
        )
    {
        my ( $sequence, $method ) = @{$binding};
        $canvas->bind ( $sequence, sub { $self->_clipboard_action ($method) } );
    }
    for my $binding (
        [ '<Left>',  'left' ],
        [ '<Right>', 'right' ],
        [ '<Up>',    'up' ],
        [ '<Down>',  'down' ],
        )
    {
        my ( $sequence, $direction ) = @{$binding};
        $canvas->bind ( $sequence, sub { $self->DirKey ($direction) } );
    }
    for my $binding (
        [ '<Shift-Left>',  -1,  0 ],
        [ '<Shift-Right>',  1,  0 ],
        [ '<Shift-Up>',     0, -1 ],
        [ '<Shift-Down>',   0,  1 ],
        )
    {
        my ( $sequence, $dx, $dy ) = @{$binding};
        $canvas->bind ( $sequence, sub { $self->_extend_active ( $dx, $dy ) } );
    }
    $canvas->bind ( '<Control-Home>', sub { $self->_move_active_to ( 0,     0 ) } );
    $canvas->bind ( '<Control-End>',  sub { $self->_move_active_to ( 'end', 'end' ) } );
    $canvas->bind ( '<space>',        sub { $self->Space } );
    $canvas->bind ( '<Return>',       sub { $self->Return } );
    $canvas->bind (
        '<<Drop>>',
        sub {
            my ( $cx, $cy ) = $self->_active_cell;
            $self->PasteSelection ( $cx, $cy ) if defined($cx);
        }
    );
    $canvas->bind (
        '<<Drop>>',
        sub {
            my ( $cx, $cy ) = $self->_active_cell;
            $self->PasteSelection ( $cx, $cy ) if defined($cx);
        }
    );
    $self->_bind_overlay_events ($left_margin_canvas);
    $self->_bind_overlay_events ($top_margin_canvas);
    $self->_draw;
    return $self;
}

sub _key ( $x, $y ) {
    return $x . ',' . $y;
}

sub _cell ( $self, $x, $y ) {
    return $self->{_cells}{ _key ( $x, $y ) };
}

sub _unit_key ( $self, $x, $y ) {
    my $unit = $self->{_options}{-selectunit} // 'row';
    return $x if $unit eq 'column';
    return $y if $unit eq 'row';
    return _key ( $x, $y );
}

sub _check_coordinate ( $name, $value ) {
    Carp::croak ("TixGrid $name must be a non-negative integer")
        unless defined($value) && !ref($value) && $value =~ /\A\d+\z/;
    return 0 + $value;
}

sub _normalize_index ( $self, $axis, $value ) {
    my $size = $self->_axis_count ($axis);
    return $size - 1 < 0 ? 0 : $size - 1 if defined($value) && $value eq 'max';
    return $size                         if defined($value) && $value eq 'end';
    Carp::croak ("TixGrid $axis index must be an integer, max or end")
        unless defined($value) && !ref($value) && $value =~ /\A-?\d+\z/;
    return $value < 0 ? 0 : 0 + $value;
}

sub set ( $self, $x, $y, @args ) {
    $x = _check_coordinate ( 'x coordinate', $x );
    $y = _check_coordinate ( 'y coordinate', $y );
    Carp::croak ('TixGrid set requires option pairs') if @args % 2;
    my %args = @args;
    $args{-itemtype} = $self->{_options}{-itemtype} // 'text'
        unless exists $args{-itemtype};
    $self->{_cells}{ _key ( $x, $y ) } = {
        x => $x,
        y => $y,
        %args,
    };
    $self->_draw;
    return;
}

sub unset ( $self, $x, $y, @args ) {
    delete $self->{_cells}{ _key ( $x, $y ) };
    $self->_draw;
    return;
}

sub get ( $self, $x, $y, $option = '-text' ) {
    my $cell = $self->_cell ( $x, $y ) or return;
    return $cell->{$option};
}

sub _ditem_specs ( $self, $type = undef ) {
    $type = 'text' unless defined($type) && length($type);
    if ( $type eq 'image' ) {
        return (
            [ '-itemtype', 'itemType',   'ItemType',   'image' ],
            [ '-image',    'image',      'Image',      '' ],
            [ '-style',    'imageStyle', 'ImageStyle', '' ],
        );
    }
    if ( $type eq 'imagetext' ) {
        return (
            [ '-bitmap',    'bitmap',         'Bitmap',         '' ],
            [ '-image',     'image',          'Image',          '' ],
            [ '-itemtype',  'itemType',       'ItemType',       'imagetext' ],
            [ '-showimage', 'showImage',      'ShowImage',      1 ],
            [ '-showtext',  'showText',       'ShowText',       1 ],
            [ '-style',     'imageTextStyle', 'ImageTextStyle', '' ],
            [ '-text',      'text',           'Text',           '' ],
            [ '-underline', 'underline',      'Underline',      -1 ],
        );
    }
    if ( $type eq 'window' ) {
        return (
            [ '-itemtype', 'itemType',    'ItemType',    'window' ],
            [ '-style',    'windowStyle', 'WindowStyle', '' ],
            [ '-window',   'window',      'Window',      '' ],
        );
    }
    return (
        [ '-itemtype',  'itemType',  'ItemType',  'text' ],
        [ '-style',     'textStyle', 'TextStyle', '' ],
        [ '-text',      'text',      'Text',      '' ],
        [ '-underline', 'underline', 'Underline', -1 ],
    );
}

sub _cell_type ( $self, $cell ) {
    return $cell->{-itemtype} // $self->{_options}{-itemtype} // 'text';
}

sub _cell_defaults ( $self, $cell ) {
    my ( %defaults, @order );
    for my $spec ( $self->_ditem_specs ( $self->_cell_type ($cell) ) ) {
        push @order, $spec->[0];
        $defaults{ $spec->[0] } = $spec->[3];
    }
    return ( \%defaults, \@order );
}

sub _cell_value ( $self, $cell, $option ) {
    my ( $defaults, $order ) = $self->_cell_defaults ($cell);
    return $cell->{$option}     if exists $cell->{$option};
    return $defaults->{$option} if exists $defaults->{$option};
    Carp::croak (qq{unknown option "$option"});
}

sub _cell_names ( $self, $cell ) {
    my ( $defaults, $order ) = $self->_cell_defaults ($cell);
    my @names = @{$order};
    my %seen  = map { $_ => 1 } @names;
    for my $name ( sort grep { /\A-/ } keys %{$cell} ) {
        next if $seen{$name}++;
        push @names, $name;
    }
    return @names;
}

sub _require_cell ( $self, $x, $y ) {
    my $cell = $self->_cell ( $x, $y );
    Carp::croak (qq{entry "$x,$y" does not exist}) unless $cell;
    return $cell;
}

sub entrycget ( $self, $x, $y, $option ) {
    my $cell = $self->_require_cell ( $x, $y );
    return $self->_cell_value ( $cell, $option );
}

sub _cell_option_row ( $self, $cell, $option, $default_mode = 0 ) {
    my ( $defaults, $order ) = $self->_cell_defaults ($cell);
    my $clean   = $option =~ s/\A-//r;
    my $default = $default_mode && exists $defaults->{$option} ? $defaults->{$option} : '';
    return [ $option, $clean, ucfirst($clean), $default, $self->_cell_value ( $cell, $option ) ];
}

sub entryconfigure ( $self, $x, $y, @args ) {
    my $cell = $self->_require_cell ( $x, $y );
    if ( !@args ) {
        my @rows = map { $self->_cell_option_row ( $cell, $_, 1 ) } $self->_cell_names ($cell);
        return Tk86::list_result ( \@rows );
    }
    return Tk86::list_result ( $self->_cell_option_row ( $cell, $args[0], 0 ) ) if @args == 1;
    Carp::croak ('TixGrid entryconfigure requires option pairs') if @args % 2;
    my %args = @args;
    @{$cell}{ keys %args } = values %args;
    $self->_draw;
    return;
}

sub delete ( $self, $what, @values ) {
    if ( $what eq 'all' ) {
        $self->{_cells} = {};
    }
    elsif ( $what eq 'column' ) {
        for my $x (@values) {
            delete $self->{_cells}{$_}
                for grep { ( split /,/, $_ )[0] == $x } keys %{ $self->{_cells} };
        }
    }
    elsif ( $what eq 'row' ) {
        for my $y (@values) {
            delete $self->{_cells}{$_}
                for grep { ( split /,/, $_ )[1] == $y } keys %{ $self->{_cells} };
        }
    }
    $self->_draw;
    return;
}

sub _size_axis ( $self, $what ) {
    return $what eq 'column' ? 'column' : $what eq 'row' ? 'row' : undef;
}

sub _size_config ( $self, $axis, $index ) {
    my $slot = $self->{_sizes}{$axis} //= {};
    return $slot->{$index} if exists $slot->{$index};
    return $slot->{default};
}

sub _size_value ( $self, $value ) {
    return unless defined($value) && !ref($value);
    my $text = lc $value;
    return 'auto'    if $text eq 'auto';
    return 'default' if $text eq 'default';
    if ( $value =~ /\A\d+(?:\.\d+)?\s*chars?\z/i ) {
        ( my $chars = $value ) =~ s/\s+//g;
        return lc $chars;
    }
    my $pixels = eval { Tk86::invoke ( 'winfo', 'pixels', $self->PathName, $value ); };
    if ( defined($pixels) && !$@ && $pixels =~ /\A\d+\z/ ) {
        return 0 + $pixels;
    }
    return;
}

sub _size_pad ( $self, $value ) {
    my $pixels = eval { Tk86::invoke ( 'winfo', 'pixels', $self->PathName, $value ); };
    return 0 + $pixels if defined($pixels) && !$@ && $pixels =~ /\A\d+\z/;
    return;
}

sub _char_width ($self) {
    my $width = eval { Tk86::invoke ( 'font', 'measure', 'TkDefaultFont', '0' ) };
    return defined($width) && $width =~ /\A\d+\z/ ? 0 + $width : 7;
}

sub _char_height ($self) {
    my $height = eval { Tk86::invoke ( 'font', 'metrics', 'TkDefaultFont', '-linespace' ) };
    return defined($height) && $height =~ /\A\d+\z/ ? 0 + $height : 16;
}

sub _auto_size ( $self, $axis, $index ) {
    my $best = $axis eq 'column' ? 76 : 16;
    for my $cell ( values %{ $self->{_cells} } ) {
        next unless defined( $cell->{ $axis eq 'column' ? 'x' : 'y' } );
        next unless $cell->{ $axis eq 'column' ? 'x' : 'y' } == $index;
        my $size;
        if ( defined( $cell->{-image} ) && eval { $cell->{-image}->Width } ) {
            $size = $axis eq 'column' ? $cell->{-image}->Width : $cell->{-image}->Height;
        }
        else {
            my $text = $cell->{-text} // '';
            $size =
                $axis eq 'column'
                ? eval { Tk86::invoke ( 'font', 'measure', 'TkDefaultFont', $text ) }
                : $self->_char_height;
        }
        $best = $size if defined($size) && $size > $best;
    }
    return $best;
}

sub _size_pixels ( $self, $axis, $index ) {
    my $cfg  = $self->_size_config ( $axis, $index );
    my $spec = $cfg->{-size} // 'default';
    my $base;
    if ( $spec eq 'auto' ) {
        $base = $self->_auto_size ( $axis, $index );
    }
    elsif ( $spec =~ /\A(\d+(?:\.\d+)?)chars?\z/ ) {
        my $chars = 0 + $1;
        $base = int( $chars * ( $axis eq 'column' ? $self->_char_width : $self->_char_height ) );
    }
    elsif ( $spec =~ /\A\d+\z/ ) {
        $base = 0 + $spec;
    }
    else {
        $base = $axis eq 'column' ? 76 : 16;
    }
    return $base + ( $cfg->{-pad0} // 2 ) + ( $cfg->{-pad1} // 2 );
}

sub _column_width ( $self, $x ) {
    return $self->_size_pixels ( 'column', $x );
}

sub _row_height ( $self, $y ) {
    return $self->_size_pixels ( 'row', $y );
}

sub _column_origin ( $self, $x ) {
    my $position = 0;
    $position += $self->_column_width ($_) for 0 .. $x - 1;
    return $position;
}

sub _row_origin ( $self, $y ) {
    my $position = 0;
    $position += $self->_row_height ($_) for 0 .. $y - 1;
    return $position;
}

sub _grid_width ($self) {
    my $count = $self->_axis_count ('column');
    my $width = 0;
    $width += $self->_column_width ($_) for 0 .. $count - 1;
    my $floating = $self->{_options}{-floatingcols} // 0;
    $width += $self->_column_width (0) * $floating if $floating > 0;
    return $width;
}

sub _grid_height ($self) {
    my $count  = $self->_axis_count ('row');
    my $height = 0;
    $height += $self->_row_height ($_) for 0 .. $count - 1;
    my $floating = $self->{_options}{-floatingrows} // 0;
    $height += $self->_row_height (0) * $floating if $floating > 0;
    return $height;
}

sub _axis_count ( $self, $axis ) {
    my $index_offset = $axis eq 'column' ? 0 : 1;
    my $max          = -1;
    for my $key ( keys %{ $self->{_cells} } ) {
        my @parts = split /,/, $key;
        $max = $parts[$index_offset] if $parts[$index_offset] > $max;
    }
    for my $index ( keys %{ $self->{_sizes}{$axis} } ) {
        next          if $index eq 'default';
        $max = $index if $index > $max;
    }
    return $max + 1;
}

sub size ( $self, $what, @args ) {
    my $axis = $self->_size_axis ($what)
        or Carp::croak ("unknown TixGrid size unit: $what");
    Carp::croak (qq{wrong # args: should be "size $what index ?option value ...?"})
        unless @args;
    my $index = shift @args;
    Carp::croak ('TixGrid size index must be default or a non-negative integer')
        unless defined($index) && !ref($index);
    my $key =
        $index eq 'default'
        ? 'default'
        : _check_coordinate ( "$axis index", $index );
    my $slot = $self->{_sizes}{$axis} //= {};
    my $cfg  = $slot->{$key}          //= { %{ $slot->{default} } };
    if ( !@args ) {
        my $size_value = $cfg->{-size} // 'default';
        if ( $index eq 'default' && $size_value eq 'default' ) {
            $size_value = $axis eq 'column' ? '10.000000char' : '1.200000char';
        }
        return join ' ',
            '-size', $size_value,
            '-pad0', ( $cfg->{-pad0} // 2 ),
            '-pad1', ( $cfg->{-pad1} // 2 );
    }
    Carp::croak ('TixGrid size requires option pairs') if @args % 2;
    my %options = @args;
    for my $option ( keys %options ) {
        if ( $option eq '-size' ) {
            my $value = $self->_size_value ( $options{$option} );
            Carp::croak ("invalid TixGrid size value: $options{$option}")
                unless defined($value);
            $cfg->{-size} = $value;
        }
        elsif ( $option eq '-pad0' || $option eq '-pad1' ) {
            my $value = $self->_size_pad ( $options{$option} );
            Carp::croak ("invalid TixGrid size padding: $options{$option}")
                unless defined($value);
            $cfg->{$option} = $value;
        }
        else {
            Carp::croak ("unknown TixGrid size option: $option");
        }
    }
    $self->_draw;
    return;
}

sub _format_coordinate ( $self, $axis, $value ) {
    return $self->_normalize_index ( $axis, $value );
}

sub _format_boolean ($value) {
    return 0 unless defined($value);
    my $text = lc $value;
    return 1 if $text =~ /\A(?:1|true|yes|on)\z/;
    return 0 if $text =~ /\A(?:0|false|no|off)\z/;
    return $value ? 1 : 0;
}

sub _shade_color ( $self, $color, $percent ) {
    return $color unless defined($color) && $color =~ /\A#([0-9a-fA-F]{6})\z/;
    my @channels = map { hex substr( $1, $_ * 2, 2 ) } 0 .. 2;
    my $factor   = 1 + $percent / 100;
    @channels = map {
        my $value = int( $_ * $factor );
        $value < 0 ? 0 : $value > 255 ? 255 : $value;
    } @channels;
    return sprintf( '#%02x%02x%02x', @channels );
}

sub _format_blocks ( $self, $format ) {
    my $opts = $format->{options};
    my ( $left, $top, $right, $bottom ) =
        @{$format}{qw(x1 y1 x2 y2)};
    my $x_on = $opts->{-xon} // ( $format->{type} eq 'grid' ? 1 : $right - $left + 1 );
    my $y_on = $opts->{-yon} // ( $format->{type} eq 'grid' ? 1 : $bottom - $top + 1 );
    $x_on = 1 if !defined($x_on) || $x_on < 1;
    $y_on = 1 if !defined($y_on) || $y_on < 1;
    my $x_off = $opts->{-xoff} // 0;
    my $y_off = $opts->{-yoff} // 0;
    $x_off = 0 if $x_off < 0;
    $y_off = 0 if $y_off < 0;
    my @blocks;

    for ( my $x = $left ; $x <= $right ; $x += $x_on + $x_off ) {
        for ( my $y = $top ; $y <= $bottom ; $y += $y_on + $y_off ) {
            my $x2 = $x + $x_on - 1;
            my $y2 = $y + $y_on - 1;
            $x2 = $right  if $x2 > $right;
            $y2 = $bottom if $y2 > $bottom;
            push @blocks, [ $x, $y, $x2, $y2 ];
        }
    }
    return @blocks;
}

sub _cell_selected ( $self, $x, $y ) {
    my $unit = $self->{_options}{-selectunit} // 'row';
    return 1 if $unit eq 'column' && $self->{_selection}{$x};
    return 1 if $unit eq 'row'    && $self->{_selection}{$y};
    return $self->{_selection}{ _key ( $x, $y ) } ? 1 : 0;
}

sub _draw_margins ( $self, $canvas, $left_margin, $top_margin, $width, $height ) {
    my $color = $self->{_options}{-bordercolor} // '#d0d0d0';
    if ( $left_margin > 0 ) {
        my $x = $self->_column_origin ($left_margin);
        $canvas->createLine (
            $x, 0, $x, $height,
            -fill  => $color,
            -width => 2,
            -tags  => 'margin',
        );
    }
    if ( $top_margin > 0 ) {
        my $y = $self->_row_origin ($top_margin);
        $canvas->createLine (
            0, $y, $width, $y,
            -fill  => $color,
            -width => 2,
            -tags  => 'margin',
        );
    }
    return;
}

sub _draw_format_backgrounds ( $self, $canvas ) {
    for my $format ( @{ $self->{_formats} } ) {
        my $opts = $format->{options};
        next unless _format_boolean ( $opts->{-filled} );
        for my $block ( $self->_format_blocks ($format) ) {
            my ( $bx1, $by1, $bx2, $by2 ) = @{$block};
            for my $x ( $bx1 .. $bx2 ) {
                for my $y ( $by1 .. $by2 ) {
                    my $selected = $self->_cell_selected ( $x, $y );
                    my $color =
                        $selected
                        ? ( $opts->{-selectbackground} // $self->{_options}{-selectbackground}
                            // '#ececec' )
                        : $opts->{-background};
                    next unless defined($color) && length($color);
                    my $x0 = $self->_column_origin ($x);
                    my $y0 = $self->_row_origin ($y);
                    my $x1 = $x0 + $self->_column_width ($x);
                    my $y1 = $y0 + $self->_row_height ($y);
                    $canvas->createRectangle (
                        $x0, $y0, $x1, $y1,
                        -fill    => $color,
                        -outline => $color,
                        -tags    => 'formatbg',
                    );
                }
            }
        }
    }
    return;
}

sub _draw_format_borders ( $self, $canvas ) {
    for my $format ( @{ $self->{_formats} } ) {
        my $opts  = $format->{options};
        my $type  = $format->{type};
        my $width = $opts->{-borderwidth} // 2;
        next unless defined($width) && $width =~ /\A\d+\z/ && $width > 0;
        my $color =
            $type eq 'grid'
            ? ( $opts->{-bordercolor} // $self->{_options}{-bordercolor} // '#d0d0d0' )
            : ( $opts->{-background} // '#d0d0d0' );
        next unless defined($color) && length($color);
        for my $block ( $self->_format_blocks ($format) ) {
            my ( $bx1, $by1, $bx2, $by2 ) = @{$block};
            my $x1 = $self->_column_origin ($bx1);
            my $y1 = $self->_row_origin ($by1);
            my $x2 = $self->_column_origin ($bx2) + $self->_column_width ($bx2);
            my $y2 = $self->_row_origin ($by2) + $self->_row_height ($by2);
            if ( $type eq 'grid' ) {
                my $anchor = $opts->{-anchor} // 'se';
                $canvas->createLine (
                    $x1, $y1, $x2, $y1,
                    -fill  => $color,
                    -width => $width,
                    -tags  => 'formatline'
                ) if $anchor =~ /n/;
                $canvas->createLine (
                    $x1, $y2, $x2, $y2,
                    -fill  => $color,
                    -width => $width,
                    -tags  => 'formatline'
                ) if $anchor =~ /s/;
                $canvas->createLine (
                    $x1, $y1, $x1, $y2,
                    -fill  => $color,
                    -width => $width,
                    -tags  => 'formatline'
                ) if $anchor =~ /w/;
                $canvas->createLine (
                    $x2, $y1, $x2, $y2,
                    -fill  => $color,
                    -width => $width,
                    -tags  => 'formatline'
                ) if $anchor =~ /e/;
            }
            else {
                my $relief = lc( $opts->{-relief} // 'flat' );
                if ( $relief eq 'raised' || $relief eq 'sunken' ) {
                    my $light = $self->_shade_color ( $color,  30 );
                    my $dark  = $self->_shade_color ( $color, -30 );
                    my ( $outer, $inner ) =
                        $relief eq 'raised' ? ( $light, $dark ) : ( $dark, $light );
                    $canvas->createLine (
                        $x1, $y1, $x2, $y1,
                        -fill  => $outer,
                        -width => $width,
                        -tags  => 'formatline'
                    );
                    $canvas->createLine (
                        $x1, $y1, $x1, $y2,
                        -fill  => $outer,
                        -width => $width,
                        -tags  => 'formatline'
                    );
                    $canvas->createLine (
                        $x1, $y2, $x2, $y2,
                        -fill  => $inner,
                        -width => $width,
                        -tags  => 'formatline'
                    );
                    $canvas->createLine (
                        $x2, $y1, $x2, $y2,
                        -fill  => $inner,
                        -width => $width,
                        -tags  => 'formatline'
                    );
                }
                else {
                    $canvas->createRectangle (
                        $x1, $y1, $x2, $y2,
                        -outline => $color,
                        -width   => $width,
                        -tags    => 'formatline',
                    );
                }
            }
        }
    }
    return;
}

sub format ( $self, $type, @args ) {
    Carp::croak (
        'the "format" command can only be called by the -formatcmd handler of the tixGrid widget')
        unless $self->{_in_formatcmd};
    my ( $x1, $y1, $x2, $y2, @options_args ) = @args;
    Carp::croak ('TixGrid format type must be grid or border')
        unless defined($type) && ( $type eq 'grid' || $type eq 'border' );
    Carp::croak ('TixGrid format requires x1 y1 x2 y2')
        if !defined($x1) || !defined($y1) || !defined($x2) || !defined($y2);
    my %options;
    Carp::croak ('TixGrid format requires option pairs') if @options_args % 2;
    my %raw   = @options_args;
    my %alias = ( '-bg' => '-background', '-bd' => '-borderwidth' );
    my %known = map { $_ => 1 } qw(
        -anchor -background -bordercolor -borderwidth -filled -relief
        -selectbackground -xoff -xon -yoff -yon
    );

    for my $name ( keys %raw ) {
        my $canonical = $alias{$name} // $name;
        Carp::croak ("unknown TixGrid format option: $name")
            unless $known{$canonical};
        if ( $canonical eq '-borderwidth' ) {
            my $width = $self->_size_pad ( $raw{$name} );
            Carp::croak ("invalid TixGrid format border width: $raw{$name}")
                unless defined($width);
            $options{$canonical} = $width;
        }
        elsif ( $canonical =~ /\A-(?:xon|xoff|yon|yoff)\z/ ) {
            Carp::croak ("invalid TixGrid format offset: $raw{$name}")
                unless defined( $raw{$name} ) && $raw{$name} =~ /\A\d+\z/;
            $options{$canonical} = 0 + $raw{$name};
        }
        else {
            $options{$canonical} = $raw{$name};
        }
    }
    my $left   = $self->_format_coordinate ( 'column', $x1 );
    my $top    = $self->_format_coordinate ( 'row',    $y1 );
    my $right  = $self->_format_coordinate ( 'column', $x2 );
    my $bottom = $self->_format_coordinate ( 'row',    $y2 );
    ( $left, $right )  = ( $right,  $left ) if $right < $left;
    ( $top,  $bottom ) = ( $bottom, $top )  if $bottom < $top;
    push @{ $self->{_formats} },
        {
        type    => $type,
        x1      => $left,
        y1      => $top,
        x2      => $right,
        y2      => $bottom,
        options => \%options,
        };
    return;
}

sub formatGrid ( $self, @args ) {
    return $self->format ( 'grid', @args );
}

sub formatBorder ( $self, @args ) {
    return $self->format ( 'border', @args );
}

sub index ( $self, $x, $y ) {
    my $nx = $self->_normalize_index ( 'column', $x );
    my $ny = $self->_normalize_index ( 'row',    $y );
    return wantarray ? ( $nx, $ny ) : [ $nx, $ny ];
}

sub info ( $self, $what, @args ) {
    my $name = defined($what) ? $what : '';
    if ( CORE::index( 'exists', $name ) == 0 ) {
        Carp::croak ('TixGrid info exists requires x and y') unless @args >= 2;
        my $x = $self->_normalize_index ( 'column', $args[0] );
        my $y = $self->_normalize_index ( 'row',    $args[1] );
        return $self->_cell ( $x, $y ) ? 1 : 0;
    }
    if ( CORE::index( 'bbox', $name ) == 0 ) {
        Carp::croak ('TixGrid info bbox requires x and y') unless @args >= 2;
        my $x = $self->_normalize_index ( 'column', $args[0] );
        my $y = $self->_normalize_index ( 'row',    $args[1] );
        return unless $self->_cell ( $x, $y );
        my @bbox = (
            $self->_column_origin ($x),
            $self->_row_origin ($y),
            $self->_column_width ($x),
            $self->_row_height ($y)
        );
        return wantarray ? @bbox : \@bbox;
    }
    Carp::croak (qq{unknown option "$what": must be bbox or exists});
}

sub xview ( $self, @args ) {
    my $result = $self->{_grid_canvas}->xview (@args);
    $self->_sync_margin_views if @args;
    return @args ? $result : Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub yview ( $self, @args ) {
    my $result = $self->{_grid_canvas}->yview (@args);
    $self->_sync_margin_views if @args;
    return @args ? $result : Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub _sync_margin_views ($self) {
    my $main = $self->{_grid_canvas} or return;
    my $left = $self->{_left_margin_canvas};
    my $top  = $self->{_top_margin_canvas};
    if ( $left && $self->{_margin_left_active} ) {
        my $delta = $main->canvasy (0) - $left->canvasy (0);
        $left->yview ( 'scroll', $delta, 'units' ) if $delta;
    }
    if ( $top && $self->{_margin_top_active} ) {
        my $delta = $main->canvasx (0) - $top->canvasx (0);
        $top->xview ( 'scroll', $delta, 'units' ) if $delta;
    }
    return;
}

sub _margin_counts ( $self, $columns, $rows ) {
    my $left = $self->{_options}{-leftmargin} // 1;
    my $top  = $self->{_options}{-topmargin}  // 1;
    $left = 0 unless defined($left) && $left =~ /\A\d+\z/;
    $top  = 0 unless defined($top)  && $top  =~ /\A\d+\z/;
    $left = $columns if $left > $columns;
    $top  = $rows    if $top > $rows;
    return ( $left, $top );
}

sub _cell_canvas ( $self, $x, $y ) {
    my $columns = $self->_axis_count ('column') || 1;
    my $rows    = $self->_axis_count ('row')    || 1;
    my ( $left, $top ) = $self->_margin_counts ( $columns, $rows );
    return $self->{_top_margin_canvas}
        if $top > 0 && $y < $top && $self->{_margin_top_active};
    return $self->{_left_margin_canvas}
        if $left > 0 && $x < $left && $self->{_margin_left_active};
    return $self->{_grid_canvas};
}

sub _translate_event ( $self, $source, $x, $y ) {
    my $main = $self->{_grid_canvas};
    my $path = ref($source) ? $source->PathName : $source;
    return ( $x - $main->canvasx (0), $y )
        if $path eq $self->{_left_margin_canvas}->PathName;
    return ( $x, $y - $main->canvasy (0) )
        if $path eq $self->{_top_margin_canvas}->PathName;
    return ( $x, $y );
}

sub _bind_overlay_events ( $self, $canvas ) {
    my $source = $canvas;
    $canvas->bind (
        '<Double-Button-1>',
        [
            sub {
                my ( undef, $x, $y ) = @_;
                my ( $mx, $my ) = $self->_translate_event ( $source, $x, $y );
                $self->_double_click ( $mx, $my );
                return;
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
        ]
    );
    $canvas->bind (
        '<Button-1>',
        [
            sub {
                my ( undef, $x, $y, $state ) = @_;
                my ( $mx, $my ) = $self->_translate_event ( $source, $x, $y );
                $self->{_grid_canvas}->CanvasFocus;
                $self->_button_press ( $mx, $my, $state );
                return;
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
            Tk86::Ev->new ('s'),
        ]
    );
    $canvas->bind (
        '<B1-Motion>',
        [
            sub {
                my ( undef, $x, $y ) = @_;
                my ( $mx, $my ) = $self->_translate_event ( $source, $x, $y );
                $self->_drag_motion ( $mx, $my, $source->rootx + $x, $source->rooty + $y );
                return;
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
        ]
    );
    $canvas->bind (
        '<ButtonRelease-1>',
        [
            sub {
                my ( undef, $x, $y ) = @_;
                my ( $mx, $my ) = $self->_translate_event ( $source, $x, $y );
                $self->_drag_release ( $mx, $my, $source->rootx + $x, $source->rooty + $y );
                return;
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
        ]
    );
    return;
}

sub grid ($self) {
    return $self;
}

sub nearest ( $self, $x, $y ) {
    my $max_x = $self->_axis_count ('column');
    my $max_y = $self->_axis_count ('row');
    return Tk86::list_result ( [] ) if $max_x < 1 || $max_y < 1 || $x < 0 || $y < 0;
    my ( $gx, $gy );
    my $position = 0;
    for my $column ( 0 .. $max_x - 1 ) {
        my $width = $self->_column_width ($column);
        if ( $x < $position + $width ) {
            $gx = $column;
            last;
        }
        $position += $width;
    }
    return Tk86::list_result ( [] ) unless defined($gx);
    $position = 0;
    for my $row ( 0 .. $max_y - 1 ) {
        my $height = $self->_row_height ($row);
        if ( $y < $position + $height ) {
            $gy = $row;
            last;
        }
        $position += $height;
    }
    return Tk86::list_result ( [] ) unless defined($gy);
    return Tk86::list_result ( [ $gx, $gy ] );
}

sub DirKey ( $self, $key ) {
    return if $self->_disabled;
    return unless defined($key);
    my $direction = lc $key;
    my %delta     = (
        up    => [  0, -1 ],
        down  => [  0,  1 ],
        left  => [ -1,  0 ],
        right => [  1,  0 ],
    );
    my $step = $delta{$direction} or return;
    return $self->_move_active ( $step->[0], $step->[1] );
}

sub Return ($self) {
    return $self->_keyboard_invoke;
}

sub Space ($self) {
    return $self->_keyboard_select;
}

sub _event_coords ( $self, $x = undef, $y = undef ) {
    return ( $x, $y ) if defined($x) && defined($y);
    my $event = $self->XEvent;
    if ($event) {
        $x = eval { $event->x } if !defined($x);
        $y = eval { $event->y } if !defined($y);
    }
    return ( $x, $y );
}

sub _cancel_scan ($self) {
    my $scan = delete $self->{_tixgrid_scan};
    eval { $scan->cancel } if $scan;
    return $self;
}

sub Button_1 ( $self, $x = undef, $y = undef, $state = 0 ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    return $self if $self->_disabled;
    $self->SetFocus;
    $self->_button_press ( $x, $y, $state );
    $self->SetState      (2);
    return $self;
}

sub Shift_Button_1 ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    return $self if $self->_disabled;
    $self->SetFocus;
    $self->_button_press ( $x, $y, 1 );
    $self->SetState      (2);
    return $self;
}

sub Control_Button_1 ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    return $self if $self->_disabled;
    $self->SetFocus;
    $self->_button_press ( $x, $y, 4 );
    $self->SetState      (2);
    return $self;
}

sub ButtonRelease_1 ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    $self->_drag_release ( $x, $y ) if defined($x) && defined($y);
    $self->SetState      (0);
    return $self;
}

sub B1_Motion ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    $self->_drag_motion ( $x, $y );
    $self->SetState     (4);
    return $self;
}

sub Control_B1_Motion ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    $self->_drag_motion ( $x, $y );
    $self->SetState     (4);
    return $self;
}

sub Double_1 ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    $self->_double_click ( $x, $y );
    $self->SetState      (0);
    return $self;
}

sub Button_Motion ( $self, $x = undef, $y = undef ) {
    return $self->B1_Motion ( $x, $y );
}

sub Control_Button_Motion ( $self, $x = undef, $y = undef ) {
    return $self->Control_B1_Motion ( $x, $y );
}

sub Button_Leave ( $self, $x = undef, $y = undef ) {
    return $self->B1_Leave ( $x, $y );
}

sub Control_Button_Leave ( $self, $x = undef, $y = undef ) {
    return $self->Control_B1_Leave ( $x, $y );
}

sub StartScan ($self) {
    $self->_cancel_scan;
    $self->{_tixgrid_scan} = $self->repeat (
        50,
        sub {
            return              unless $self->Exists;
            $self->_cancel_scan unless $self->DoScan;
        }
    );
    return $self;
}

sub DoScan ($self) {
    my $canvas = $self->{_grid_canvas} or return 0;
    my ( $x, $y ) = @{$self}{qw(_scan_x _scan_y)};
    return 0 unless defined($x) && defined($y);
    my $width  = $canvas->Width;
    my $height = $canvas->Height;
    my $scrolled;
    if ( $y >= $height ) {
        $canvas->yview ( 'scroll', 1, 'units' );
        $scrolled = 1;
    }
    elsif ( $y < 0 ) {
        $canvas->yview ( 'scroll', -1, 'units' );
        $scrolled = 1;
    }
    elsif ( $x >= $width ) {
        $canvas->xview ( 'scroll', 2, 'units' );
        $scrolled = 1;
    }
    elsif ( $x < 0 ) {
        $canvas->xview ( 'scroll', -2, 'units' );
        $scrolled = 1;
    }
    $self->_sync_margin_views if $scrolled;
    return $scrolled ? 1 : 0;
}

sub AutoScan ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    $self->{_scan_x} = $x;
    $self->{_scan_y} = $y;
    if ( $self->DoScan ) {
        $self->StartScan unless $self->{_tixgrid_scan};
    }
    else {
        $self->_cancel_scan;
    }
    return $self;
}

sub B1_Leave ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    $self->{_scan_x} = $x;
    $self->{_scan_y} = $y;
    $self->AutoScan ( $x, $y );
    return $self;
}

sub B1_Enter ( $self, $x = undef, $y = undef ) {
    $self->_cancel_scan;
    $self->SetState (4) if $self->GetState;
    return $self;
}

sub Control_B1_Leave ( $self, $x = undef, $y = undef ) {
    return $self->B1_Leave ( $x, $y );
}

sub Control_B1_Enter ( $self, $x = undef, $y = undef ) {
    $self->_cancel_scan;
    $self->SetState (4) if $self->GetState;
    return $self;
}

sub _state_nearest ( $self, $x, $y ) {
    return unless defined($x) && defined($y) && !ref($x) && !ref($y);
    return unless $x =~ /\A-?\d+(?:\.\d+)?\z/ && $y =~ /\A-?\d+(?:\.\d+)?\z/;
    return $self->_cell_coordinates ( $x, $y );
}

sub _state_anchor ($self) {
    return $self->{_anchor} ? @{ $self->{_anchor} } : ();
}

sub _state_active_anchor ($self) {
    my @anchor = $self->_state_anchor;
    return @anchor if @anchor >= 2;
    my @active = $self->_active_cell;
    return @active if @active >= 2;
    return ( 0, 0 );
}

sub _state_browse ( $self, @ent ) {
    return unless @ent >= 2;
    return $self->_call ( $self->{_options}{-browsecmd}, @ent[ 0, 1 ] );
}

sub _state_command ( $self, @ent ) {
    return unless @ent >= 2;
    return $self->_call ( $self->{_options}{-command}, @ent[ 0, 1 ] );
}

sub _state_move_coords ( $self, $key, $x, $y ) {
    my %delta = (
        up    => [  0, -1 ],
        down  => [  0,  1 ],
        left  => [ -1,  0 ],
        right => [  1,  0 ],
    );
    my $step  = $delta{ lc( defined($key) ? $key : '' ) } or return ( $x, $y );
    my $max_x = $self->_axis_count ('column') - 1;
    my $max_y = $self->_axis_count ('row') - 1;
    return unless $max_x >= 0 && $max_y >= 0;
    $x += $step->[0];
    $y += $step->[1];
    $x = 0      if $x < 0;
    $y = 0      if $y < 0;
    $x = $max_x if $x > $max_x;
    $y = $max_y if $y > $max_y;
    return ( $x, $y );
}

sub ChgState ( $self, @args ) {
    my $map = pop @args;
    return $self unless ref($map) eq 'ARRAY';
    my $state = $self->GetState;
    while ( @{$map} ) {
        my $match = shift @{$map};
        my $to    = shift @{$map};
        if ( defined($match) && $match eq $state ) {
            $self->GoState ( $to, @args );
            return $self;
        }
    }
    return $self;
}

sub GetState ($self) {
    return $self->{_tixgrid_state} // 0;
}

sub SetState ( $self, $state ) {
    $self->{_tixgrid_state} = $state;
    return $self;
}

sub GoState ( $self, $state, @args ) {
    $self->SetState ($state);
    my $method = 'GoState_' . $state;
    if ( $self->can ($method) ) {
        $self->$method (@args);
    }
    return $self;
}

sub GoState_0 ($self) {
    my $pending = delete $self->{_tixgrid_pending} // [];
    $_-> () for @{$pending};
    return $self;
}

sub GoState_1 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->SetAnchor (@ent);
    }
    $self->CheckEdit;
    $self->selection ('clear');
    if ( @ent && ( $self->cget ('-selectmode') // 'single' ) ne 'single' ) {
        $self->SelectSingle (@ent);
    }
    return $self->GoState (2);
}

sub GoState_2 ($self) {
    return $self;
}

sub GoState_3 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    $self->SelectSingle (@ent) if @ent;
    return $self->GoState (0);
}

sub GoState_4 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    return $self unless @ent;
    my $mode = $self->cget ('-selectmode') // 'single';
    if ( $mode eq 'single' ) {
        $self->SetAnchor (@ent);
    }
    elsif ( $mode eq 'browse' ) {
        $self->SetAnchor    (@ent);
        $self->selection    ('clear');
        $self->SelectSingle (@ent);
    }
    elsif ( $mode eq 'multiple' || $mode eq 'extended' ) {
        my @anchor = $self->_state_anchor;
        @anchor = @ent unless @anchor >= 2;
        $self->selection ( 'adjust', @anchor[ 0, 1 ], @ent[ 0, 1 ] );
    }
    return $self;
}

sub GoState_5 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->SelectSingle (@ent);
        $self->SetEdit      (@ent);
    }
    return $self->GoState (0);
}

sub GoState_s5 ($self) { $self->StartScan; return $self }
sub GoState_s6 ($self) { $self->DoScan;    return $self }

sub GoState_s7 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->selection      ('clear');
        $self->selection      ( 'set', @ent );
        $self->_state_command (@ent);
    }
    return $self->GoState ('s0');
}

sub GoState_s8 ( $self, $key = undef ) {
    my @anchor = $self->_state_active_anchor;
    my @next   = @anchor >= 2 ? $self->_state_move_coords ( $key, @anchor[ 0, 1 ] ) : ();
    if ( @next >= 2 ) {
        $self->anchor ( 'set', @next );
        $self->{_cursor} = [@next];
        $self->see (@next);
    }
    return $self->GoState ('s0');
}

sub GoState_s9 ( $self, $key = undef ) {
    my @anchor = $self->_state_active_anchor;
    if ( @anchor >= 2 ) {
        $self->anchor         ( 'set', @anchor );
        $self->selection      ('clear');
        $self->selection      ( 'set', @anchor );
        $self->_state_command (@anchor);
    }
    return $self->GoState ('s0');
}

sub GoState_s10 ( $self, $key = undef ) {
    my @anchor = $self->_state_active_anchor;
    if ( @anchor >= 2 ) {
        $self->anchor        ( 'set', @anchor );
        $self->selection     ('clear');
        $self->selection     ( 'set', @anchor );
        $self->_state_browse (@anchor);
    }
    return $self->GoState ('s0');
}

sub GoState_b0 ($self) { return $self }

sub GoState_b1 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->anchor        ( 'set', @ent );
        $self->selection     ('clear');
        $self->selection     ( 'set', @ent );
        $self->_state_browse (@ent);
    }
    return $self->GoState ('b2');
}

sub GoState_b2 ($self) { return $self }

sub GoState_b3 ($self) {
    my @ent = $self->_state_anchor;
    if ( @ent >= 2 ) {
        $self->selection     ('clear');
        $self->selection     ( 'set', @ent );
        $self->_state_browse (@ent);
    }
    return $self->GoState ('b0');
}

sub GoState_b4 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->anchor        ( 'set', @ent );
        $self->selection     ('clear');
        $self->selection     ( 'set', @ent );
        $self->_state_browse (@ent);
    }
    return $self;
}

sub GoState_b5 ($self) { $self->StartScan; return $self }
sub GoState_b6 ($self) { $self->DoScan;    return $self }

sub GoState_b7 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->selection      ('clear');
        $self->selection      ( 'set', @ent );
        $self->_state_command (@ent);
    }
    return $self->GoState ('b0');
}

sub GoState_b8 ( $self, $key = undef ) {
    my @anchor = $self->_state_active_anchor;
    @anchor = ( 0, 0 ) unless @anchor >= 2;
    my @next = $self->_state_move_coords ( $key, @anchor[ 0, 1 ] );
    if ( @next >= 2 ) {
        $self->anchor ( 'set', @next );
        $self->{_cursor} = [@next];
        $self->selection     ('clear');
        $self->selection     ( 'set', @next );
        $self->see           (@next);
        $self->_state_browse (@next);
    }
    return $self->GoState ('b0');
}

sub GoState_b9 ( $self, $key = undef ) {
    my @anchor = $self->_state_active_anchor;
    @anchor = ( 0, 0 ) unless @anchor >= 2;
    $self->anchor         ( 'set', @anchor );
    $self->selection      ('clear');
    $self->selection      ( 'set', @anchor );
    $self->_state_command (@anchor);
    return $self->GoState ('b0');
}

sub GoState_b10 ( $self, $key = undef ) {
    my @anchor = $self->_state_active_anchor;
    @anchor = ( 0, 0 ) unless @anchor >= 2;
    $self->anchor        ( 'set', @anchor );
    $self->selection     ('clear');
    $self->selection     ( 'set', @anchor );
    $self->_state_browse (@anchor);
    return $self->GoState ('b0');
}

sub GoState_m0 ($self) { return $self }

sub GoState_m1 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->anchor        ( 'set', @ent );
        $self->selection     ('clear');
        $self->selection     ( 'set', @ent );
        $self->_state_browse (@ent);
    }
    return $self->GoState ('m2');
}

sub GoState_m2 ($self) { return $self }

sub GoState_m3 ($self) {
    my @ent = $self->_state_anchor;
    $self->_state_browse (@ent) if @ent >= 2;
    return $self->GoState ('m0');
}

sub GoState_m4 ( $self, $x = undef, $y = undef ) {
    my @from = $self->_state_anchor;
    my @to   = $self->_state_nearest ( $x, $y );
    if (@to) {
        @from = @to unless @from >= 2;
        $self->selection     ('clear');
        $self->selection     ( 'set', @from[ 0, 1 ], @to[ 0, 1 ] );
        $self->_state_browse (@to);
    }
    return $self->GoState ('m5');
}

sub GoState_m5 ($self) { return $self }

sub GoState_m6 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    $self->_state_browse (@ent) if @ent >= 2;
    return $self->GoState ('m0');
}

sub GoState_m7 ( $self, $x = undef, $y = undef ) {
    my @from = $self->_state_anchor;
    my @to   = $self->_state_nearest ( $x, $y );
    if (@to) {
        unless ( @from >= 2 ) {
            @from = @to;
            $self->anchor ( 'set', @from );
        }
        $self->selection     ('clear');
        $self->selection     ( 'set', @from[ 0, 1 ], @to[ 0, 1 ] );
        $self->_state_browse (@to);
    }
    return $self->GoState ('m5');
}

sub GoState_m8 ($self) { $self->StartScan; return $self }
sub GoState_m9 ($self) { $self->DoScan;    return $self }

sub GoState_xm7 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->selection     ('clear');
        $self->selection     ( 'set', @ent );
        $self->_state_browse (@ent);
    }
    return $self->GoState ('m0');
}

sub GoState_e0 ($self) { return $self }

sub GoState_e1 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->anchor        ( 'set', @ent );
        $self->selection     ('clear');
        $self->selection     ( 'set', @ent );
        $self->_state_browse (@ent);
    }
    return $self->GoState ('e2');
}

sub GoState_e2 ($self) { return $self }

sub GoState_e3 ($self) {
    my @ent = $self->_state_anchor;
    $self->_state_browse (@ent) if @ent >= 2;
    return $self->GoState ('e0');
}

sub GoState_e4 ( $self, $x = undef, $y = undef ) {
    my @from = $self->_state_anchor;
    my @to   = $self->_state_nearest ( $x, $y );
    if (@to) {
        @from = @to unless @from >= 2;
        $self->selection     ('clear');
        $self->selection     ( 'set', @from[ 0, 1 ], @to[ 0, 1 ] );
        $self->_state_browse (@to);
    }
    return $self->GoState ('e5');
}

sub GoState_e5 ($self) { return $self }

sub GoState_e6 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    $self->_state_browse (@ent) if @ent >= 2;
    return $self->GoState ('e0');
}

sub GoState_e7 ( $self, $x = undef, $y = undef ) {
    my @from = $self->_state_anchor;
    my @to   = $self->_state_nearest ( $x, $y );
    if (@to) {
        unless ( @from >= 2 ) {
            @from = @to;
            $self->anchor ( 'set', @from );
        }
        $self->selection     ('clear');
        $self->selection     ( 'set', @from[ 0, 1 ], @to[ 0, 1 ] );
        $self->_state_browse (@to);
    }
    return $self->GoState ('e5');
}

sub GoState_e8 ($self) { $self->StartScan; return $self }
sub GoState_e9 ($self) { $self->DoScan;    return $self }

sub GoState_e10 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        if ( $self->_state_anchor ) {
            $self->anchor ( 'set', @ent );
        }
        if ( $self->selection ( 'includes', @ent ) ) {
            $self->selection ( 'clear', @ent );
        }
        else {
            $self->selection ( 'set', @ent );
        }
        $self->_state_browse (@ent);
    }
    return $self->GoState ('e2');
}

sub GoState_xe7 ( $self, $x = undef, $y = undef ) {
    my @ent = $self->_state_nearest ( $x, $y );
    if (@ent) {
        $self->selection      ('clear');
        $self->selection      ( 'set', @ent );
        $self->_state_command (@ent);
    }
    return $self->GoState ('e0');
}

sub GoState_12 ( $self, $x = undef, $y = undef ) {
    $self->_cancel_scan;
    $self->CancelRepeat;
    return $self->GoState ( 5, $x, $y );
}

sub IndicatorCmd ( $self, $event, @ent ) {
    $self->{_indicator_event} = $event;
    push @{ $self->{_indicator_events} //= [] }, [ $event, @ent ];
    return $self;
}

sub _tix_data ($self) {
    return $self->MainWindow->privateData ('Tix');
}

sub _indicator_data ($self) {
    my $data      = $self->_tix_data;
    my $indicator = $self->{_indicator}     // $data->{indicator} // [];
    my $old       = $self->{_indicator_old} // $data->{oldEntry}  // [];
    return ( $indicator, $old );
}

sub InsideArmedIndicator ( $self, $x, $y ) {
    my ($indicator) = $self->_indicator_data;
    return 0 unless ref($indicator) eq 'ARRAY' && @{$indicator} >= 2;
    my @cell = $self->_state_nearest ( $x, $y );
    return 0 unless @cell >= 2;
    return $cell[0] == $indicator->[0] && $cell[1] == $indicator->[1] ? 1 : 0;
}

sub GoState_13 ( $self, @args ) {
    my @ent     = @args >= 2 ? @args[ 0, 1 ] : ();
    my @old_ent = @args >= 4 ? @args[ 2, 3 ] : ();
    $self->{_indicator}     = \@ent;
    $self->{_indicator_old} = \@old_ent;
    my $data = $self->_tix_data;
    $data->{indicator} = \@ent;
    $data->{oldEntry}  = \@old_ent;
    $self->IndicatorCmd ( '<Arm>', @ent );
    return $self;
}

sub GoState_14 ( $self, $x = undef, $y = undef ) {
    my ($indicator) = $self->_indicator_data;
    if ( $self->InsideArmedIndicator ( $x, $y ) ) {
        $self->anchor       ( 'set', @{$indicator} );
        $self->selection    ('clear');
        $self->selection    ( 'set', @{$indicator} );
        $self->IndicatorCmd ( '<Activate>', @{$indicator} );
    }
    else {
        $self->IndicatorCmd ( '<Disarm>', @{$indicator} );
    }
    delete $self->{_indicator};
    delete $self->_tix_data->{indicator};
    return $self->GoState (0);
}

sub GoState_16 ( $self, @ent ) {
    return $self unless @ent >= 2;
    if ( ( $self->cget ('-selectmode') // 'single' ) ne 'single' ) {
        $self->Select        (@ent);
        $self->_state_browse (@ent);
    }
    return $self;
}

sub GoState_18 ($self) {
    $self->_cancel_scan;
    $self->CancelRepeat;
    return $self->GoState ( 6, $self->{_scan_x}, $self->{_scan_y} );
}

sub GoState_20 ( $self, $x = undef, $y = undef ) {
    my ($indicator) = $self->_indicator_data;
    if ( $self->InsideArmedIndicator ( $x, $y ) ) {
        $self->IndicatorCmd ( '<Arm>', @{$indicator} );
    }
    else {
        $self->GoState ( 21, $x, $y );
    }
    return $self;
}

sub GoState_21 ( $self, $x = undef, $y = undef ) {
    my ($indicator) = $self->_indicator_data;
    if ( $self->InsideArmedIndicator ( $x, $y ) ) {
        $self->GoState ( 20, $x, $y );
    }
    else {
        $self->IndicatorCmd ( '<Disarm>', @{$indicator} );
    }
    return $self;
}

sub GoState_22 ($self) {
    my ( undef, $old ) = $self->_indicator_data;
    if ( @{$old} >= 2 ) {
        $self->anchor ( 'set', @{$old} );
    }
    else {
        $self->anchor ('clear');
    }
    return $self->GoState (0);
}

sub split_s2a ( $self, $method, @args ) {
    my @result = $self->$method (@args);
    if ( @result == 1 && defined( $result[0] ) && !ref( $result[0] ) ) {
        return split / /, $result[0];
    }
    return @result;
}

sub EditCell ( $self, $x, $y ) {
    if ( !$self->GetState ) {
        return $self->SetEdit ( $x, $y );
    }
    push @{ $self->{_tixgrid_pending} //= [] }, sub { $self->SetEdit ( $x, $y ) if $self->Exists };
    return $self;
}

sub EditApply ($self) {
    if ( !$self->GetState ) {
        return $self->CheckEdit;
    }
    push @{ $self->{_tixgrid_pending} //= [] }, sub { $self->CheckEdit if $self->Exists };
    return $self;
}

sub SelectSingle ( $self, $x, $y ) {
    $self->selection ( 'set', $x, $y );
    $self->_call     ( $self->{_options}{-browsecmd}, $x, $y );
    return $self;
}

sub Select ( $self, @coordinates ) {
    $self->selection ('clear');
    $self->selection ( 'set', @coordinates ) if @coordinates >= 2;
    return $self;
}

sub SetAnchor ( $self, @coordinates ) {
    $self->anchor ( 'set', @coordinates ) if @coordinates >= 2;
    return $self;
}

sub myanchorGet ($self) {
    return $self->anchor ('get');
}

sub mynearest ( $self, $x, $y ) {
    return $self->nearest ( $x, $y );
}

sub anchor ( $self, $operation = 'get', @args ) {
    if ( $operation eq 'set' && @args >= 2 ) {
        $self->{_anchor} = [ $args[0], $args[1] ];
        return;
    }
    elsif ( $operation eq 'clear' ) {
        $self->{_anchor} = undef;
        return;
    }
    elsif ( $operation eq 'get' ) {
        return Tk86::list_result ( $self->{_anchor} // [ -1, -1 ] );
    }
    Carp::croak (qq{wrong option "$operation", must be clear or get or set});
}

sub _range_keys ( $self, $x1, $y1, $x2, $y2 ) {
    my $unit = $self->{_options}{-selectunit} // 'row';
    if ( $unit eq 'column' ) {
        ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
        return map { $_ } $x1 .. $x2;
    }
    if ( $unit eq 'row' ) {
        ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
        return map { $_ } $y1 .. $y2;
    }
    my @keys;
    ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
    ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
    for my $x ( $x1 .. $x2 ) {
        for my $y ( $y1 .. $y2 ) {
            push @keys, _key ( $x, $y );
        }
    }
    return @keys;
}

sub _selection_add ( $self, @keys ) {
    $self->{_selection} = {}
        if ( $self->{_options}{-selectmode} // 'single' ) eq 'single';
    $self->{_selection}{$_} = 1 for @keys;
    return;
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        if ( @args >= 2 ) {
            my ( $x1, $y1, $x2, $y2 ) = @args;
            $x2 = $x1 unless defined($x2);
            $y2 = $y1 unless defined($y2);
            delete $self->{_selection}{$_}
                for $self->_range_keys ( $x1, $y1, $x2, $y2 );
        }
        else {
            $self->{_selection} = {};
        }
    }
    elsif ( $operation eq 'set' ) {
        my ( $x1, $y1, $x2, $y2 ) = @args;
        Carp::croak ('TixGrid selection set requires x and y') unless @args >= 2;
        $x2 = $x1 unless defined($x2);
        $y2 = $y1 unless defined($y2);
        $self->_selection_add ( $self->_range_keys ( $x1, $y1, $x2, $y2 ) );
    }
    elsif ( $operation eq 'adjust' ) {
        my ( $x1, $y1, $x2, $y2 ) = @args;
        Carp::croak ('TixGrid selection adjust requires x and y') unless @args >= 2;
        $x2                 = $x1 unless defined($x2);
        $y2                 = $y1 unless defined($y2);
        $self->{_selection} = {};
        $self->_selection_add ( $self->_range_keys ( $x1, $y1, $x2, $y2 ) );
    }
    elsif ( $operation eq 'toggle' ) {
        my ( $x1, $y1, $x2, $y2 ) = @args;
        Carp::croak ('TixGrid selection toggle requires x and y') unless @args >= 2;
        $x2 = $x1 unless defined($x2);
        $y2 = $y1 unless defined($y2);
        for my $key ( $self->_range_keys ( $x1, $y1, $x2, $y2 ) ) {
            if ( exists $self->{_selection}{$key} ) {
                delete $self->{_selection}{$key};
            }
            else {
                $self->{_selection}{$key} = 1;
            }
        }
    }
    elsif ( $operation eq 'includes' ) {
        my ( $x1, $y1, $x2, $y2 ) = @args;
        return 0 unless @args >= 2;
        $x2 = $x1 unless defined($x2);
        $y2 = $y1 unless defined($y2);
        my $unit = $self->{_options}{-selectunit} // 'row';
        if ( $unit eq 'column' ) {
            ( $x1, $x2 ) = ( $x2, $x1 ) if $x2 < $x1;
            for my $x ( $x1 .. $x2 ) {
                return 1 if $self->{_selection}{$x};
            }
            return 0;
        }
        if ( $unit eq 'row' ) {
            ( $y1, $y2 ) = ( $y2, $y1 ) if $y2 < $y1;
            for my $y ( $y1 .. $y2 ) {
                return 1 if $self->{_selection}{$y};
            }
            return 0;
        }
        for my $key ( $self->_range_keys ( $x1, $y1, $x2, $y2 ) ) {
            return 1 if $self->{_selection}{$key};
        }
        return 0;
    }
    else {
        Carp::croak (
            qq{unknown option "$operation": must be adjust, clear, includes, set or toggle});
    }
    $self->_draw;
    return;
}

sub selectionSet ( $self, @args ) { return $self->selection ( 'set', @args ) }

sub selectionClear ( $self, @args ) {
    if (@args) {
        my $unit = $self->{_options}{-selectunit} // 'row';
        if ( $unit eq 'column' ) {
            delete $self->{_selection}{ $args[0] };
        }
        elsif ( $unit eq 'row' ) {
            delete $self->{_selection}{ $args[1] };
        }
        else {
            delete $self->{_selection}{ _key ( $args[0], $args[1] ) };
        }
        $self->_draw;
        return;
    }
    return $self->selection ('clear');
}

sub selectionIncludes ( $self, @args ) { return $self->selection ( 'includes', @args ) }

sub selectionToggle ( $self, @args ) { return $self->selection ( 'toggle', @args ) }

sub selectionAdjust ( $self, @args ) { return $self->selection ( 'adjust', @args ) }

sub see ( $self, $x, $y ) {
    my $canvas = $self->{_grid_canvas};
    my $width  = $self->_grid_width  || 1;
    my $height = $self->_grid_height || 1;
    my ( $left_margin, $top_margin ) = $self->_margin_counts ( $self->_axis_count ('column') || 1,
        $self->_axis_count ('row') || 1 );
    my $x_position = $self->_column_origin ($x) - $self->_column_origin ($left_margin);
    my $y_position = $self->_row_origin ($y) - $self->_row_origin ($top_margin);
    $x_position = 0 if $x_position < 0;
    $y_position = 0 if $y_position < 0;
    $canvas->xview ( 'moveto', $x_position / $width );
    $canvas->yview ( 'moveto', $y_position / $height );
    $self->_sync_margin_views;
    return;
}

sub move ( $self, $what, $from, $to, $by = undef ) {
    Carp::croak ("TixGrid move requires row or column") unless $what =~ /\A(?:row|column)\z/;
    my $axis = $what eq 'column' ? 0 : 1;
    Carp::croak ("TixGrid move from and to must be integers")
        unless defined($from)
        && defined($to)
        && $from =~ /\A-?\d+\z/
        && $to   =~ /\A-?\d+\z/;
    Carp::croak ("TixGrid move offset must be an integer")
        if defined($by) && $by !~ /\A-?\d+\z/;
    $from = 0 + $from;
    $to   = 0 + $to;
    ( $from, $to ) = ( $to, $from ) if $to < $from;
    if ( !defined($by) ) {
        my %moved;
        for my $key ( keys %{ $self->{_cells} } ) {
            my @parts = split /,/, $key;
            my $cell  = delete $self->{_cells}{$key};
            if ( $parts[$axis] == $from ) {
                $parts[$axis] = $to;
            }
            elsif ( $from < $to && $parts[$axis] > $from && $parts[$axis] <= $to ) {
                $parts[$axis]--;
            }
            elsif ( $from > $to && $parts[$axis] >= $to && $parts[$axis] < $from ) {
                $parts[$axis]++;
            }
            $cell->{ $axis ? 'y' : 'x' } = $parts[$axis];
            $moved{ _key ( $parts[0], $parts[1] ) } = $cell;
        }
        $self->{_cells} = \%moved;
        $self->_draw;
        return;
    }
    $by = 0 + $by;
    return if $by == 0;
    if ( $from + $by < 0 ) {
        my $drop = -( $from + $by );
        $drop = $to - $from + 1 if $drop > $to - $from + 1;
        for my $key ( keys %{ $self->{_cells} } ) {
            my @parts = split /,/, $key;
            delete $self->{_cells}{$key}
                if $parts[$axis] >= $from && $parts[$axis] < $from + $drop;
        }
        $from += $drop;
        return if $from > $to;
    }
    my ( $drop_from, $drop_to );
    if ( $by > 0 ) {
        $drop_from = $from + $by;
        $drop_from = $to + 1 if $drop_from <= $to;
        $drop_to   = $to + $by;
    }
    else {
        $drop_from = $from + $by;
        $drop_to   = $to + $by;
        $drop_to   = $from - 1 if $drop_to >= $from;
    }
    if ( $drop_from <= $drop_to ) {
        for my $key ( keys %{ $self->{_cells} } ) {
            my @parts = split /,/, $key;
            delete $self->{_cells}{$key}
                if $parts[$axis] >= $drop_from && $parts[$axis] <= $drop_to;
        }
    }
    my %moved;
    for my $key ( keys %{ $self->{_cells} } ) {
        my @parts = split /,/, $key;
        my $cell  = delete $self->{_cells}{$key};
        if ( $parts[$axis] >= $from && $parts[$axis] <= $to ) {
            $parts[$axis] += $by;
            next if $parts[$axis] < 0;
        }
        $cell->{ $axis ? 'y' : 'x' } = $parts[$axis];
        $moved{ _key ( $parts[0], $parts[1] ) } = $cell;
    }
    $self->{_cells} = \%moved;
    $self->_draw;
    return;
}

sub sort ( $self, $dimension, $start, $end, @args ) {
    my $axis =
          defined($dimension) && $dimension =~ /\Arows?\z/i    ? 'row'
        : defined($dimension) && $dimension =~ /\Acolumns?\z/i ? 'column'
        :                                                        undef;
    Carp::croak ("TixGrid sort dimension must be row or column")
        unless defined($axis);
    my $other_axis = $axis eq 'row' ? 'column' : 'row';
    Carp::croak ('TixGrid sort requires start and end')
        if !defined($start) || !defined($end);
    my $first = $self->_normalize_index ( $axis, $start );
    my $last  = $self->_normalize_index ( $axis, $end );
    ( $first, $last ) = ( $last, $first ) if $last < $first;
    my $count = $self->_axis_count ($axis);
    return $self                                       if $count < 1 || $first >= $count;
    $last = $count - 1                                 if $last >= $count;
    return $self                                       if $last <= $first;
    Carp::croak ('TixGrid sort requires option pairs') if @args % 2;
    my %options = @args;
    my $type    = $options{-type}  // 'ascii';
    my $order   = $options{-order} // 'increasing';
    Carp::croak ("TixGrid sort type must be ascii, integer or real")
        unless $type =~ /\A(?:ascii|integer|real)\z/;
    Carp::croak ("TixGrid sort order must be increasing or decreasing")
        unless $order =~ /\A(?:increasing|decreasing)\z/;

    for my $option ( keys %options ) {
        Carp::croak ("unknown TixGrid sort option: $option")
            unless $option =~ /\A-(?:type|order|key|command)\z/;
    }
    my ( $left_margin, $top_margin ) = $self->_margin_counts ( $self->_axis_count ('column') || 1,
        $self->_axis_count ('row') || 1 );
    my $key =
        defined( $options{-key} )
        ? $self->_normalize_index ( $other_axis, $options{-key} )
        : ( $axis eq 'row' ? $left_margin : $top_margin );
    my $command = $options{-command};
    my @indices = ( $first .. $last );
    my %text;
    for my $index (@indices) {
        my ( $x, $y ) =
            $axis eq 'row' ? ( $key, $index ) : ( $index, $key );
        my $cell = $self->_cell ( $x, $y );
        $text{$index} = $cell ? $cell->{-text} : undef;
    }
    my $compare = sub {
        my ( $a,      $b )      = @_;
        my ( $text_a, $text_b ) = ( $text{$a}, $text{$b} );
        my $result;
        if    ( !defined($text_a) && !defined($text_b) ) { $result = 0 }
        elsif ( !defined($text_a) )                      { $result = -1 }
        elsif ( !defined($text_b) )                      { $result = 1 }
        elsif ( defined($command) ) {
            $result = $self->_call ( $command, $text_a, $text_b );
            Carp::croak ("TixGrid sort command returned non-numeric result")
                unless defined($result)
                && !ref($result)
                && $result =~ /\A[+-]?(?:\d+(?:\.\d*)?|\.\d+)\z/;
            $result = $result <=> 0;
        }
        elsif ( $type eq 'integer' ) {
            Carp::croak ("invalid integer sort key: $text_a")
                unless $text_a =~ /\A[+-]?\d+\z/;
            Carp::croak ("invalid integer sort key: $text_b")
                unless $text_b =~ /\A[+-]?\d+\z/;
            $result = $text_a <=> $text_b;
        }
        elsif ( $type eq 'real' ) {
            for my $value ( $text_a, $text_b ) {
                Carp::croak ("invalid real sort key: $value")
                    unless $value =~ /\A[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?\z/;
            }
            $result = $text_a <=> $text_b;
        }
        else {
            $result = $text_a cmp $text_b;
        }
        return $order eq 'decreasing' ? -$result : $result;
    };
    my @sorted = CORE::sort { $compare-> ( $a, $b ) } @indices;
    my %new_index;
    $new_index{ $sorted[$_] } = $first + $_ for 0 .. $#sorted;
    my %cells;
    for my $key_name ( keys %{ $self->{_cells} } ) {
        my @parts = split /,/, $key_name;
        my $index = $axis eq 'row' ? $parts[1] : $parts[0];
        next unless $index >= $first && $index <= $last;
        $cells{$key_name} = delete $self->{_cells}{$key_name};
    }
    for my $key_name ( keys %cells ) {
        my $cell = $cells{$key_name};
        my $old  = $axis eq 'row' ? $cell->{y} : $cell->{x};
        my $new  = $new_index{$old};
        next unless defined($new);
        if   ( $axis eq 'row' ) { $cell->{y} = $new }
        else                    { $cell->{x} = $new }
        $self->{_cells}{ _key ( $cell->{x}, $cell->{y} ) } = $cell;
    }
    my $sizes = $self->{_sizes}{$axis} //= {};
    my %size_snapshot;
    for my $index ( $first .. $last ) {
        $size_snapshot{$index} = delete $sizes->{$index}
            if exists $sizes->{$index};
    }
    for my $old ( keys %size_snapshot ) {
        my $new = $new_index{$old};
        $sizes->{$new} = $size_snapshot{$old} if defined($new);
    }
    $self->_draw;
    return $self;
}

sub _site ( $self, $name, @args ) {
    my $label = $name =~ s/\A_//r;
    my $operation;
    if ( !@args ) {
        $operation = 'get';
    }
    elsif ( $args[0] =~ /\A(?:get|set|clear)\z/ ) {
        $operation = shift @args;
    }
    else {
        Carp::croak (qq{wrong option "$args[0]", must be clear or get or set});
    }
    if ( $operation eq 'get' ) {
        return Tk86::list_result ( $self->{$name} // [ -1, -1 ] );
    }
    if ( $operation eq 'set' ) {
        Carp::croak ("TixGrid $label set requires x and y") unless @args >= 2;
        my $x = _check_coordinate ( "$label x coordinate", $args[0] );
        my $y = _check_coordinate ( "$label y coordinate", $args[1] );
        $self->{$name} = [ $x, $y ];
        $self->_draw_drag_feedback;
        return;
    }
    if ( $operation eq 'clear' ) {
        delete $self->{$name};
        $self->_draw_drag_feedback;
        return;
    }
    return;
}

sub dragsite ( $self, @args ) {
    return $self->_site ( '_dragsite', @args );
}

sub dropsite ( $self, @args ) {
    return $self->_site ( '_dropsite', @args );
}

sub dragsiteSet ( $self, $x, $y ) {
    return $self->dragsite ( 'set', $x, $y );
}

sub dragsiteClear ($self) {
    return $self->dragsite ('clear');
}

sub dropsiteSet ( $self, $x, $y ) {
    return $self->dropsite ( 'set', $x, $y );
}

sub dropsiteClear ($self) {
    return $self->dropsite ('clear');
}

sub _cell_text ( $self, $x, $y ) {
    my $cell = $self->_cell ( $x, $y ) or return '';
    return defined( $cell->{-text} ) ? $cell->{-text} : '';
}

sub _current_cell ($self) {
    my $site = $self->{_dropsite} // $self->{_anchor};
    if ( !$site ) {
        my @selection = $self->selection ('get');
        $site = [ @selection[ 0, 1 ] ] if @selection >= 2;
    }
    return unless $site;
    return @{$site};
}

sub _clipboard_action ( $self, $method ) {
    return if $self->_disabled;
    my ( $x, $y ) = $self->_current_cell;
    return unless defined($x);
    return $self->$method ( $x, $y );
}

sub SelectionOwnCell ( $self, $x, $y ) {
    my $text = $self->_cell_text ( $x, $y );
    $self->SelectionHandle ( 'PRIMARY', 'STRING', sub { $text } );
    $self->SelectionOwn    ('PRIMARY');
    return $text;
}

sub CopyCell ( $self, $x, $y ) {
    my $text = $self->_cell_text ( $x, $y );
    $self->clipboardSet ( '--', $text );
    return $text;
}

sub CutCell ( $self, $x, $y ) {
    my $text = $self->CopyCell ( $x, $y );
    $self->unset ( $x, $y );
    return $text;
}

sub PasteCell ( $self, $x, $y ) {
    my $text = $self->clipboardGet;
    return unless defined($text);
    my $cell = $self->_cell ( $x, $y );
    if ($cell) {
        $cell->{-text} = $text;
    }
    else {
        $self->{_cells}{ _key ( $x, $y ) } = { x => $x, y => $y, -text => $text };
    }
    $self->_draw;
    return $text;
}

sub PasteSelection ( $self, $x, $y ) {
    return if $self->_disabled;
    my $text = eval { $self->SelectionGet ( '-selection', 'PRIMARY' ) };
    return unless defined($text) && length($text);
    $self->set ( $x, $y, -text => $text );
    return $text;
}

sub DropSelection ( $self, $x, $y, $text = undef ) {
    return if $self->_disabled;
    if ( defined($text) ) {
        $self->set ( $x, $y, -text => $text );
        return $text;
    }
    return $self->PasteSelection ( $x, $y );
}

sub bdtype ( $self, @args ) {
    Carp::croak (qq{wrong # args: should be ".tixgrid bdtype x y ?xbdWidth ybdWidth?"})
        if @args < 2;
    $self->{_bdtype} = [@args];
    return;
}

sub geometryinfo ( $self, @args ) {
    my $canvas = $self->{_grid_canvas};
    my @values;
    if (@args) {
        Carp::croak ('TixGrid geometryinfo requires width and height')
            unless @args == 2;
        Carp::croak ('TixGrid geometryinfo size must be numeric')
            unless $args[0] =~ /\A\d+(?:\.\d+)?\z/
            && $args[1] =~ /\A\d+(?:\.\d+)?\z/;
        my $width     = $self->_grid_width  || 1;
        my $height    = $self->_grid_height || 1;
        my $left      = $canvas->canvasx (0);
        my $top       = $canvas->canvasy (0);
        my @fractions = (
            $left / $width,
            ( $left + $args[0] ) / $width,
            $top / $height,
            ( $top + $args[1] ) / $height,
        );
        @fractions = map { $_ < 0 ? 0 : $_ > 1 ? 1 : $_ } @fractions;
        @values    = @fractions;
    }
    else {
        my @xview = Tk86::splitList ( $canvas->xview );
        my @yview = Tk86::splitList ( $canvas->yview );
        @values = ( $xview[0] // 0, $xview[1] // 1, $yview[0] // 0, $yview[1] // 1 );
    }
    return wantarray ? @values : \@values;
}

sub _call ( $self, $callback, @args ) {
    return unless defined($callback);
    return $callback-> ( $self, @args ) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $self, @args );
    }
    return $callback->Call ( $self, @args ) if $callback->can ('Call');
    return;
}

sub _cell_coordinates ( $self, $x, $y ) {
    my $canvas = $self->{_grid_canvas};
    my $cx     = int( $canvas->canvasx ($x) );
    my $cy     = int( $canvas->canvasy ($y) );
    return $self->nearest ( $cx, $cy );
}

sub _single_click ( $self, $x, $y ) {
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    return unless defined($cx);
    $self->{_anchor}    = [ $cx, $cy ];
    $self->{_cursor}    = [ $cx, $cy ];
    $self->{_selection} = {};
    $self->selection ( 'set', $cx, $cy );
    $self->_call     ( $self->{_options}{-browsecmd}, $cx, $cy );
    return;
}

sub _control_click ( $self, $x, $y ) {
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    return unless defined($cx);
    $self->{_cursor} = [ $cx, $cy ];
    my $key = $self->_unit_key ( $cx, $cy );
    if ( delete $self->{_selection}{$key} ) {
        $self->_draw;
    }
    else {
        $self->{_selection}{$key} = 1;
        $self->{_anchor} = [ $cx, $cy ];
        $self->_draw;
    }
    $self->_call ( $self->{_options}{-browsecmd}, $cx, $cy );
    return;
}

sub _shift_click ( $self, $x, $y ) {
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    return unless defined($cx);
    my $anchor = $self->{_anchor};
    unless ($anchor) {
        return $self->_single_click ( $x, $y );
    }
    $self->{_cursor} = [ $cx, $cy ];
    my $mode = $self->{_options}{-selectmode} // 'single';
    if ( $mode ne 'multiple' && $mode ne 'extended' ) {
        return $self->_single_click ( $x, $y );
    }
    $self->{_selection} = {};
    $self->selection ( 'set', $anchor->[0], $anchor->[1], $cx, $cy );
    $self->_call     ( $self->{_options}{-browsecmd}, $cx, $cy );
    return;
}

sub _double_click ( $self, $x, $y ) {
    return if $self->_disabled;
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    return unless defined($cx);
    $self->editSet ( $cx, $cy );
    $self->_call   ( $self->{_options}{-command}, $cx, $cy );
    return;
}

sub _disabled ($self) {
    return ( $self->{_options}{-state} // 'normal' ) eq 'disabled';
}

sub _cell_span_rectangle ( $self, $x1, $y1, $x2, $y2 ) {
    my $left   = $x1 < $x2 ? $x1 : $x2;
    my $top    = $y1 < $y2 ? $y1 : $y2;
    my $right  = $x1 > $x2 ? $x1 : $x2;
    my $bottom = $y1 > $y2 ? $y1 : $y2;
    my $x      = $self->_column_origin ($left);
    my $y      = $self->_row_origin ($top);
    return (
        $x, $y,
        $self->_column_origin ($right) + $self->_column_width ($right),
        $self->_row_origin ($bottom) + $self->_row_height ($bottom),
    );
}

sub _draw_drag_feedback ($self) {
    my @canvases = ( $self->{_grid_canvas} );
    push @canvases, $self->{_left_margin_canvas} if $self->{_margin_left_active};
    push @canvases, $self->{_top_margin_canvas}  if $self->{_margin_top_active};
    $_->delete ('dragfeedback') for @canvases;
    my $origin = $self->{_drag_origin} or return;
    my $target = $self->{_dropsite} // $origin;
    my ( $x1, $y1, $x2, $y2 ) =
        $self->_cell_span_rectangle ( $origin->[0], $origin->[1], $target->[0], $target->[1] );
    for my $canvas (@canvases) {
        $canvas->createRectangle (
            $x1, $y1, $x2, $y2,
            -outline => '#3070d0',
            -width   => 2,
            -dash    => [ 4, 2 ],
            -tags    => 'dragfeedback',
        );
    }
    return;
}

sub _generate_drag_event ( $self, $event ) {
    my $canvas = $self->{_grid_canvas} or return;
    eval { $canvas->eventGenerate ( $event, -when => 'now' ) };
    return;
}

sub _active_cell ($self) {
    return @{ $self->{_cursor} } if $self->{_cursor};
    return @{ $self->{_anchor} } if $self->{_anchor};
    my $max_x = $self->_axis_count ('column') - 1;
    my $max_y = $self->_axis_count ('row') - 1;
    return unless $max_x >= 0 && $max_y >= 0;
    return ( 0, 0 );
}

sub _move_active_to ( $self, $x, $y ) {
    return if $self->_disabled;
    my $max_x = $self->_axis_count ('column') - 1;
    my $max_y = $self->_axis_count ('row') - 1;
    return if $max_x < 0 || $max_y < 0;
    $x               = $max_x if $x eq 'end';
    $y               = $max_y if $y eq 'end';
    $x               = 0      if $x < 0;
    $y               = 0      if $y < 0;
    $x               = $max_x if $x > $max_x;
    $y               = $max_y if $y > $max_y;
    $self->{_anchor} = [ $x, $y ];
    $self->{_cursor} = [ $x, $y ];
    $self->selection ( 'set', $x, $y );
    $self->see       ( $x, $y );
    $self->_call     ( $self->{_options}{-browsecmd}, $x, $y );
    return $self;
}

sub _extend_active ( $self, $dx, $dy ) {
    return if $self->_disabled;
    my $max_x = $self->_axis_count ('column') - 1;
    my $max_y = $self->_axis_count ('row') - 1;
    return if $max_x < 0 || $max_y < 0;
    my ( $anchor_x, $anchor_y ) =
        $self->{_anchor}
        ? @{ $self->{_anchor} }
        : $self->_active_cell;
    return unless defined($anchor_x);
    my ( $x, $y ) =
        $self->{_cursor}
        ? @{ $self->{_cursor} }
        : ( $anchor_x, $anchor_y );
    $x += $dx;
    $y += $dy;
    $x               = 0      if $x < 0;
    $y               = 0      if $y < 0;
    $x               = $max_x if $x > $max_x;
    $y               = $max_y if $y > $max_y;
    $self->{_cursor} = [ $x, $y ];
    my $mode = $self->{_options}{-selectmode} // 'single';

    if ( $mode eq 'multiple' || $mode eq 'extended' ) {
        $self->{_selection} = {};
        $self->selection ( 'set', $anchor_x, $anchor_y, $x, $y );
    }
    else {
        $self->{_anchor}    = [ $x, $y ];
        $self->{_selection} = {};
        $self->selection ( 'set', $x, $y );
    }
    $self->see   ( $x, $y );
    $self->_call ( $self->{_options}{-browsecmd}, $x, $y );
    return $self;
}

sub _keyboard_active_cell ($self) {
    return @{ $self->{_anchor} } if $self->{_anchor};
    return $self->_active_cell;
}

sub _move_active ( $self, $dx, $dy ) {
    my ( $x, $y ) = $self->_keyboard_active_cell or return;
    return $self->_move_active_to ( $x + $dx, $y + $dy );
}

sub _keyboard_select ($self) {
    return if $self->_disabled;
    my ( $x, $y ) = $self->_keyboard_active_cell or return;
    $self->{_anchor} = [ $x, $y ];
    $self->{_cursor} = [ $x, $y ];
    $self->selection ( 'set', $x, $y );
    $self->_call     ( $self->{_options}{-browsecmd}, $x, $y );
    return $self;
}

sub _keyboard_invoke ($self) {
    return if $self->_disabled;
    my ( $x, $y ) = $self->_keyboard_active_cell or return;
    $self->{_anchor} = [ $x, $y ];
    $self->{_cursor} = [ $x, $y ];
    $self->selection ( 'set', $x, $y );
    $self->_call     ( $self->{_options}{-browsecmd}, $x, $y );
    $self->_call     ( $self->{_options}{-command},   $x, $y );
    return $self;
}

sub _button_press ( $self, $x, $y, $state = 0 ) {
    return if $self->_disabled;
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    return unless defined($cx);
    $self->{_drag_origin} = [ $cx, $cy ];
    $self->{_dragsite}    = [ $cx, $cy ];
    $self->{_dropsite}    = [ $cx, $cy ];
    $self->{_xdnd_active} = 0;
    $self->{_xdnd_tried}  = 0;
    $self->SelectionOwnCell ( $cx, $cy );
    if    ( $state & 4 ) { $self->_control_click ( $x, $y ) }
    elsif ( $state & 1 ) { $self->_shift_click ( $x, $y ) }
    else                 { $self->_single_click ( $x, $y ) }
    $self->_draw_drag_feedback;
    return;
}

sub _xdnd_root ( $self, $x, $y ) {
    my $canvas = $self->{_grid_canvas} or return;
    return ( $canvas->rootx + $x, $canvas->rooty + $y );
}

sub _xdnd_motion ( $self, $x, $y, $origin, $event_x = undef, $event_y = undef ) {
    return unless $self->{_options}{-xdndexport};
    my $canvas = $self->{_grid_canvas} or return;
    my ( $root_x, $root_y ) =
        defined($event_x) ? ( $event_x, $event_y ) : $self->_xdnd_root ( $x, $y );
    if ( !$self->{_xdnd_tried} ) {
        $self->{_xdnd_tried} = 1;
        my $text = $self->get ( $origin->[0], $origin->[1], '-text' );
        if ( defined($text) && length($text) ) {
            eval { $canvas->grab };
            $self->{_xdnd_active} =
                $canvas->XDNDBegin ( $text, $root_x, $root_y )
                ? 1
                : 0;
            eval { $canvas->grabRelease } unless $self->{_xdnd_active};
        }
    }
    elsif ( $self->{_xdnd_active} ) {
        $canvas->XDNDMotion ( $root_x, $root_y );
    }
    return;
}

sub _drag_motion ( $self, $x, $y, $event_x = undef, $event_y = undef ) {
    return if $self->_disabled;
    my $origin = $self->{_drag_origin} or return;
    $self->_xdnd_motion ( $x, $y, $origin, $event_x, $event_y );
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    return unless defined($cx);
    my $old = $self->{_dropsite} // [];
    return if @{$old} && $old->[0] == $cx && $old->[1] == $cy;
    $self->{_dropsite} = [ $cx, $cy ];
    $self->_draw_drag_feedback;
    $self->_call ( $self->{_options}{-dragcmd} // $self->{_options}{-dragcommand},
        $origin->[0], $origin->[1], $cx, $cy );
    $self->_generate_drag_event ('<<TixGridDrag>>');
    return;
}

sub _drag_release ( $self, $x, $y, $event_x = undef, $event_y = undef ) {
    return if $self->_disabled;
    my $origin = $self->{_drag_origin} or return;
    if ( $self->{_xdnd_active} ) {
        my $canvas = $self->{_grid_canvas};
        my ( $root_x, $root_y ) =
            defined($event_x) ? ( $event_x, $event_y ) : $self->_xdnd_root ( $x, $y );
        $canvas->XDNDMotion ( $root_x, $root_y );
        $canvas->XDNDDrop;
        eval { $canvas->grabRelease };
        delete @{$self}{qw(_xdnd_active _xdnd_tried _drag_origin)};
        return;
    }
    if ( $self->{_xdnd_tried} ) {
        eval { $self->{_grid_canvas}->grabRelease };
        delete @{$self}{qw(_xdnd_active _xdnd_tried)};
    }
    delete $self->{_drag_origin};
    my ( $cx, $cy ) = $self->_cell_coordinates ( $x, $y );
    $self->{_dropsite} = [ $cx, $cy ] if defined($cx);
    $self->_draw_drag_feedback;
    my $target = $self->{_dropsite} or return;
    return if $target->[0] == $origin->[0] && $target->[1] == $origin->[1];
    $self->_call ( $self->{_options}{-dropcmd} // $self->{_options}{-dropcommand},
        $origin->[0], $origin->[1], $target->[0], $target->[1] );
    $self->_generate_drag_event ('<<TixGridDrop>>');
    return;
}

sub _close_editor ( $self, $apply ) {
    my $editor = $self->{_editor} or return;
    my $text   = $apply ? $editor->{entry}->get : undef;
    my $canvas = $editor->{canvas} // $self->{_grid_canvas};
    if ( defined( $editor->{window} ) ) {
        eval { $canvas->delete ( $editor->{window} ) };
    }
    eval { $editor->{entry}->destroy };
    delete $self->{_editor};
    return $text;
}

sub SetEdit ( $self, $x, $y ) {
    return $self->editSet ( $x, $y );
}

sub DoneEdit ($self) {
    return $self->editApply;
}

sub CheckEdit ($self) {
    return $self->editApply if $self->{_editor};
    return;
}

sub SetFocus ($self) {
    my $takefocus = eval { $self->cget ('-takefocus') };
    $self->focus if defined($takefocus) && $takefocus ne '' && $takefocus ne '0';
    return $self;
}

sub editSet ( $self, $x, $y ) {
    return unless ( $self->{_options}{-state} // 'normal' ) eq 'normal';
    my $allowed = $self->_call ( $self->{_options}{-editnotifycmd}, $x, $y );
    return if defined($allowed) && !$allowed;
    $self->_close_editor (0);
    my $cell   = $self->_cell ( $x, $y );
    my $text   = $cell ? ( $cell->{-text} // '' ) : '';
    my $canvas = $self->_cell_canvas ( $x, $y );
    my $class  = $self->{_options}{-editclass} // 'Entry';
    $class = "Tk86::$class" unless $class =~ /\ATk86::/;
    eval "require $class" or Carp::croak ("cannot load TixGrid editor $class: $@");
    my $entry = $class->new (
        $canvas,
        -bd     => 1,
        -relief => 'solid',
    );
    $entry->insert    ( 0, $text );
    $entry->selection ( 'from', 0 );
    $entry->selection ( 'to',   'end' );
    $entry->icursor   ('end');
    $entry->bind      ( '<Return>', sub { $self->editApply } );
    $entry->bind      ( '<Escape>', sub { $self->editCancel } );
    $entry->bind      ( '<Tab>',    sub { $self->editApply } );
    my $window = $canvas->createWindow (
        $self->_column_origin ($x), $self->_row_origin ($y),
        -anchor => 'nw',
        -window => $entry,
        -width  => $self->_column_width ($x),
        -height => $self->_row_height ($y),
    );
    $entry->focus;
    $self->{_editor} = {
        x      => $x,
        y      => $y,
        entry  => $entry,
        window => $window,
        canvas => $canvas,
    };
    $self->_call ( $self->{_options}{-editstartcmd}, $x, $y );
    return;
}

sub editApply ($self) {
    my $editor = $self->{_editor} or return;
    my ( $x, $y ) = ( $editor->{x}, $editor->{y} );
    my $text = $self->_close_editor (1);
    my $cell = $self->_cell ( $x, $y );
    if ($cell) {
        $cell->{-text} = $text;
    }
    else {
        $self->{_cells}{ _key ( $x, $y ) } = { x => $x, y => $y, -text => $text };
    }
    $self->_draw;
    $self->_call ( $self->{_options}{-editdonecmd}, $x, $y, $text );
    return ( $x, $y );
}

sub editCancel ($self) {
    $self->_close_editor (0);
    return;
}

sub _edit_next ( $self, $direction ) {
    my $editor = $self->{_editor} or return;
    my ( $x, $y ) = ( $editor->{x}, $editor->{y} );
    $self->editApply;
    my $max_x = $self->_axis_count ('column') - 1;
    my $max_y = $self->_axis_count ('row') - 1;
    $max_x = $x if $max_x < $x;
    $max_y = $y if $max_y < $y;
    my $next_x = $x + $direction;
    my $next_y = $y;

    if ( $next_x < 0 ) {
        $next_x = $max_x;
        $next_y--;
    }
    elsif ( $next_x > $max_x ) {
        $next_x = 0;
        $next_y++;
    }
    $next_y = 0      if $next_y < 0;
    $next_y = $max_y if $next_y > $max_y;
    $self->editSet ( $next_x, $next_y );
    return ( $next_x, $next_y );
}

sub edit ( $self, @args ) {
    my $operation = shift @args;
    if ( $operation eq 'apply' ) {
        return $self->editApply;
    }
    if ( $operation eq 'cancel' || $operation eq 'end' ) {
        return $self->editCancel;
    }
    if ( $operation eq 'cell' ) {
        return unless $self->{_editor};
        return ( $self->{_editor}{x}, $self->{_editor}{y} );
    }
    if ( $operation eq 'set' ) {
        return $self->editSet ( @args[ 0, 1 ] ) if @args >= 2;
    }
    return $self->editSet ( $operation, $args[0] ) if defined($operation) && @args;
    return;
}

sub _xdnd_handler ( $self, $canvas = undef ) {
    $canvas //= $self->{_grid_canvas};
    my $source = $canvas;
    return sub {
        my ( $text, $root_x, $root_y ) = @_;
        return unless defined($text) && length($text);
        return unless $source;
        my ( $mx, $my ) =
            $self->_translate_event ( $source, $root_x - $source->rootx, $root_y - $source->rooty );
        my ( $cx, $cy ) = $self->_cell_coordinates ( $mx, $my );
        $self->_call ( $self->{_options}{-xdndcommand}, $text, $cx, $cy );
        return;
    };
}

sub _sync_xdnd ($self) {
    my $canvas  = $self->{_grid_canvas} or return;
    my $left    = $self->{_left_margin_canvas};
    my $top     = $self->{_top_margin_canvas};
    my @targets = ($canvas);
    push @targets, $left if $left && $self->{_margin_left_active};
    push @targets, $top  if $top  && $self->{_margin_top_active};
    if ( defined( $self->{_options}{-xdndcommand} ) ) {
        $_->XDNDRegister ( $self->_xdnd_handler ($_) ) for @targets;
    }
    else {
        $_->XDNDUnregister for @targets;
    }
    $left->XDNDUnregister
        if $left && !$self->{_margin_left_active};
    $top->XDNDUnregister
        if $top && !$self->{_margin_top_active};
    return;
}

sub destroy ($self) {
    $self->_cancel_scan;
    delete @{$self}{qw(_tixgrid_pending _editor _indicator _indicator_old)};
    eval {
        my $data = $self->MainWindow->privateData ('Tix');
        delete @{$data}{qw(indicator oldEntry)};
    };
    if ( $self->{_grid_canvas} && $self->{_grid_canvas}->Exists ) {
        if ( $self->{_xdnd_active} ) {
            eval { $self->{_grid_canvas}->XDNDCancel };
            eval { $self->{_grid_canvas}->grabRelease };
        }
        $self->{_grid_canvas}->XDNDUnregister;
    }
    for my $canvas ( $self->{_left_margin_canvas}, $self->{_top_margin_canvas} ) {
        $canvas->XDNDUnregister
            if $canvas && eval { $canvas->Exists };
    }
    return $self->SUPER::destroy;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
            return Tk86::list_result ($row);
        }
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    if ( exists $args{-bd} && !exists $args{-borderwidth} ) {
        $args{-borderwidth} = delete $args{-bd};
    }
    else {
        delete $args{-bd};
    }
    if ( exists $args{-bg} && !exists $args{-background} ) {
        $args{-background} = delete $args{-bg};
    }
    else {
        delete $args{-bg};
    }
    if ( exists $args{-fg} && !exists $args{-foreground} ) {
        $args{-foreground} = delete $args{-fg};
    }
    else {
        delete $args{-fg};
    }
    if ( exists $args{-format} && !exists $args{-formatcmd} ) {
        $args{-formatcmd} = delete $args{-format};
    }
    else {
        delete $args{-format};
    }
    if ( exists $args{-cursor} && !defined( $args{-cursor} ) ) {
        $args{-cursor} = '';
    }
    my %grid;
    for my $name ( keys %args ) {
        if ( exists $self->{_options}{$name} ) {
            $grid{$name} = delete $args{$name};
        }
    }
    $self->{_options}{$_} = $grid{$_} for keys %grid;
    $self->_sync_xdnd if exists $grid{-xdndcommand};
    if ( exists $grid{-selectunit} ) {
        $self->{_selection} = {};
        $self->{_anchor}    = undef;
    }
    if ( exists $grid{-width} ) {
        $self->{_grid_canvas}->configure ( -width => $grid{-width} );
    }
    if ( exists $grid{-height} ) {
        $self->{_grid_canvas}->configure ( -height => $grid{-height} );
    }
    if ( exists $args{-background} ) {
        my $background = $args{-background};
        $self->{_grid_canvas}->configure        ( -background => $background );
        $self->{_left_margin_canvas}->configure ( -background => $background );
        $self->{_top_margin_canvas}->configure  ( -background => $background );
    }
    $self->SUPER::configure (%args) if %args;
    $self->_draw;
    return $self;
}

sub cget ( $self, $option ) {
    $option = '-foreground'  if $option eq '-fg';
    $option = '-borderwidth' if $option eq '-bd';
    $option = '-background'  if $option eq '-bg';
    $option = '-formatcmd'   if $option eq '-format';
    if ( $option eq '-cursor' ) {
        my $value = eval { $self->SUPER::cget ($option) };
        return undef if defined($value) && $value eq '';
        return $value;
    }
    if ( $option eq '-font' ) {
        my $value = $self->{_options}{-font};
        return undef unless defined($value) && length("$value");
        return ref($value) ? $value : Tk86::Font->new_named ( $self, "$value" );
    }
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return $self->SUPER::cget ($option);
}

sub _paint_canvas (
    $self,       $canvas,      $select_cols, $select_rows,
    $grid_width, $grid_height, $left_margin, $top_margin
    )
{
    $canvas->delete ('all');
    my $selectbackground = $self->{_options}{-selectbackground} // '#ececec';
    my $unit             = $self->{_options}{-selectunit}       // 'row';
    for my $key ( sort keys %{ $self->{_cells} } ) {
        my $cell = $self->{_cells}{$key};
        my $fill = $cell->{-background} // $cell->{-bg};
        next unless defined($fill) && length($fill);
        my $x1 = $self->_column_origin ( $cell->{x} );
        my $y1 = $self->_row_origin ( $cell->{y} );
        my $x2 = $x1 + $self->_column_width ( $cell->{x} );
        my $y2 = $y1 + $self->_row_height ( $cell->{y} );
        $canvas->createRectangle (
            $x1, $y1, $x2, $y2,
            -fill    => $fill,
            -outline => $fill,
            -tags    => 'cellbackground',
        );
    }
    $self->_draw_format_backgrounds ($canvas);
    $self->_draw_format_borders     ($canvas);
    $self->_draw_margins ( $canvas, $left_margin, $top_margin, $grid_width, $grid_height );

    for my $key ( keys %{ $self->{_selection} } ) {
        my ( $x1, $y1, $x2, $y2 );
        if ( $unit eq 'column' ) {
            $x1 = $self->_column_origin ($key);
            $y1 = 0;
            $x2 = $x1 + $self->_column_width ($key);
            $y2 = $grid_height;
        }
        elsif ( $unit eq 'row' ) {
            $x1 = 0;
            $y1 = $self->_row_origin ($key);
            $x2 = $grid_width;
            $y2 = $y1 + $self->_row_height ($key);
        }
        else {
            my ( $sx, $sy ) = split /,/, $key;
            $x1 = $self->_column_origin ($sx);
            $y1 = $self->_row_origin ($sy);
            $x2 = $x1 + $self->_column_width ($sx);
            $y2 = $y1 + $self->_row_height ($sy);
        }
        $canvas->createRectangle (
            $x1, $y1, $x2, $y2,
            -fill    => $selectbackground,
            -outline => $selectbackground,
            -tags    => 'selection',
        );
    }
    for my $key ( sort keys %{ $self->{_cells} } ) {
        my $cell = $self->{_cells}{$key};
        my $x    = $self->_column_origin ( $cell->{x} );
        my $y    = $self->_row_origin ( $cell->{y} );
        if ( defined( $cell->{-image} ) ) {
            my $anchor          = $cell->{-anchor} // 'nw';
            my $width           = $self->_column_width ( $cell->{x} );
            my $height          = $self->_row_height ( $cell->{y} );
            my $padx            = defined( $cell->{-padx} ) ? 0 + $cell->{-padx} : 2;
            my $pady            = defined( $cell->{-pady} ) ? 0 + $cell->{-pady} : 2;
            my %anchor_fraction = (
                n      => [ 0.5, 0 ],
                ne     => [ 1,   0 ],
                e      => [ 1,   0.5 ],
                se     => [ 1,   1 ],
                s      => [ 0.5, 1 ],
                sw     => [ 0,   1 ],
                w      => [ 0,   0.5 ],
                nw     => [ 0,   0 ],
                center => [ 0.5, 0.5 ],
            );
            my ( $fx, $fy ) =
                @{ $anchor_fraction{$anchor} // $anchor_fraction{nw} };
            my $tx = $x + $padx + $fx * ( $width - 2 * $padx );
            my $ty = $y + $pady + $fy * ( $height - 2 * $pady );
            $canvas->createImage (
                $tx, $ty,
                -image  => $cell->{-image},
                -anchor => $anchor
            );
        }
        else {
            my $text     = $cell->{-text} // '';
            my $selected = $self->_cell_selected ( $cell->{x}, $cell->{y} );
            my $fill =
                  $selected && defined( $self->{_options}{-selectforeground} )
                ? $self->{_options}{-selectforeground}
                : ( $cell->{-foreground} // $cell->{-fg} // $self->{_options}{-foreground} );
            my $anchor          = $cell->{-anchor} // 'nw';
            my $width           = $self->_column_width ( $cell->{x} );
            my $height          = $self->_row_height ( $cell->{y} );
            my $padx            = defined( $cell->{-padx} ) ? 0 + $cell->{-padx} : 4;
            my $pady            = defined( $cell->{-pady} ) ? 0 + $cell->{-pady} : 2;
            my %anchor_fraction = (
                n      => [ 0.5, 0 ],
                ne     => [ 1,   0 ],
                e      => [ 1,   0.5 ],
                se     => [ 1,   1 ],
                s      => [ 0.5, 1 ],
                sw     => [ 0,   1 ],
                w      => [ 0,   0.5 ],
                nw     => [ 0,   0 ],
                center => [ 0.5, 0.5 ],
            );
            my ( $fx, $fy ) =
                @{ $anchor_fraction{$anchor} // $anchor_fraction{nw} };
            my $tx      = $x + $padx + $fx * ( $width - 2 * $padx );
            my $ty      = $y + $pady + $fy * ( $height - 2 * $pady );
            my @options = ( -text => $text, -anchor => $anchor );
            push @options, ( -fill => $fill ) if defined($fill) && length($fill);
            my $font = $cell->{-font} // $self->{_options}{-font};
            $font = "$font" if ref($font);
            push @options, ( -font => $font ) if defined($font);
            push @options, ( -justify => $cell->{-justify} )
                if defined( $cell->{-justify} );
            push @options, ( -underline => $cell->{-underline} )
                if defined( $cell->{-underline} );
            push @options, ( -width => $cell->{-width} )
                if defined( $cell->{-width} );
            push @options, ( -wraplength => $cell->{-wraplength} )
                if defined( $cell->{-wraplength} );
            $canvas->createText ( $tx, $ty, @options );
        }
    }
    if ( $self->{_options}{-gridded} ) {
        my $color = $self->{_format}{grid}{-color} // $self->{_options}{-bordercolor} // '#d0d0d0';
        my @x_lines = (0);
        push @x_lines, $x_lines[-1] + $self->_column_width ($_)
            for 0 .. $select_cols - 1;
        my @y_lines = (0);
        push @y_lines, $y_lines[-1] + $self->_row_height ($_)
            for 0 .. $select_rows - 1;
        for my $x (@x_lines) {
            $canvas->createLine (
                $x, 0, $x, $grid_height,
                -fill => $color,
                -tags => 'grid'
            );
        }
        for my $y (@y_lines) {
            $canvas->createLine (
                0, $y, $grid_width, $y,
                -fill => $color,
                -tags => 'grid'
            );
        }
        $canvas->lower ('grid');
    }
    $canvas->lower ('formatbg');
    $canvas->lower ('selection') if keys %{ $self->{_selection} };
    $canvas->lower ('cellbackground');
    return;
}

sub _update_margin_canvases ( $self, $left_margin, $top_margin,
    $select_cols, $select_rows, $grid_width, $grid_height )
{
    my $left = $self->{_left_margin_canvas};
    my $top  = $self->{_top_margin_canvas};
    if ( $left_margin > 0 ) {
        my $width = $self->_column_origin ($left_margin);
        $left->place     ( -x => 0, -y => 0, -width => $width, -relheight => 1 );
        $left->configure ( -scrollregion => [ 0, 0, $grid_width, $grid_height ] );
        $self->_paint_canvas (
            $left,        $select_cols, $select_rows, $grid_width,
            $grid_height, $left_margin, $top_margin
        );
        $self->{_margin_left_active} = 1;
    }
    else {
        eval { $left->placeForget };
        $left->delete ('all');
        $self->{_margin_left_active} = 0;
    }
    if ( $top_margin > 0 ) {
        my $height = $self->_row_origin ($top_margin);
        $top->place     ( -x => 0, -y => 0, -relwidth => 1, -height => $height );
        $top->configure ( -scrollregion => [ 0, 0, $grid_width, $grid_height ] );
        $self->_paint_canvas (
            $top,         $select_cols, $select_rows, $grid_width,
            $grid_height, $left_margin, $top_margin
        );
        $top->lift;
        $self->{_margin_top_active} = 1;
    }
    else {
        eval { $top->placeForget };
        $top->delete ('all');
        $self->{_margin_top_active} = 0;
    }
    return;
}

sub _call_sizecmd ($self) {
    return if $self->{_in_sizecmd};
    my $callback = $self->{_options}{-sizecmd};
    return unless defined $callback;
    local $self->{_in_sizecmd} = 1;
    $self->_call ($callback);
    return;
}

sub _draw ($self) {
    my $canvas = $self->{_grid_canvas};
    $self->_close_editor (0);
    my $select_cols = $self->_axis_count ('column') || 1;
    my $select_rows = $self->_axis_count ('row')    || 1;
    my $grid_width  = $self->_grid_width            || $self->_column_width (0);
    my $grid_height = $self->_grid_height           || $self->_row_height (0);
    my ( $left_margin, $top_margin ) = $self->_margin_counts ( $select_cols, $select_rows );
    $self->{_formats} = [];

    if ( my $format_cmd = $self->{_options}{-formatcmd} ) {
        local $self->{_in_formatcmd} = 1;
        $self->_call ( $format_cmd, 'x_margin', $left_margin, 0, $select_cols - 1, $top_margin - 1 )
            if $top_margin > 0 && $select_cols > $left_margin;
        $self->_call ( $format_cmd, 'y_margin', 0, $top_margin, $left_margin - 1, $select_rows - 1 )
            if $left_margin > 0 && $select_rows > $top_margin;
        $self->_call ( $format_cmd, 's_margin', 0, 0, $left_margin - 1, $top_margin - 1 )
            if $left_margin > 0 && $top_margin > 0;
        $self->_call (
            $format_cmd, 'main', $left_margin, $top_margin,
            $select_cols - 1,
            $select_rows - 1
        ) if $select_cols > $left_margin && $select_rows > $top_margin;
    }
    $self->_paint_canvas (
        $canvas,      $select_cols, $select_rows, $grid_width,
        $grid_height, $left_margin, $top_margin
    );
    $canvas->configure ( -scrollregion => [ 0, 0, $grid_width, $grid_height ] );
    $self->_update_margin_canvases ( $left_margin, $top_margin,
        $select_cols, $select_rows, $grid_width, $grid_height );
    $self->_sync_xdnd;
    $self->_sync_margin_views;
    $self->_draw_drag_feedback;
    $self->_call_sizecmd;
    return;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -selectunit -selectmode -selectbackground -selectforeground -selectborderwidth -state -gridded -editclass
        -bordercolor -formatcmd -font -foreground -height -width -leftmargin -topmargin -browsecmd -command
        -dragcmd -dragcommand -dropcmd -dropcommand -itemtype -floatingcols -floatingrows -sizecmd
        -editnotifycmd -editstartcmd -editdonecmd -xdndcommand -xdndexport -xscrollcommand -yscrollcommand )
);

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
        return $self->$tk86_original_configure (@args);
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

use Tk86::Submethods (
    'anchor'    => [qw(get set)],
    'delete'    => [qw(column row)],
    'info'      => [qw(bbox exists anchor)],
    'move'      => [qw(column row)],
    'selection' => [qw(adjust clear includes set)],
    'size'      => [qw(column row)],
    'format'    => [qw(grid border)],
);

1;

__END__

=encoding utf8

=head1 NAME

Tk86::TixGrid - Tk86의 2차원 셀 그리드와 드래그·드롭

=head1 SYNOPSIS

    use v5.44;
    use Tk86;

    my $mw = Tk86::MainWindow->new;
    my $grid = $mw->TixGrid ( -selectunit => 'cell' );
    $grid->pack ( -expand => 1, -fill => 'both' );

    for my $y ( 0 .. 3 ) {
        for my $x ( 0 .. 4 ) {
            $grid->set ( $x, $y, -text => "($x,$y)" );
        }
    }

    $grid->configure (
        -dragcmd => sub { say "drag @_[1,2] -> @_[3,4]" },
        -dropcmd => sub { say "drop @_[1,2] -> @_[3,4]" },
    );

    MainLoop;

=head1 DESCRIPTION

C<Tk86::TixGrid>는 Tix 스타일의 2차원 셀 그리드다. 셀 값 설정·조회,
선택, 셀 편집, 스크롤과 드래그·드롭을 지원한다.

=head1 OPTIONS

표준 Frame 옵션 외에 다음 옵션을 지원한다.

=over 4

=item C<-selectunit>

C<cell>, C<column>, C<row> 중 하나. 기본값은 Tk 8.4와 같은 C<row>다.

=item C<-itemtype>

셀을 만들 때 C<-itemtype>을 생략하면 사용할 기본 아이템 타입. 기본값은 C<text>다.

=item C<-floatingcols>, C<-floatingrows>

실제 그리드 바깥에 스크롤로 노출할 빈 열·행의 수.

=item C<-sizecmd>

그리드 크기와 스크롤 영역을 다시 계산한 뒤 호출되는 콜백.

=item C<-selectmode>

C<single>, C<browse>, C<multiple>, C<extended>. 현재 단일 선택과
범위 선택 기본 동작을 제공한다.

=item C<-browsecmd>

셀을 한 번 클릭했을 때 C<($widget, $x, $y)>로 호출된다.

=item C<-command>

셀을 두 번 클릭했을 때 C<($widget, $x, $y)>로 호출된다.

=item C<-dragcmd>

드래그 중 대상 셀이 바뀔 때
C<($widget, $source_x, $source_y, $target_x, $target_y)>로 호출된다.
Tk86 확장 옵션이다.

=item C<-dropcmd>

드래그를 놓았을 때 대상 셀이 시작 셀과 다르면
C<($widget, $source_x, $source_y, $target_x, $target_y)>로 호출된다.
Tk86 확장 옵션이다.

=item C<-editnotifycmd>, C<-editstartcmd>, C<-editdonecmd>

셀 편집 시작·완료 알림 콜백.

=item C<-formatcmd>, C<-gridded>, C<-bordercolor>

C<-formatcmd>는 그리기 전에 영역별로 호출되며, 콜백 안에서
C<formatGrid>·C<formatBorder>로 영역 서식을 지정할 수 있다. 마진이
없으면 C<main>만, 마진이 있으면 C<x_margin>, C<y_margin>, C<s_margin>,
C<main> 순서로 C<($grid, $area, $x1, $y1, $x2, $y2)>를 받는다.
C<-format>은 Tk 8.4처럼 C<-formatcmd>의 약어로 조회·설정된다.
C<-gridded>와 C<-bordercolor>는 기본 격자선을 제어한다.

=item C<-xscrollcommand>, C<-yscrollcommand>

가로·세로 스크롤 위치가 바뀔 때 C<($grid, $first, $last)>로 호출되는
콜백. 기본값은 Tk 8.4와 같이 미설정 상태다.

=item C<-leftmargin>, C<-topmargin>

마진으로 사용할 왼쪽 열과 위쪽 행의 수를 지정한다. Tk 8.4 기본값은
C<1>이며 C<0>이면 마진을 사용하지 않는다. 마진 경계와 formatcmd의
C<x_margin>/C<y_margin>/C<s_margin>
영역을 제공하며, 메인 영역이 스크롤될 때 왼쪽·위쪽 마진은 각각
가로·세로로 고정된다.

=back

=head1 METHODS

=over 4

=item C<< $grid->set($x, $y, %options) >>

=item C<< $grid->get($x, $y, $option) >>

=item C<< $grid->entrycget($x, $y, $option) >>

=item C<< $grid->entryconfigure($x, $y, %options) >>

셀 값을 설정·조회한다.

=item C<< $grid->selection('set'|'clear'|'includes'|'get', ...) >>

선택 영역을 조작한다.

=item C<< $grid->dragsite('get'|'set'|'clear', $x, $y) >>

드래그 시작 셀을 조회·설정·해제한다. C<set>은 두 좌표가 필요하다.

=item C<< $grid->dropsite('get'|'set'|'clear', $x, $y) >>

드롭 대상 셀을 조회·설정·해제한다.

=item C<< $grid->editSet($x, $y) >>

=item C<< $grid->editApply >>

=item C<< $grid->editCancel >>

셀 편집기를 열고 적용·취소한다.

=item C<< $grid->formatGrid($x1, $y1, $x2, $y2, %options) >>

=item C<< $grid->sort('row'|'column', $start, $end, %options) >>

지정한 범위의 행 또는 열을 정렬한다. C<-key>는 반대 축의 인덱스이며
기본값은 마진을 제외한 첫 행/열이다. C<-type>은 C<ascii>·C<integer>·C<real>,
C<-order>는 C<increasing>·C<decreasing>, C<-command>는 두 키 문자열을 받아
비교 결과를 반환하는 콜백이다. 셀과 행/열 크기 설정이 함께 이동한다.

=item C<< $grid->formatBorder($x1, $y1, $x2, $y2, %options) >>

C<-formatcmd> 콜백 안에서 영역의 배경·테두리·선택 색상을 지정한다.
C<formatGrid>는 C<-background>, C<-selectbackground>, C<-bordercolor>,
C<-borderwidth>, C<-filled>, C<-anchor>, C<-xon>/C<-xoff>/C<-yon>/C<-yoff>를
지원하고, C<formatBorder>는 C<-background>, C<-borderwidth>, C<-filled>,
C<-relief>를 지원한다. C<-bg>와 C<-bd>는 각각 C<-background>와
C<-borderwidth>의 별칭이다.

=back

=head1 DRAG AND DROP EVENTS

마우스 왼쪽 버튼을 누르면 C<dragsite>가, 드래그 중에는 C<dropsite>가
갱신된다. 드래그 중에는 C<< <B1-Motion> >>, 놓을 때는
C<< <ButtonRelease-1> >> 이벤트가 사용된다. 드래그 중 대상 셀이 바뀌면
가상 이벤트 C<< <<TixGridDrag>> >>가, 드롭이 완료되면
C<< <<TixGridDrop>> >>가 캔버스에 생성된다.

    my $canvas = $grid->Subwidget ('canvas');
    $canvas->bind ( '<<TixGridDrop>>', sub {
        my @source = $grid->dragsite ('get');
        my @target = $grid->dropsite ('get');
        say "drop @source -> @target";
    } );

드래그 중에는 반투명 대신 점선 테두리로 시작 셀과 대상 셀 범위를
표시하며, 드롭이 끝나면 이 표시를 제거한다.

=head1 SEE ALSO

L<Tk86>, L<Tk86::Resources>

=head1 LICENSE

Perl과 동일한 조건으로 사용할 수 있다.

=cut
