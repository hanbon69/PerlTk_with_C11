package Tk86::TextList;
use v5.44;
use Carp ();
use parent 'Tk86::ReindexedROText';
use Tk86 ();

my %META = (
    '-selectmode'         => [ 'selectMode',         'SelectMode',         'browse' ],
    '-takefocus'          => [ 'takeFocus',          'TakeFocus',          1 ],
    '-spacing3'           => [ undef,                undef,                3 ],
    '-insertwidth'        => [ undef,                undef,                0 ],
    '-borderwidth'        => [ 'borderWidth',        'BorderWidth',        2 ],
    '-background'         => [ undef,                undef,                undef ],
    '-foreground'         => [ undef,                undef,                undef ],
    '-selectbackground'   => [ 'selectBackground',   'Foreground',         '#c3c3c3' ],
    '-selectforeground'   => [ 'selectForeground',   'Background',         'Black' ],
    '-highlightthickness' => [ 'highlightThickness', 'HighlightThickness', 1 ],
    '-exportselection'    => [ 'exportSelection',    'ExportSelection',    1 ],
    '-state'              => [ 'state',              'State',              'normal' ],
    '-width'              => [ 'width',              'Width',              80 ],
    '-height'             => [ 'height',             'Height',             24 ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    return $self->SUPER::_custom_option_row ($option)
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my @out    = $self->SUPER::_merge_custom_option_rows (@rows);
    my %placed = map { $_->[0] => 1 } grep { ref($_) eq 'ARRAY' && defined $_->[0] } @out;
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub new ( $class, $parent, %args ) {
    $args{-state} //= 'normal';
    $args{-takefocus}   = 1 unless exists $args{-takefocus};
    $args{-spacing3}    = 3 unless exists $args{-spacing3};
    $args{-insertwidth} = 0 unless exists $args{-insertwidth};
    $args{-borderwidth} = 2
        unless exists $args{-borderwidth} || exists $args{-bd};
    $args{-background} = '#d9d9d9'
        unless exists $args{-background} || exists $args{-bg};
    my $selectmode = delete $args{-selectmode} // 'browse';
    my $self       = $class->SUPER::new ( $parent, %args );
    $self->{_selection}  = {};
    $self->{_selectmode} = $selectmode;
    $self->bindtags (
        [
            ref($self), 'Tk86TextList', $self->{_path},
            Tk86::invoke ( 'winfo', 'toplevel', $self->{_path} ), 'all'
        ]
    );
    $self->bind ( '<ButtonPress-1>',     sub { return $self->_button1 } );
    $self->bind ( '<Up>',                sub { return $self->_move_active (-1) } );
    $self->bind ( '<Down>',              sub { return $self->_move_active (1) } );
    $self->bind ( '<Control-Home>',      sub { return $self->_move_active_to (0) } );
    $self->bind ( '<Control-End>',       sub { return $self->_move_active_to ('end') } );
    $self->bind ( '<space>',             sub { return $self->_select_active } );
    $self->bind ( '<Control-slash>',     sub { return $self->selectAll } );
    $self->bind ( '<Control-backslash>', sub { return $self->unselectAll } );
    $self->bind ( '<<Copy>>',            sub { return $self->clipboardCopy } );
    $self->bind ( '<<Cut>>',             sub { return $self->clipboardCut } );
    $self->bind ( '<<Paste>>',           sub { return $self->clipboardPaste } );
    $self->bind ( '<<SelectAll>>',       sub { return $self->selectAll } );
    $self->bind ( '<<Clear>>',           sub { return $self->deleteSelected } );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class;
}

sub cget ( $self, $option ) {
    return $self->{_selectmode} if $option eq '-selectmode';
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && $args[0] eq '-selectmode' ) {
        return Tk86::list_result (
            [ '-selectmode', 'selectMode', 'SelectMode', 'browse', $self->{_selectmode} ] );
    }
    if ( @args > 1 && @args % 2 == 0 ) {
        my %args = @args;
        if ( exists $args{-selectmode} ) {
            $self->{_selectmode} = delete $args{-selectmode};
            @args = %args;
        }
        $self->SUPER::configure (@args) if @args;
        return wantarray ? () : [];
    }
    return $self->SUPER::configure (@args);
}

sub _text ( $self, $method, @args ) {
    return Tk86::Text::_dispatch ( $self, $method, @args );
}

sub _line_count ($self) {
    my $index  = $self->_text ( 'index', 'end-1c' );
    my ($line) = split /\./, $index;
    my $last   = $self->_text ( 'get', "$line.0", "$line.0 lineend" );
    return 0 if $line == 1 && !( defined($last) && length($last) );
    return ( defined($last) && length($last) ) ? $line : $line - 1;
}

sub size ($self) {
    return $self->_line_count;
}

sub insert ( $self, $index, @elements ) {
    Carp::croak ('TextList insert requires an index') unless defined($index);
    my $count   = scalar @elements;
    my $at_line = $index eq 'end' ? $self->size : $index + 0;
    my $text    = join( "\n", @elements ) . "\n";
    my $at      = $index eq 'end' ? 'end-1c' : ( $index + 1 ) . '.0';
    $self->_text ( 'insert', $at, $text );
    if ($count) {
        my %shifted;
        for my $key ( keys %{ $self->{_selection} } ) {
            my $new = $key >= $at_line ? $key + $count : $key;
            $shifted{$new} = 1;
        }
        $self->{_selection} = \%shifted;
        if ( defined( $self->{_active} ) && $self->{_active} >= $at_line ) {
            $self->{_active} += $count;
        }
    }
    return 0;
}

sub delete ( $self, $first, $last = undef ) {
    return unless defined($first);
    $last //= $first;
    my $size       = $self->size;
    my $first_line = $first eq 'end' ? $size - 1 : $first + 0;
    my $last_line  = $last eq 'end'  ? $size - 1 : $last + 0;
    my $count      = $last_line - $first_line + 1;
    $count = 0 if $count < 0;
    my $from = $first eq 'end' ? 'end-1c linestart' : ( $first + 1 ) . '.0';
    my $to   = $last eq 'end'  ? 'end'              : ( $last + 1 ) . '.0 lineend + 1 char';
    $self->_text ( 'delete', $from, $to );
    my %kept;

    for my $key ( keys %{ $self->{_selection} } ) {
        next if $key >= $first_line && $key <= $last_line;
        my $new = $key > $last_line ? $key - $count : $key;
        $kept{$new} = 1;
    }
    $self->{_selection} = \%kept;
    if ( defined( $self->{_active} ) ) {
        if (   $self->{_active} >= $first_line
            && $self->{_active} <= $last_line )
        {
            my $remaining = $self->size;
            $self->{_active} = $first_line < $remaining ? $first_line : undef;
        }
        elsif ( $self->{_active} > $last_line ) {
            $self->{_active} -= $count;
        }
    }
    return;
}

sub get ( $self, $first, $last = undef ) {
    return unless defined($first);
    my $start = $self->index ($first);
    my $end   = defined($last) ? $self->index ($last) : $start;
    return unless defined($start) && defined($end);
    my @items;
    for my $line ( $start .. $end ) {
        push @items,
            $self->_text ( 'get', ( $line + 1 ) . '.0 linestart', ( $line + 1 ) . '.0 lineend' );
    }
    return @items;
}

sub index ( $self, $index = undef ) {
    return undef unless defined($index);
    $index = 0 if $index =~ /\A-?\d+\z/ && $index < 0;
    my $target = $index =~ /\A-?\d+\z/ ? ( $index + 1 ) . '.0' : $index;
    my $value  = $self->_text ( 'index', $target );
    my ($line) = split /\./, $value;
    return $line - 1;
}

sub bbox ( $self, $index ) {
    return $self->_text ( 'bbox', ( $index + 1 ) . '.0' );
}

sub see ( $self, $index ) {
    $self->_text ( 'see', ( $index + 1 ) . '.0' );
    return;
}

sub activate ( $self, $index ) {
    my $line = ( $index + 1 ) . '.0';
    $self->_text ( 'tag', 'remove', 'active', '1.0', 'end' );
    $self->_text ( 'tag', 'add',    'active', $line, "$line lineend" );
    $self->{_active} = $index;
    return;
}

sub deleteChar ( $self, $index1, $index2 = undef ) {
    $index2 //= $index1 . ' +1c';
    $self->_text ( 'delete', $index1, $index2 );
    return;
}

sub getChar   ( $self, @args ) { return $self->_text ( 'get',   @args ) }
sub indexChar ( $self, @args ) { return $self->_text ( 'index', @args ) }

sub insertChar ( $self, @args ) {
    $self->_text ( 'insert', @args );
    return;
}

sub selectionAnchor ( $self, $element ) {
    my $line = ( $self->index ($element) + 1 ) . '.0';
    $self->_text ( 'mark', 'set', 'anchor', $line );
    return;
}

sub tagAdd ( $self, $tag, $element1, $element2 = undef ) {
    $element1 = ( $self->index ($element1) + 1 ) . '.0';
    my $last = defined($element2) ? ( $self->index ($element2) + 1 ) : undef;
    $element2 = defined($last) ? "$last.0 lineend +1c" : "$element1 lineend +1c";
    $self->_text ( 'tag', 'add', $tag, $element1, $element2 );
    return;
}

sub tagRemove ( $self, $tag, $element1, $element2 = undef ) {
    $element1 = ( $self->index ($element1) + 1 ) . '.0';
    my $last = defined($element2) ? ( $self->index ($element2) + 1 ) : undef;
    $element2 = defined($last) ? "$last.0 lineend +1c" : "$element1 lineend +1c";
    $self->_text ( 'tag', 'remove', $tag, $element1, $element2 );
    return;
}

sub tagNextRange ( $self, $tag, $element1, $element2 = undef ) {
    my $start = ( $self->index ($element1) + 1 ) . '.0';
    my $end =
        defined($element2)
        ? ( $self->index ($element2) + 1 ) . '.0 lineend +1c'
        : "$start lineend +1c";
    my ($index) = $self->_text ( 'tag', 'nextrange', $tag, $start, $end );
    return unless defined($index) && length($index);
    my ($line) = split /\./, $index;
    return $line - 1;
}

sub tagPrevRange ( $self, $tag, $element1, $element2 = undef ) {
    my $start = ( $self->index ($element1) + 1 ) . '.0';
    my $end =
        defined($element2)
        ? ( $self->index ($element2) + 1 ) . '.0'
        : '1.0';
    my ($index) = $self->_text ( 'tag', 'prevrange', $tag, $start, $end );
    return unless defined($index) && length($index);
    my ($line) = split /\./, $index;
    return $line - 1;
}

sub tagAddChar ( $self, @args ) {
    $self->_text ( 'tag', 'add', @args );
    return;
}

sub tagRemoveChar ( $self, @args ) {
    $self->_text ( 'tag', 'remove', @args );
    return;
}

sub tagNextRangeChar( $self, @args ) {
    return $self->_text ( 'tag', 'nextrange', @args );
}

sub tagPrevRangeChar( $self, @args ) {
    return $self->_text ( 'tag', 'prevrange', @args );
}

sub markSet ( $self, $mark, $element ) {
    my $line = ( $self->index ($element) + 1 ) . '.0';
    $self->_text ( 'mark', 'set', $mark, $line );
    return;
}

sub markNext ( $self, $element ) {
    my $line = ( $self->index ($element) + 1 ) . '.0';
    return $self->_text ( 'mark', 'next', $line );
}

sub markPrevious ( $self, $element ) {
    my $line = ( $self->index ($element) + 1 ) . '.0';
    return $self->_text ( 'mark', 'previous', $line );
}

sub markSetChar ( $self, @args ) {
    $self->_text ( 'mark', 'set', @args );
    return;
}

sub markNextChar ( $self, @args ) {
    return $self->_text ( 'mark', 'next', @args );
}

sub markPreviousChar ( $self, @args ) {
    return $self->_text ( 'mark', 'previous', @args );
}

sub SetList ( $self, @items ) {
    $self->delete ( 0, 'end' );
    $self->{_selection} = {};
    $self->{_active}    = undef;
    $self->_text ( 'tag', 'remove', 'active', '1.0', 'end' )
        if $self->size;
    $self->insert ( 'end', @items );
    return 0;
}

sub UpDown ( $self, $amount ) {
    $self->_move_active ($amount);
    return;
}

sub Cntrl_Home ($self) {
    $self->_move_active_to (0);
    return;
}

sub Cntrl_End ($self) {
    $self->_move_active_to ('end');
    return;
}

sub Cntrl_backslash ($self) {
    my $mode = $self->cget ('-selectmode');
    if ( $mode ne 'browse' ) {
        $self->unselectAll;
        return;
    }
    return '';
}

sub SelectAll ($self) { return $self->selectAll }
sub Cancel    ($self) { return $self->unselectAll }

sub curselection ($self) {
    my @ranges = Tk86::splitList ( $self->_text ( 'tag', 'ranges', 'sel' ) );
    my %selected;
    while (@ranges) {
        my $first        = shift @ranges;
        my $last         = shift @ranges;
        my ($first_line) = split /\./, $first;
        my ($last_line)  = split /\./, $last;
        $last_line-- if $last =~ /\.0\z/ && $last_line > $first_line;
        $selected{ $_ - 1 } = 1 for $first_line .. $last_line;
    }
    my @result = sort { $a <=> $b } keys %selected;
    return wantarray ? @result : scalar @result;
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->_text ( 'tag', 'remove', 'sel', '1.0', 'end' );
        $self->{_selection} = {};
    }
    elsif ( $operation eq 'set' ) {
        my ( $first, $last ) = @args;
        $last //= $first;
        my $first_line = ( $first + 1 ) . '.0';
        my $last_line  = ( $last + 1 ) . '.0';
        $self->_text ( 'tag', 'remove', 'sel', '1.0',       'end' );
        $self->_text ( 'tag', 'add',    'sel', $first_line, "$last_line lineend" );
        $self->{_selection} = { map { $_ => 1 } $first .. $last };
    }
    elsif ( $operation eq 'includes' ) {
        my $wanted = $args[0];
        return scalar grep { $_ == $wanted } $self->curselection;
    }
    elsif ( $operation eq 'get' ) {
        return $self->curselection;
    }
    return;
}

sub selectionSet ( $self, @args ) { return $self->selection ( 'set', @args ) }

sub selectionClear ( $self, $element1 = undef, $element2 = undef ) {
    if ( !defined($element1) ) {
        $self->selection ('clear');
        return;
    }
    my $first = $self->index ($element1);
    my $last  = defined($element2) ? $self->index ($element2) : $first;
    return unless defined($first) && defined($last);
    my $start = ( $first + 1 ) . '.0';
    my $end   = ( $last + 1 ) . '.0 lineend +1c';
    $self->_text ( 'tag', 'remove', 'sel', $start, $end );
    delete $self->{_selection}{$_}
        for grep { $_ >= $first && $_ <= $last } keys %{ $self->{_selection} // {} };
    return;
}

sub selectionIncludes ( $self, @args ) {
    return $self->selection ( 'includes', @args );
}

sub selectAll ($self) {
    my $size = $self->size;
    $self->selection ( 'set', 0, $size - 1 ) if $size;
    return;
}

sub unselectAll ($self) {
    $self->selection ('clear');
    return;
}

sub getSelected ($self) {
    my @items = map { $self->get ($_) } $self->selection ('get');
    return wantarray ? @items : $items[0];
}

sub deleteSelected ($self) {
    $self->delete ($_) for reverse $self->selection ('get');
    return '';
}

sub clipboardCopy ($self) {
    my @items = $self->getSelected;
    return unless @items;
    $self->clipboardSet ( '--', join( "\n", @items ) );
    return $items[0];
}

sub clipboardCut ($self) {
    my $value = $self->clipboardCopy;
    return unless defined($value);
    $self->deleteSelected;
    return $value;
}

sub clipboardPaste ($self) {
    my $text = eval { $self->clipboardGet };
    return unless defined($text) && length($text);
    $self->insert ( 'end', split /\n/, $text );
    return;
}

sub _toggle_selection_element ( $self, $element ) {
    return unless defined($element);
    $element += 0;
    my $line = ( $element + 1 ) . '.0';
    if ( exists $self->{_selection}{$element} ) {
        delete $self->{_selection}{$element};
        $self->_text ( 'tag', 'remove', 'sel', $line, "$line lineend" );
    }
    else {
        $self->{_selection}{$element} = 1;
        $self->_text ( 'tag', 'add', 'sel', $line, "$line lineend" );
    }
    return $self;
}

sub BeginSelect ( $self, $element ) {
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'multiple' ) {
        $self->_toggle_selection_element ($element);
    }
    else {
        $self->selectionClear;
        $self->selectionSet    ($element);
        $self->selectionAnchor ($element);
        $self->{_previous_element} = $element;
    }
    my $takefocus = eval { $self->cget ('-takefocus') };
    $self->focus if defined($takefocus) && $takefocus;
    return;
}

sub Motion ( $self, $element ) {
    return
        if defined( $self->{_previous_element} )
        && $element == $self->{_previous_element};
    if ( !@{ [ $self->curselection ] } ) {
        $self->activate        ($element);
        $self->selectionSet    ($element);
        $self->selectionAnchor ($element);
        $self->{_previous_element} = $element;
        return;
    }
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'browse' ) {
        $self->selectionClear;
        $self->selectionSet ($element);
        $self->{_previous_element} = $element;
        return $element;
    }
    elsif ( $mode eq 'extended' ) {
        my $anchor = $self->index ('anchor');
        $anchor = $element if !defined($anchor) || $anchor < 0;
        my ( $first, $last ) =
            $element < $anchor ? ( $element, $anchor ) : ( $anchor, $element );
        $self->selectionSet ( $first, $last );
        $self->{_previous_element} = $element;
        return $element;
    }
    return '';
}

sub BeginExtend ( $self, $element ) {
    if ( !@{ [ $self->curselection ] } ) {
        $self->activate        ($element);
        $self->selectionSet    ($element);
        $self->selectionAnchor ($element);
        $self->{_previous_element} = $element;
        return;
    }
    if ( $self->cget ('-selectmode') eq 'extended' ) {
        my $anchor = $self->index ('anchor');
        if ( defined($anchor) && $anchor >= 0 && $self->selectionIncludes ($anchor) ) {
            return $self->Motion ($element);
        }
    }
    return '';
}

sub BeginToggle ( $self, $element ) {
    return '' unless $self->cget ('-selectmode') eq 'extended';
    $self->selectionAnchor           ($element);
    $self->_toggle_selection_element ($element);
    $self->{_previous_element} = $element;
    return;
}

sub ExtendUpDown ( $self, $amount = 1 ) {
    return unless $self->cget ('-selectmode') eq 'extended';
    my $active = $self->{_active} // $self->index ('insert');
    my $target = $active + $amount;
    $self->activate ($target);
    $self->see      ($target);
    return $self->Motion ($target);
}

sub DataExtend ( $self, $element ) {
    my $mode = $self->cget ('-selectmode');
    if ( $mode eq 'extended' ) {
        $self->activate ($element);
        $self->see      ($element);
        my $anchor = $self->index ('anchor');
        if ( defined($anchor) && $anchor >= 0 && $self->selectionIncludes ($anchor) ) {
            return $self->Motion ($element);
        }
        return '';
    }
    elsif ( $mode eq 'multiple' ) {
        $self->activate ($element);
        $self->see      ($element);
        return;
    }
    return '';
}

sub AutoScan ( $self, $x, $y ) {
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
    my $after = $self->repeat ( 50, [ $self, 'AutoScan', $x, $y ] );
    $self->{_autoscan} = $after;
    return $after;
}

sub ButtonRelease_1 ( $self, $element = undef ) {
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

sub _move_active_to ( $self, $index ) {
    my $last = $self->size - 1;
    return if $last < 0;
    $index = $last if $index eq 'end';
    $index = $last if $index > $last;
    $index = 0     if $index < 0;
    $self->selection ( 'set', $index );
    $self->activate  ($index);
    $self->see       ($index);
    return $self;
}

sub _move_active ( $self, $delta ) {
    my $index = $self->{_active} // $self->index ('insert');
    return $self->_move_active_to ( $index + $delta );
}

sub _select_active ($self) {
    my $index = $self->{_active} // $self->index ('insert');
    $self->selection ( 'set', $index );
    $self->activate  ($index);
    return $self;
}

sub _button1 ($self) {
    my $index = $self->index ('insert');
    $self->selection ( 'set', $index );
    $self->activate  ($index);
    return;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw(-selectmode -takefocus -spacing3 -insertwidth -borderwidth) );

1;
