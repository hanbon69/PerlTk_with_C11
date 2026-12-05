package Tk::Tk86::TList;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Ev        ();
use Tk::Tk86::Listbox   ();
use Tk::Tk86::Scrollbar ();

my %DEFAULT = (
    -selectmode       => 'browse',
    -selectbackground => undef,
    -selectforeground => undef,
    -font             => undef,
    -foreground       => undef,
    -height           => undef,
    -width            => undef,
    -itemtype         => 'text',
    -separator        => '.',
    -indent           => 2,
    -indicator        => 1,
    -browsecmd        => undef,
    -command          => undef,
);

sub _options_from_args ($args) {
    my %options = %DEFAULT;
    for my $name ( keys %DEFAULT ) {
        $options{$name} = delete $args->{$name} if exists $args->{$name};
    }
    return \%options;
}

sub new ( $class, $parent, %args ) {
    my $options      = _options_from_args ( \%args );
    my $self         = $class->_create ( $parent, 'frame', 'tlist', %args );
    my %list_options = ( -selectmode => $options->{-selectmode} );
    for my $name (qw(-selectbackground -selectforeground -font -foreground -height -width)) {
        $list_options{$name} = $options->{$name} if defined $options->{$name};
    }
    my $list = Tk::Tk86::Listbox->new   ( $self, %list_options );
    my $sbar = Tk::Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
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
    $list->bind ( '<ButtonRelease-1>', sub { return $self->_browse_selection } );
    $list->bind ( '<Double-Button-1>', sub { return $self->_invoke_selection } );
    $list->bind ( '<Return>',          sub { return $self->_invoke_selection } );
    return $self;
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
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
    $list->delete ( 0, 'end' );
    for my $row ( 0 .. $#visible ) {
        my $entry = $visible[$row];
        $entry->{visible_index} = $row;
        $entry->{entry_index}   = $entry_index{ $entry->{path} } // 0;
        my $prefix = ' ' x ( $entry->{depth} * $indent );
        my $glyph  = '';
        if ( $indicator && $entry->{has_children} ) {
            $glyph = $entry->{open} ? '-' : '+';
        }
        $list->insert ( 'end', $prefix . $glyph . $entry->{text} );
        $list->itemconfigure ( $row, %{ $entry->{item_options} } )
            if $entry->{item_options} && %{ $entry->{item_options} };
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
    for my $item (@items) {
        my $text = ref($item) eq 'ARRAY' ? $item->[1] : $item;
        my $path = ref($item) eq 'ARRAY' ? $item->[0] : $item;
        push @added,
            $self->_new_entry (
            path   => $path,
            text   => $text,
            parent => $self->_parent_for ( $path, \@added ),
            );
    }
    if ( $index eq 'end' ) {
        push @{ $self->{_entries} }, @added;
    }
    else {
        my $at = $index =~ /\A-?\d+\z/ ? $index : scalar @{ $self->{_entries} };
        $at = 0                             if $at < 0;
        $at = scalar @{ $self->{_entries} } if $at > scalar @{ $self->{_entries} };
        splice @{ $self->{_entries} }, $at, 0, @added;
    }
    $self->_refresh;
    return;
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
    my $index =
          $operation eq 'entry'
        ? $self->_entry_index ( $args[0] )
        : $self->_entry_index ($operation);
    return unless defined($index);
    my $entry = splice @{ $self->{_entries} }, $index, 1;
    $self->{_list}->selectionClear ( 0, 'end' );
    $self->{_anchor} = undef;
    if ($entry) {
        for my $child ( @{ $self->{_entries} } ) {
            $child->{parent} = $entry->{parent} if $child->{parent} eq $entry->{path};
        }
        $self->{_anchor} = undef if defined( $self->{_anchor} ) && $self->{_anchor} == $index;
    }
    $self->_refresh;
    return;
}

sub entrycget ( $self, $index, $option ) {
    my $entry = $self->_entry ($index) or return;
    return $entry->{text} if $option eq '-text';
    my $row = $entry->{visible_index};
    if ( defined($row) ) {
        return $self->{_list}->itemcget ( $row, $option );
    }
    return $entry->{item_options}{$option};
}

sub entryconfigure ( $self, $index, %args ) {
    my $entry = $self->_entry ($index) or return;
    if ( exists $args{-text} ) {
        $entry->{text} = delete $args{-text};
    }
    for my $name ( keys %args ) {
        $entry->{item_options}{$name} = $args{$name};
    }
    $self->_refresh;
    return $self;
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
            $self->{_list}->selectionSet ( $entry->{visible_index} );
            $self->{_list}->activate     ( $entry->{visible_index} );
        }
    }
    return $self->{_anchor};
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
        $self->{_anchor} = $self->_entry_index ( $args[0] ) if @args;
        $self->{_list}->selectionSet (@rows);
    }
    elsif ( $operation eq 'get' ) {
        return $self->_selected_entries;
    }
    elsif ( $operation eq 'includes' ) {
        my $index = $self->_entry_index ( $args[0] );
        my $entry = $self->{_entries}[$index] or return 0;
        return 0 unless defined( $entry->{visible_index} );
        return $self->{_list}->selectionIncludes ( $entry->{visible_index} );
    }
    return;
}

sub _selected_entries ($self) {
    my @rows = $self->{_list}->curselection;
    return map { $self->{_visible}[$_]{entry_index} } grep { $self->{_visible}[$_] } @rows;
}

sub _browse_selection ($self) {
    my @selected = $self->_selected_entries;
    return unless @selected;
    my $index = $selected[0];
    my $entry = $self->{_entries}[$index];
    $self->_call_callback ( $self->{_browsecmd}, $index, $entry->{text} );
    return;
}

sub _invoke_selection ($self) {
    my $index =
        @{ [ $self->_selected_entries ] } ? ( $self->_selected_entries )[0] : $self->{_anchor};
    return unless defined($index);
    my $entry = $self->{_entries}[$index] or return;
    $self->_call_callback ( $self->{_command}, $index, $entry->{text} );
    return;
}

sub info ( $self, $what, @args ) {
    if ( $what eq 'selection' ) {
        return $self->_selected_entries;
    }
    if ( $what eq 'anchor' || $what eq 'dragsite' || $what eq 'dropsite' ) {
        return $self->{_anchor} if defined $self->{_anchor};
        my @selected = $self->_selected_entries;
        return $selected[0] // 0;
    }
    return;
}

sub nearest ( $self, $y ) {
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
    $self->{_browsecmd}   = $custom{-browsecmd} if exists $custom{-browsecmd};
    $self->{_command}     = $custom{-command}   if exists $custom{-command};
    my %list_options;
    for my $name (
        qw(-selectmode -selectbackground -selectforeground -font -foreground -height -width))
    {
        $list_options{$name} = $custom{$name} if exists $custom{$name};
    }
    $self->{_list}->configure (%list_options) if %list_options;
    $self->_refresh
        if grep { exists $custom{$_} } qw(-indent -indicator -separator);
    Tk::Tk86::Widget::configure ( $self, %args ) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    if ( exists $self->{_options}{$option} ) {
        return $self->{_options}{$option} if defined $self->{_options}{$option};
        my $value = eval { $self->{_list}->cget ($option) };
        return $value unless $@;
        return $self->{_options}{$option};
    }
    return Tk::Tk86::Widget::cget ( $self, $option );
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -selectmode -selectbackground -selectforeground -font -foreground -height -width -itemtype -separator -indent -indicator )
);

1;
