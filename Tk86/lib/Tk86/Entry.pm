package Tk86::Entry;
use v5.44;
use parent 'Tk86::CoreWidget';
use Tk86 ();

my %ALIASES = (
    bbox             => ['bbox'],
    Delete           => ['delete'],
    delete           => ['delete'],
    Get              => ['get'],
    get              => ['get'],
    ICursor          => ['icursor'],
    icursor          => ['icursor'],
    Index            => ['index'],
    index            => ['index'],
    Insert           => ['insert'],
    insert           => ['insert'],
    scan             => ['scan'],
    scanDragTo       => [ 'scan', 'dragto' ],
    scanMark         => [ 'scan', 'mark' ],
    selection        => ['selection'],
    selectionAdjust  => [ 'selection', 'adjust' ],
    selectionAnchor  => [ 'selection', 'anchor' ],
    selectionClear   => [ 'selection', 'clear' ],
    selectionFrom    => [ 'selection', 'from' ],
    selectionPresent => [ 'selection', 'present' ],
    selectionRange   => [ 'selection', 'range' ],
    selectionTo      => [ 'selection', 'to' ],
    validate         => ['validate'],
    XView            => ['xview'],
    xview            => ['xview'],
    xviewMoveto      => [ 'xview', 'moveto' ],
    xviewScroll      => [ 'xview', 'scroll' ],
);

my %META = (
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         2 ],
    '-cursor'              => [ 'cursor',              'Cursor',              'xterm' ],
    '-disabledbackground'  => [ 'disabledBackground',  'DisabledBackground',  '#d9d9d9' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground',  '#a3a3a3' ],
    '-exportselection'     => [ 'exportSelection',     'ExportSelection',     1 ],
    '-font'                => [ 'font',                'Font',                'Helvetica -12' ],
    '-foreground'          => [ 'foreground',          'Foreground',          'Black' ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-insertbackground'    => [ 'insertBackground',    'Foreground',          'Black' ],
    '-insertborderwidth'   => [ 'insertBorderWidth',   'BorderWidth',         0 ],
    '-insertofftime'       => [ 'insertOffTime',       'OffTime',             300 ],
    '-insertontime'        => [ 'insertOnTime',        'OnTime',              600 ],
    '-insertwidth'         => [ 'insertWidth',         'InsertWidth',         2 ],
    '-invalidcommand'      => [ 'invalidCommand',      'InvalidCommand',      '' ],
    '-justify'             => [ 'justify',             'Justify',             'left' ],
    '-readonlybackground'  => [ 'readonlyBackground',  'ReadonlyBackground',  '#d9d9d9' ],
    '-relief'              => [ 'relief',              'Relief',              'sunken' ],
    '-selectbackground'    => [ 'selectBackground',    'Foreground',          '#c3c3c3' ],
    '-selectborderwidth'   => [ 'selectBorderWidth',   'BorderWidth',         1 ],
    '-selectforeground'    => [ 'selectForeground',    'Background',          'Black' ],
    '-show'                => [ 'show',                'Show',                undef ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-validate'            => [ 'validate',            'Validate',            'none' ],
    '-validatecommand'     => [ 'validateCommand',     'ValidateCommand',     undef ],
    '-width'               => [ 'width',               'Width',               20 ],
    '-xscrollcommand'      => [ 'xScrollCommand',      'ScrollCommand',       '' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 }
            qw(-invalidcommand -show -takefocus -textvariable -validatecommand -xscrollcommand) };
}

sub _core_defaults {
    return (
        -background        => '#d9d9d9',
        -borderwidth       => 2,
        -foreground        => 'Black',
        -font              => 'Helvetica -12',
        -highlightcolor    => 'Black',
        -insertbackground  => 'Black',
        -selectborderwidth => 1,
        -selectforeground  => 'Black',
    );
}

sub _option_aliases {
    my ($self) = @_;
    my $aliases = $self->SUPER::_option_aliases;
    return {
        %{$aliases},
        '-vcmd'   => '-validatecommand',
        '-invcmd' => '-invalidcommand',
    };
}

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    $mw->bindClass ( $class, '<Escape>', '%W selection clear' );
    return $class;
}

sub delete  { my $self = shift; return $self->_dispatch_void ( 'delete',  @_ ); }
sub icursor { my $self = shift; return $self->_dispatch_void ( 'icursor', @_ ); }
sub insert  { my $self = shift; return $self->_dispatch_void ( 'insert',  @_ ); }
sub scan    { my $self = shift; return $self->_dispatch_void ( 'scan',    @_ ); }

sub selection ( $self, @args ) {
    if ( defined( $args[0] ) && $args[0] eq 'present' ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'selection', @args ) );
    }
    return $self->_dispatch_void ( 'selection', @args );
}

sub xview ( $self, @args ) {
    return $self->_dispatch_void ( 'xview', @args ) if @args;
    return Tk86::list_result ( scalar $self->_dispatch ('xview') );
}

sub wordstart ( $self, $position = undef ) {
    $self->_require_alive;
    my $text = $self->get;
    $position = $self->index ('insert') - 1 unless defined($position);
    return 0 if !defined($position) || $position <= 0;
    $text = substr( $text, 0, $position );
    $text =~ s/\S*$//;
    return length($text);
}

sub wordend ( $self, $position = undef ) {
    $self->_require_alive;
    my $text = $self->get;
    my $end  = length($text);
    $position = $self->index ('insert') unless defined($position);
    return $end if !defined($position) || $position >= $end;
    my $tail = substr( $text, $position );
    $tail =~ s/^(?:(?=\s)\s*|(?=\S)\S*)//x;
    return $end - length($tail);
}

sub deltainsert ( $self, $delta ) {
    return $self->index ('insert') + $delta;
}

sub SeeInsert ($self) {
    $self->_require_alive;
    $self->xview ('insert');
    return;
}

sub Backspace ($self) {
    $self->_require_alive;
    if ( $self->selectionPresent ) {
        $self->deleteSelected;
        return;
    }
    my $index = $self->index ('insert') - 1;
    $self->delete ($index) if $index >= 0;
    return;
}

sub Transpose ($self) {
    $self->_require_alive;
    my $insert = $self->index ('insert');
    $insert++ if $insert < $self->index ('end');
    my $first = $insert - 2;
    return if $first < 0;
    my $text = $self->get;
    my $new  = substr( $text, $insert - 1, 1 ) . substr( $text, $first, 1 );
    $self->delete ( $first, $insert );
    $self->insert ( 'insert', $new );
    $self->SeeInsert;
    return;
}

sub Paste ($self) {
    $self->_require_alive;
    $self->clipboardPaste;
    return;
}

sub getSelected ($self) {
    $self->_require_alive;
    return unless $self->selectionPresent;
    my $text  = $self->get;
    my $start = $self->index ('sel.first');
    my $end   = $self->index ('sel.last');
    return substr( $text, $start, $end - $start );
}

sub KeySelect ( $self, $new ) {
    $self->_require_alive;
    if ( !$self->selectionPresent ) {
        $self->selectionFrom ('insert');
        $self->selectionTo   ($new);
    }
    else {
        $self->selectionAdjust ($new);
    }
    $self->icursor ($new);
    $self->SeeInsert;
    return;
}

sub Insert ( $self, @args ) {
    $self->_require_alive;
    if ( @args >= 2 ) {
        $self->_dispatch_void ( 'insert', @args );
        return;
    }
    my $string = $args[0];
    return unless defined($string) && length($string);
    my $insert = $self->index ('insert');
    my $inside = eval {
        my $first = $self->index ('sel.first');
        my $last  = $self->index ('sel.last');
               defined($first)
            && defined($last)
            && $first <= $insert
            && $last >= $insert;
    };
    $self->deleteSelected if $inside;
    $self->insert ( 'insert', $string );
    $self->SeeInsert;
    return;
}

sub Delete ( $self, @args ) {
    $self->_require_alive;
    if (@args) {
        $self->_dispatch_void ( 'delete', @args );
        return;
    }
    if ( $self->selectionPresent ) {
        $self->deleteSelected;
        return;
    }
    $self->delete ('insert');
    return;
}

sub Button1 ( $self, $x, $y = undef ) {
    $self->_require_alive;
    $self->{_select_mode} = 'char';
    $self->{_mouse_moved} = 0;
    $self->{_press_x}     = $x;
    $self->icursor       ( $self->ClosestGap ($x) );
    $self->selectionFrom ('insert');
    $self->selectionClear;
    $self->focus if $self->cget ('-state') ne 'disabled';
    return;
}

sub MouseSelect ( $self, $x, $mode = undef ) {
    $self->_require_alive;
    $self->{_select_mode} = $mode if defined($mode);
    my $current = $self->index ( $self->ClosestGap ($x) );
    return unless defined($current);
    my $anchor = $self->index ('anchor');
    return unless defined($anchor);
    $self->{_press_x} //= $x;
    if ( $current != $anchor || abs( $self->{_press_x} - $x ) >= 3 ) {
        $self->{_mouse_moved} = 1;
    }
    my $select_mode = $self->{_select_mode};
    return unless $select_mode;
    if ( $select_mode eq 'char' ) {
        if ( $self->{_mouse_moved} ) {
            if ( $current < $anchor ) {
                $self->selectionTo ($current);
            }
            else {
                $self->selectionTo ( $current + 1 );
            }
        }
    }
    elsif ( $select_mode eq 'word' ) {
        if ( $current < $anchor ) {
            $self->selectionRange ( $self->wordstart ($current), $self->wordend ( $anchor - 1 ) );
        }
        else {
            $self->selectionRange ( $self->wordstart ($anchor), $self->wordend ($current) );
        }
    }
    elsif ( $select_mode eq 'line' ) {
        $self->selectionRange ( 0, 'end' );
    }
    return;
}

sub Shift_1 ( $self, $x ) {
    $self->_require_alive;
    $self->{_select_mode} = 'char';
    $self->selectionAdjust ( '@' . $x );
    return;
}

sub Control_1 ( $self, $x ) {
    $self->_require_alive;
    $self->icursor ( '@' . $x );
    return;
}

sub Button_2 ( $self, $x, $y = 0 ) {
    $self->_require_alive;
    $self->scan ( 'mark', $x );
    $self->{_scan_x}      = $x;
    $self->{_scan_y}      = $y;
    $self->{_mouse_moved} = 0;
    return;
}

sub B2_Motion ( $self, $x, $y = undef ) {
    $self->_require_alive;
    $self->{_scan_x} = $x unless defined( $self->{_scan_x} );
    if ( abs( $x - $self->{_scan_x} ) > 2 ) {
        $self->{_mouse_moved} = 1;
    }
    $self->scan ( 'dragto', $x );
    return;
}

sub ButtonRelease_2 ($self) {
    $self->_require_alive;
    unless ( $self->{_mouse_moved} ) {
        my $selected = eval { $self->SelectionGet };
        if ( defined($selected) && length($selected) ) {
            $self->insert ( 'insert', $selected );
            $self->SeeInsert;
        }
    }
    return;
}

sub Button1Release ($self) {
    $self->_require_alive;
    $self->{_autoscan}->cancel if $self->{_autoscan};
    delete $self->{_autoscan};
    return;
}

sub tabFocus ($self) {
    $self->_require_alive;
    $self->selectionRange ( 0, 'end' );
    $self->icursor        ('end');
    $self->focus;
    return;
}

sub Motion ( $self, $x, $y = undef ) {
    $self->_require_alive;
    $self->{_motion_x} = $x;
    $self->MouseSelect ($x);
    return;
}

sub AutoScan ( $self, $x ) {
    $self->_require_alive;
    my $width = $self->Width;
    if ( $x >= $width ) {
        $self->xview ( 'scroll', 2, 'units' );
    }
    elsif ( $x < 0 ) {
        $self->xview ( 'scroll', -2, 'units' );
    }
    else {
        $self->{_autoscan}->cancel if $self->{_autoscan};
        delete $self->{_autoscan};
        return;
    }
    $self->MouseSelect ($x);
    $self->{_autoscan}->cancel if $self->{_autoscan};
    $self->{_autoscan} = $self->repeat ( 50, [ $self, 'AutoScan', $x ] );
    return;
}

sub ClosestGap ( $self, $x ) {
    $self->_require_alive;
    my $position = $self->index ( '@' . $x );
    my @bbox     = Tk86::splitList ( eval { $self->bbox ($position) } // '' );
    return $position unless @bbox >= 3;
    return $x - $bbox[0] < $bbox[2] / 2 ? $position : $position + 1;
}

sub SetCursor ( $self, $position ) {
    $self->_require_alive;
    $self->icursor ($position);
    $self->selectionClear;
    $self->SeeInsert;
    return;
}

sub InsertSelection ($self) {
    $self->_require_alive;
    my $selection = $self->getSelected;
    return unless defined($selection) && length($selection);
    my $insert    = $self->index ('insert');
    my $sel_first = eval { $self->index ('sel.first') };
    my $sel_last  = eval { $self->index ('sel.last') };
    $self->deleteSelected
        if defined($sel_first)
        && defined($sel_last)
        && $sel_first <= $insert
        && $sel_last >= $insert;
    $self->insert ( 'insert', $selection );
    $self->SeeInsert;
    return;
}

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk86::invoke_list ( $self->{_path}, @{$command},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

sub _normalize_command_row ($row) {
    return $row unless ref($row) eq 'ARRAY' && @{$row} >= 5;
    my $option = defined( $row->[0] ) ? lc( $row->[0] ) : '';
    if ( $option eq '-validatecommand' || $option eq '-vcmd' ) {
        $row->[3] = undef;
        $row->[4] = undef
            if defined( $row->[4] ) && !ref( $row->[4] ) && $row->[4] eq '';
    }
    elsif ( $option eq '-invalidcommand' || $option eq '-invcmd' ) {
        $row->[3] = '' unless defined $row->[3];
        $row->[4] = undef
            if defined( $row->[4] ) && !ref( $row->[4] ) && $row->[4] eq '';
    }
    return $row;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        if (wantarray) {
            my @rows = $self->SUPER::configure (@args);
            _normalize_command_row ($_) for @rows;
            return @rows;
        }
        my $rows = $self->SUPER::configure (@args);
        if ( ref($rows) eq 'ARRAY' ) {
            _normalize_command_row ($_) for @{$rows};
        }
        return $rows;
    }
    if ( @args == 1 ) {
        if (wantarray) {
            my @row = $self->SUPER::configure ( $args[0] );
            _normalize_command_row ( \@row );
            return @row;
        }
        my $row = $self->SUPER::configure ( $args[0] );
        _normalize_command_row ($row) if ref($row) eq 'ARRAY';
        return $row;
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    my $value = $self->SUPER::cget ($option);
    my $lc    = defined($option) ? lc($option) : '';
    if (   $lc eq '-validatecommand'
        || $lc eq '-vcmd'
        || $lc eq '-invalidcommand'
        || $lc eq '-invcmd' )
    {
        return undef
            if defined($value) && !ref($value) && $value eq '';
    }
    return $value;
}

1;
