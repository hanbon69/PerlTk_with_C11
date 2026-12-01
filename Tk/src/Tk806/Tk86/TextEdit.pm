package Tk::Tk86::TextEdit;
use v5.44;
use parent 'Tk::Tk86::TextUndo';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{INDENT_STRING}            = "\t";
    $self->{LINE_COMMENT_STRING}      = '#';
    $self->{GUI_CALLBACK_ARRAY_REF}   = [];
    $self->{GUI_CALLBACK_ARRAY_INDEX} = 0;
    $self->bind ( '<F5>', sub { $self->IndentSelectedLines } );
    $self->bind ( '<F6>', sub { $self->UnindentSelectedLines } );
    $self->bind ( '<F7>', sub { $self->CommentSelectedLines } );
    $self->bind ( '<F8>', sub { $self->UncommentSelectedLines } );
    return $self;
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
            next unless length($prefix) && substr( $text, 0, length($prefix) ) eq $prefix;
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

sub CallNextGUICallback ($self) {
    return if $self->NoMoreGUICallbacksToCall;
    my $index    = $self->{GUI_CALLBACK_ARRAY_INDEX};
    my $callback = $self->{GUI_CALLBACK_ARRAY_REF}[$index];
    $callback-> () if ref($callback) eq 'CODE';
    $self->{GUI_CALLBACK_ARRAY_INDEX}++;
    return;
}

sub HighlightParenthesisAroundCursor  ($self) { return }
sub HighlightCurlyBracesAroundCursor  ($self) { return }
sub HighlightBracesAroundCursor       ($self) { return }
sub HighlightDoubleQuotesAroundCursor ($self) { return }
sub HighlightSingleQuotesAroundCursor ($self) { return }
sub HighlightAllPairsBracketingCursor ($self) { return }

1;
