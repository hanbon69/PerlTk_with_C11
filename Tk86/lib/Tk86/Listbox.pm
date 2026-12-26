package Tk86::Listbox;
use v5.44;
use parent 'Tk86::CoreWidget';
use Tk86 ();

my %META = (
    '-activestyle'         => [ 'activeStyle',         'ActiveStyle',        'underline' ],
    '-background'          => [ 'background',          'Background',         '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',        2 ],
    '-cursor'              => [ 'cursor',              'Cursor',             '' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground', '#a3a3a3' ],
    '-exportselection'     => [ 'exportSelection',     'ExportSelection',    1 ],
    '-font'                => [ 'font',                'Font',               'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',         'Black' ],
    '-height'              => [ 'height',              'Height',             10 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-relief'              => [ 'relief',              'Relief',              'sunken' ],
    '-selectbackground'    => [ 'selectBackground',    'Foreground',          '#c3c3c3' ],
    '-selectborderwidth'   => [ 'selectBorderWidth',   'BorderWidth',         1 ],
    '-selectforeground'    => [ 'selectForeground',    'Background',          'Black' ],
    '-selectmode'          => [ 'selectMode',          'SelectMode',          'browse' ],
    '-setgrid'             => [ 'setGrid',             'SetGrid',             0 ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-width'               => [ 'width',               'Width',               20 ],
    '-xscrollcommand'      => [ 'xScrollCommand',      'ScrollCommand',       '' ],
    '-yscrollcommand'      => [ 'yScrollCommand',      'ScrollCommand',       '' ],
    '-listvariable'        => [ 'listVariable',        'Variable',            '' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-cursor -takefocus -xscrollcommand -yscrollcommand -listvariable) };
}

sub _core_defaults {
    return (
        -activestyle       => 'underline',
        -background        => '#d9d9d9',
        -borderwidth       => 2,
        -font              => 'Helvetica -12 bold',
        -foreground        => 'Black',
        -highlightcolor    => 'Black',
        -selectborderwidth => 1,
        -selectforeground  => 'Black',
    );
}

my %ALIASES = (
    activate          => ['activate'],
    Activate          => ['activate'],
    bbox              => ['bbox'],
    BBox              => ['bbox'],
    CurSelection      => ['curselection'],
    delete            => ['delete'],
    Delete            => ['delete'],
    Get               => ['get'],
    Index             => ['index'],
    index             => ['index'],
    Insert            => ['insert'],
    insert            => ['insert'],
    itemcget          => ['itemcget'],
    itemCget          => ['itemcget'],
    itemconfigure     => ['itemconfigure'],
    itemConfigure     => ['itemconfigure'],
    nearest           => ['nearest'],
    Nearest           => ['nearest'],
    scan              => ['scan'],
    scanDragto        => [ 'scan', 'dragto' ],
    scanDragTo        => [ 'scan', 'dragto' ],
    scanMark          => [ 'scan', 'mark' ],
    see               => ['see'],
    See               => ['see'],
    selection         => ['selection'],
    selectionAnchor   => [ 'selection', 'anchor' ],
    selectionClear    => [ 'selection', 'clear' ],
    selectionIncludes => [ 'selection', 'includes' ],
    selectionSet      => [ 'selection', 'set' ],
    size              => ['size'],
    Size              => ['size'],
    xview             => ['xview'],
    XView             => ['xview'],
    xviewMoveto       => [ 'xview', 'moveto' ],
    xviewScroll       => [ 'xview', 'scroll' ],
    yview             => ['yview'],
    YView             => ['yview'],
    yviewMoveto       => [ 'yview', 'moveto' ],
    yviewScroll       => [ 'yview', 'scroll' ],
);

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $self->bind ( '<<Cut>>',   sub { $self->clipboardCut } );
    $self->bind ( '<<Paste>>', sub { $self->clipboardPaste } );
    $self->bind ( '<<Clear>>', sub { $self->deleteSelected } );
    return $self;
}

sub curselection ($self) {
    my @values = Tk86::splitList ( $self->_invoke_parts ('curselection') );
    return Tk86::list_result ( \@values );
}

sub get ( $self, @indices ) {
    my $value = $self->_invoke_parts ( 'get', @indices );
    return $value if @indices == 1;
    return Tk86::list_result ($value);
}

sub activate { my $self = shift; return $self->_dispatch_void ( 'activate', @_ ); }
sub delete   { my $self = shift; return $self->_dispatch_void ( 'delete',   @_ ); }
sub insert   { my $self = shift; return $self->_dispatch_void ( 'insert',   @_ ); }
sub scan     { my $self = shift; return $self->_dispatch_void ( 'scan',     @_ ); }
sub see      { my $self = shift; return $self->_dispatch_void ( 'see',      @_ ); }

sub itemcget ( $self, @args ) {
    return Tk86::list_result ( scalar $self->_dispatch ( 'itemcget', @args ) );
}

sub itemconfigure ( $self, @args ) {
    return $self->_dispatch_void ( 'itemconfigure', @args ) if @args >= 3;
    return $self->_dispatch      ( 'itemconfigure', @args );
}

sub selection ( $self, @args ) {
    if ( defined( $args[0] ) && $args[0] eq 'includes' ) {
        return $self->_dispatch ( 'selection', @args );
    }
    return $self->_dispatch_void ( 'selection', @args );
}

sub SetList ( $self, @items ) {
    $self->delete ( 0, 'end' );
    $self->insert ( 'end', @items );
    return;
}

sub selectAll ($self) {
    $self->selectionSet ( 0, 'end' );
    return;
}

sub SelectAll ($self) {
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'single' || $mode eq 'browse' ) {
        $self->selectionClear ( 0, 'end' );
        $self->selectionSet   ('active');
    }
    else {
        $self->selectionSet ( 0, 'end' );
    }
    $self->eventGenerate ('<<ListboxSelect>>');
    return;
}

sub UpDown ( $self, $amount = 1 ) {
    $self->_require_alive;
    my $active = $self->index ('active');
    $active = 0 if !defined($active) || $active eq '';
    $self->activate ( $active + $amount );
    $self->see      ('active');
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'browse' ) {
        $self->selectionClear ( 0, 'end' );
        $self->selectionSet   ('active');
        $self->eventGenerate  ('<<ListboxSelect>>');
    }
    elsif ( $mode eq 'extended' ) {
        $self->selectionClear  ( 0, 'end' );
        $self->selectionSet    ('active');
        $self->selectionAnchor ('active');
        $self->eventGenerate   ('<<ListboxSelect>>');
    }
    return;
}

sub BeginSelect ( $self, $element ) {
    $self->_require_alive;
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'multiple' ) {
        if ( $self->selectionIncludes ($element) ) {
            $self->selectionClear ($element);
        }
        else {
            $self->selectionSet ($element);
        }
    }
    else {
        $self->{_motion_snapshot} = [ $self->curselection ];
        $self->selectionClear  ( 0, 'end' );
        $self->selectionSet    ($element);
        $self->selectionAnchor ($element);
        $self->{_motion_prev} = $element;
    }
    $self->focus if $self->cget ('-takefocus');
    $self->eventGenerate ('<<ListboxSelect>>');
    return;
}

sub Motion ( $self, $element ) {
    $self->_require_alive;
    return if defined( $self->{_motion_prev} ) && $element == $self->{_motion_prev};
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'browse' ) {
        $self->selectionClear ( 0, 'end' );
        $self->selectionSet   ($element);
        $self->{_motion_prev} = $element;
        $self->eventGenerate ('<<ListboxSelect>>');
    }
    elsif ( $mode eq 'extended' ) {
        $self->{_motion_snapshot} //= [ $self->curselection ];
        if ( !defined( $self->{_motion_prev} ) ) {
            $self->selectionSet ($element);
            $self->{_motion_prev} = $element;
        }
        $self->selectionClear ( 'anchor', $self->{_motion_prev} );
        $self->selectionClear ( 'anchor', $element );
        $self->selectionSet   ( 'anchor', $element );
        $self->{_motion_prev} = $element;
        $self->eventGenerate ('<<ListboxSelect>>');
    }
    return;
}

sub BeginExtend ( $self, $element ) {
    $self->_require_alive;
    if ( $self->cget ('-selectmode') eq 'extended' && $self->selectionIncludes ('anchor') ) {
        $self->Motion ($element);
    }
    else {
        $self->BeginSelect ($element);
    }
    return;
}

sub BeginToggle ( $self, $element ) {
    $self->_require_alive;
    return unless $self->cget ('-selectmode') eq 'extended';
    $self->{_motion_snapshot} //= [ $self->curselection ];
    $self->selectionAnchor ($element);
    if ( $self->selectionIncludes ($element) ) {
        $self->selectionClear ($element);
    }
    else {
        $self->selectionSet ($element);
    }
    $self->{_motion_prev} = $element;
    $self->eventGenerate ('<<ListboxSelect>>');
    return;
}

sub ExtendUpDown ( $self, $amount = 1 ) {
    $self->_require_alive;
    return unless $self->cget ('-selectmode') eq 'extended';
    my $active = $self->index ('active');
    $active = 0 if !defined($active) || $active eq '';
    my $target = $active + $amount;
    $self->activate ($target);
    $self->see      ('active');
    my $anchor = $self->index ('anchor');

    if ( !defined($anchor) || $anchor eq '' ) {
        $self->selectionSet ($target);
        return;
    }
    $self->selectionClear ( $anchor,  $target );
    $self->selectionClear ( 'anchor', $target );
    $self->selectionSet   ( 'anchor', $target );
    $self->{_motion_prev} = $target;
    $self->eventGenerate ('<<ListboxSelect>>');
    return;
}

sub DataExtend ( $self, $element ) {
    $self->_require_alive;
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'extended' ) {
        $self->activate ($element);
        $self->see      ($element);
        if ( $self->selectionIncludes ('anchor') ) {
            $self->Motion ($element);
        }
    }
    elsif ( $mode eq 'multiple' ) {
        $self->activate ($element);
        $self->see      ($element);
    }
    return;
}

sub Cancel ($self) {
    $self->_require_alive;
    return
        if $self->cget ('-selectmode') ne 'extended' || !defined( $self->{_motion_prev} );
    my $first = $self->index ('anchor');
    my $last  = $self->{_motion_prev};
    ( $first, $last ) = ( $last, $first ) if $first > $last;
    $self->selectionClear ( $first, $last );
    if ( my $snapshot = $self->{_motion_snapshot} ) {
        for my $index ( @{$snapshot} ) {
            $self->selectionSet ($index);
        }
    }
    delete $self->{_motion_prev};
    delete $self->{_motion_snapshot};
    $self->eventGenerate ('<<ListboxSelect>>');
    return;
}

sub Cntrl_Home ($self) {
    $self->_require_alive;
    $self->activate       (0);
    $self->see            (0);
    $self->selectionClear ( 0, 'end' );
    $self->selectionSet   (0);
    $self->eventGenerate  ('<<ListboxSelect>>');
    return;
}

sub Cntrl_End ($self) {
    $self->_require_alive;
    $self->activate       ('end');
    $self->see            ('end');
    $self->selectionClear ( 0, 'end' );
    $self->selectionSet   ('end');
    $self->eventGenerate  ('<<ListboxSelect>>');
    return;
}

sub Cntrl_backslash ($self) {
    $self->_require_alive;
    if ( $self->cget ('-selectmode') ne 'browse' ) {
        $self->selectionClear ( 0, 'end' );
        $self->eventGenerate  ('<<ListboxSelect>>');
    }
    return;
}

sub AutoScan ( $self, $x, $y ) {
    $self->_require_alive;
    my $height = $self->Height;
    my $width  = $self->Width;
    if ( $y >= $height ) {
        $self->yview ( 'scroll', 1, 'units' );
    }
    elsif ( $y < 0 ) {
        $self->yview ( 'scroll', -1, 'units' );
    }
    elsif ( $x >= $width ) {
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
    $self->Motion ( $self->index ( '@' . $x . ',' . $y ) );
    $self->{_autoscan}->cancel if $self->{_autoscan};
    $self->{_autoscan} = $self->repeat ( 50, [ $self, 'AutoScan', $x, $y ] );
    return;
}

sub ButtonRelease_1 ( $self, $element = undef ) {
    $self->_require_alive;
    if ( !defined($element) ) {
        my $event = $self->XEvent or return;
        my $xy    = eval { $event->xy };
        $xy = '@' . $event->x . ',' . $event->y
            if !defined($xy) && defined( eval { $event->x } );
        $element = $self->index ($xy) if defined($xy);
    }
    $self->{_autoscan}->cancel if $self->{_autoscan};
    delete $self->{_autoscan};
    $self->activate ($element) if defined($element);
    return;
}

sub xyIndex ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    if ( !defined($y) ) {
        my $event = $self->XEvent or return;
        ( $x, $y ) = ( $event->x, $event->y );
    }
    return $self->index ( '@' . $x . ',' . $y );
}

sub clipEvents ($self) {
    return qw(Copy);
}

sub unselectAll ($self) {
    $self->selectionClear ( 0, 'end' );
    return;
}

sub getSelected ($self) {
    my @items = map { $self->get ($_) } $self->curselection;
    return wantarray ? @items : $items[0];
}

sub deleteSelected ($self) {
    $self->delete ($_) for reverse $self->curselection;
    return;
}

sub BalloonInfo ( $self, $balloon, $x, $y, @options ) {
    my $index = $self->index ( '@' . $x . ',' . $y );
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        next if $@;
        if ( $option =~ /\A-(?:statusmsg|balloonmsg)\z/ && ref($info) eq 'ARRAY' ) {
            $balloon->Subclient ($index);
            return defined( $info->[$index] ) ? $info->[$index] : '';
        }
        return $info if defined($info);
    }
    return;
}

sub clipboardPaste ($self) {
    my $index = $self->index ('active') || 0;
    my $text  = eval { $self->clipboardGet };
    return unless defined($text);
    $self->insert ( $index++, $_ ) for split /\n/, $text;
    return;
}

sub TIEARRAY {
    my ( $class, $object, %options ) = @_;
    return bless { OBJECT => \$object, OPTION => \%options }, $class;
}

sub TIESCALAR {
    my ( $class, $object, %options ) = @_;
    return bless { OBJECT => \$object, OPTION => \%options }, $class;
}

sub FETCH {
    my $handle = shift;
    my $list   = ${ $handle->{OBJECT} };
    my %option = %{ $handle->{OPTION} // {} };
    if (@_) {
        return $list->get (shift);
    }
    my @selected    = $list->curselection;
    my $return_type = $option{ReturnType};
    if ( defined($return_type) && $return_type eq 'index' ) {
        return [@selected];
    }
    if ( defined($return_type) && $return_type eq 'both' ) {
        my %result;
        $result{$_} = $list->get ($_) for @selected;
        return \%result;
    }
    return [ map { $list->get ($_) } @selected ];
}

sub FETCHSIZE {
    my $handle = shift;
    return ${ $handle->{OBJECT} }->size;
}

sub STORE {
    my ( $handle, @args ) = @_;
    my $list   = ${ $handle->{OBJECT} };
    my %option = %{ $handle->{OPTION} // {} };
    if ( @args == 1 ) {
        my $selected = $args[0];
        $list->selectionClear ( 0, 'end' );
        my $return_type = $option{ReturnType};
        if ( defined($return_type) && $return_type eq 'index' && ref($selected) eq 'ARRAY' ) {
            for my $index ( @{$selected} ) {
                $list->selectionSet ($index) if defined($index) && $index < $list->size;
            }
        }
        elsif ( defined($return_type) && $return_type eq 'both' && ref($selected) eq 'HASH' ) {
            for my $index ( keys %{$selected} ) {
                $list->selectionSet ($index)
                    if $selected->{$index} eq $list->get ($index);
            }
        }
        elsif ( ref($selected) eq 'ARRAY' ) {
            my %wanted = map { $_ => 1 } @{$selected};
            my $size   = $list->size;
            for my $index ( 0 .. $size - 1 ) {
                $list->selectionSet ($index) if $wanted{ $list->get ($index) };
            }
        }
        return;
    }
    my ( $index, $value ) = @args;
    my $size = $list->size;
    if ( defined($index) && $index <= $size ) {
        $list->delete ($index);
        $list->insert ( $index, $value );
    }
    elsif ( defined($index) ) {
        $list->insert ( $index, $value );
    }
    else {
        $list->insert ( 'end', $value );
    }
    return;
}

sub CLEAR {
    my $handle = shift;
    ${ $handle->{OBJECT} }->delete ( 0, 'end' );
    return;
}

sub EXTEND { return }

sub PUSH {
    my ( $handle, @items ) = @_;
    ${ $handle->{OBJECT} }->insert ( 'end', @items );
    return;
}

sub POP {
    my $handle = shift;
    my $list   = ${ $handle->{OBJECT} };
    my $value  = $list->get ('end');
    $list->delete ('end');
    return $value;
}

sub SHIFT {
    my $handle = shift;
    my $list   = ${ $handle->{OBJECT} };
    my $value  = $list->get (0);
    $list->delete (0);
    return $value;
}

sub UNSHIFT {
    my ( $handle, @items ) = @_;
    ${ $handle->{OBJECT} }->insert ( 0, @items );
    return;
}

sub DELETE {
    my ( $handle, @indices ) = @_;
    my $list  = ${ $handle->{OBJECT} };
    my $value = @indices == 1 ? $list->get ( $indices[0] ) : [ $list->get (@indices) ];
    $list->delete (@indices);
    return $value;
}

sub EXISTS {
    my ( $handle, $index ) = @_;
    my $list = ${ $handle->{OBJECT} };
    return undef unless defined($index) && $index >= 0 && $index < $list->size;
    return 1;
}

sub SPLICE {
    my ( $handle, @args ) = @_;
    my $list = ${ $handle->{OBJECT} };
    my $size = $list->size;
    my ( $offset, $length, @replacement ) = @args;
    $offset //= 0;
    $offset += $size if $offset < 0;
    $offset = 0 if $offset < 0;
    $length = $size - $offset unless defined($length);
    my $end = $offset + $length - 1;
    my @removed;

    if ( $offset < $size && $length > 0 ) {
        my @values = $list->get ( $offset, $end );
        @removed = @values;
        $list->delete ( $offset, $end );
    }
    $list->insert ( $offset, @replacement ) if @replacement;
    return wantarray ? @removed : $removed[-1];
}

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk86::invoke_list ( $self->{_path}, @{$command},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

sub bbox {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'bbox', @_ ) );
}

sub xview {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'xview', @_ ) );
}

sub yview {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'yview', @_ ) );
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

1;
