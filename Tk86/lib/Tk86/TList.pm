package Tk86::TList;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86            ();
use Tk86::Ev        ();
use Tk86::HList     ();
use Tk86::Listbox   ();
use Tk86::Scrollbar ();

my %DEFAULT = (
    -selectmode        => 'browse',
    -selectbackground  => '#ececec',
    -selectforeground  => 'Black',
    -font              => undef,
    -foreground        => 'Black',
    -height            => 10,
    -width             => 20,
    -itemtype          => 'text',
    -separator         => '.',
    -indent            => 2,
    -indicator         => 1,
    -browsecmd         => undef,
    -command           => undef,
    -dragcommand       => undef,
    -dragcmd           => undef,
    -dropcommand       => undef,
    -dropcmd           => undef,
    -orient            => 'vertical',
    -state             => 'normal',
    -selectborderwidth => 1,
    -padx              => 2,
    -pady              => 2,
    -sizecmd           => undef,
    -data              => undef,
    -xscrollcommand    => undef,
    -yscrollcommand    => undef,
    -xdndcommand       => undef,
    -xdndexport        => 0,
);

my %META = (
    '-selectmode'        => [ 'selectMode',        'SelectMode',    'browse' ],
    '-selectbackground'  => [ 'selectBackground',  'Foreground',    '#ececec' ],
    '-selectforeground'  => [ 'selectForeground',  'Background',    'Black' ],
    '-foreground'        => [ 'foreground',        'Foreground',    'Black' ],
    '-height'            => [ 'height',            'Height',        10 ],
    '-width'             => [ 'width',             'Width',         20 ],
    '-itemtype'          => [ 'itemType',          'ItemType',      'text' ],
    '-separator'         => [ 'separator',         'Separator',     '.' ],
    '-indent'            => [ 'indent',            'Indent',        2 ],
    '-indicator'         => [ 'indicator',         'Indicator',     1 ],
    '-browsecmd'         => [ 'browseCmd',         'BrowseCmd',     '' ],
    '-command'           => [ 'command',           'Command',       '' ],
    '-orient'            => [ 'orient',            'Orient',        'vertical' ],
    '-state'             => [ undef,               undef,           'normal' ],
    '-selectborderwidth' => [ 'selectBorderWidth', 'BorderWidth',   1 ],
    '-padx'              => [ 'padX',              'Pad',           2 ],
    '-pady'              => [ 'padY',              'Pad',           2 ],
    '-sizecmd'           => [ 'sizeCmd',           'SizeCmd',       '' ],
    '-data'              => [ 'data',              'Data',          undef ],
    '-xscrollcommand'    => [ 'xScrollCommand',    'ScrollCommand', '' ],
    '-yscrollcommand'    => [ 'yScrollCommand',    'ScrollCommand', '' ],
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

sub _ensure_tlist_dispatch ($mw) {
    my $existing = eval { Tk86::invoke ( 'info', 'commands', '::tk86TListAction' ) };
    return if defined($existing) && length($existing);
    require Tk86::MainWindow;
    my $command = Tk86::callback (
        sub {
            my ( $command_name, $action, $path, $x, $y ) = @_;
            my $widget;
            for my $window ( Tk86::MainWindow::Existing () ) {
                $widget = $window->_find_widget ($path);
                last if $widget;
            }
            my $parent = $widget ? $widget->Parent : undef;
            if ( $parent && $parent->isa ('Tk86::TList') ) {
                if ( $action eq 'Shift' ) {
                    $parent->ShiftButton1 ( $x, $y );
                }
                elsif ( $action eq 'Ctrl' ) {
                    $parent->CtrlButton1 ( $x, $y );
                }
            }
            return '';
        }
    );
    Tk86::invoke ( 'rename', $command, '::tk86TListAction' );
    return;
}

sub new ( $class, $parent, %args ) {
    my $options      = _options_from_args ( \%args );
    my $self         = $class->_create ( $parent, 'frame', 'tlist', %args );
    my %list_options = ( -selectmode => $options->{-selectmode} );
    for my $name (
        qw(-selectbackground -selectforeground -font -foreground -height -width
        -selectborderwidth)
        )
    {
        $list_options{$name} = $options->{$name} if defined $options->{$name};
    }
    if ( index( $options->{-itemtype} // 'text', 'image' ) >= 0 ) {
        my %hlist_options;
        for my $name (
            qw(-selectbackground -selectforeground -font -foreground -height -width
            -selectmode -selectborderwidth -padx -pady -itemtype -xdndexport)
            )
        {
            $hlist_options{$name} = $options->{$name} if defined $options->{$name};
        }
        my $hlist = Tk86::HList->new ( $self, %hlist_options );
        $hlist->pack ( -side => 'left', -expand => 1, -fill => 'both' );
        my $canvas = $hlist->Subwidget ('canvas');
        $canvas->bind    ( '<<Cut>>',   sub { return $self->clipboardCut } );
        $canvas->bind    ( '<<Paste>>', sub { return $self->clipboardPaste } );
        $canvas->bind    ( '<<Clear>>', sub { return $self->deleteSelected } );
        $self->Advertise ( listbox => $hlist );
        $self->Advertise ( hlist   => $hlist );
        $self->Advertise ( sbar    => $hlist->Subwidget ('sbar') );
        $self->{_hlist}      = $hlist;
        $self->{_image_mode} = 1;
        $self->{_list}       = Tk86::TList::ImageBackend->_new ($hlist);
        $self->{_entries}    = [];
        $self->{_visible}    = [];
        $self->{_options}    = $options;
        $self->{_anchor}     = undef;
        $self->{_browsecmd}  = $options->{-browsecmd};
        $self->{_command}    = $options->{-command};
        my $backend = $self->{_list};
        $hlist->configure (
            -browsecmd => sub {
                my ( $widget, $name ) = @_;
                my $index = $backend->index_of_name ($name);
                return unless defined($index);
                my $entry = $self->{_entries}[$index] or return;
                $self->_call_callback ( $self->{_browsecmd}, $index, $entry->{text} );
                return;
            },
            -command => sub {
                my ( $widget, $name ) = @_;
                my $index = $backend->index_of_name ($name);
                return unless defined($index);
                my $entry = $self->{_entries}[$index] or return;
                $self->_call_callback ( $self->{_command}, $index, $entry->{text} );
                return;
            },
            -dragcommand => sub {
                my ( $widget, $source, $target ) = @_;
                my $source_index = $backend->index_of_name ($source);
                my $target_index = $backend->index_of_name ($target);
                return unless defined($source_index) && defined($target_index);
                $self->_call_callback ( $self->{_options}{-dragcommand},
                    $source_index, $target_index );
                return;
            },
            -dropcommand => sub {
                my ( $widget, $source, $target ) = @_;
                my $source_index = $backend->index_of_name ($source);
                my $target_index = $backend->index_of_name ($target);
                return unless defined($source_index) && defined($target_index);
                $self->_call_callback ( $self->{_options}{-dropcommand},
                    $source_index, $target_index );
                return;
            },
        );
        $self->_sync_xdnd;
        $canvas->bind ( '<<HListDrag>>', sub { $canvas->eventGenerate ('<<TListDrag>>') } );
        $canvas->bind ( '<<HListDrop>>', sub { $canvas->eventGenerate ('<<TListDrop>>') } );
        $self->bind   ( '<Configure>',
            sub { $self->_call_callback ( $self->_option ('-sizecmd') ); return } );
        $self->_propagate_color_options ( '-background', '-foreground' );
        return $self;
    }
    my $list = Tk86::Listbox->new ( $self, %list_options );
    $list->configure ( -state => $options->{-state} )
        if defined( $options->{-state} );
    my $sbar = Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    $list->pack      ( -side => 'left',  -expand => 1, -fill => 'both' );
    $sbar->pack      ( -side => 'right', -fill   => 'y' );
    $list->configure ( -yscrollcommand => [ 'set',   $sbar ] );
    $sbar->configure ( -command        => [ 'yview', $list ] );
    $self->Advertise ( listbox => $list );
    $self->Advertise ( sbar    => $sbar );
    $self->{_list}      = $list;
    $self->{_entries}   = [];
    $self->{_visible}   = [];
    $self->{_options}   = $options;
    $self->{_anchor}    = undef;
    $self->{_browsecmd} = $options->{-browsecmd};
    $self->{_command}   = $options->{-command};
    _ensure_tlist_dispatch ( $self->MainWindow );
    my $mw = $self->MainWindow;
    $mw->bindClass ( 'Tk86::TList::Listbox', '<Shift-ButtonPress-1>',
        '::tk86TListAction Shift %W %x %y; break' );
    $mw->bindClass ( 'Tk86::TList::Listbox', '<Control-ButtonPress-1>',
        '::tk86TListAction Ctrl %W %x %y; break' );
    $mw->bindClass (
        'Tk86::TList::Listbox',
        '<Control-Double-ButtonPress-1>',
        '::tk86TListAction Ctrl %W %x %y; break'
    );
    my @bindtags = $list->bindtags;

    unless ( grep { $_ eq 'Tk86::TList::Listbox' } @bindtags ) {
        my $index = 0;
        for my $i ( 0 .. $#bindtags ) {
            if ( $bindtags[$i] eq 'Listbox' ) {
                $index = $i;
                last;
            }
        }
        splice @bindtags, $index, 0, 'Tk86::TList::Listbox';
        $list->bindtags ( \@bindtags );
    }
    $list->bind (
        '<ButtonPress-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->_button_press ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $list->bind (
        '<B1-Motion>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->_drag_motion ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $list->bind (
        '<ButtonRelease-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->_release_selection ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $list->bind ( '<Double-Button-1>',         sub { return $self->_invoke_selection } );
    $list->bind ( '<Return>',                  sub { return $self->KeyboardActivate } );
    $list->bind ( '<Up>',                      sub { return $self->_sync_keyboard_selection } );
    $list->bind ( '<Down>',                    sub { return $self->_sync_keyboard_selection } );
    $list->bind ( '<Control-ButtonRelease-1>', sub { return $self->Control_ButtonRelease_1 } );
    $list->bind ( '<Control-B1-Motion>',       sub { return $self->Control_B1_Motion } );
    $list->bind ( '<B1-Enter>',                sub { return $self->B1_Enter } );
    $list->bind ( '<Left>',                    sub { return $self->DirKey ('left') } );
    $list->bind ( '<Right>',                   sub { return $self->DirKey ('right') } );
    $list->bind ( '<space>',                   sub { return $self->KeyboardBrowse } );
    $list->bind ( '<Control-Home>',            sub { return $self->_move_to_visible_row (0) } );
    $list->bind ( '<Control-End>',             sub { return $self->_move_to_visible_row ('end') } );
    $list->bind ( '<<Cut>>',                   sub { return $self->clipboardCut } );
    $list->bind ( '<<Paste>>',                 sub { return $self->clipboardPaste } );
    $list->bind ( '<<Clear>>',                 sub { return $self->deleteSelected } );
    $self->bind ( '<Configure>',
        sub { $self->_call_callback ( $self->_option ('-sizecmd') ); return } );
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
}

sub _disabled ($self) {
    return ( $self->_option ('-state') // 'normal' ) eq 'disabled';
}

sub _apply_state ($self) {
    return unless $self->{_list} && !$self->{_image_mode};
    my $state = $self->_option ('-state') // 'normal';
    $state = 'normal' unless $state eq 'disabled';
    eval { $self->{_list}->configure ( -state => $state ); 1 };
    return;
}

sub _call_callback ( $self, $callback, @args ) {
    return unless defined($callback);
    return $callback-> ( $self, @args ) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @args );
    }
    return $callback->Call ( $self, @args ) if $callback->can ('Call');
    return;
}

sub _entry ( $self, $index ) {
    return unless defined($index);
    $index = $self->_entry_index ($index);
    return $self->{_entries}[$index];
}

sub _entry_index ( $self, $index ) {
    my $size = scalar @{ $self->{_entries} };
    return $size if defined($index) && $index eq 'end';
    if ( defined($index) && $index =~ /\A-?\d+\z/ ) {
        $index = 0         if $index < 0;
        $index = $size - 1 if $index >= $size;
        return $index;
    }
    if ( defined($index) && ( $index eq 'active' || $index eq 'anchor' ) ) {
        my @rows = $self->{_list}->curselection;
        return unless @rows;
        return $self->{_visible}[ $rows[0] ]{entry_index};
    }
    Carp::croak ( "unrecognized TList index: " . ( defined($index) ? $index : 'undef' ) );
}

sub _parent_for ( $self, $path, $extra = undef ) {
    my $separator = $self->_option ('-separator') // '.';
    return '' unless length($separator) && index( $path, $separator ) >= 0;
    my $parent = substr( $path, 0, rindex( $path, $separator ) );
    return $parent if grep { $_->{path} eq $parent } @{ $self->{_entries} };
    return $parent
        if $extra && grep { $_->{path} eq $parent } @{$extra};
    return '';
}

sub _visible_entries ($self) {
    my @visible;
    my $walk;
    $walk = sub {
        my ( $parent, $depth ) = @_;
        for my $entry ( @{ $self->{_entries} } ) {
            next unless $entry->{parent} eq $parent;
            next if $entry->{hidden};
            my $has_children =
                scalar grep { $_->{parent} eq $entry->{path} } @{ $self->{_entries} };
            $entry->{depth}        = $depth;
            $entry->{has_children} = $has_children;
            push @visible, $entry;
            $walk-> ( $entry->{path}, $depth + 1 ) if $entry->{open} && $has_children;
        }
    };
    $walk-> ( '', 0 );
    return @visible;
}

sub _refresh ($self) {
    for my $site (qw(_dragsite _dropsite)) {
        next unless $self->{$site};
        delete $self->{$site}
            unless grep { $_ == $self->{$site} } @{ $self->{_entries} };
    }
    my @selected_paths;
    my @selected_rows = $self->{_list}->curselection;
    for my $row (@selected_rows) {
        my $entry = $self->{_visible}[$row] or next;
        push @selected_paths, $entry->{path};
    }
    my @visible = $self->_visible_entries;
    my %entry_index;
    for my $index ( 0 .. $#{ $self->{_entries} } ) {
        $entry_index{ $self->{_entries}[$index]{path} } //= $index;
    }
    $self->{_visible} = \@visible;
    my $list      = $self->{_list};
    my $indent    = $self->_option ('-indent')    // 2;
    my $indicator = $self->_option ('-indicator') // 1;
    if ( $self->{_image_mode} ) {
        $list->clear_rows;
    }
    else {
        $list->delete ( 0, 'end' );
    }
    for my $row ( 0 .. $#visible ) {
        my $entry = $visible[$row];
        $entry->{visible_index} = $row;
        $entry->{entry_index}   = $entry_index{ $entry->{path} } // 0;
        my $prefix = ' ' x ( $entry->{depth} * $indent );
        my $glyph  = '';
        if ( $indicator && $entry->{has_children} ) {
            $glyph = $entry->{open} ? '-' : '+';
        }
        my $text = $prefix . $glyph . $entry->{text};
        if ( $self->{_image_mode} ) {
            my $image = $entry->{item_options}{-image} // $entry->{image};
            $list->add_row ( $text, $image );
        }
        else {
            $list->insert ( 'end', $text );
        }
        if ( $entry->{item_options} && %{ $entry->{item_options} } ) {
            my %options = %{ $entry->{item_options} };
            delete $options{-image} if $self->{_image_mode};
            delete $options{-itemtype};
            delete $options{-state};
            delete $options{-data};
            delete $options{-style};
            delete $options{-underline};
            delete $options{-showimage};
            delete $options{-showtext};
            delete $options{-window};
            delete $options{-bitmap};
            $list->itemconfigure ( $row, %options ) if %options;
        }
    }
    my %wanted = map { $_ => 1 } @selected_paths;
    for my $row ( 0 .. $#visible ) {
        next unless $wanted{ $visible[$row]{path} };
        $list->selectionSet ($row);
    }
    if ( defined( $self->{_anchor} ) ) {
        my $entry = $self->{_entries}[ $self->{_anchor} ];
        $list->activate ( $entry->{visible_index} )
            if $entry && defined( $entry->{visible_index} );
    }
    $self->_site_marks_apply;
    return;
}

sub _new_entry ( $self, %entry ) {
    $entry{parent}       //= '';
    $entry{open}         //= 0;
    $entry{hidden}       //= 0;
    $entry{item_options} //= {};
    return \%entry;
}

sub insert ( $self, $index, @items ) {
    my @added;
    my $first_added;
    my $option_pairs =
           @items >= 2
        && @items % 2 == 0
        && defined( $items[0] )
        && !ref( $items[0] )
        && $items[0] =~ /\A-[A-Za-z]/
        && !grep { ref( $items[$_] ) } grep { $_ % 2 == 0 } 0 .. $#items;
    if ($option_pairs) {
        my %opts = @items;
        my $text = delete $opts{-text};
        $text = '' unless defined $text;
        my $itemtype     = delete $opts{-itemtype} // $self->_option ('-itemtype') // 'text';
        my $path         = $text;
        my %item_options = %opts;
        $item_options{-itemtype} = $itemtype;
        my $entry = $self->_new_entry (
            path         => $path,
            text         => $text,
            parent       => $self->_parent_for ( $path, [] ),
            item_options => \%item_options,
        );
        push @added, $entry;
    }
    else {
        for my $item (@items) {
            my $text  = ref($item) eq 'ARRAY' ? $item->[1] : $item;
            my $path  = ref($item) eq 'ARRAY' ? $item->[0] : $item;
            my $image = ref($item) eq 'ARRAY' ? $item->[2] : undef;
            push @added,
                $self->_new_entry (
                path   => $path,
                text   => $text,
                image  => $image,
                parent => $self->_parent_for ( $path, \@added ),
                );
        }
    }
    my $at;
    if ( $index eq 'end' ) {
        $at = scalar @{ $self->{_entries} };
        push @{ $self->{_entries} }, @added;
    }
    else {
        $at = $index =~ /\A-?\d+\z/ ? $index : scalar @{ $self->{_entries} };
        $at = 0                             if $at < 0;
        $at = scalar @{ $self->{_entries} } if $at > scalar @{ $self->{_entries} };
        splice @{ $self->{_entries} }, $at, 0, @added;
    }
    $self->_refresh;
    return $at;
}

sub addchild ( $self, $parent, @items ) {
    my $separator = $self->_option ('-separator') // '.';
    for my $text (@items) {
        my $path = length($parent) ? $parent . $separator . $text : $text;
        push @{ $self->{_entries} },
            $self->_new_entry ( path => $path, text => $text, parent => $parent );
    }
    $self->_refresh;
    return;
}

sub the_index {
    my $index = shift;
    return $index if defined($index) && $index =~ /\A-?\d+\z/;
    return 0;
}

sub delete ( $self, $operation, @args ) {
    if ( $operation eq 'all' ) {
        $self->{_entries} = [];
        $self->{_anchor}  = undef;
        $self->{_list}->delete ( 0, 'end' );
        $self->{_visible} = [];
        return;
    }
    if ( $operation eq 'offsprings' || $operation eq 'siblings' ) {
        my $entry = $self->_entry ( $args[0] ) or return;
        my $sep   = $self->_option ('-separator') // '.';
        if ( $operation eq 'offsprings' ) {
            my $prefix = $entry->{path} . $sep;
            $self->{_entries} =
                [ grep { index( $_->{path}, $prefix ) != 0 } @{ $self->{_entries} } ];
        }
        else {
            my $parent   = $entry->{parent};
            my @siblings = grep { $_->{parent} eq $parent && $_->{path} ne $entry->{path} }
                @{ $self->{_entries} };
            my %remove   = map { $_->{path} => 1 } @siblings;
            my @prefixes = map { $_->{path} . $sep } @siblings;
            $self->{_entries} = [
                grep {
                    my $path = $_->{path};
                    my $drop = $remove{$path};
                    if ( !$drop ) {
                        for my $prefix (@prefixes) {
                            if ( index( $path, $prefix ) == 0 ) {
                                $drop = 1;
                                last;
                            }
                        }
                    }
                    !$drop;
                } @{ $self->{_entries} }
            ];
        }
        $self->{_anchor} = undef;
        $self->{_list}->selectionClear ( 0, 'end' );
        $self->_refresh;
        return;
    }
    if ( $operation eq 'entry' ) {
        my $index = $self->_entry_index ( $args[0] );
        return unless defined($index);
        my $entry = splice @{ $self->{_entries} }, $index, 1;
        $self->{_list}->selectionClear ( 0, 'end' );
        $self->{_anchor} = undef;
        if ($entry) {
            for my $child ( @{ $self->{_entries} } ) {
                $child->{parent} = $entry->{parent} if $child->{parent} eq $entry->{path};
            }
        }
        $self->_refresh;
        return;
    }
    my $size = scalar @{ $self->{_entries} };
    return unless $size;
    my $from = $operation eq 'end' ? $size - 1 : $self->_entry_index ($operation);
    return unless defined($from);
    my $to = @args ? $self->_entry_index ( $args[0] ) : $from;
    return unless defined($to);
    ( $from, $to ) = ( $to, $from ) if $to < $from;
    $from = 0         if $from < 0;
    $to   = $size - 1 if $to >= $size;
    return if $from > $to;
    my @removed = splice @{ $self->{_entries} }, $from, $to - $from + 1;
    $self->{_list}->selectionClear ( 0, 'end' );
    $self->{_anchor} = undef;

    for my $entry (@removed) {
        for my $child ( @{ $self->{_entries} } ) {
            $child->{parent} = $entry->{parent} if $child->{parent} eq $entry->{path};
        }
    }
    $self->_refresh;
    return;
}

sub get ( $self, $index ) {
    return $self->entrycget ( $index, '-text' );
}

sub itemcget ( $self, $index, $option ) {
    return $self->entrycget ( $index, $option );
}

sub itemconfigure ( $self, @args ) {
    return $self->entryconfigure (@args);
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

sub _entry_type ( $self, $entry ) {
    return $entry->{item_options}{-itemtype} // $self->_option ('-itemtype') // 'text';
}

sub _entry_item_defaults ( $self, $entry ) {
    my ( %defaults, @order );
    for my $spec ( $self->_ditem_specs ( $self->_entry_type ($entry) ) ) {
        push @order, $spec->[0];
        $defaults{ $spec->[0] } = $spec->[3];
    }
    $defaults{-state} = undef;
    $defaults{-data}  = undef;
    return ( \%defaults, \@order );
}

sub _entry_value ( $self, $entry, $option ) {
    my ( $defaults, $order ) = $self->_entry_item_defaults ($entry);
    return $entry->{text} if $option eq '-text';
    return $entry->{item_options}{$option}
        if exists $entry->{item_options}{$option};
    if ( $self->{_image_mode} && ( $option eq '-image' || $option eq '-bitmap' ) ) {
        return $entry->{image} if defined $entry->{image} && $option eq '-image';
    }
    my $row = $entry->{visible_index};
    if (
        defined($row)
        && (   $self->{_image_mode}
            || !exists $defaults->{$option}
            || !defined $defaults->{$option}
            || $defaults->{$option} eq '' )
        )
    {
        my $value = eval { $self->{_list}->itemcget ( $row, $option ) };
        return $value unless $@;
    }
    return $defaults->{$option} if exists $defaults->{$option};
    if ( defined($row) ) {
        my $value = eval { $self->{_list}->itemcget ( $row, $option ) };
        return $value unless $@;
    }
    Carp::croak (qq{unknown option "$option"});
}

sub _entry_names ( $self, $entry ) {
    my ( $defaults, $order ) = $self->_entry_item_defaults ($entry);
    my @names = @{$order};
    unshift @names, '-text' unless grep { $_ eq '-text' } @names;
    my %seen = map { $_ => 1 } @names;
    for my $name ( sort keys %{ $entry->{item_options} } ) {
        next if $seen{$name}++;
        push @names, $name;
    }
    return @names;
}

sub _entry_option_row ( $self, $index, $entry, $option, $default_mode = 0 ) {
    my ( $defaults, $order ) = $self->_entry_item_defaults ($entry);
    my $clean   = $option =~ s/\A-//r;
    my $default = $default_mode && exists $defaults->{$option} ? $defaults->{$option} : '';
    return [ $option, $clean, ucfirst($clean), $default, $self->_entry_value ( $entry, $option ) ];
}

sub entrycget ( $self, $index, $option ) {
    my $entry = $self->_entry ($index) or return;
    return $self->_entry_value ( $entry, $option );
}

sub entryconfigure ( $self, $index, @args ) {
    my $entry = $self->_entry ($index) or return;
    if ( !@args ) {
        my @rows =
            map { $self->_entry_option_row ( $index, $entry, $_, 1 ) } $self->_entry_names ($entry);
        return Tk86::list_result ( \@rows );
    }
    return Tk86::list_result ( $self->_entry_option_row ( $index, $entry, $args[0], 0 ) )
        if @args == 1;
    Carp::croak ('TList entryconfigure requires option pairs') if @args % 2;
    my %args = @args;
    if ( exists $args{-text} ) {
        $entry->{text} = delete $args{-text};
    }
    for my $name ( keys %args ) {
        $entry->{item_options}{$name} = $args{$name};
    }
    $self->_refresh;
    return;
}

sub open ( $self, $index ) {
    my $entry = $self->_entry ($index) or return;
    $entry->{open} = 1;
    $self->_refresh;
    return;
}

sub close ( $self, $index ) {
    my $entry = $self->_entry ($index) or return;
    $entry->{open} = 0;
    $self->_refresh;
    return;
}

sub toggle ( $self, $index ) {
    my $entry = $self->_entry ($index) or return;
    $entry->{open} = $entry->{open} ? 0 : 1;
    $self->_refresh;
    return;
}

sub anchor ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_anchor} = undef;
        $self->{_list}->selectionClear ( 0, 'end' );
    }
    elsif ( $operation eq 'set' ) {
        my $index = $self->_entry_index ( $args[0] );
        $self->{_anchor} = $index;
        my $entry = $self->{_entries}[$index];
        if ( $entry && defined( $entry->{visible_index} ) ) {
            $self->{_list}->selectionAnchor ( $entry->{visible_index} );
            $self->{_list}->activate        ( $entry->{visible_index} );
        }
    }
    else {
        Carp::croak (qq{wrong option "$operation", must be clear or set});
    }
    return;
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        my @rows;
        if (@args) {
            my $first = $self->_entry_index ( $args[0] );
            my $last  = @args > 1 ? $self->_entry_index ( $args[1] ) : $first;
            for my $index ( $first .. $last ) {
                my $entry = $self->{_entries}[$index] or next;
                push @rows, $entry->{visible_index} if defined( $entry->{visible_index} );
            }
        }
        @rows = ( 0, 'end' ) unless @rows;
        $self->{_list}->selectionClear (@rows);
    }
    elsif ( $operation eq 'set' ) {
        my @rows;
        for my $arg (@args) {
            my $index = $self->_entry_index ($arg);
            my $entry = $self->{_entries}[$index] or next;
            push @rows, $entry->{visible_index} if defined( $entry->{visible_index} );
        }
        $self->{_list}->selectionSet (@rows);
        if ( @rows && !$self->{_image_mode} ) {
            $self->{_list}->selectionAnchor ( $rows[0] );
            $self->{_list}->activate        ( $rows[0] );
        }
    }
    elsif ( $operation eq 'includes' ) {
        my $index = $self->_entry_index ( $args[0] );
        my $entry = $self->{_entries}[$index] or return 0;
        return 0 unless defined( $entry->{visible_index} );
        return $self->{_list}->selectionIncludes ( $entry->{visible_index} );
    }
    else {
        Carp::croak (qq{unknown option "$operation": must be anchor, clear, includes or set});
    }
    return;
}

sub _selected_entries ($self) {
    my @rows = $self->{_list}->curselection;
    return map { $self->{_visible}[$_]{entry_index} } grep { $self->{_visible}[$_] } @rows;
}

sub _index_of_entry ( $self, $entry ) {
    return unless $entry;
    for my $index ( 0 .. $#{ $self->{_entries} } ) {
        return $index if $self->{_entries}[$index] == $entry;
    }
    return;
}

sub _entry_for_row ( $self, $row ) {
    return unless defined($row) && $row =~ /\A\d+\z/;
    return $self->{_visible}[$row];
}

sub _entry_at_y ( $self, $y ) {
    return unless defined($y);
    return $self->_entry_for_row ( $self->{_list}->Nearest ($y) );
}

sub _generate_drag_event ( $self, $event ) {
    my $list = $self->{_list} or return;
    eval { $list->eventGenerate ( $event, -when => 'now' ) };
    return;
}

sub _site_mark_clear ( $self, $entry ) {
    return unless $entry;
    my $row = $entry->{visible_index};
    return unless defined($row);
    my $list_size = eval { $self->{_list}->size } // 0;
    return unless $row >= 0 && $row < $list_size;
    eval {
        $self->{_list}->itemconfigure ( $row,
            -background => $entry->{item_options}{-background}
                // $self->{_list}->cget ('-background') );
    };
    return;
}

sub _site_marks_apply ($self) {
    my $list_size = eval { $self->{_list}->size } // 0;
    for my $spec ( [ _dragsite => '#e0e8ff' ], [ _dropsite => '#c8dcff' ], ) {
        my ( $name, $color ) = @{$spec};
        my $entry = $self->{$name} or next;
        next unless grep { $_ == $entry } @{ $self->{_entries} };
        my $row = $entry->{visible_index};
        next unless defined($row) && $row >= 0 && $row < $list_size;
        eval { $self->{_list}->itemconfigure ( $row, -background => $color ) };
    }
    return;
}

sub _button_press ( $self, $x, $y ) {
    return if $self->_disabled;
    my $entry = $self->_entry_at_y ($y) or return;
    $self->{_drag_entry}    = $entry;
    $self->{_drag_happened} = 0;
    return;
}

sub _drag_motion ( $self, $x, $y ) {
    return if $self->_disabled;
    my $source = $self->{_drag_entry}    or return;
    my $target = $self->_entry_at_y ($y) or return;
    $self->{_drag_happened} = 1;
    $self->{_dragsite}      = $source;
    my $old = $self->{_dropsite};
    return if $old && $old == $target;
    $self->{_dropsite} = $target;
    $self->_site_marks_apply;
    my ( $source_index, $target_index ) =
        ( $self->_index_of_entry ($source), $self->_index_of_entry ($target) );
    $self->_call_callback       ( $self->_option ('-dragcommand'), $source_index, $target_index, );
    $self->_generate_drag_event ('<<TListDrag>>');
    return;
}

sub _release_selection ( $self, $x, $y ) {
    return $self if $self->_disabled;
    my $source   = delete $self->{_drag_entry};
    my $happened = delete $self->{_drag_happened};
    if ( $source && $happened ) {
        my $target = $self->_entry_at_y ($y);
        $self->{_dropsite} = $target if $target;
        $self->_site_marks_apply;
        if ( $target && $target != $source ) {
            my ( $source_index, $target_index ) =
                ( $self->_index_of_entry ($source), $self->_index_of_entry ($target) );
            $self->_call_callback ( $self->_option ('-dropcommand'), $source_index,
                $target_index, );
            $self->_generate_drag_event ('<<TListDrop>>');
        }
    }
    return $self->_browse_selection;
}

sub dragsiteSet ( $self, $index ) {
    my $entry = $self->_entry ($index) or return;
    $self->_site_mark_clear ( $self->{_dragsite} ) if $self->{_dragsite};
    $self->{_dragsite} = $entry;
    $self->_site_marks_apply;
    return;
}

sub dragsiteClear ($self) {
    $self->_site_mark_clear ( $self->{_dragsite} ) if $self->{_dragsite};
    delete $self->{_dragsite};
    $self->_site_marks_apply;
    return;
}

sub dropsiteSet ( $self, $index ) {
    my $entry = $self->_entry ($index) or return;
    $self->_site_mark_clear ( $self->{_dropsite} ) if $self->{_dropsite};
    $self->{_dropsite} = $entry;
    $self->_site_marks_apply;
    return;
}

sub dropsiteClear ($self) {
    $self->_site_mark_clear ( $self->{_dropsite} ) if $self->{_dropsite};
    delete $self->{_dropsite};
    $self->_site_marks_apply;
    return;
}

sub selectAll ($self) {
    if ( $self->size ) {
        $self->{_list}->selectionSet ( 0, 'end' );
        $self->{_anchor} = 0;
    }
    return $self;
}

sub unselectAll ($self) {
    $self->selection ('clear');
    return $self;
}

sub getSelected ($self) {
    my @items = map { $self->{_entries}[$_]{text} } $self->_selected_entries;
    return wantarray ? @items : ( $items[0] // '' );
}

sub deleteSelected ($self) {
    $self->delete ($_) for reverse $self->_selected_entries;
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
    my $index = defined( $self->{_anchor} ) ? $self->{_anchor} : 'end';
    $self->insert ( $index, split /\n/, $text );
    return;
}

sub _sync_keyboard_selection ($self) {
    return $self if $self->_disabled;
    my @rows = $self->{_list}->curselection;
    return unless @rows;
    my $row = $self->{_list}->index ('active');
    $row = $rows[0] if !defined($row) || $row < 0;
    my $entry = $self->{_visible}[$row] or return;
    $self->{_anchor} = $entry->{entry_index};
    $self->{_list}->activate ($row);
    $self->_call_callback ( $self->{_browsecmd}, $entry->{entry_index}, $entry->{text} );
    return $self;
}

sub _move_to_visible_row ( $self, $row ) {
    my $count = $self->{_list}->size;
    return unless $count;
    $row = $count - 1 if $row eq 'end';
    $row = 0          if $row < 0;
    $row = $count - 1 if $row >= $count;
    $self->{_list}->selectionClear  ( 0, 'end' );
    $self->{_list}->selectionSet    ($row);
    $self->{_list}->selectionAnchor ($row);
    $self->{_list}->activate        ($row);
    $self->{_list}->see             ($row);
    return $self->_sync_keyboard_selection;
}

sub _browse_selection ($self) {
    return $self if $self->_disabled;
    my @selected = $self->_selected_entries;
    return unless @selected;
    my $index = $selected[0];
    my $entry = $self->{_entries}[$index];
    $self->_call_callback ( $self->{_browsecmd}, $index, $entry->{text} );
    return;
}

sub DirKey ( $self, $dir ) {
    my $anchor = $self->info ('anchor');
    my $new    = defined($anchor) ? $self->info ( $dir, $anchor ) : 0;
    $self->anchor ( 'set', $new );
    $self->see    ($new);
    return $new;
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

sub _browse_entry ( $self, $index ) {
    return unless defined($index);
    my $entry = $self->{_entries}[$index] or return;
    $self->_call_callback ( $self->{_browsecmd}, $index, $entry->{text} );
    return;
}

sub Button1 ( $self, $x = undef, $y = undef ) {
    return $self if $self->_disabled;
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    return $self unless defined($y);
    my $mode = $self->_option ('-selectmode') // 'browse';
    return $self if $mode eq 'dragdrop';
    my $viewport = $self->Subwidget ('listbox');
    if ($viewport) {
        my $takefocus = eval { $self->cget ('-takefocus') };
        $viewport->focus if defined($takefocus) && $takefocus ne '' && $takefocus ne '0';
    }
    my $index = $self->GetNearest ( $x // 0, $y );
    unless ( defined($index) ) {
        $self->selection ('clear') if $mode eq 'single' || $mode eq 'browse';
        return $self;
    }
    $self->_button_press ( $x // 0, $y );
    $self->anchor        ( 'set', $index );
    if ( $mode ne 'single' ) {
        $self->selection     ('clear');
        $self->selection     ( 'set', $index );
        $self->_browse_entry ($index);
    }
    return $self;
}

sub ShiftButton1 ( $self, $x = undef, $y = undef ) {
    return $self if $self->_disabled;
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    return $self unless defined($y);
    my $mode = $self->_option ('-selectmode') // 'browse';
    return $self unless $mode eq 'extended' || $mode eq 'multiple';
    my $to = $self->GetNearest ( $x // 0, $y );
    return $self unless defined($to);
    my $from = $self->{_anchor};
    if ( defined($from) ) {
        $self->selection ('clear');
        $self->selection ( 'set', $from, $to );
    }
    else {
        $self->anchor    ( 'set', $to );
        $self->selection ('clear');
        $self->selection ( 'set', $to );
    }
    return $self;
}

sub CtrlButton1 ( $self, $x = undef, $y = undef ) {
    return $self if $self->_disabled;
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    return $self unless defined($y);
    return $self unless ( $self->_option ('-selectmode') // 'browse' ) eq 'extended';
    my $to = $self->GetNearest ( $x // 0, $y );
    return $self           unless defined($to);
    $self->{_anchor} = $to unless defined $self->{_anchor};
    if ( $self->selection ( 'includes', $to ) ) {
        $self->selection ( 'clear', $to );
    }
    else {
        $self->selection ( 'set', $to );
    }
    $self->_browse_entry ($to);
    return $self;
}

sub Button1Motion ( $self, $x = undef, $y = undef ) {
    return $self if $self->_disabled;
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    return $self unless defined($y);
    $self->_drag_motion ( $x // 0, $y );
    my $mode = $self->_option ('-selectmode') // 'browse';
    return $self if $mode eq 'dragdrop';
    my $to = $self->GetNearest ( $x // 0, $y );
    return $self unless defined($to);
    if ( $mode eq 'single' ) {
        $self->anchor ( 'set', $to );
    }
    elsif ( $mode eq 'multiple' || $mode eq 'extended' ) {
        my $from = $self->{_anchor};
        if ( defined($from) ) {
            $self->selection ('clear');
            $self->selection ( 'set', $from, $to );
        }
        else {
            $self->anchor    ( 'set', $to );
            $self->selection ('clear');
            $self->selection ( 'set', $to );
        }
        $self->_browse_entry ($to);
    }
    return $self;
}

sub ButtonRelease1 ( $self, $x = undef, $y = undef ) {
    return $self if $self->_disabled;
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( defined($y) && ( $self->{_drag_entry} || $self->{_drag_happened} ) ) {
        return $self->_release_selection ( $x // 0, $y );
    }
    return $self unless defined($y);
    my $mode = $self->_option ('-selectmode') // 'browse';
    return $self if $mode eq 'dragdrop';
    my $to = $self->GetNearest ( $x // 0, $y );
    return $self unless defined($to);
    if ( $mode eq 'single' || $mode eq 'browse' ) {
        $self->anchor    ( 'set', $to );
        $self->selection ('clear');
        $self->selection ( 'set', $to );
    }
    elsif ( $mode eq 'multiple' || $mode eq 'extended' ) {
        $self->selection ( 'set', $to );
    }
    $self->_browse_entry ($to);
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

sub AutoScan ( $self, $x = undef, $y = undef ) {
    return $self if ( $self->_option ('-selectmode') // '' ) eq 'dragdrop';
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    return $self unless defined($x) && defined($y);
    my $viewport = $self->Subwidget ('listbox') or return $self;
    my $width    = $viewport->Width;
    my $height   = $viewport->Height;
    my $scrolled;
    if ( $y >= $height ) {
        $viewport->yview ( 'scroll', 1, 'units' );
        $scrolled = 1;
    }
    elsif ( $y < 0 ) {
        $viewport->yview ( 'scroll', -1, 'units' );
        $scrolled = 1;
    }
    elsif ( $x >= $width ) {
        $viewport->xview ( 'scroll', 2, 'units' );
        $scrolled = 1;
    }
    elsif ( $x < 0 ) {
        $viewport->xview ( 'scroll', -2, 'units' );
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

sub Double1 ( $self, $x = undef, $y = undef ) {
    return $self if $self->_disabled;
    ( $x, $y ) = $self->_event_coords ( $x, $y );
    if ( !defined($y) && defined($x) ) {
        $y = $x;
        $x = 0;
    }
    if ( defined($y) ) {
        my $index = $self->GetNearest ( $x // 0, $y );
        return $self unless defined($index);
        my $entry = $self->{_entries}[$index] or return $self;
        $self->anchor         ( 'set', $index ) unless defined $self->{_anchor};
        $self->selection      ( 'set', $index );
        $self->_call_callback ( $self->{_command}, $index, $entry->{text} );
        return $self;
    }
    return $self->_invoke_selection;
}

sub Next ($self) {
    return $self->yview ( 'scroll', 1, 'pages' );
}

sub Prior ($self) {
    return $self->yview ( 'scroll', -1, 'pages' );
}

sub GetNearest ( $self, @args ) {
    my $y = @args >= 2 ? $args[1] : $args[0];
    return unless defined($y);
    my $index = $self->nearest ( 0, $y );
    return unless defined($index);
    my $state = eval { $self->entrycget ( $index, '-state' ) };
    return $index if !defined($state) || $state ne 'disabled';
    return;
}

sub KeyboardBrowse ($self) {
    return $self if $self->_disabled;
    my $index = $self->info ('anchor');
    $index = 0 unless defined($index);
    my $entry = $self->{_entries}[$index] or return $self;
    $self->selection      ('clear');
    $self->selection      ( 'set', $index );
    $self->_call_callback ( $self->{_browsecmd}, $index, $entry->{text} );
    return $self;
}

sub KeyboardActivate ($self) {
    return $self if $self->_disabled;
    my $index = $self->info ('anchor');
    $index = 0 unless defined($index);
    my $entry = $self->{_entries}[$index] or return $self;
    $self->selection      ('clear');
    $self->selection      ( 'set', $index );
    $self->_call_callback ( $self->{_command}, $index, $entry->{text} );
    return $self;
}

sub _invoke_selection ($self) {
    return $self if $self->_disabled;
    my $index =
        @{ [ $self->_selected_entries ] } ? ( $self->_selected_entries )[0] : $self->{_anchor};
    return unless defined($index);
    my $entry = $self->{_entries}[$index] or return;
    $self->_call_callback ( $self->{_command}, $index, $entry->{text} );
    return;
}

sub info ( $self, $what, @args ) {
    $what = '' unless defined $what;
    if ( $what eq 'selection' ) {
        my @entries = $self->_selected_entries;
        return Tk86::list_result ( \@entries );
    }
    if ( $what eq 'anchor' ) {
        return $self->{_anchor} if defined $self->{_anchor};
        return;
    }
    if ( $what eq 'active' ) {
        my @rows = $self->{_list}->curselection;
        return unless @rows;
        return $self->{_visible}[ $rows[0] ]{entry_index};
    }
    if ( $what eq 'size' ) {
        return scalar @{ $self->{_entries} };
    }
    if ( $what eq 'up' || $what eq 'down' || $what eq 'left' || $what eq 'right' ) {
        my $index = $self->_entry_index ( $args[0] );
        return unless defined($index);
        my $size = scalar @{ $self->{_entries} };
        return $index unless $size;
        return $index - 1 if $what eq 'up'   && $index > 0;
        return $index + 1 if $what eq 'down' && $index + 1 < $size;
        return $index;
    }
    Carp::croak (qq{unknown option "$what": must be anchor or selection});
}

sub nearest ( $self, $x, $y ) {
    Carp::croak ('wrong # args: should be "... nearest x y"') unless defined $y;
    my $row = $self->{_list}->Nearest ($y);
    return unless defined($row);
    return $self->{_visible}[$row]{entry_index};
}

sub see ( $self, $index ) {
    my $entry = $self->_entry ($index) or return;
    $self->{_list}->See ( $entry->{visible_index} )
        if defined( $entry->{visible_index} );
    return;
}

sub xview ( $self, @args ) {
    return $self->{_list}->XView (@args);
}

sub yview ( $self, @args ) {
    return $self->{_list}->YView (@args);
}

sub size ($self) {
    return scalar @{ $self->{_entries} };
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
    $self->{_browsecmd}   = $custom{-browsecmd} if exists $custom{-browsecmd};
    $self->{_command}     = $custom{-command}   if exists $custom{-command};
    my %list_options;
    for my $name (
        qw(-selectmode -selectbackground -selectforeground -font -foreground -height -width
        -selectborderwidth -takefocus)
        )
    {
        $list_options{$name} = $custom{$name} if exists $custom{$name};
    }
    if ( $self->{_image_mode} ) {
        for my $name (qw(-padx -pady -selectborderwidth)) {
            $list_options{$name} = $custom{$name} if exists $custom{$name};
        }
    }
    $self->{_list}->configure (%list_options) if %list_options;
    $self->_apply_state                       if exists $custom{-state};
    $self->_sync_xdnd
        if $self->{_image_mode}
        && grep { exists $custom{$_} } qw(-xdndcommand -xdndexport);
    $self->_refresh
        if grep { exists $custom{$_} } qw(-indent -indicator -separator);
    Tk86::Widget::configure ( $self, %args ) if %args;
    $self->_propagate_color_options (@colors) if @colors;
    return $self;
}

sub cget ( $self, $option ) {
    $option = '-foreground' if $option eq '-fg';
    if ( $option eq '-xscrollcommand' || $option eq '-yscrollcommand' ) {
        return $self->{_options}{$option};
    }
    if ( exists $self->{_options}{$option} ) {
        return $self->{_options}{$option} if defined $self->{_options}{$option};
        my $value = eval { $self->{_list}->cget ($option) };
        return $value unless $@;
        return $self->{_options}{$option};
    }
    return Tk86::Widget::cget ( $self, $option );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -dragcmd -dragcommand -dropcmd -dropcommand -selectmode -selectbackground -selectforeground -selectborderwidth -font -foreground -fg -height -width -padx -pady -orient -state -data -sizecmd -takefocus -xscrollcommand -yscrollcommand -itemtype -separator -indent -indicator -xdndcommand -xdndexport )
);

sub _sync_xdnd ($self) {
    return unless $self->{_hlist};
    my $callback = $self->{_options}{-xdndcommand};
    if ( defined($callback) ) {
        my $backend = $self->{_list};
        $self->{_hlist}->configure (
            -xdndcommand => sub {
                my ( $widget, $text, $name ) = @_;
                my $index = $backend->index_of_name ($name);
                return unless defined($index);
                $self->_call_callback ( $callback, $text, $index );
                return;
            },
        );
    }
    else {
        $self->{_hlist}->configure ( -xdndcommand => undef );
    }
    $self->{_hlist}->configure ( -xdndexport => $self->{_options}{-xdndexport} )
        if exists $self->{_options}{-xdndexport};
    return;
}

package Tk86::TList::ImageBackend;
use v5.44;

sub _new ( $class, $hlist ) {
    return bless {
        hlist => $hlist,
        names => [],
    }, $class;
}

sub clear_rows ($self) {
    $self->{hlist}->delete ('all');
    $self->{names} = [];
    return;
}

sub add_row ( $self, $text, $image = undef ) {
    my $name = 'row' . scalar @{ $self->{names} };
    my %args = ( -text => $text );
    $args{-image} = $image if defined($image);
    $self->{hlist}->add ( $name, %args );
    push @{ $self->{names} }, $name;
    return;
}

sub delete ( $self, $first, $last = undef ) {
    if ( defined($last) && $last eq 'end' && $first == 0 ) {
        return $self->clear_rows;
    }
    return;
}

sub _name ( $self, $row ) {
    return unless defined($row);
    return $self->{names}[-1] if $row eq 'end';
    return $self->{names}[$row];
}

sub curselection ($self) {
    my @names = $self->{hlist}->selection ('get');
    my %index = map { $self->{names}[$_] => $_ } 0 .. $#{ $self->{names} };
    return CORE::sort { $a <=> $b } grep { defined($_) } map { $index{$_} } @names;
}

sub selectionSet ( $self, @rows ) {
    my @names;
    if ( @rows == 2 && $rows[0] == 0 && $rows[1] eq 'end' ) {
        @names = @{ $self->{names} };
    }
    else {
        @names = grep { defined($_) } map { $self->_name ($_) } @rows;
    }
    $self->{hlist}->selection ( 'set', @names );
    return;
}

sub selectionClear ( $self, @rows ) {
    if ( !@rows || ( @rows == 2 && $rows[0] == 0 && $rows[1] eq 'end' ) ) {
        $self->{hlist}->selection ('clear');
        return;
    }
    my @names = grep { defined($_) } map { $self->_name ($_) } @rows;
    $self->{hlist}->selection ( 'deselect', @names );
    return;
}

sub selectionIncludes ( $self, $row ) {
    my $name = $self->_name ($row) or return 0;
    return $self->{hlist}->selection ( 'includes', $name );
}

sub selectionAnchor ( $self, $row ) {
    my $name = $self->_name ($row) or return;
    $self->{hlist}->anchor ( 'set', $name );
    return;
}

sub activate ( $self, $row ) {
    return $self->selectionAnchor ($row);
}

sub see ( $self, $row ) {
    my $name = $self->_name ($row) or return;
    return $self->{hlist}->see ($name);
}

sub size ($self) { return scalar @{ $self->{names} } }

sub Nearest ( $self, $y ) {
    my $name = $self->{hlist}->nearest ($y);
    return unless defined($name);
    for my $index ( 0 .. $#{ $self->{names} } ) {
        return $index if $self->{names}[$index] eq $name;
    }
    return;
}

sub index_of_name ( $self, $name ) {
    return unless defined($name);
    for my $index ( 0 .. $#{ $self->{names} } ) {
        return $index if $self->{names}[$index] eq $name;
    }
    return;
}

sub index ( $self, $what = undef ) {
    return $self->{names}[$what]      if defined($what) && $what =~ /\A-?\d+\z/;
    return scalar @{ $self->{names} } if defined($what) && $what eq 'end';
    return -1 unless defined($what);
    my $name = $self->{hlist}->anchor ('set');
    return -1 unless defined($name);
    for my $index ( 0 .. $#{ $self->{names} } ) {
        return $index if $self->{names}[$index] eq $name;
    }
    return -1;
}

sub itemcget ( $self, $row, $option ) {
    my $name = $self->_name ($row) or return;
    return $self->{hlist}->itemCget ( $name, 0, $option );
}

sub itemconfigure ( $self, $row, @args ) {
    my $name = $self->_name ($row) or return $self;
    return $self->{hlist}->itemConfigure ( $name, 0, @args );
}

sub configure ( $self, %args ) {
    $self->{hlist}->configure (%args) if %args;
    return;
}

sub cget ( $self, $option ) {
    return $self->{hlist}->cget ($option);
}

sub XView ( $self, @args ) {
    return $self->{hlist}->Subwidget ('canvas')->xview (@args);
}

sub YView ( $self, @args ) {
    return $self->{hlist}->Subwidget ('canvas')->yview (@args);
}

package Tk86::TList;

sub index ( $self, $what = undef ) {
    my $size = scalar @{ $self->{_entries} };
    return 0 if !$size;
    if ( defined($what) && $what eq 'end' ) {
        return $size - 1;
    }
    if ( defined($what) && !ref($what) && $what !~ /\A-?\d+\z/ ) {
        for my $index ( 0 .. $#{ $self->{_entries} } ) {
            return $index if $self->{_entries}[$index]{path} eq $what;
        }
    }
    my $index = $self->_entry_index ($what);
    return 0         if !defined($index);
    return $size - 1 if $index >= $size;
    return $index < 0 ? 0 : $index;
}

sub dragsite ( $self, @args ) {
    Carp::croak ('wrong # args: should be "... dragsite option ?index?"') unless @args;
    my $first = shift @args;
    return $self->dragsiteClear if $first eq 'clear';
    return $self->dragsiteSet ( $args[0] // $first ) if $first eq 'set';
    Carp::croak (qq{wrong option "$first", must be clear or set});
}

sub dropsite ( $self, @args ) {
    Carp::croak ('wrong # args: should be "... dropsite option ?index?"') unless @args;
    my $first = shift @args;
    return $self->dropsiteClear if $first eq 'clear';
    return $self->dropsiteSet ( $args[0] // $first ) if $first eq 'set';
    Carp::croak (qq{wrong option "$first", must be clear or set});
}

use Tk86::Submethods (
    'delete'    => [qw(all entry offsprings siblings)],
    'info'      => [qw(anchor dragsite dropsite selection)],
    'selection' => [qw(clear get includes set)],
    'anchor'    => [qw(clear set)],
    'dragsite'  => [qw(clear set)],
    'dropsite'  => [qw(clear set)],
);

1;
