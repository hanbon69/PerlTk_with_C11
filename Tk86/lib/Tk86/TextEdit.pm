package Tk86::TextEdit;
use v5.44;
use parent 'Tk86::TextUndo';
use Tk86     ();
use Tk86::Ev ();

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    Tk86::Text::_bind_text_class_actions ( $class, $mw, 0 );
    for my $spec (
        [ '<F5>', 'IndentSelectedLines' ],
        [ '<F6>', 'UnindentSelectedLines' ],
        [ '<F7>', 'CommentSelectedLines' ],
        [ '<F8>', 'UncommentSelectedLines' ],
        )
    {
        my ( $sequence, $method ) = @{$spec};
        $mw->bindClass (
            $class,
            $sequence,
            [
                sub {
                    my ( $command, $path ) = @_;
                    my $widget = $mw->_find_widget ($path);
                    $widget->$method if $widget && $widget->can ($method);
                    return;
                },
                Tk86::Ev->new ('W'),
            ]
        );
    }
    return $class;
}

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    $self->InitObject;
    return $self;
}

sub InitObject ($self) {
    $self->SUPER::InitObject;
    $self->{INDENT_STRING}               = "\t";
    $self->{LINE_COMMENT_STRING}         = '#';
    $self->{GUI_CALLBACK_ARRAY_REF}      = [];
    $self->{GUI_CALLBACK_ARRAY_INDEX}    = 0;
    $self->{UPDATE_WIDGET_PERIOD}        = 300;
    $self->{WINDOW_PLUS_AND_MINUS_VALUE} = 80;
    $self->bind ( '<KeyRelease>',      sub { $self->HighlightAllPairsBracketingCursor } );
    $self->bind ( '<ButtonRelease-1>', sub { $self->HighlightAllPairsBracketingCursor } );
    my %highlight = (
        CURSOR_HIGHLIGHT_PARENS      => '#ffff99',
        BLOCK_HIGHLIGHT_PARENS       => '#ff9999',
        CURSOR_HIGHLIGHT_CURLIES     => '#ffff99',
        BLOCK_HIGHLIGHT_CURLIES      => '#ff9999',
        CURSOR_HIGHLIGHT_BRACES      => '#ffff99',
        BLOCK_HIGHLIGHT_BRACES       => '#ff9999',
        CURSOR_HIGHLIGHT_DOUBLEQUOTE => '#ccffcc',
        BLOCK_HIGHLIGHT_DOUBLEQUOTE  => '#ff9999',
        CURSOR_HIGHLIGHT_SINGLEQUOTE => '#ccffcc',
        BLOCK_HIGHLIGHT_SINGLEQUOTE  => '#ff9999',
    );

    my %existing = map { $_ => 1 } Tk86::splitList ( $self->tagNames );
    for my $tag ( keys %highlight ) {
        $self->tagConfigure ( $tag, -background => $highlight{$tag} )
            unless $existing{$tag};
    }
    return $self;
}

sub debug_code_f1 ($self) {
    return;
}

sub debug_code_f2 ($self) {
    return;
}

sub _selected_lines ($self) {
    my $start = eval { $self->Index ('sel.first') };
    my $end   = eval { $self->Index ('sel.last') };
    $start = $self->Index ('insert linestart') if !defined($start);
    $end   = $self->Index ('insert lineend')   if !defined($end);
    my ($startLine) = split /\./, $start;
    my ($endLine)   = split /\./, $end;
    return ( $startLine, $endLine );
}

sub _line_prefix ( $self, $line ) {
    my $text = $self->Get ( "$line.0", "$line.0 lineend" );
    return $text;
}

sub _insert_at_lines ( $self, $string ) {
    my ( $first, $last ) = $self->_selected_lines;
    for ( my $line = $last ; $line >= $first ; $line-- ) {
        $self->Insert ( "$line.0", $string );
    }
    return;
}

sub _delete_prefix ( $self, @prefixes ) {
    my ( $first, $last ) = $self->_selected_lines;
    for ( my $line = $last ; $line >= $first ; $line-- ) {
        my $text = $self->_line_prefix ($line);
        for my $prefix (@prefixes) {
            next
                unless length($prefix)
                && substr( $text, 0, length($prefix) ) eq $prefix;
            $self->Delete ( "$line.0", "$line.0 +" . length($prefix) . 'c' );
            last;
        }
    }
    return;
}

sub IndentSelectedLines ($self) {
    $self->_insert_at_lines ( $self->{INDENT_STRING} );
    return;
}

sub UnindentSelectedLines ($self) {
    $self->_delete_prefix ( $self->{INDENT_STRING}, '    ', ' ' );
    return;
}

sub CommentSelectedLines ($self) {
    $self->_insert_at_lines ( $self->{LINE_COMMENT_STRING} . ' ' );
    return;
}

sub UncommentSelectedLines ($self) {
    $self->_delete_prefix ( $self->{LINE_COMMENT_STRING} . ' ', $self->{LINE_COMMENT_STRING} );
    return;
}

sub GetScreenWindowCoordinates {
    my $self = shift;
    $_[0] = $self->Index ('1.0') if @_ > 0;
    $_[1] = $self->Index ('end') if @_ > 1;
    return;
}

sub IndicesLookGood ( $self, $start, $end, $singleLine = 0 ) {
    return 0 unless defined($start) && defined($end);
    my $ordered = eval { $self->compare ( $start, '<=', $end ) };
    return 0 unless $ordered;
    my ($startLine) = split /\./, $start;
    my ($endLine)   = split /\./, $end;
    return 1 if $startLine == $endLine;
    return 0 if $singleLine;
    return 1;
}

sub SetGUICallbacks ( $self, $callbacks ) {
    $self->{GUI_CALLBACK_ARRAY_REF}   = $callbacks;
    $self->{GUI_CALLBACK_ARRAY_INDEX} = 0;
    return;
}

sub GetGUICallbacks ($self) {
    return $self->{GUI_CALLBACK_ARRAY_REF};
}

sub SetGUICallbackIndex ( $self, $index ) {
    $self->{GUI_CALLBACK_ARRAY_INDEX} = $index;
    return;
}

sub GetGUICallbackIndex ($self) {
    return $self->{GUI_CALLBACK_ARRAY_INDEX};
}

sub NoMoreGUICallbacksToCall ($self) {
    my $callbacks = $self->{GUI_CALLBACK_ARRAY_REF} // [];
    return $self->{GUI_CALLBACK_ARRAY_INDEX} >= @{$callbacks};
}

sub IncrementGUICallbackIndex ($self) {
    return ++$self->{GUI_CALLBACK_ARRAY_INDEX};
}

sub CallNextGUICallback ($self) {
    return if $self->NoMoreGUICallbacksToCall;
    my $index    = $self->{GUI_CALLBACK_ARRAY_INDEX};
    my $callback = $self->{GUI_CALLBACK_ARRAY_REF}[$index];
    $callback-> () if ref($callback) eq 'CODE';
    $self->IncrementGUICallbackIndex;
    return;
}

sub schedule_next_callback ($self) {
    return if $self->NoMoreGUICallbacksToCall;
    return if $self->{UPDATE_WIDGET_AFTER_REFERENCE};
    $self->{UPDATE_WIDGET_AFTER_REFERENCE} = $self->after (
        $self->{UPDATE_WIDGET_PERIOD},
        sub {
            delete $self->{UPDATE_WIDGET_AFTER_REFERENCE};
            $self->CallNextGUICallback;
            $self->schedule_next_callback;
            return;
        }
    );
    return;
}

sub cancel_current_gui_callback_and_restart_from_beginning ($self) {
    if ( my $id = delete $self->{UPDATE_WIDGET_AFTER_REFERENCE} ) {
        $self->afterCancel ($id);
    }
    $self->SetGUICallbackIndex (0);
    $self->schedule_next_callback;
    return;
}

sub SetCursor ( $self, @args ) {
    my $result = $self->SUPER::SetCursor (@args);
    $self->cancel_current_gui_callback_and_restart_from_beginning;
    return $result;
}

sub insert ( $self, @args ) {
    my $result = $self->SUPER::insert (@args);
    $self->cancel_current_gui_callback_and_restart_from_beginning;
    return $result;
}

sub delete ( $self, @args ) {
    my $result = $self->SUPER::delete (@args);
    $self->cancel_current_gui_callback_and_restart_from_beginning;
    return $result;
}

sub OverstrikeMode ( $self, $mode = undef ) {
    if ( defined($mode) ) {
        $self->SUPER::OverstrikeMode ($mode);
        $self->cancel_current_gui_callback_and_restart_from_beginning;
    }
    return $self->SUPER::OverstrikeMode;
}

sub searchForBaseCharacterInPair ( $self, $top_index, $searchfromindex,
    $bot_index, $direction, $startchar, $endchar, $charpair )
{
    my $forward          = $direction eq '-forward';
    my $plus_one_char    = $forward ? $endchar             : $startchar;
    my $search_end_index = $forward ? $bot_index           : $top_index;
    my $index_offset     = $forward ? ' +1c'               : '';
    my $done_index       = $forward ? $self->Index ('end') : '1.0';
    my $at_done_index    = 0;
    my $count            = 0;
    while (1) {
        $searchfromindex =
            $self->Search ( $direction, '-regexp', $charpair, $searchfromindex, $search_end_index );
        last unless defined($searchfromindex);
        my $char = $self->Get ( $searchfromindex, $self->Index ( $searchfromindex . ' +1c' ) );
        if   ( $char eq $plus_one_char ) { $count++ }
        else                             { $count-- }
        last if $count == 1;
        if ($at_done_index) {
            $searchfromindex = undef;
            last;
        }
        $at_done_index   = 1 if $searchfromindex eq $done_index;
        $searchfromindex = $self->Index ( $searchfromindex . $index_offset );
    }
    return $searchfromindex;
}

sub _pair_search ( $self, $char, $from, $stop, $direction ) {
    my $result = eval {
        $self->search ( $direction eq 'backward' ? '-backwards' : '-forwards',
            '-exact', $char, $from, $stop );
    };
    return unless defined($result) && length($result);
    return $result;
}

sub HighlightSinglePairBracketingCursor ( $self, $startchar, $endchar,
    $charpair, $good_tag, $bad_tag, $single_line = 0 )
{
    $self->tagRemove ( $good_tag, '1.0', 'end' );
    $self->tagRemove ( $bad_tag,  '1.0', 'end' );
    my $cursor = $self->index ('insert');
    my ( $top, $bottom );
    if ($single_line) {
        $top    = $self->index ( $cursor . ' linestart' );
        $bottom = $self->index ( $cursor . ' lineend' );
    }
    else {
        $self->GetScreenWindowCoordinates ( $top, $bottom );
        $top    //= '1.0';
        $bottom //= 'end';
    }
    my $start = $self->_pair_search ( $startchar, $cursor, $top,    'backward' );
    my $end   = $self->_pair_search ( $endchar,   $cursor, $bottom, 'forward' );
    return unless defined($start) && defined($end);
    my $tag =
          $self->IndicesLookGood ( $start, $end, $single_line )
        ? $good_tag
        : $bad_tag;
    $self->tagAdd ( $tag, $start, $self->index ( $start . ' +1c' ) );
    $self->tagAdd ( $tag, $end,   $self->index ( $end . ' +1c' ) );
    return;
}

sub HighlightParenthesisAroundCursor ($self) {
    return $self->HighlightSinglePairBracketingCursor ( '(', ')', '[()]',
        'CURSOR_HIGHLIGHT_PARENS', 'BLOCK_HIGHLIGHT_PARENS', 0 );
}

sub HighlightCurlyBracesAroundCursor ($self) {
    return $self->HighlightSinglePairBracketingCursor ( '{', '}', '[{}]',
        'CURSOR_HIGHLIGHT_CURLIES', 'BLOCK_HIGHLIGHT_CURLIES', 0 );
}

sub HighlightBracesAroundCursor ($self) {
    return $self->HighlightSinglePairBracketingCursor ( '[', ']', '[][]',
        'CURSOR_HIGHLIGHT_BRACES', 'BLOCK_HIGHLIGHT_BRACES', 0 );
}

sub HighlightDoubleQuotesAroundCursor ($self) {
    return $self->HighlightSinglePairBracketingCursor ( '"', '"', '"',
        'CURSOR_HIGHLIGHT_DOUBLEQUOTE',
        'BLOCK_HIGHLIGHT_DOUBLEQUOTE', 1 );
}

sub HighlightSingleQuotesAroundCursor ($self) {
    return $self->HighlightSinglePairBracketingCursor ( "'", "'", "'",
        'CURSOR_HIGHLIGHT_SINGLEQUOTE',
        'BLOCK_HIGHLIGHT_SINGLEQUOTE', 1 );
}

sub HighlightAllPairsBracketingCursor ($self) {
    $self->HighlightParenthesisAroundCursor;
    $self->HighlightCurlyBracesAroundCursor;
    $self->HighlightBracesAroundCursor;
    $self->HighlightDoubleQuotesAroundCursor;
    $self->HighlightSingleQuotesAroundCursor;
    return;
}

1;
