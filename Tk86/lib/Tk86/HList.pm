package Tk86::HList;
use v5.44;
use Carp         ();
use List::Util   qw(max);
use Scalar::Util qw(blessed looks_like_number);
use parent 'Tk86::Frame';
use Tk86            ();
use Tk86::Canvas    ();
use Tk86::Ev        ();
use Tk86::Scrollbar ();

my %DEFAULT = (
    -separator         => '.',
    -indent            => 10,
    -indicator         => 0,
    -selectmode        => 'browse',
    -selectbackground  => '#ececec',
    -selectforeground  => 'Black',
    -header            => 0,
    -itemtype          => 'text',
    -width             => 20,
    -height            => 10,
    -columns           => 1,
    -browsecmd         => undef,
    -command           => undef,
    -dragcommand       => undef,
    -dragcmd           => undef,
    -deselect          => 1,
    -draws             => 1,
    -drawbranch        => 1,
    -dropcommand       => undef,
    -dropcmd           => undef,
    -gap               => 5,
    -padx              => 2,
    -pady              => 2,
    -selectborderwidth => 1,
    -sizecmd           => undef,
    -wideselection     => 1,
    -ignoreinvoke      => 0,
    -opencmd           => undef,
    -closecmd          => undef,
    -indicatorcmd      => undef,
    -xdndcommand       => undef,
    -xdndexport        => 0,
    -exportselection   => 0,
    -font              => undef,
    -foreground        => 'Black',
    -xscrollcommand    => undef,
    -yscrollcommand    => undef,
);

my %META = (
    '-separator'         => [ 'separator',         'Separator',       '.' ],
    '-indent'            => [ 'indent',            'Indent',          10 ],
    '-indicator'         => [ 'indicator',         'Indicator',       0 ],
    '-selectmode'        => [ 'selectMode',        'SelectMode',      'browse' ],
    '-selectbackground'  => [ 'selectBackground',  'Foreground',      '#ececec' ],
    '-selectforeground'  => [ 'selectForeground',  'Background',      'Black' ],
    '-header'            => [ 'header',            'Header',          0 ],
    '-itemtype'          => [ 'itemType',          'ItemType',        'text' ],
    '-width'             => [ 'width',             'Width',           20 ],
    '-height'            => [ 'height',            'Height',          10 ],
    '-columns'           => [ 'columns',           'Columns',         1 ],
    '-browsecmd'         => [ 'browseCmd',         'BrowseCmd',       '' ],
    '-command'           => [ 'command',           'Command',         '' ],
    '-dragcmd'           => [ 'dragCmd',           'DragCmd',         '' ],
    '-dropcmd'           => [ 'dropCmd',           'DropCmd',         '' ],
    '-drawbranch'        => [ 'drawBranch',        'DrawBranch',      'true' ],
    '-gap'               => [ 'gap',               'Gap',             5 ],
    '-padx'              => [ 'padX',              'Pad',             2 ],
    '-pady'              => [ 'padY',              'Pad',             2 ],
    '-selectborderwidth' => [ 'selectBorderWidth', 'BorderWidth',     1 ],
    '-sizecmd'           => [ 'sizeCmd',           'SizeCmd',         '' ],
    '-wideselection'     => [ 'wideSelection',     'WideSelection',   'true' ],
    '-indicatorcmd'      => [ 'indicatorCmd',      'IndicatorCmd',    '' ],
    '-exportselection'   => [ 'exportSelection',   'ExportSelection', 0 ],
    '-foreground'        => [ 'foreground',        'Foreground',      'Black' ],
    '-xscrollcommand'    => [ 'xScrollCommand',    'ScrollCommand',   '' ],
    '-yscrollcommand'    => [ 'yScrollCommand',    'ScrollCommand',   '' ],
    '-ignoreinvoke'      => [ 'ignoreInvoke',      'IgnoreInvoke',    0 ],
    '-opencmd'           => [ 'openCmd',           'OpenCmd',         undef ],
    '-closecmd'          => [ 'closeCmd',          'CloseCmd',        undef ],
);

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

sub _options_from_args ($args) {
    if ( exists $args->{-fg} ) {
        my $fg = delete $args->{-fg};
        $args->{-foreground} = $fg unless exists $args->{-foreground};
    }
    my %options = %DEFAULT;
    my %provided;
    for my $name ( keys %DEFAULT ) {
        if ( exists $args->{$name} ) {
            $options{$name} = $provided{$name} = delete $args->{$name};
        }
    }
    if ( $provided{-dragcmd} && !$provided{-dragcommand} ) {
        $options{-dragcommand} = $options{-dragcmd};
    }
    elsif ( $provided{-dragcommand} && !$provided{-dragcmd} ) {
        $options{-dragcmd} = $options{-dragcommand};
    }
    if ( $provided{-dropcmd} && !$provided{-dropcommand} ) {
        $options{-dropcommand} = $options{-dropcmd};
    }
    elsif ( $provided{-dropcommand} && !$provided{-dropcmd} ) {
        $options{-dropcmd} = $options{-dropcommand};
    }
    return \%options;
}

sub CreateArgs {
    my ( $package, $parent, $args ) = @_;
    my @result  = $package->SUPER::CreateArgs ( $parent, $args );
    my $columns = delete $args->{-columns};
    push @result, -columns => $columns if defined($columns);
    return @result;
}

sub new ( $class, $parent, %args ) {
    my $options = _options_from_args ( \%args );
    my $self    = $class->_create ( $parent, 'frame', 'hlist', %args );
    my $canvas  = Tk86::Canvas->new (
        $self,
        -width  => $options->{-width},
        -height => $options->{-height}
    );
    my $sbar = Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    $canvas->pack      ( -side => 'left',  -expand => 1, -fill => 'both' );
    $sbar->pack        ( -side => 'right', -fill   => 'y' );
    $canvas->configure ( -yscrollcommand => [ 'set',   $sbar ] );
    $sbar->configure   ( -command        => [ 'yview', $canvas ] );
    $self->Advertise   ( canvas => $canvas );
    $self->Advertise   ( sbar   => $sbar );
    $self->{_sbar}      = $sbar;
    $self->{_entries}   = [];
    $self->{_index}     = {};
    $self->{_selection} = [];
    $self->{_anchor}    = undef;
    $self->{_headers}   = {};
    $self->{_options}   = $options;
    $self->_apply_scroll_commands;
    $self->_propagate_color_options ( '-background', '-foreground' );
    $self->{_header}        = $options->{-header};
    $self->{_child_counter} = {};
    $canvas->bind (
        '<ButtonPress-1>',
        [
            sub {
                my ( $widget, $x, $y, $state ) = @_;
                return $self->Button1 ( $x, $y, $state );
            },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y'),
            Tk86::Ev->new ('s')
        ]
    );
    $canvas->bind (
        '<Shift-ButtonPress-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->ShiftButton1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Control-ButtonPress-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->CtrlButton1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind (
        '<Control-Double-ButtonPress-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->CtrlButton1 ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind ( '<Control-ButtonRelease-1>', sub { return $self->Control_ButtonRelease_1 } );
    $canvas->bind ( '<Double-ButtonRelease-1>',  sub { return } );
    $canvas->bind ( '<Control-B1-Motion>',       sub { return $self->Control_B1_Motion } );
    $canvas->bind (
        '<B1-Leave>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->AutoScan ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $canvas->bind ( '<B1-Enter>', sub { return $self->B1_Enter } );
    $canvas->bind (
        '<B1-Motion>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->Button1Motion ( $x, $y ) },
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
    $canvas->bind ( '<Double-Button-1>',
        [ sub { my ( $widget, $y ) = @_; return $self->Double1 ($y) }, Tk86::Ev->new ('y') ] );
    $canvas->bind ( '<Configure>',
        sub { $self->_call_callback ( $self->_option ('-sizecmd') ); return } );

    for my $binding (
        [ '<<Copy>>',      'clipboardCopy' ],
        [ '<<Cut>>',       'clipboardCut' ],
        [ '<<Paste>>',     'clipboardPaste' ],
        [ '<<SelectAll>>', 'selectAll' ],
        [ '<<Clear>>',     'deleteSelected' ],
        )
    {
        my ( $sequence, $method ) = @{$binding};
        $canvas->bind ( $sequence, sub { $self->$method } );
    }
    $canvas->bind ( '<Up>',           sub { $self->UpDown ('prev') } );
    $canvas->bind ( '<Down>',         sub { $self->UpDown ('next') } );
    $canvas->bind ( '<Shift-Up>',     sub { $self->ShiftUpDown ('prev') } );
    $canvas->bind ( '<Shift-Down>',   sub { $self->ShiftUpDown ('next') } );
    $canvas->bind ( '<Left>',         sub { $self->LeftRight ('left') } );
    $canvas->bind ( '<Right>',        sub { $self->LeftRight ('right') } );
    $canvas->bind ( '<Control-Home>', sub { $self->_move_active_to (0) } );
    $canvas->bind ( '<Control-End>',  sub { $self->_move_active_to ('end') } );
    $canvas->bind ( '<Home>',         sub { $self->KeyboardHome } );
    $canvas->bind ( '<End>',          sub { $self->KeyboardEnd } );
    $canvas->bind ( '<MouseWheel>',   '%W yview scroll [expr {-(%D / 40)}] units' );
    $canvas->bind ( '<space>',        sub { $self->KeyboardBrowse } );
    $canvas->bind ( '<Return>',       sub { $self->KeyboardActivate } );
    $self->_sync_xdnd;
    return $self;
}

sub _xdnd_handler ($self) {
    return sub {
        my ( $text, $root_x, $root_y ) = @_;
        return unless defined($text) && length($text);
        my $canvas = $self->Subwidget ('canvas') or return;
        my $x      = $root_x - $canvas->rootx;
        my $y      = $root_y - $canvas->rooty;
        my $entry  = $self->_row_at_y ( $canvas->canvasy ($y) );
        my $name   = $entry ? $entry->{name} : undef;
        $self->_call_callback ( $self->{_options}{-xdndcommand}, $text, $name );
        return;
    };
}

sub _sync_xdnd ($self) {
    my $canvas = $self->Subwidget ('canvas') or return;
    if ( defined( $self->{_options}{-xdndcommand} ) ) {
        $canvas->XDNDRegister ( $self->_xdnd_handler );
    }
    else {
        $canvas->XDNDUnregister;
    }
    return;
}

sub destroy ($self) {
    if ( $self->{_advertised}{canvas} && $self->{_advertised}{canvas}->Exists ) {
        if ( $self->{_xdnd_active} ) {
            eval { $self->{_advertised}{canvas}->XDNDCancel };
            eval { $self->{_advertised}{canvas}->grabRelease };
        }
        $self->{_advertised}{canvas}->XDNDUnregister;
    }
    return $self->SUPER::destroy;
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
}

sub _parent_name ( $self, $name ) {
    my $separator = $self->_option ('-separator');
    return '' unless defined($name) && length($separator) && index( $name, $separator ) >= 0;
    my $index = rindex( $name, $separator );
    return $separator if $index == 0 && $name ne $separator;
    return substr( $name, 0, $index );
}

sub _depth ( $self, $name ) {
    my $separator = $self->_option ('-separator');
    return 0 unless defined($name) && length($separator);
    return 0 if $name eq $separator;
    my $count = () = $name =~ /\Q$separator\E/g;
    return $count;
}

sub _entry_array_index ( $self, $name ) {
    for my $index ( 0 .. $#{ $self->{_entries} } ) {
        return $index if $self->{_entries}[$index]{name} eq $name;
    }
    return;
}

sub _subtree_bounds ( $self, $name ) {
    my $separator = $self->_option ('-separator');
    my $prefix    = $name eq $separator ? $separator : $name . $separator;
    my ( $min, $max );
    for my $index ( 0 .. $#{ $self->{_entries} } ) {
        my $entry_name = $self->{_entries}[$index]{name};
        next unless $entry_name eq $name || index( $entry_name, $prefix ) == 0;
        $min //= $index;
        $max = $index;
    }
    return ( $min, $max );
}

sub _child_path ( $self, $parent, $serial ) {
    my $separator = $self->_option ('-separator');
    return "$serial" unless length $parent;
    return $separator . $serial if $parent eq $separator;
    return $parent . $separator . $serial;
}

sub _call_callback ( $self, $callback, @args ) {
    return unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, @args );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @args );
    }
    return $callback->Call ( $self, @args ) if ref($callback) && $callback->can ('Call');
    if ( !ref($callback) && length($callback) && $self->can ($callback) ) {
        return $self->$callback (@args);
    }
    return;
}

sub _generate_drag_event ( $self, $event ) {
    my $canvas = $self->Subwidget ('canvas') or return;
    eval { $canvas->eventGenerate ( $event, -when => 'now' ) };
    return;
}

sub _visible_entries ($self) {
    return grep { !$_->{hidden} && !$self->_ancestor_hidden ( $_->{name} ) } @{ $self->{_entries} };
}

sub _row_at_y ( $self, $y ) {
    my $header  = $self->{_header} && %{ $self->{_headers} } ? 20 : 0;
    my $row     = int( ( $y - $header ) / 20 );
    my @visible = $self->_visible_entries;
    return $visible[$row] if $row >= 0 && $row < @visible;
    return;
}

sub _select_entry ( $self, $entry ) {
    return unless $entry;
    my $mode = $self->_option ('-selectmode');
    if ( $mode ne 'multiple' && $mode ne 'extended' ) {
        $self->{_selection} = [];
    }
    push @{ $self->{_selection} }, $entry
        unless grep { $_ == $entry } @{ $self->{_selection} };
    $self->{_anchor} = $entry;
    return;
}

sub _active_visible_index ($self) {
    my @visible = $self->_visible_entries;
    return unless @visible;
    my $active = $self->{_anchor} // $self->{_selection}[0];
    if ($active) {
        for my $index ( 0 .. $#visible ) {
            return $index if $visible[$index] == $active;
        }
    }
    return 0;
}

sub _move_active_to ( $self, $index ) {
    my @visible = $self->_visible_entries;
    return unless @visible;
    $index = $#visible if $index eq 'end';
    $index = 0         if $index < 0;
    $index = $#visible if $index > $#visible;
    my $entry = $visible[$index];
    $self->{_selection} = [$entry];
    $self->{_anchor}    = $entry;
    $self->_draw;
    $self->_call_callback ( $self->_option ('-browsecmd'), $entry->{name} );
    my $canvas = $self->Subwidget ('canvas');

    if ($canvas) {
        my $height = $canvas->Height || 1;
        my $top    = int( $canvas->canvasy (0) / 20 );
        my $bottom = $top + int( $height / 20 );
        if ( $index < $top || $index >= $bottom ) {
            my $total = @visible * 20;
            $canvas->yview ( 'moveto', ( $index * 20 ) / $total );
        }
    }
    return $self;
}

sub _entry_state ( $self, $name ) {
    my $state = eval { $self->entrycget ( $name, '-state' ) };
    return defined($state) ? $state : 'normal';
}

sub _range_names ( $self, $from, $to ) {
    return ($from) unless defined($from) && defined($to);
    my @names;
    my $current = $from;
    my %seen;
    while ( defined($current) && !$seen{$current}++ ) {
        push @names, $current;
        last if $current eq $to;
        $current = $self->_next_entry_name ($current);
    }
    return @names if @names && $names[-1] eq $to;
    @names   = ();
    $current = $from;
    %seen    = ();
    while ( defined($current) && !$seen{$current}++ ) {
        push @names, $current;
        last if $current eq $to;
        $current = $self->_prev_entry_name ($current);
    }
    return reverse @names if @names && $names[-1] eq $to;
    return ( $from, $to );
}

sub UpDown ( $self, $spec ) {
    delete $self->{shiftanchor};
    my $done   = 0;
    my $anchor = $self->info ('anchor');
    unless ( defined($anchor) && length($anchor) ) {
        my @children = $self->info ('children');
        $anchor = @children ? $children[0] : undef;
        return unless defined($anchor) && length($anchor);
        if ( $self->_entry_state ($anchor) ne 'disabled' ) {
            $done = 1;
        }
        else {
            $spec = 'next';
        }
    }
    my $ent = $anchor;
    while ( !$done ) {
        $ent = $self->info ( $spec, $ent );
        last unless defined($ent);
        next if $self->_entry_state ($ent) eq 'disabled';
        next if $self->info ( 'hidden', $ent );
        last;
    }
    unless ( defined($ent) ) {
        $self->yview ( 'scroll', $spec eq 'prev' ? -1 : 1, 'unit' );
        return;
    }
    $self->anchor ( 'set', $ent );
    $self->see    ($ent);
    if ( $self->_option ('-selectmode') ne 'single' ) {
        $self->selection      ('clear');
        $self->selection      ( 'set', $ent );
        $self->_call_callback ( $self->_option ('-browsecmd'), $ent );
    }
    return $ent;
}

sub ShiftUpDown ( $self, $spec ) {
    my $mode = $self->_option ('-selectmode');
    return $self->UpDown ($spec) if $mode eq 'single' || $mode eq 'browse';
    my $anchor = $self->info ('anchor');
    return $self->UpDown ($spec) unless defined($anchor) && length($anchor);
    $self->{shiftanchor} = $anchor unless $self->{shiftanchor};
    my $done = 0;
    my $ent  = $self->{shiftanchor};
    while ( !$done ) {
        $ent = $self->info ( $spec, $ent );
        last unless defined($ent);
        next if $self->_entry_state ($ent) eq 'disabled';
        next if $self->info ( 'hidden', $ent );
        last;
    }
    unless ( defined($ent) ) {
        $self->yview ( 'scroll', $spec eq 'prev' ? -1 : 1, 'unit' );
        return;
    }
    $self->selection ('clear');
    $self->selection ( 'set', $self->_range_names ( $anchor, $ent ) );
    $self->see       ($ent);
    $self->{shiftanchor} = $ent;
    $self->_call_callback ( $self->_option ('-browsecmd'), $ent );
    return $ent;
}

sub LeftRight ( $self, $spec ) {
    delete $self->{shiftanchor};
    my $anchor = $self->info ('anchor');
    unless ( defined($anchor) && length($anchor) ) {
        my @children = $self->info ('children');
        $anchor = @children ? $children[0] : '';
    }
    my $ent = $anchor;
    while (1) {
        my $current = $ent;
        my $candidate;
        if ( $spec eq 'left' ) {
            my $parent =
                defined($current) && length($current)
                ? $self->info ( 'parent', $current )
                : undef;
            $candidate =
                defined($parent) && length($parent)
                ? $parent
                : $self->info ( 'prev', $current );
            $candidate = $self->info ( 'prev', $current )
                if !( defined($candidate) && length($candidate) )
                || $self->_entry_state ($candidate) eq 'disabled';
        }
        else {
            my @children =
                defined($current) && length($current)
                ? $self->info ( 'children', $current )
                : ();
            $candidate = @children ? $children[0] : $self->info ( 'next', $current );
            $candidate = $self->info ( 'next', $current )
                if !( defined($candidate) && length($candidate) )
                || $self->_entry_state ($candidate) eq 'disabled';
        }
        $ent = $candidate;
        last unless defined($ent) && length($ent);
        last if $self->_entry_state ($ent) ne 'disabled';
    }
    unless ( defined($ent) && length($ent) ) {
        $self->xview ( 'scroll', $spec eq 'left' ? -1 : 1, 'unit' );
        return;
    }
    $self->anchor ( 'set', $ent );
    $self->see    ($ent);
    if ( $self->_option ('-selectmode') ne 'single' ) {
        $self->selection      ('clear');
        $self->selection      ( 'set', $ent );
        $self->_call_callback ( $self->_option ('-browsecmd'), $ent );
    }
    return $ent;
}

sub _move_active ( $self, $delta ) {
    my $index = $self->_active_visible_index;
    return unless defined($index);
    return $self->_move_active_to ( $index + $delta );
}

sub _toggle_active ($self) {
    my @visible = $self->_visible_entries;
    return unless @visible;
    my $index = $self->_active_visible_index // 0;
    my $entry = $visible[$index];
    my $mode  = $self->_option ('-selectmode');
    if ( $mode eq 'multiple' || $mode eq 'extended' ) {
        my @selected = grep { $_ != $entry } @{ $self->{_selection} };
        push @selected, $entry
            unless grep { $_ == $entry } @{ $self->{_selection} };
        $self->{_selection} = \@selected;
    }
    else {
        $self->{_selection} = [$entry];
    }
    $self->{_anchor} = $entry;
    $self->_draw;
    $self->_call_callback ( $self->_option ('-browsecmd'), $entry->{name} );
    return $self;
}

sub _invoke_active ($self) {
    my $index = $self->_active_visible_index;
    return unless defined($index);
    my @visible = $self->_visible_entries;
    my $entry   = $visible[$index];
    $self->{_selection} = [$entry];
    $self->{_anchor}    = $entry;
    $self->_draw;
    $self->_call_callback ( $self->_option ('-browsecmd'), $entry->{name} );
    $self->_call_callback ( $self->_option ('-command'),   $entry->{name} );
    return $self;
}

sub _button1 ( $self, $x, $y = undef, $state = 0 ) {
    if ( !defined($y) ) {
        $y = $x;
        $x = 0;
    }
    my $header = $self->{_header} && keys %{ $self->{_headers} } ? 20 : 0;
    if ( $header && $y >= 0 && $y < $header ) {
        my $column = $self->_header_divider_at ($x);
        if ( defined($column) ) {
            $self->{_resize} = {
                column => $column,
                start  => $x,
                width  => $self->{_headers}{$column}{-width} // 100,
            };
        }
        return;
    }
    delete $self->{tixindicator};
    my @item = $self->_item_info ( $x, $y );
    if ( @item && $item[1] eq 'indicator' ) {
        my $entry = $self->_entry ( $item[0] );
        if ($entry) {
            $self->{tixindicator} = $entry;
            $self->_call_callback ( $self->_option ('-indicatorcmd'), $item[0], '<Arm>' );
        }
        return;
    }
    my $entry = $self->_row_at_y ($y) or return;
    $self->{_drag_entry}    = $entry;
    $self->{_drag_happened} = 0;
    $self->{_xdnd_active}   = 0;
    $self->{_xdnd_tried}    = 0;
    if ( $state & 4 ) {
        $self->_control_click ($entry);
    }
    elsif ( $state & 1 ) {
        $self->_shift_click ($entry);
    }
    else {
        $self->_select_entry ($entry);
    }
    $self->_draw;
    $self->_call_callback ( $self->_option ('-browsecmd'), $entry->{name} );
    return;
}

sub _control_click ( $self, $entry ) {
    my $mode = $self->_option ('-selectmode');
    if ( $mode ne 'multiple' && $mode ne 'extended' ) {
        return $self->_select_entry ($entry);
    }
    my @selected = grep { $_ != $entry } @{ $self->{_selection} };
    push @selected, $entry unless grep { $_ == $entry } @{ $self->{_selection} };
    $self->{_selection} = \@selected;
    $self->{_anchor}    = $entry unless defined $self->{_anchor};
    return;
}

sub _shift_click ( $self, $entry ) {
    my $mode = $self->_option ('-selectmode');
    if ( $mode ne 'multiple' && $mode ne 'extended' ) {
        return $self->_select_entry ($entry);
    }
    my @visible = $self->_visible_entries;
    my $anchor  = $self->{_anchor};
    unless ( defined $anchor ) {
        $self->{_anchor}    = $entry;
        $self->{_selection} = [$entry];
        return;
    }
    my $first       = 0;
    my $last        = $#visible;
    my $have_anchor = 0;
    my $have_entry  = 0;
    for my $index ( 0 .. $#visible ) {
        if ( $anchor && $visible[$index] == $anchor ) {
            $first       = $index;
            $have_anchor = 1;
        }
        if ( $visible[$index] == $entry ) {
            $last       = $index;
            $have_entry = 1;
        }
        last if $have_anchor && $have_entry;
    }
    ( $first, $last ) = ( $last, $first ) if $last < $first;
    $self->{_selection} = [ @visible[ $first .. $last ] ];
    return;
}

sub _header_divider_at ( $self, $x ) {
    my $offsets = $self->{_column_offsets} or return;
    for my $column ( 0 .. $#$offsets - 1 ) {
        my $edge = $offsets->[ $column + 1 ];
        return $column if abs( $x - $edge ) <= 3;
    }
    return;
}

sub _motion1 ( $self, $x, $y = undef ) {
    $x = 0  unless defined($x);
    $y = $x unless defined($y);
    if ( my $indicator = $self->{tixindicator} ) {
        my @item = $self->_item_info ( $x, $y );
        my $event =
            ( @item && $item[0] eq $indicator->{name} && $item[1] eq 'indicator' )
            ? '<Arm>'
            : '<Disarm>';
        $self->_call_callback ( $self->_option ('-indicatorcmd'), $indicator->{name}, $event );
        return;
    }
    if ( my $resize = $self->{_resize} ) {
        my $width = $resize->{width} + $x - $resize->{start};
        $width = 20 if $width < 20;
        $self->{_headers}{ $resize->{column} }{-width} = $width;
        $self->_draw;
        return;
    }
    my $source = $self->{_drag_entry} or return;
    $self->_xdnd_motion ( $x, $y, $source );
    my $target = $self->_row_at_y ($y) or return;
    $self->{_dragsite}      = $source;
    $self->{_drag_happened} = 1;
    my $old = $self->{_dropsite};
    return if $old && $old == $target;
    $self->{_dropsite} = $target;
    $self->_draw;
    $self->_call_callback ( $self->_option ('-dragcommand'), $source->{name}, $target->{name}, );
    $self->_generate_drag_event ('<<HListDrag>>');
    return;
}

sub _xdnd_motion ( $self, $x, $y, $source ) {
    return unless $self->{_options}{-xdndexport};
    my $canvas = $self->Subwidget ('canvas') or return;
    my ( $root_x, $root_y ) = ( $canvas->rootx + $x, $canvas->rooty + $y );
    if ( !$self->{_xdnd_tried} ) {
        $self->{_xdnd_tried} = 1;
        my $text = $source->{text};
        if ( defined($text) && length($text) ) {
            eval { $canvas->grab };
            $self->{_xdnd_active} = $canvas->XDNDBegin ( $text, $root_x, $root_y ) ? 1 : 0;
            eval { $canvas->grabRelease } unless $self->{_xdnd_active};
        }
    }
    elsif ( $self->{_xdnd_active} ) {
        $canvas->XDNDMotion ( $root_x, $root_y );
    }
    return;
}

sub _release1 ( $self, $x = undef, $y = undef ) {
    if ( my $indicator = delete $self->{tixindicator} ) {
        my @item = $self->_item_info ( defined($x) ? $x : -1, defined($y) ? $y : -1 );
        my $event =
            ( @item && $item[0] eq $indicator->{name} && $item[1] eq 'indicator' )
            ? '<Activate>'
            : '<Disarm>';
        $self->_call_callback ( $self->_option ('-indicatorcmd'), $indicator->{name}, $event );
        return;
    }
    if ( $self->{_resize} ) {
        delete $self->{_resize};
        return;
    }
    if ( $self->{_xdnd_active} ) {
        my $canvas = $self->Subwidget ('canvas');
        if ( defined($x) && defined($y) ) {
            $canvas->XDNDMotion ( $canvas->rootx + $x, $canvas->rooty + $y );
        }
        $canvas->XDNDDrop;
        eval { $canvas->grabRelease };
        delete @{$self}{qw(_xdnd_active _xdnd_tried _drag_entry _drag_happened)};
        return;
    }
    if ( $self->{_xdnd_tried} ) {
        eval { $self->Subwidget ('canvas')->grabRelease };
        delete @{$self}{qw(_xdnd_active _xdnd_tried)};
    }
    my $source   = delete $self->{_drag_entry} or return;
    my $happened = delete $self->{_drag_happened};
    return unless $happened;
    if ( defined($y) ) {
        my $target = $self->_row_at_y ($y);
        $self->{_dropsite} = $target if $target;
    }
    $self->_draw;
    my $target = $self->{_dropsite} or return;
    return if $target == $source;
    $self->_call_callback ( $self->_option ('-dropcommand'), $source->{name}, $target->{name}, );
    $self->_generate_drag_event ('<<HListDrop>>');
    return;
}

sub _double1 ( $self, $y ) {
    my $entry = $self->_row_at_y ($y) or return;
    $self->_call_callback ( $self->_option ('-command'), $entry->{name} );
    return;
}

sub _event_coords ( $self, $x = undef, $y = undef ) {
    return ( $x, $y ) if defined($x) && defined($y);
    my $event = $self->XEvent;
    if ($event) {
        my $type    = eval { $event->Info ('T') };
        my %pointer = map { $_ => 1 } 4, 5, 6, 7, 8, 35;
        if ( !defined($type) || $pointer{$type} ) {
            $x = eval { $event->x } if !defined($x);
            $y = eval { $event->y } if !defined($y);
        }
    }
    return ( $x, $y );
}

sub Button1 ( $self, $x = undef, $y = undef, $state = 0 ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    my $canvas = $self->Subwidget ('canvas');
    if ($canvas) {
        my $takefocus = eval { $self->cget ('-takefocus') };
        $canvas->CanvasFocus if defined($takefocus) && $takefocus ne '' && $takefocus ne '0';
    }
    $self->_button1 ( $x // 0, $y, $state ) if defined($y);
    return $self;
}

sub ShiftButton1 ( $self, $x = undef, $y = undef ) {
    return $self->Button1 ( $x, $y, 1 );
}

sub CtrlButton1 ( $self, $x = undef, $y = undef ) {
    return $self->Button1 ( $x, $y, 4 );
}

sub Button1Motion ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    $self->_motion1 ( $x // 0, $y ) if defined($y);
    return $self;
}

sub ButtonRelease1 ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    $self->_release1 ( $x, $y );
    return $self;
}

sub ButtonRelease_1 ( $self, $x = undef, $y = undef ) {
    $self->CancelRepeat if ( $self->_option ('-selectmode') // '' ) ne 'dragdrop';
    return $self->ButtonRelease1 ( $x, $y );
}

sub Control_ButtonRelease_1 ($self) {
    return $self;
}

sub Control_B1_Motion ($self) {
    return $self;
}

sub B1_Enter ($self) {
    $self->CancelRepeat;
    return $self;
}

sub Double1 ( $self, $x = undef, $y = undef ) {
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    $self->_double1 ($y) if defined($y);
    return $self;
}

sub AutoScan ( $self, $x = undef, $y = undef ) {
    return $self if ( $self->_option ('-selectmode') // '' ) eq 'dragdrop';
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    my $canvas = $self->Subwidget ('canvas') or return $self;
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
    unless ($scrolled) {
        $self->CancelRepeat;
        return $self;
    }
    $self->{_autoscan}->cancel if $self->{_autoscan};
    $self->{_autoscan} =
        $self->repeat ( 50, sub { $self->AutoScan ( $x, $y ) if $self->Exists } );
    $self->Button1Motion ( $x, $y );
    return $self;
}

sub KeyboardActivate ($self) {
    my $anchor = $self->info ('anchor');
    return $self unless defined($anchor) && length($anchor);
    if ( defined( $self->_option ('-selectmode') ) ) {
        $self->selection ('clear');
        $self->selection ( 'set', $anchor );
        $self->_draw;
    }
    $self->_call_callback ( $self->_option ('-command'), $anchor );
    return $self;
}

sub KeyboardBrowse ($self) {
    my $anchor = $self->info ('anchor');
    return $self unless defined($anchor) && length($anchor);
    if ( $self->indicatorExists ($anchor) ) {
        $self->_call_callback ( $self->_option ('-indicatorcmd'), $anchor, '<Activate>' );
    }
    if ( defined( $self->_option ('-selectmode') ) ) {
        $self->selection ('clear');
        $self->selection ( 'set', $anchor );
        $self->_draw;
    }
    $self->_call_callback ( $self->_option ('-browsecmd'), $anchor );
    return $self;
}

sub _entry ( $self, $name ) {
    return unless defined $name;
    return $self->{_index}{$name};
}

sub suspendDraw ($self) {
    $self->{_suspend_draw} = ( $self->{_suspend_draw} // 0 ) + 1;
    return $self;
}

sub resumeDraw ($self) {
    return $self unless $self->{_suspend_draw};
    $self->{_suspend_draw}--;
    $self->{_suspend_draw} = 0 if $self->{_suspend_draw} < 0;
    $self->_draw unless $self->{_suspend_draw};
    return $self;
}

sub drawCount ($self) {
    return $self->{_draw_count} // 0;
}

sub AddMany ( $self, @specs ) {
    Carp::croak ('HList AddMany requires entry specifications') unless @specs;
    $self->suspendDraw;
    my @names;
    my $ok = eval {
        for my $spec (@specs) {
            Carp::croak ('HList AddMany entry must be an array reference')
                unless ref($spec) eq 'ARRAY' && @{$spec};
            my ( $name, %args ) = @{$spec};
            push @names, $self->add ( $name, %args );
        }
        1;
    };
    my $error = $@;
    $self->resumeDraw;
    Carp::croak ($error) unless $ok;
    return wantarray ? @names : \@names;
}

sub add_many ( $self, @args ) {
    return $self->AddMany (@args);
}

sub add ( $self, $name, %args ) {
    Carp::croak ('HList entry name is required') unless defined($name) && length($name);
    Carp::croak (qq{element "$name" already exists}) if exists $self->{_index}{$name};

    my $parent = $self->_parent_name ($name);
    if ( length($parent) && !exists $self->{_index}{$parent} ) {
        Carp::croak (qq{parent element "$parent" does not exist});
    }

    my $has_before = exists $args{-before};
    my $before     = delete $args{-before};
    my $has_after  = exists $args{-after};
    my $after      = delete $args{-after};
    my $has_at     = exists $args{-at};
    my $at         = delete $args{-at};

    if ($has_before) {
        Carp::croak (qq{Entry "$before" not found})
            unless defined($before) && exists $self->{_index}{$before};
        if ( $self->_parent_name ($before) ne $parent ) {
            Carp::croak (qq{cannot add entry before "$before"});
        }
    }
    if ($has_after) {
        Carp::croak (qq{Entry "$after" not found})
            unless defined($after) && exists $self->{_index}{$after};
        if ( $self->_parent_name ($after) ne $parent ) {
            Carp::croak (qq{cannot add entry after "$after"});
        }
    }
    if ( $has_at && ( !defined($at) || ref($at) || !looks_like_number ($at) ) ) {
        my $shown = defined($at) ? $at : '';
        Carp::croak (qq{'$shown' isn't numeric});
    }

    my @siblings = $self->_children_names ($parent);
    my $index;
    if ($has_before) {
        $index = $self->_entry_array_index ($before);
    }
    elsif ($has_after) {
        my ( undef, $max ) = $self->_subtree_bounds ($after);
        $index = defined($max) ? $max + 1 : undef;
    }
    elsif ( $has_at && $at == int($at) && $at >= 0 && $at < @siblings ) {
        $index = $self->_entry_array_index ( $siblings[$at] );
    }
    elsif (@siblings) {
        my ( undef, $max ) = $self->_subtree_bounds ( $siblings[-1] );
        $index = defined($max) ? $max + 1 : undef;
    }
    elsif ( length $parent ) {
        my ( undef, $max ) = $self->_subtree_bounds ($parent);
        $index = defined($max) ? $max + 1 : scalar @{ $self->{_entries} };
    }
    else {
        $index = scalar @{ $self->{_entries} };
    }

    my $text  = delete $args{-text} // ( split /\./, $name )[-1];
    my $entry = {
        name   => $name,
        text   => $text,
        hidden => 0,
        args   => {%args},
        items  => { 0 => { -text => $text, %args } },
    };
    $index = scalar @{ $self->{_entries} } unless defined($index);
    $index = 0                             if $index < 0;
    $index = scalar @{ $self->{_entries} } if $index > scalar @{ $self->{_entries} };
    splice @{ $self->{_entries} }, $index, 0, $entry;
    $self->{_index}{$name}           = $entry;
    $self->{_child_counter}{$parent} = ( $self->{_child_counter}{$parent} // 0 ) + 1;
    $self->_draw;
    return $name;
}

sub addchild ( $self, $parent = '', @args ) {
    $parent = '' unless defined $parent;
    if ( length($parent) && !exists $self->{_index}{$parent} ) {
        Carp::croak (qq{parent element "$parent" does not exist});
    }
    my $serial = $self->{_child_counter}{$parent} // 0;
    my $name   = $self->_child_path ( $parent, $serial );
    return $self->add ( $name, -text => '', @args );
}

sub delete ( $self, $operation, @args ) {
    if ( $operation eq 'all' ) {
        $self->{_entries}       = [];
        $self->{_index}         = {};
        $self->{_selection}     = [];
        $self->{_child_counter} = {};
        $self->_draw;
        return;
    }
    my $mode =
          $operation =~ /\A(?:entry|offsprings|siblings)\z/
        ? $operation
        : 'entry';
    my $target = $mode eq 'entry' && $operation ne 'entry' ? $operation : $args[0];
    my $entry  = $self->_entry ($target) or return;
    my $sep    = $self->_option ('-separator');
    my $prefix = $entry->{name} . $sep;
    my %remove;
    if ( $mode eq 'offsprings' ) {
        %remove = map { $_ => 1 } grep { index( $_, $prefix ) == 0 } keys %{ $self->{_index} };
    }
    elsif ( $mode eq 'siblings' ) {
        my $parent = $self->_parent_name ( $entry->{name} );
        my @siblings =
            grep { $_->{name} ne $entry->{name} && $self->_parent_name ( $_->{name} ) eq $parent }
            @{ $self->{_entries} };
        my %sibling_names = map { $_->{name} => 1 } @siblings;
        my @prefixes      = map { $_->{name} . $sep } @siblings;
        for my $candidate ( @{ $self->{_entries} } ) {
            next                              if $candidate->{name} eq $entry->{name};
            $remove{ $candidate->{name} } = 1 if $sibling_names{ $candidate->{name} };
            for my $sibling_prefix (@prefixes) {
                if ( index( $candidate->{name}, $sibling_prefix ) == 0 ) {
                    $remove{ $candidate->{name} } = 1;
                    last;
                }
            }
        }
    }
    else {
        %remove = map { $_ => 1 } $entry->{name},
            grep { index( $_, $prefix ) == 0 } keys %{ $self->{_index} };
    }
    $self->{_entries} = [ grep { !$remove{ $_->{name} } } @{ $self->{_entries} } ];
    delete $self->{_index}{$_} for keys %remove;
    $self->{_selection} = [ grep { !$remove{ $_->{name} } } @{ $self->{_selection} } ];
    $self->_draw;
    return;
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

sub _ditem_defaults ( $self, $type = undef ) {
    my ( %defaults, @order );
    for my $spec ( $self->_ditem_specs ($type) ) {
        push @order, $spec->[0];
        $defaults{ $spec->[0] } = $spec->[3];
    }
    return ( \%defaults, \@order );
}

sub _entry_item_type ( $self, $entry, $item = undef ) {
    if ( ref($item) eq 'HASH' && defined $item->{-itemtype} ) {
        return $item->{-itemtype};
    }
    if ( $entry && defined $entry->{args}{-itemtype} ) {
        return $entry->{args}{-itemtype};
    }
    return $self->_option ('-itemtype') // 'text';
}

sub _entry_defaults ( $self, $entry ) {
    my ( $defaults, $order ) = $self->_ditem_defaults ( $self->_entry_item_type ($entry) );
    $defaults->{-text}  = '';
    $defaults->{-state} = 'normal';
    $defaults->{-data}  = undef;
    return ( $defaults, $order );
}

sub _entry_value ( $self, $entry, $option ) {
    my ( $defaults, $order ) = $self->_entry_defaults ($entry);
    return $entry->{text} if $option eq '-text';
    return $entry->{items}{0}{$option}
        if $entry->{items}{0} && exists $entry->{items}{0}{$option};
    return $entry->{data}          if $option eq '-data' && exists $entry->{data};
    return $entry->{args}{$option} if exists $entry->{args}{$option};
    return $defaults->{$option}    if exists $defaults->{$option};
    Carp::croak (qq{unknown option "$option"});
}

sub _entry_option_names ( $self, $entry ) {
    my ( $defaults, $order ) = $self->_entry_defaults ($entry);
    my @names = @{$order};
    my %seen  = map { $_ => 1 } @names;
    for my $source ( $entry->{args}, $entry->{items}{0} || {} ) {
        for my $name ( sort keys %{$source} ) {
            next if $seen{$name}++;
            push @names, $name;
        }
    }
    return @names;
}

sub _entry_option_row ( $self, $entry, $option, $default_mode = 0 ) {
    my ( $defaults, $order ) = $self->_entry_defaults ($entry);
    my $clean   = $option =~ s/\A-//r;
    my $default = $default_mode && exists $defaults->{$option} ? $defaults->{$option} : '';
    my $value   = $self->_entry_value ( $entry, $option );
    return [ $option, $clean, ucfirst($clean), $default, $value ];
}

sub entrycget ( $self, $name, $option ) {
    my $entry = $self->_entry ($name) or return;
    return $self->_entry_value ( $entry, $option );
}

sub entryconfigure ( $self, $name, @args ) {
    my $entry = $self->_entry ($name) or return;
    if ( !@args ) {
        my @rows =
            map { $self->_entry_option_row ( $entry, $_, 1 ) } $self->_entry_option_names ($entry);
        return Tk86::list_result ( \@rows );
    }
    return Tk86::list_result ( $self->_entry_option_row ( $entry, $args[0], 0 ) ) if @args == 1;
    Carp::croak ('HList entryconfigure requires option pairs') if @args % 2;
    my %args = @args;
    $self->_validate_style ( $args{-style} ) if exists $args{-style};
    if ( exists $args{-text} ) {
        $entry->{text} = delete $args{-text};
        $entry->{items}{0}{-text} = $entry->{text};
    }
    if ( exists $args{-data} ) {
        $entry->{data} = delete $args{-data};
    }
    @{ $entry->{args} }{ keys %args } = values %args;
    @{ $entry->{items}{0} }{ keys %args } = values %args;
    $self->_draw;
    return;
}

sub _item_option_names ( $self, $entry, $item ) {
    my ( $defaults, $order ) = $self->_ditem_defaults ( $self->_entry_item_type ( $entry, $item ) );
    my @names = @{$order};
    my %seen  = map { $_ => 1 } @names;
    for my $name ( sort keys %{$item} ) {
        next if $seen{$name}++;
        push @names, $name;
    }
    return @names;
}

sub _item_value ( $self, $entry, $item, $option ) {
    my ( $defaults, $order ) = $self->_ditem_defaults ( $self->_entry_item_type ( $entry, $item ) );
    return $item->{$option}     if exists $item->{$option};
    return $defaults->{$option} if exists $defaults->{$option};
    Carp::croak (qq{unknown option "$option"});
}

sub _item_option_row ( $self, $entry, $item, $option, $default_mode = 0 ) {
    my ( $defaults, $order ) = $self->_ditem_defaults ( $self->_entry_item_type ( $entry, $item ) );
    my $clean   = $option =~ s/\A-//r;
    my $default = $default_mode && exists $defaults->{$option} ? $defaults->{$option} : '';
    my $value   = $self->_item_value ( $entry, $item, $option );
    return [ $option, $clean, ucfirst($clean), $default, $value ];
}

sub _require_column ( $self, $column ) {
    my $columns = $self->_option ('-columns') // 1;
    $columns = scalar @{$columns} if ref($columns) eq 'ARRAY';
    Carp::croak (qq{Column "$column" does not exist})
        if !defined($column)
        || ref($column)
        || $column !~ /\A-?\d+\z/
        || $column < 0
        || $column >= $columns;
    return $column;
}

sub itemCreate ( $self, $name, $column = 0, %args ) {
    my $entry = $self->_entry ($name) or return;
    $column                  = $self->_require_column ($column);
    $entry->{items}{$column} = {%args};
    $entry->{text}           = $entry->{items}{$column}{-text}
        if $column == 0 && exists $entry->{items}{$column}{-text};
    $self->_draw;
    return;
}

sub itemDelete ( $self, $name, $column = 0 ) {
    my $entry = $self->_entry ($name) or return;
    $self->_require_column ($column);
    Carp::croak ('Cannot delete item at column 0') if $column == 0;
    Carp::croak (qq{entry "$name" does not have an item at column $column})
        unless $entry->{items}{$column};
    delete $entry->{items}{$column};
    $self->_draw;
    return;
}

sub itemExists ( $self, $name, $column = 0 ) {
    my $entry = $self->_entry ($name) or return 0;
    $self->_require_column ($column);
    return $entry->{items}{$column} ? 1 : 0;
}

sub itemCget ( $self, $name, $column, $option ) {
    my $entry = $self->_entry ($name) or return;
    $self->_require_column ($column);
    my $item = $entry->{items}{$column}
        or Carp::croak (qq{entry "$name" does not have an item at column $column});
    return $self->_item_value ( $entry, $item, $option );
}

sub itemConfigure ( $self, $name, $column, @args ) {
    my $entry = $self->_entry ($name) or return;
    $self->_require_column ($column);
    my $item = $entry->{items}{$column}
        or Carp::croak (qq{entry "$name" does not have an item at column $column});
    if ( !@args ) {
        my @rows = map { $self->_item_option_row ( $entry, $item, $_, 1 ) }
            $self->_item_option_names ( $entry, $item );
        return Tk86::list_result ( \@rows );
    }
    return Tk86::list_result ( $self->_item_option_row ( $entry, $item, $args[0], 0 ) )
        if @args == 1;
    Carp::croak ('HList itemConfigure requires option pairs') if @args % 2;
    my %args = @args;
    $self->_validate_style ( $args{-style} ) if exists $args{-style};
    @{ $entry->{items}{$column} }{ keys %args } = values %args;
    if ( $column == 0 && exists $args{-text} ) {
        $entry->{text} = $args{-text};
    }
    $self->_draw;
    return;
}

sub itemNames ( $self, $name ) {
    my $entry = $self->_entry ($name) or return;
    return sort { $a <=> $b } keys %{ $entry->{items} };
}

sub _style_options ( $self, $style ) {
    return {} unless blessed ($style) && $style->isa ('Tk86::ItemStyle');
    return $style->{options} // {};
}

sub _validate_style ( $self, $style ) {
    return unless defined($style);
    return if ref($style)  && eval { $style->isa ('Tk86::ItemStyle') };
    return if !ref($style) && $style =~ /\A(?:text|window|image)\z/;
    Carp::croak (qq{Display style "$style" not found});
}

sub selectAll ($self) {
    $self->{_selection} = [ $self->_visible_entries ];
    $self->{_anchor}    = $self->{_selection}[0] if @{ $self->{_selection} };
    $self->_draw;
    return $self;
}

sub unselectAll ($self) {
    return $self->selection ('clear');
}

sub get ( $self, $name ) {
    return $self->entrycget ( $name, '-text' );
}

sub getSelected ($self) {
    my @items = map { $self->entrycget ( $_->{name}, '-text' ) } @{ $self->{_selection} };
    return wantarray ? @items : ( $items[0] // '' );
}

sub deleteSelected ($self) {
    my @names = map { $_->{name} } @{ $self->{_selection} };
    $self->delete ( 'entry', $_ ) for reverse @names;
    return $self;
}

sub clipboardCopy ($self) {
    my @items = $self->getSelected;
    return unless @items;
    $self->clipboardSet ( '--', join( "\n", @items ) );
    return;
}

sub clipboardCut ($self) {
    $self->clipboardCopy;
    $self->deleteSelected;
    return;
}

sub clipboardPaste ($self) {
    my $text = eval { $self->clipboardGet };
    return unless defined($text) && length($text);
    for my $line ( split /\n/, $text ) {
        my $base = $line;
        $base =~ s/\s+/_/g;
        $base = 'item' unless length($base);
        my $name   = $base;
        my $suffix = 1;
        $name = $base . '_' . $suffix++ while $self->_entry ($name);
        $self->add ( $name, -text => $line );
    }
    return $self;
}

sub _require_header ( $self, $index, $must_exist = 1 ) {
    my $columns = $self->_option ('-columns') // 1;
    if (  !defined($index)
        || ref($index)
        || $index !~ /\A-?\d+\z/
        || $index < 0
        || $index >= $columns )
    {
        Carp::croak (qq{Column "$index" does not exist});
    }
    if ( $must_exist && !exists $self->{_headers}{$index} ) {
        Carp::croak (qq{Column "$index" does not have a header});
    }
    return $self->{_headers}{$index};
}

sub _aux_item_specs ( $self, $item ) {
    my $type =
        ref($item) eq 'HASH' && defined $item->{-itemtype}
        ? $item->{-itemtype}
        : $self->_option ('-itemtype') // 'text';
    return $self->_ditem_specs ($type);
}

sub _aux_names ( $self, $item ) {
    my @order = map { $_->[0] } $self->_aux_item_specs ($item);
    my %seen  = map { $_ => 1 } @order;
    for my $name ( sort keys %{$item} ) {
        next if $seen{$name}++;
        push @order, $name;
    }
    return @order;
}

sub _aux_value ( $self, $item, $option ) {
    my %defaults = map { $_->[0] => $_->[3] } $self->_aux_item_specs ($item);
    return $item->{$option}   if exists $item->{$option};
    return $defaults{$option} if exists $defaults{$option};
    Carp::croak (qq{unknown option "$option"});
}

sub _aux_row ( $self, $item, $option, $default_mode = 0 ) {
    my %defaults = map { $_->[0] => $_->[3] } $self->_aux_item_specs ($item);
    my $clean    = $option =~ s/\A-//r;
    my $default  = $default_mode && exists $defaults{$option} ? $defaults{$option} : '';
    return [ $option, $clean, ucfirst($clean), $default, $self->_aux_value ( $item, $option ) ];
}

sub headerCreate ( $self, $index, %args ) {
    $self->_validate_style ( $args{-style} ) if exists $args{-style};
    my $columns = $self->_option ('-columns') // 1;
    Carp::croak (qq{Column "$index" does not exist})
        if !defined($index) || ref($index) || $index !~ /\A\d+\z/ || $index >= $columns;
    $self->{_headers}{$index} = {%args};
    $self->{_header} = 1;
    $self->_draw;
    return;
}

sub headerSize ( $self, $index = 0 ) {
    my $header = $self->_require_header ( $index, 1 );
    my $width  = $header->{-width} // $self->{_column_width_override}{$index} // 100;
    $width = 100 if ref($width);
    return Tk86::list_result ( [ $width, 20 ] );
}

sub header ( $self, $operation, @args ) {
    return $self->headerSize   (@args) if $operation eq 'size';
    return $self->headerCreate (@args) if $operation eq 'create';
    if ( $operation eq 'cget' ) {
        my ( $index, $option ) = @args;
        my $header   = $self->_require_header ( $index, 1 );
        my $clean    = $option =~ s/\A-//r;
        my %defaults = map { $_->[0] => $_->[3] } $self->_aux_item_specs ($header);
        return $header->{$option} if exists $header->{$option};
        return $defaults{$option} if exists $defaults{$option};
        return 100                if $option eq '-width';
        Carp::croak (qq{unknown option "$option"});
    }
    if ( $operation eq 'configure' ) {
        my ( $index, @options ) = @args;
        my $header = $self->_require_header ( $index, 1 );
        if ( !@options ) {
            my @rows = map { $self->_aux_row ( $header, $_, 1 ) } $self->_aux_names ($header);
            return Tk86::list_result ( \@rows );
        }
        if ( @options == 1 && !ref( $options[0] ) ) {
            return Tk86::list_result ( $self->_aux_row ( $header, $options[0], 0 ) );
        }
        my %args = @options;
        $self->_validate_style ( $args{-style} ) if exists $args{-style};
        @{$header}{ keys %args } = values %args;
        $self->_draw;
        return;
    }
    if ( $operation eq 'delete' ) {
        my ($index) = @args;
        Carp::croak (qq{Column "$index" does not have a header})
            unless exists $self->{_headers}{$index};
        delete $self->{_headers}{$index};
        $self->_draw;
        return;
    }
    if ( $operation eq 'exists' ) {
        return exists $self->{_headers}{ $args[0] } ? 1 : 0;
    }
    return;
}

sub dragsiteSet ( $self, $entry ) {
    $self->{_dragsite} = $self->_entry ($entry);
    $self->_draw;
    return;
}

sub dragsiteClear ($self) {
    delete $self->{_dragsite};
    $self->_draw;
    return;
}

sub dropsiteSet ( $self, $entry ) {
    $self->{_dropsite} = $self->_entry ($entry);
    $self->_draw;
    return;
}

sub dropsiteClear ($self) {
    delete $self->{_dropsite};
    $self->_draw;
    return;
}

sub infoBbox ( $self, $name ) {
    my @bbox = $self->info ( 'bbox', $name );
    return Tk86::list_result ( \@bbox );
}

sub _children_names ( $self, $name ) {
    $name //= '';
    my @children;
    for my $entry ( @{ $self->{_entries} } ) {
        next unless $self->_parent_name ( $entry->{name} ) eq $name;
        push @children, $entry->{name};
    }
    return @children;
}

sub _next_entry_name ( $self, $name ) {
    return unless defined($name) && length($name);
    my @children = $self->_children_names ($name);
    return $children[0] if @children;
    my $current = $name;
    while ( defined($current) && length($current) ) {
        my $parent     = $self->_parent_name ($current);
        my @siblings   = $self->_children_names ($parent);
        my ($position) = grep { $siblings[$_] eq $current } 0 .. $#siblings;
        if ( defined($position) && $position + 1 < @siblings ) {
            return $siblings[ $position + 1 ];
        }
        $current = $parent;
    }
    return;
}

sub _prev_entry_name ( $self, $name ) {
    return unless defined($name) && length($name);
    my $parent     = $self->_parent_name ($name);
    my @siblings   = $self->_children_names ($parent);
    my ($position) = grep { $siblings[$_] eq $name } 0 .. $#siblings;
    if ( defined($position) && $position > 0 ) {
        my $candidate = $siblings[ $position - 1 ];
        while (1) {
            my @children = $self->_children_names ($candidate);
            last unless @children;
            $candidate = $children[-1];
        }
        return $candidate;
    }
    return length($parent) ? $parent : undef;
}

sub _item_info ( $self, $x, $y ) {
    return unless defined($x) && defined($y);
    my $entry  = $self->_row_at_y ($y) or return;
    my $name   = $entry->{name};
    my $depth  = $self->_depth ($name);
    my $indent = $self->_option ('-indent') // 20;
    if (   $self->_option ('-indicator')
        && $entry->{indicator}
        && $x >= $depth * $indent
        && $x < $depth * $indent + $indent )
    {
        my $image = $entry->{indicator}{-image};
        my $type  = defined($image) ? 'image' : 'text';
        return ( $name, 'indicator', $type, 'center' );
    }
    my $offsets = $self->{_column_offsets} || [ 0, 100 ];
    my $column  = 0;
    for my $index ( 0 .. $#{$offsets} - 1 ) {
        if ( $x >= $offsets->[$index] && $x < $offsets->[ $index + 1 ] ) {
            $column = $index;
            last;
        }
    }
    my $item = $entry->{items}{$column};
    my $type = defined( $item && $item->{-image} ) ? 'image' : 'text';
    return ( $name, "$column", $type, 'center' );
}

sub info ( $self, $what, @args ) {
    $what = '' unless defined $what;
    if ( $what eq 'bbox' ) {
        my $entry  = $self->_entry ( $args[0] ) or return;
        my $canvas = $self->Subwidget ('canvas');
        if ( $entry->{item} ) {
            my @bbox = Tk86::splitList ( $canvas->bbox ( $entry->{item} ) );
            return Tk86::list_result ( \@bbox ) if @bbox == 4;
        }
        my @visible = $self->_visible_entries;
        my $index   = 0;
        for my $row (@visible) {
            last if $row == $entry;
            $index++;
        }
        my $header = $self->{_header} && keys %{ $self->{_headers} } ? 20 : 0;
        my $indent = $self->_depth ( $entry->{name} ) * $self->_option ('-indent');
        return Tk86::list_result (
            [ 4 + $indent, $header + $index * 20, 200, $header + $index * 20 + 18 ] );
    }
    if ( $what eq 'item' ) {
        my @item = $self->_item_info ( $args[0], $args[1] );
        return unless @item;
        return wantarray ? @item : $item[0];
    }
    if ( $what eq 'anchor' ) {
        return $self->{_anchor} ? $self->{_anchor}{name} : undef;
    }
    if ( $what eq 'data' ) {
        my $entry = $self->_entry ( $args[0] ) or return;
        return $entry->{data} if exists $entry->{data};
        return $entry->{args}{-data};
    }
    if ( $what eq 'next' ) {
        return $self->_next_entry_name ( $args[0] );
    }
    if ( $what eq 'prev' ) {
        return $self->_prev_entry_name ( $args[0] );
    }
    if ( $what eq 'hidden' ) {
        my $entry = $self->_entry ( $args[0] ) or return 0;
        return $entry->{hidden};
    }
    if ( $what eq 'exists' ) {
        return $self->_entry ( $args[0] ) ? 1 : 0;
    }
    if ( $what eq 'selection' ) {
        my @names = map { $_->{name} } @{ $self->{_selection} };
        return Tk86::list_result ( \@names );
    }
    if ( $what eq 'children' ) {
        my @names = $self->_children_names ( $args[0] );
        return Tk86::list_result ( \@names );
    }
    if ( $what eq 'parent' ) {
        my $entry = $self->_entry ( $args[0] ) or return;
        return $self->_parent_name ( $entry->{name} );
    }
    if ( $what eq 'dragsite' ) {
        return $self->{_dragsite} ? $self->{_dragsite}{name} : undef;
    }
    if ( $what eq 'dropsite' ) {
        return $self->{_dropsite} ? $self->{_dropsite}{name} : undef;
    }
    Carp::croak (
        qq{unknown option "$what": must be anchor, bbox, children, data, dragsite, dropsite, exists, hidden, item, next, parent, prev or selection}
    );
}

sub infoAnchor ($self) {
    return $self->info ('anchor');
}

sub infoData ( $self, $name ) {
    return $self->info ( 'data', $name );
}

sub infoNext ( $self, $name ) {
    return $self->info ( 'next', $name );
}

sub infoPrev ( $self, $name ) {
    return $self->info ( 'prev', $name );
}

sub infoChildren ( $self, $name = undef ) {
    return $self->info ( 'children', $name );
}

sub infoExists ( $self, $name ) {
    return $self->info ( 'exists', $name );
}

sub infoHidden ( $self, $name ) {
    return $self->info ( 'hidden', $name );
}

sub _require_indicator ( $self, $name ) {
    my $entry = $self->_entry ($name) or return;
    Carp::croak (qq{entry "$name" does not have an indicator})
        unless $entry->{indicator};
    return $entry;
}

sub indicatorCreate ( $self, $name, %args ) {
    my $entry = $self->_entry ($name) or return;
    $entry->{indicator} = {%args};
    $self->_draw;
    return;
}

sub indicatorConfigure ( $self, $name, %args ) {
    my $entry = $self->_require_indicator ($name) or return;
    @{ $entry->{indicator} }{ keys %args } = values %args;
    $self->_draw;
    return;
}

sub indicatorDelete ( $self, $name ) {
    my $entry = $self->_require_indicator ($name) or return;
    delete $entry->{indicator};
    $self->_draw;
    return;
}

sub indicatorExists ( $self, $name ) {
    my $entry = $self->_entry ($name) or return 0;
    return $entry->{indicator} ? 1 : 0;
}

sub indicatorCget ( $self, $name, $option ) {
    my $entry = $self->_require_indicator ($name) or return;
    return $self->_aux_value ( $entry->{indicator}, $option );
}

sub indicatorSize ( $self, $name ) {
    my $entry = $self->_require_indicator ($name) or return;
    my $image = $entry->{indicator}{-image};
    if ( blessed ($image) && $image->can ('width') && $image->can ('height') ) {
        return Tk86::list_result ( [ $image->width, $image->height ] );
    }
    my $text = defined( $entry->{indicator}{-text} ) ? $entry->{indicator}{-text} : '+';
    return Tk86::list_result ( [ 8 * length($text), 17 ] );
}

sub _indicator_row ( $self, $name, $option ) {
    my $entry = $self->_require_indicator ($name) or return;
    return $self->_aux_row ( $entry->{indicator}, $option, 0 );
}

sub indicator ( $self, $operation, @args ) {
    return $self->indicatorCreate (@args) if $operation eq 'create';
    return $self->indicatorDelete (@args) if $operation eq 'delete';
    return $self->indicatorExists (@args) if $operation eq 'exists';
    return $self->indicatorSize   (@args) if $operation eq 'size';
    if ( $operation eq 'cget' ) {
        return $self->indicatorCget (@args);
    }
    if ( $operation eq 'configure' ) {
        my ( $name, @options ) = @args;
        my $entry = $self->_require_indicator ($name) or return;
        if ( !@options ) {
            my @rows = map { $self->_aux_row ( $entry->{indicator}, $_, 1 ) }
                $self->_aux_names ( $entry->{indicator} );
            return Tk86::list_result ( \@rows );
        }
        if ( @options == 1 && !ref( $options[0] ) ) {
            return Tk86::list_result ( $self->_aux_row ( $entry->{indicator}, $options[0], 0 ) );
        }
        return $self->indicatorConfigure ( $name, @options );
    }
    return;
}

sub privateData ($self) {
    $self->{_private_data} //= {};
    return $self->{_private_data};
}

sub infoSelection ($self) {
    my @names = map { $_->{name} } @{ $self->{_selection} };
    return Tk86::list_result ( \@names );
}

sub _entry_index ( $self, $entry ) {
    for my $index ( 0 .. $#{ $self->{_entries} } ) {
        return $index if $self->{_entries}[$index] == $entry;
    }
    return 0;
}

sub nearest ( $self, $y ) {
    my @visible = $self->_visible_entries;
    return unless @visible;
    my $header = $self->{_header} && %{ $self->{_headers} } ? 20 : 0;
    my $index  = int( ( $y - $header ) / 20 );
    $index = 0         if $index < 0;
    $index = $#visible if $index > $#visible;
    return $visible[$index]{name};
}

sub GetNearest ( $self, $y, $undefafterend = 0 ) {
    my $ent = $self->nearest ($y);
    return unless defined($ent);
    if ($undefafterend) {
        my $borderwidth        = $self->_option ('-borderwidth')        // 0;
        my $highlightthickness = $self->_option ('-highlightthickness') // 0;
        my $bottomy            = ( $self->infoBbox ($ent) )[3];
        $bottomy += $borderwidth + $highlightthickness;
        $bottomy += 20 if $self->{_header} && %{ $self->{_headers} };
        return if $y > $bottomy;
    }
    my $state = eval { $self->entrycget ( $ent, '-state' ) };
    return $ent if !defined($state) || $state ne 'disabled';
    return;
}

sub select ( $self, @args ) {
    return $self->selection (@args);
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        if (@args) {
            my %remove;
            if ( @args == 1 ) {
                my $entry = $self->_entry ( $args[0] );
                $remove{ $entry->{name} } = 1 if $entry;
            }
            else {
                my $from = $self->_entry ( $args[0] );
                my $to   = $self->_entry ( $args[1] );
                if ( $from && $to ) {
                    my ( $from_index, $to_index ) = ( undef, undef );
                    for my $index ( 0 .. $#{ $self->{_entries} } ) {
                        $from_index = $index if $self->{_entries}[$index] == $from;
                        $to_index   = $index if $self->{_entries}[$index] == $to;
                    }
                    if ( defined($from_index) && defined($to_index) ) {
                        ( $from_index, $to_index ) = ( $to_index, $from_index )
                            if $to_index < $from_index;
                        for my $index ( $from_index .. $to_index ) {
                            $remove{ $self->{_entries}[$index]{name} } = 1;
                        }
                    }
                }
            }
            $self->{_selection} =
                [ grep { !$remove{ $_->{name} } } @{ $self->{_selection} } ];
        }
        else {
            $self->{_selection} = [];
        }
    }
    elsif ( $operation eq 'set' ) {
        $self->{_selection} = [];
        for my $name (@args) {
            my $entry = $self->_entry ($name) or next;
            push @{ $self->{_selection} }, $entry
                unless grep { $_ == $entry } @{ $self->{_selection} };
        }
    }
    elsif ( $operation eq 'deselect' ) {
        my %remove = map { $_ => 1 } @args;
        $self->{_selection} = [ grep { !$remove{ $_->{name} } } @{ $self->{_selection} } ];
    }
    elsif ( $operation eq 'includes' ) {
        my $entry = $self->_entry ( $args[0] ) or return 0;
        return scalar grep { $_ == $entry } @{ $self->{_selection} };
    }
    elsif ( $operation eq 'get' ) {
        my @names = map { $_->{name} } @{ $self->{_selection} };
        return Tk86::list_result ( \@names );
    }
    $self->_draw;
    return;
}

sub _unique_entries {
    my %seen;
    return grep { !$seen{$_}++ } @_;
}

sub anchor ( $self, $operation, @args ) {
    if ( $operation eq 'set' ) {
        $self->{_anchor} = $self->_entry ( $args[0] ) if @args;
    }
    elsif ( $operation eq 'clear' ) {
        $self->{_anchor} = undef;
    }
    else {
        Carp::croak (qq{wrong option "$operation", must be clear or set});
    }
    $self->_draw;
    return;
}

sub hide ( $self, $operation, @names ) {
    for my $name (@names) {
        my $entry = $self->_entry ($name) or next;
        $entry->{hidden} = 1;
    }
    $self->_draw;
    return;
}

sub show ( $self, $operation, @names ) {
    for my $name (@names) {
        my $entry = $self->_entry ($name) or next;
        $entry->{hidden} = 0;
    }
    $self->_draw;
    return;
}

sub hideEntry ( $self, @names ) { return $self->hide ( 'entry', @names ) }

sub BalloonInfo ( $self, $balloon, $x = undef, $y = undef, @options ) {
    if ( !defined($y) ) {
        my $event = $balloon->XEvent;
        $y = $event->y if $event;
    }
    my $entry = defined($y)     ? $self->GetNearest ( $y, 1 ) : undef;
    my $path  = defined($entry) ? $entry                      : '';
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        next if $@;
        if ( $option =~ /\A-(?:statusmsg|balloonmsg)\z/ && ref($info) eq 'HASH' ) {
            $balloon->Subclient ($path);
            return defined( $info->{$path} ) ? $info->{$path} : '';
        }
        return $info if defined($info);
    }
    return '';
}

sub xview ( $self, @args ) {
    my $canvas = $self->Subwidget ('canvas') or return;
    my $result = $canvas->xview (@args);
    return $result if @args;
    my @fractions = Tk86::splitList ( defined($result) ? $result : '' );
    return wantarray ? @fractions : $result;
}

sub yview ( $self, @args ) {
    my $canvas = $self->Subwidget ('canvas') or return;
    my $result = $canvas->yview (@args);
    return $result if @args;
    my @fractions = Tk86::splitList ( defined($result) ? $result : '' );
    return wantarray ? @fractions : $result;
}

sub KeyboardHome ($self) {
    $self->yview ( 'moveto', 0 );
    $self->xview ( 'moveto', 0 );
    return $self;
}

sub KeyboardEnd ($self) {
    $self->yview ( 'moveto', 1 );
    $self->xview ( 'moveto', 0 );
    return $self;
}

sub see ( $self, $name ) {
    my $entry = $self->_entry ($name) or return;
    my $index = _entry_index ( $self, $entry );
    $self->Subwidget ('canvas')->yview ( 'moveto', $index / ( @{ $self->{_entries} } || 1 ) );
    return;
}

sub _ancestor_hidden ( $self, $name ) {
    my $parent = $self->_parent_name ($name);
    while ( defined($parent) && length($parent) ) {
        my $entry = $self->_entry ($parent) or last;
        return 1 if $entry->{hidden};
        $parent = $self->_parent_name ($parent);
    }
    return 0;
}

sub _draw ($self) {
    return if $self->{_suspend_draw};
    $self->{_draw_count} = ( $self->{_draw_count} // 0 ) + 1;
    my $canvas   = $self->Subwidget ('canvas');
    my $indent   = $self->_option ('-indent');
    my $selectbg = $self->_option ('-selectbackground');
    my $selectfg = $self->_option ('-selectforeground');
    my $columns  = $self->_option ('-columns') // 1;
    $columns = ref($columns) eq 'ARRAY' ? scalar @{$columns} : int($columns);
    $columns = 1 if $columns < 1;
    my $header_shown  = $self->{_header} && keys %{ $self->{_headers} } ? 1  : 0;
    my $header_height = $header_shown                                   ? 20 : 0;
    my @widths;

    for my $column ( 0 .. $columns - 1 ) {
        my $header = $self->{_headers}{$column};
        my $width =
              $header && defined( $header->{-width} )
            ? $header->{-width}
            : ( $self->{_column_width_override}{$column} // 100 );
        $width = 100 if ref($width);
        $widths[$column] = $width;
    }
    my @x_offsets = (0);
    push @x_offsets, $x_offsets[-1] + $widths[$_] for 0 .. $#widths;
    $self->{_column_widths}  = \@widths;
    $self->{_column_offsets} = \@x_offsets;
    my $total_width = $x_offsets[-1] || 100;

    my %selected = map { $_->{name} => 1 } @{ $self->{_selection} };
    my $drag     = $self->{_dragsite};
    my $drop     = $self->{_dropsite};
    $canvas->delete ('all');
    if ($header_shown) {
        $canvas->createRectangle (
            0, 0, $total_width, $header_height,
            -fill    => $self->_option ('-selectbackground'),
            -outline => $self->_option ('-selectbackground'),
        );
        for my $column ( 0 .. $columns - 1 ) {
            my $header = $self->{_headers}{$column} or next;
            my $x      = $x_offsets[$column] + 4;
            my $style  = $self->_style_options ( $header->{-style} );
            my $anchor = $header->{-anchor} // $style->{-anchor} // 'nw';
            if ( defined( $header->{-image} ) ) {
                $canvas->createImage ( $x, 2, -image => $header->{-image}, -anchor => $anchor );
            }
            else {
                my @options = (
                    -text   => $header->{-text} // '',
                    -anchor => $anchor,
                    -fill   => $header->{-foreground} // $style->{-foreground}
                        // $self->_option ('-foreground') // 'black',
                );
                my $font = $header->{-font} // $style->{-font} // $self->_option ('-font');
                push @options, ( -font => $font ) if defined($font);
                my $justify = $header->{-justify} // $style->{-justify};
                push @options, ( -justify => $justify ) if defined($justify);
                $canvas->createText ( $x, 2, @options );
            }
        }
    }

    my $y = $header_height;
    for my $entry ( $self->_visible_entries ) {
        my $depth = $self->_depth ( $entry->{name} );
        my $base  = 4 + $depth * $indent;
        if ( $selected{ $entry->{name} } ) {
            $canvas->createRectangle (
                0, $y, $total_width, $y + 19,
                -fill    => $selectbg,
                -outline => $selectbg,
            );
        }
        if ( $drag && $drag == $entry ) {
            $canvas->createRectangle ( 0, $y, $total_width, $y + 19, -outline => 'black', );
        }
        if ( $drop && $drop == $entry ) {
            $canvas->createRectangle (
                0, $y, $total_width, $y + 19,
                -outline => 'blue',
                -width   => 2,
            );
        }

        my $first_x = $base;
        if ( $self->_option ('-indicator') && $entry->{indicator} ) {
            if (
                defined( $entry->{indicator}{-image} ) && !ref( $entry->{indicator}{-image} )
                || ( blessed ( $entry->{indicator}{-image} )
                    && $entry->{indicator}{-image}->isa ('Tk86::Image') )
                )
            {
                $canvas->createImage (
                    $first_x, $y + 2,
                    -image  => $entry->{indicator}{-image},
                    -anchor => 'nw',
                );
                $first_x += 20;
            }
            else {
                my $glyph = $entry->{indicator}{-text} // '+';
                $canvas->createText ( $first_x, $y + 2, -text => $glyph, -anchor => 'nw' );
                $first_x += 14;
            }
        }

        my @column_x = @x_offsets;
        $column_x[0] = $first_x;
        for my $column ( 0 .. $columns - 1 ) {
            my $item = $entry->{items}{$column};
            next unless $item;
            my $x         = $column_x[$column];
            my $has_image = defined( $item->{-image} );
            my $has_text  = defined( $item->{-text} ) && length( $item->{-text} );
            my $style     = $item->{-style};
            $style //= $entry->{args}{-style};
            my $style_options = $self->_style_options ($style);
            my $anchor        = $item->{-anchor} // $style_options->{-anchor} // 'nw';

            if ($has_image) {
                my $image_id = $canvas->createImage (
                    $x, $y + 2,
                    -image  => $item->{-image},
                    -anchor => $anchor,
                );
                $entry->{item} = $image_id if $column == 0;
                $x += 18 + ( $self->_option ('-gap') // 0 );
            }
            if ( $has_text || !$has_image ) {
                my @options = ( -text => $item->{-text} // '', -anchor => $anchor );
                my $fill =
                      exists( $item->{-foreground} ) ? $item->{-foreground}
                    : exists( $item->{-fg} )         ? $item->{-fg}
                    :                                  $style_options->{-foreground};
                $fill = $self->_option ('-foreground')
                    if !defined($fill) && defined( $self->_option ('-foreground') );
                $fill = $selectfg
                    if $selected{ $entry->{name} }
                    && defined($selectfg)
                    && length($selectfg);
                push @options, ( -fill => $fill ) if defined($fill) && length($fill);
                my $font = $item->{-font} // $style_options->{-font} // $self->_option ('-font');
                push @options, ( -font => $font ) if defined($font);
                my $justify = $item->{-justify} // $style_options->{-justify};
                push @options, ( -justify => $justify ) if defined($justify);
                my $id = $canvas->createText ( $x, $y + 2, @options );
                $entry->{item} = $id if $column == 0;
            }
        }
        $entry->{row_y} = $y;
        $y += 20;
    }
    $canvas->configure (
        -scrollregion => [ 0, 0, max ( $total_width, $self->_option ('-width') ), $y ] );
    return;
}

sub _apply_scroll_commands ($self) {
    my $canvas = $self->{_canvas} // $self->Subwidget ('canvas') or return;
    my $sbar   = $self->{_sbar}   // $self->Subwidget ('sbar');
    my $xcmd   = $self->{_options}{-xscrollcommand};
    my $ycmd   = $self->{_options}{-yscrollcommand};
    if ( defined($xcmd) && length("$xcmd") ) {
        $canvas->configure ( -xscrollcommand => $xcmd );
    }
    if ( defined($ycmd) && length("$ycmd") ) {
        $sbar->packForget if $sbar->manager;
        $canvas->configure ( -yscrollcommand => $ycmd );
    }
    elsif ( $canvas && $sbar ) {
        $sbar->pack        ( -side => 'right', -fill => 'y' ) unless $sbar->manager;
        $canvas->configure ( -yscrollcommand => [ 'set', $sbar ] );
    }
    return;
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
    my %args   = @args;
    my @colors = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    if ( exists $args{-fg} ) {
        my $fg = delete $args{-fg};
        $args{-foreground} = $fg unless exists $args{-foreground};
    }
    my %custom;
    for my $name ( keys %args ) {
        $custom{$name} = delete $args{$name} if exists $self->{_options}{$name};
    }
    if ( exists $custom{-dragcmd} ) {
        $custom{-dragcommand} = $custom{-dragcmd};
    }
    elsif ( exists $custom{-dragcommand} ) {
        $custom{-dragcmd} = $custom{-dragcommand};
    }
    if ( exists $custom{-dropcmd} ) {
        $custom{-dropcommand} = $custom{-dropcmd};
    }
    elsif ( exists $custom{-dropcommand} ) {
        $custom{-dropcmd} = $custom{-dropcommand};
    }
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    if ( exists $custom{-width} ) {
        $self->Subwidget ('canvas')->configure ( -width => $custom{-width} );
    }
    if ( exists $custom{-height} ) {
        $self->Subwidget ('canvas')->configure ( -height => $custom{-height} );
    }
    $self->{_header} = $custom{-header} if exists $custom{-header};
    $self->_apply_scroll_commands
        if exists $custom{-xscrollcommand} || exists $custom{-yscrollcommand};
    $self->_draw      if %custom;
    $self->_sync_xdnd if exists $custom{-xdndcommand};
    Tk86::Widget::configure ( $self, %args ) if %args;
    $self->_propagate_color_options (@colors) if @colors;
    return $self;
}

sub cget ( $self, $option ) {
    $option = '-foreground'           if $option eq '-fg';
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return Tk86::Widget::cget ( $self, $option );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -dragcmd -dragcommand -dropcmd -dropcommand -columns -header -itemtype -separator -selectmode -selectbackground -selectforeground -deselect -draws -drawbranch -gap -padx -pady -selectborderwidth -sizecmd -wideselection -ignoreinvoke -opencmd -closecmd -indicator -indicatorcmd -font -foreground -fg -exportselection -indent -width -height -xdndcommand -xdndexport -xscrollcommand -yscrollcommand )
);

sub column ( $self, @args ) {
    $self->_require_alive;
    if ( @args && defined( $args[0] ) && $args[0] eq 'width' ) {
        shift @args;
    }
    my $column = @args ? shift @args : 0;
    $column = 0 unless defined($column) && $column =~ /\A\d+\z/;
    if ( !@args ) {
        my $header = $self->{_headers}{$column};
        return $header->{-width} if $header && defined $header->{-width};
        return $self->{_column_width_override}{$column}
            if defined $self->{_column_width_override}{$column};
        return 100;
    }
    my $width = shift @args;
    if ( defined($width) && $width eq '-char' ) {
        my $chars = shift @args // 0;
        $width = $chars * 8;
    }
    if ( !defined($width) || $width eq '' ) {
        delete $self->{_column_width_override}{$column};
        delete $self->{_headers}{$column}{-width} if $self->{_headers}{$column};
    }
    else {
        $self->{_column_width_override}{$column} = $width;
    }
    $self->_draw;
    return;
}

sub item ( $self, $operation, @args ) {
    return $self->itemCget      (@args) if defined($operation) && $operation eq 'cget';
    return $self->itemConfigure (@args) if defined($operation) && $operation eq 'configure';
    return $self->itemCreate    (@args) if defined($operation) && $operation eq 'create';
    return $self->itemDelete    (@args) if defined($operation) && $operation eq 'delete';
    return $self->itemExists    (@args) if defined($operation) && $operation eq 'exists';
    Carp::croak ('HList item option must be cget, configure, create, delete or exists');
}

sub dragsite ( $self, @args ) {
    if (@args) {
        my $entry = shift @args;
        return defined($entry) && length($entry)
            ? $self->dragsiteSet ($entry)
            : $self->dragsiteClear;
    }
    return scalar $self->info ('dragsite');
}

sub dropsite ( $self, @args ) {
    if (@args) {
        my $entry = shift @args;
        return defined($entry) && length($entry)
            ? $self->dropsiteSet ($entry)
            : $self->dropsiteClear;
    }
    return scalar $self->info ('dropsite');
}

sub geometryinfo ( $self, @args ) {
    my $canvas = $self->Subwidget ('canvas');
    return unless $canvas;
    my @xview = Tk86::splitList ( scalar $canvas->xview );
    my @yview = Tk86::splitList ( scalar $canvas->yview );
    return Tk86::list_result ( [ @xview, @yview ] );
}

use Tk86::Submethods (
    'delete'    => [qw(all entry offsprings siblings)],
    'header'    => [qw(configure cget create delete exists size)],
    'indicator' => [qw(configure cget create delete exists size)],
    'info'      => [
        qw(anchor bbox children data dragsite
            dropsite exists hidden item next parent prev selection)
    ],
    'item'      => [qw(configure cget create delete exists)],
    'selection' => [qw(clear get includes set)],
    'anchor'    => [qw(clear set)],
    'column'    => [qw(width)],
);

1;
