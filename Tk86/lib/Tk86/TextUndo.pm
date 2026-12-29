package Tk86::TextUndo;
use v5.44;
use utf8;
use Carp ();
use parent 'Tk86::Text';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my %normalized = $class->_normalize_text_args (%args);
    my $self       = $class->_create ( $parent, 'text', 'textundo', %normalized );
    $self->{UNDO}         = [];
    $self->{REDO}         = [];
    $self->{GLOB_COUNT}   = 0;
    $self->{_glob_before} = undef;
    $self->{_glob_state}  = undef;
    if (   Tk86::eval ('catch {event info <<Tk86TextUndo>>}') == 0
        && Tk86::eval ('event info <<Tk86TextUndo>>') eq '' )
    {
        Tk86::invoke ( 'event', 'add', '<<Tk86TextUndo>>', '<Control-z>' );
    }
    if (   Tk86::eval ('catch {event info <<Tk86TextRedo>>}') == 0
        && Tk86::eval ('event info <<Tk86TextRedo>>') eq '' )
    {
        Tk86::invoke ( 'event', 'add', '<<Tk86TextRedo>>', '<Control-y>' );
    }
    $self->bind ( '<<Tk86TextUndo>>', sub { return $self->undo } );
    $self->bind ( '<<Tk86TextRedo>>', sub { return $self->redo } );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    Tk86::Text::_bind_text_class_actions ( $class, $mw, 0 );
    Tk86::Text::_ensure_text_dispatch    ($mw);
    $mw->bindClass ( $class, '<<Undo>>', '::tk86TextAction Undo %W' );
    $mw->bindClass ( $class, '<<Redo>>', '::tk86TextAction Redo %W' );
    return $class;
}

sub _text ($self) {
    return Tk86::invoke ( $self->{_path}, 'get', '1.0', 'end-1c' );
}

sub _set_text ( $self, $text ) {
    Tk86::invoke ( $self->{_path}, 'delete', '1.0', 'end' );
    Tk86::invoke ( $self->{_path}, 'insert', '1.0', $text );
    return;
}

sub _capture_state ( $self, $text = undef ) {
    $text //= $self->_text;
    my %marks;
    for my $mark ( Tk86::splitList ( $self->markNames ) ) {
        next if $mark eq 'current';
        my $index = eval { $self->index ($mark) };
        $marks{$mark} = $index if defined($index) && length($index);
    }
    my %tags;
    for my $tag ( Tk86::splitList ( $self->tagNames ) ) {
        my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
        $tags{$tag} = \@ranges if @ranges;
    }
    return {
        text  => $text,
        marks => \%marks,
        tags  => \%tags,
    };
}

sub _restore_state ( $self, $state ) {
    $self->_set_text ( $state->{text} // '' );
    for my $tag ( sort keys %{ $state->{tags} // {} } ) {
        my @ranges = @{ $state->{tags}{$tag} };
        for ( my $index = 0 ; $index + 1 < @ranges ; $index += 2 ) {
            eval { $self->tagAdd ( $tag, $ranges[$index], $ranges[ $index + 1 ] ); };
        }
    }
    for my $mark ( sort keys %{ $state->{marks} // {} } ) {
        eval { $self->markSet ( $mark, $state->{marks}{$mark} ) };
    }
    return;
}

sub _record ( $self, $operation ) {
    if ( ( $self->{GLOB_COUNT} // 0 ) > 0 ) {
        return $operation-> ();
    }
    my $before_text  = $self->_text;
    my $before_state = $self->_capture_state ($before_text);
    my $result       = $operation-> ();
    my $after_text   = $self->_text;
    my $after_state  = $self->_capture_state ($after_text);
    push @{ $self->{UNDO} }, [ $before_text, $after_text, $before_state, $after_state ];
    @{ $self->{REDO} } = ();
    return $result;
}

sub Insert ( $self, @args ) {
    $self->_require_alive;
    $self->_record (
        sub {
            Tk86::invoke ( $self->{_path}, 'insert', map { Tk86::Widget::_tcl_value ($_) } @args );
            return;
        }
    );
    return;
}

sub Delete ( $self, @args ) {
    $self->_require_alive;
    $self->_record (
        sub {
            Tk86::invoke ( $self->{_path}, 'delete', map { Tk86::Widget::_tcl_value ($_) } @args );
            return;
        }
    );
    return;
}

sub insert_UNDO ( $self, $index, @rest ) {
    my $string = '';
    while (@rest) {
        $string .= shift @rest;
        shift @rest if @rest;
    }
    my $start = $self->Index ($index);
    my ( $line, $col ) = split /\./, $start;
    if ( $string =~ /\n(.*)\z/s ) {
        $line += ( $string =~ tr/\n/\n/ );
        $col = length($1);
    }
    else {
        $col += length($string);
    }
    return [ 'delete', $start, $line . '.' . $col ];
}

sub delete_UNDO ( $self, $index1, $index2 ) {
    my $start  = $self->Index ($index1);
    my $stop   = $self->Index ($index2);
    my $raw    = Tk86::invoke ( $self->{_path}, 'dump', '-text', '-tag', $start, $stop );
    my $count  = Tk86::invoke ( 'llength', $raw );
    my @result = ( 'insert' => $start );
    my %tags;
    my $str    = '';
    my $offset = 0;

    while ( $offset < $count ) {
        my $kind = Tk86::invoke ( 'lindex', $raw, $offset++ );
        if ( $kind eq 'text' ) {
            my $value = Tk86::invoke ( 'lindex', $raw, $offset++ );
            Tk86::invoke ( 'lindex', $raw, $offset++ );
            $str .= $value;
        }
        elsif ( $kind eq 'tagon' || $kind eq 'tagoff' ) {
            my $tag = Tk86::invoke ( 'lindex', $raw, $offset++ );
            Tk86::invoke ( 'lindex', $raw, $offset++ );
            if ( length($str) ) {
                push @result, $str, [ keys %tags ];
                $str = '';
            }
            if ( $kind eq 'tagon' ) {
                $tags{$tag} = 1;
            }
            else {
                delete $tags{$tag};
            }
        }
        else {
            last;
        }
    }
    push @result, $str, [ keys %tags ] if length($str);
    return \@result;
}

sub Replace ( $self, @args ) {
    $self->_require_alive;
    $self->_record (
        sub {
            Tk86::invoke ( $self->{_path}, 'replace', map { Tk86::Widget::_tcl_value ($_) } @args );
            return;
        }
    );
    return;
}

sub insert ( $self, @args ) {
    $self->Insert (@args);
    return 0;
}

sub delete ( $self, @args ) {
    $self->Delete (@args);
    return;
}

sub InsertKeypress ( $self, $char ) {
    return unless defined($char) && length($char);
    $self->_require_alive;

    if ( $self->OverstrikeMode ) {
        $self->_record (
            sub {
                my $current = $self->Get ('insert');
                $self->_text_raw_delete ('insert') unless $current eq "\n";
                $self->_text_raw_insert ( 'insert', $char );
                return;
            }
        );
        return;
    }

    my $index = $self->Index ('insert');
    my $top   = $self->{UNDO}[-1];
    my $has_selection =
        @{ [ Tk86::splitList ( $self->tagRanges ('sel') ) ] } ? 1 : 0;
    if (   $char =~ /^\S$/
        && !$has_selection
        && $top
        && length( $top->[1] ) < length( $top->[0] )
        && defined( $top->[3]{marks}{insert} )
        && $top->[3]{marks}{insert} eq $index )
    {
        $self->_text_raw_insert ( $index, $char );
        $top->[1] = $self->_text;
        $top->[3] = $self->_capture_state ( $top->[1] );
        $self->See ('insert');
        return;
    }

    $self->Insert ($char);
    return;
}

sub clipboardCut ($self) {
    my $value = $self->getSelected;
    return unless defined($value) && length($value);
    $self->clipboardSet ( '--', $value );
    $self->_record      ( sub { $self->_raw_delete_tag ('sel') } );
    return $value;
}

sub clipboardPaste ($self) {
    my $value = eval { $self->clipboardGet };
    return unless defined($value) && length($value);
    $self->_record ( sub { $self->_text_raw_insert ( 'insert', $value ) } );
    $self->SeeInsert;
    return;
}

sub Column_Copy_or_Cut ( $self, $cut = 0 ) {
    $self->_record (
        sub {
            $self->_column_copy_or_cut ($cut);
            return;
        }
    );
    return '';
}

sub clipboardColumnCut ($self) {
    $self->Column_Copy_or_Cut (1);
    return;
}

sub clipboardColumnPaste ($self) {
    return $self->_record ( sub { $self->SUPER::clipboardColumnPaste () } );
}

sub CreateFileSelect ( $self, $method, %args ) {
    return $self->MainWindow->$method (%args);
}

sub FileLoadPopup ($self) {
    my $filename = $self->CreateFileSelect ( 'getOpenFile', -title => 'File Load' );
    return $self->Load ($filename) if defined($filename) && length($filename);
    return 0;
}

sub FileSaveAsPopup ($self) {
    my $filename = $self->CreateFileSelect ( 'getSaveFile', -title => 'File Save As' );
    return $self->Save ($filename) if defined($filename) && length($filename);
    return 0;
}

sub IncludeFile ( $self, $filename = undef ) {
    return 0 unless defined($filename);
    my $layers = $self->PerlIO_layers;
    open( my $file, "<$layers", $filename ) or return 0;
    local $/;
    my $text = <$file>;
    close($file);
    $self->Insert ( 'end', $text // '' );
    return 1;
}

sub IncludeFilePopup ($self) {
    my $filename = $self->CreateFileSelect ( 'getOpenFile', -title => 'File Include' );
    return $self->IncludeFile ($filename)
        if defined($filename) && length($filename);
    return 0;
}

sub ConfirmDiscard ($self) {
    if ( $self->numberChanges ) {
        my $answer = $self->MainWindow->messageBox (
            -icon    => 'warning',
            -type    => 'YesNoCancel',
            -default => 'Yes',
            -message => "The text has been modified without being saved. Save edits?",
        );
        return 0 if $answer eq 'Cancel';
        return 0 if $answer eq 'Yes' && !$self->Save;
    }
    return 1;
}

sub ConfirmEmptyDocument ($self) {
    $self->EmptyDocument if $self->ConfirmDiscard;
    return;
}

sub ConfirmExit ($self) {
    $self->toplevel->destroy if $self->ConfirmDiscard;
    return;
}

sub FileMenuItems ($self) {
    return [
        [ 'command', '~Open',    -command => [ $self, 'FileLoadPopup' ] ],
        [ 'command', '~Save',    -command => [ $self, 'Save' ] ],
        [ 'command', 'Save ~As', -command => [ $self, 'FileSaveAsPopup' ] ],
        [ 'command', '~Include', -command => [ $self, 'IncludeFilePopup' ] ],
        [ 'command', '~Clear',   -command => [ $self, 'ConfirmEmptyDocument' ] ],
    ];
}

sub ReplaceSelectionsWith ( $self, $text ) {
    return $self->_record ( sub { $self->_replace_selections_with ($text) } );
}

sub FindAndReplaceAll ( $self, @args ) {
    return $self->_record ( sub { $self->SUPER::FindAndReplaceAll (@args) } );
}

sub EditMenuItems ($self) {
    return [
        [ 'command', 'Undo', -command => [ $self, 'undo' ] ],
        [ 'command', 'Redo', -command => [ $self, 'redo' ] ],
        '-',
        @{ $self->SUPER::EditMenuItems },
    ];
}

sub PushUndo ( $self, @operations ) {
    return push @{ $self->{UNDO} }, @operations;
}

sub PushRedo ( $self, @operations ) {
    return push @{ $self->{REDO} }, @operations;
}

sub PopUndo ($self) {
    return pop @{ $self->{UNDO} };
}

sub PopRedo ($self) {
    return pop @{ $self->{REDO} };
}

sub ShiftRedo ($self) {
    return shift @{ $self->{REDO} };
}

sub OperationMode ( $self, @args ) {
    $self->{OPERATION_MODE} = $args[0] if @args;
    $self->{OPERATION_MODE} = 'normal' unless exists $self->{OPERATION_MODE};
    return $self->{OPERATION_MODE};
}

sub GlobCount ( $self, $count = undef ) {
    $self->{GLOB_COUNT} //= 0;
    $self->{GLOB_COUNT} = $count if defined($count);
    return $self->{GLOB_COUNT};
}

sub addGlobStart ( $self, $who = undef ) {
    if ( $self->GlobCount == 0 ) {
        my $text = $self->_text;
        $self->{_glob_before} = $text;
        $self->{_glob_state}  = $self->_capture_state ($text);
    }
    $self->GlobCount ( $self->GlobCount + 1 );
    return $self->GlobCount;
}

sub addGlobEnd ( $self, $who = undef ) {
    my $count = $self->GlobCount;
    return unless $count;
    $count--;
    $self->GlobCount ($count);
    return if $count > 0;
    my $before_text  = delete $self->{_glob_before};
    my $before_state = delete $self->{_glob_state};
    return unless defined($before_text);
    my $after_text  = $self->_text;
    my $after_state = $self->_capture_state ($after_text);

    if ( $before_text ne $after_text ) {
        push @{ $self->{UNDO} }, [ $before_text, $after_text, $before_state, $after_state ];
        @{ $self->{REDO} } = ();
    }
    return;
}

sub GlobStart ( $self, $who = undef ) {
    return $self->addGlobStart ($who);
}

sub GlobEnd ( $self, $who = undef ) {
    $self->addGlobEnd ($who);
    return $self->GlobCount;
}

sub GlobStart_UNDO ( $self, $who = undef ) {
    $who //= 'GlobEnd_UNDO';
    return [ 'GlobEnd', $who ];
}

sub GlobEnd_UNDO ( $self, $who = undef ) {
    $who //= 'GlobStart_UNDO';
    return [ 'GlobStart', $who ];
}

sub CheckForRedoShuffle ($self) {
    return;
}

sub dump_array ( $self, $why = undef ) {
    return;
}

sub AddOperation ( $self, @operation ) {
    my $mode = $self->OperationMode;
    if ( $mode eq 'normal' ) {
        return $self->PushUndo ( [@operation] );
    }
    elsif ( $mode eq 'undo' ) {
        return $self->PushRedo ( [@operation] );
    }
    elsif ( $mode eq 'redo' ) {
        return $self->PushUndo ( [@operation] );
    }
    else {
        Carp::croak ("invalid Tk86 undo operation mode: $mode");
    }
}

sub MarkSelectionsSavePositions ($self) {
    $self->markSet ( 'MarkInsertSavePosition', 'insert' );
    my @ranges = Tk86::splitList ( $self->tagRanges ('sel') );
    my $index  = 0;
    while (@ranges) {
        my $start = shift @ranges;
        my $end   = shift @ranges;
        $self->markSet   ( 'MarkSelectionsSavePositions_' . ++$index, $start );
        $self->markSet   ( 'MarkSelectionsSavePositions_' . ++$index, $end );
        $self->tagRemove ( 'sel', $start, $end );
    }
    return 0;
}

sub RestoreSelectionsMarkedSaved ($self) {
    my %marks = map { $_ => 1 } Tk86::splitList ( $self->markNames );
    my $index = 1;
    while (1) {
        my $start_mark = 'MarkSelectionsSavePositions_' . $index++;
        last unless $marks{$start_mark};
        my $end_mark = 'MarkSelectionsSavePositions_' . $index++;
        last unless $marks{$end_mark};
        my $start = $self->Index ($start_mark);
        my $end   = $self->Index ($end_mark);
        $self->tagAdd    ( 'sel', $start, $end );
        $self->markUnset ( $start_mark, $end_mark );
    }
    $self->markSet ( 'insert', 'MarkInsertSavePosition' );
    return;
}

sub GetMarkedSelectedLineNumbers ($self) {
    my %marks = map { $_ => 1 } Tk86::splitList ( $self->markNames );
    my @ranges;
    my $index = 1;
    while (1) {
        my $start_mark = 'MarkSelectionsSavePositions_' . $index++;
        last unless $marks{$start_mark};
        my $end_mark = 'MarkSelectionsSavePositions_' . $index++;
        last unless $marks{$end_mark};
        push @ranges, $self->Index ($start_mark), $self->Index ($end_mark);
    }
    my @lines;
    while (@ranges) {
        my ($first) = split /\./, shift @ranges;
        my ($last)  = split /\./, shift @ranges;
        if ( defined( $lines[-1] ) && $first == $lines[-1] ) {
            next if $first == $last;
            $first++;
        }
        push @lines, $first .. $last;
    }
    return @lines;
}

sub insertStringAtStartOfSelectedLines ( $self, $string ) {
    return $self->_record (
        sub {
            $self->MarkSelectionsSavePositions;
            Tk86::invoke ( $self->{_path}, 'insert', $_ . '.0', $string )
                for $self->GetMarkedSelectedLineNumbers;
            $self->RestoreSelectionsMarkedSaved;
        }
    );
}

sub deleteStringAtStartOfSelectedLines ( $self, $string ) {
    return $self->_record (
        sub {
            $self->MarkSelectionsSavePositions;
            my $length = length($string);
            for my $line ( $self->GetMarkedSelectedLineNumbers ) {
                my $start = $line . '.0';
                my $end   = $line . '.' . $length;
                my $text  = $self->Get ( $start, $end );
                next unless $text eq $string;
                Tk86::invoke ( $self->{_path}, 'delete', $start, $end );
            }
            $self->RestoreSelectionsMarkedSaved;
        }
    );
}

sub TextUndoFileProgress ( $self, $action, $filename, $count, $val, $total ) {
    return unless defined($filename) && defined($count);
    require Tk86::Toplevel;
    require Tk86::Frame;
    require Tk86::Label;
    my $popup = $self->{FILE_PROGRESS_POP_UP};
    unless ($popup) {
        $self->updateIdletasks;
        my $top = $self->toplevel;
        $popup = Tk86::Toplevel->new ( $top, -title => 'File Progress' );
        $popup->transient ( $top->PathName );
        $popup->withdraw;
        $popup->resizable ( 'no', 'no' );
        Tk86::Label->new ( $popup, -textvariable => \$popup->{ACTION} )->pack;
        Tk86::Label->new ( $popup, -textvariable => \$popup->{FILENAME} )->pack;
        Tk86::Label->new ( $popup, -textvariable => \$popup->{COUNT} )->pack;
        my $frame = Tk86::Frame->new (
            $popup,
            -height      => 10,
            -borderwidth => 2,
            -relief      => 'sunken',
        );
        $frame->pack ( -fill => 'x' );
        my $bar = Tk86::Frame->new (
            $frame,
            -background  => 'blue',
            -relief      => 'raised',
            -borderwidth => 2,
        );
        $popup->{PROGBAR}             = $bar;
        $self->{FILE_PROGRESS_POP_UP} = $popup;
    }
    $popup->{ACTION}   = $action;
    $popup->{COUNT}    = "lines: $count";
    $popup->{FILENAME} = "Filename: $filename";
    if ( defined($val) && defined($total) && $total != 0 ) {
        $popup->{PROGBAR}->place (
            -x         => 0,
            -y         => 0,
            -relheight => 1,
            -relwidth  => $val / $total,
        );
    }
    else {
        $popup->{PROGBAR}->placeForget;
    }
    $popup->updateIdletasks;
    unless ( Tk86::invoke ( 'winfo', 'viewable', $popup->PathName ) ) {
        $self->updateIdletasks;
        $self->toplevel->deiconify
            unless Tk86::invoke ( 'winfo', 'viewable', $self->toplevel->PathName );
        $popup->deiconify;
        $popup->lift;
    }
    $popup->update;
    return $popup;
}

sub CloseFileProgress ($self) {
    my $popup = delete $self->{FILE_PROGRESS_POP_UP} or return;
    $popup->destroy if $popup->Exists;
    return;
}

sub FileName {
    my $self = shift;
    $self->{FILENAME} = shift if @_;
    return $self->{FILENAME};
}

sub PerlIO_layers {
    my $self = shift;
    $self->{PERLIO_LAYERS} = shift if @_;
    return $self->{PERLIO_LAYERS} // '';
}

sub EmptyDocument ($self) {
    Tk86::invoke ( $self->{_path}, 'delete', '1.0', 'end' );
    $self->ResetUndo;
    $self->FileName (undef);
    return;
}

sub Load ( $self, $filename = undef ) {
    $filename //= $self->FileName;
    return 0 unless defined($filename);
    my $layers = $self->PerlIO_layers;
    open( my $file, "<$layers", $filename ) or return 0;
    local $/;
    my $text = <$file>;
    close($file);
    $self->_set_text ( $text // '' );
    $self->ResetUndo;
    $self->FileName ($filename);
    $self->markSet  ( 'insert', '1.0' );
    return 1;
}

sub Save ( $self, $filename = undef ) {
    $filename //= $self->FileName;
    return $self->FileSaveAsPopup unless defined($filename);
    my $layers = $self->PerlIO_layers;
    open( my $file, ">$layers", $filename ) or return 0;
    print {$file} $self->_text;
    close($file) or return 0;
    $self->ResetUndo;
    $self->FileName ($filename);
    return 1;
}

sub ResetUndo ($self) {
    $self->{UNDO} = [];
    $self->{REDO} = [];
    return;
}

sub numberChanges ($self) { return scalar @{ $self->{UNDO} } }
sub SizeRedo      ($self) { return scalar @{ $self->{REDO} } }

sub getUndoAtIndex ( $self, $index ) { return $self->{UNDO}[$index] }
sub getRedoAtIndex ( $self, $index ) { return $self->{REDO}[$index] }

sub undo ($self) {
    $self->_require_alive;
    my $change = pop @{ $self->{UNDO} } or return;
    if ( $change->[2] ) {
        $self->_restore_state ( $change->[2] );
    }
    else {
        $self->_set_text ( $change->[0] );
    }
    push @{ $self->{REDO} }, $change;
    return;
}

sub redo ($self) {
    $self->_require_alive;
    my $change = pop @{ $self->{REDO} } or return;
    if ( $change->[3] ) {
        $self->_restore_state ( $change->[3] );
    }
    else {
        $self->_set_text ( $change->[1] );
    }
    push @{ $self->{UNDO} }, $change;
    return 'normal';
}

1;
