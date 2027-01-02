package Tk86::Text;
use v5.44;
use Carp ();
use parent 'Tk86::CoreWidget';
use Text::Tabs ();
use Tk86       ();

my %META = (
    '-autoseparators'      => [ 'autoSeparators',      'AutoSeparators',      1 ],
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         2 ],
    '-cursor'              => [ 'cursor',              'Cursor',              'xterm' ],
    '-exportselection'     => [ 'exportSelection',     'ExportSelection',     1 ],
    '-font'                => [ 'font',                'Font',                'Courier -12' ],
    '-foreground'          => [ 'foreground',          'Foreground',          'Black' ],
    '-height'              => [ 'height',              'Height',              24 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-insertbackground'    => [ 'insertBackground',    'Foreground',          'Black' ],
    '-insertborderwidth'   => [ 'insertBorderWidth',   'BorderWidth',         0 ],
    '-insertofftime'       => [ 'insertOffTime',       'OffTime',             300 ],
    '-insertontime'        => [ 'insertOnTime',        'OnTime',              600 ],
    '-insertwidth'         => [ 'insertWidth',         'InsertWidth',         2 ],
    '-maxundo'             => [ 'maxUndo',             'MaxUndo',             0 ],
    '-padx'                => [ 'padX',                'Pad',                 1 ],
    '-pady'                => [ 'padY',                'Pad',                 1 ],
    '-relief'              => [ 'relief',              'Relief',              'sunken' ],
    '-selectbackground'    => [ 'selectBackground',    'Foreground',          '#c3c3c3' ],
    '-selectborderwidth'   => [ 'selectBorderWidth',   'BorderWidth',         1 ],
    '-selectforeground'    => [ 'selectForeground',    'Background',          'Black' ],
    '-setgrid'             => [ 'setGrid',             'SetGrid',             0 ],
    '-spacing1'            => [ 'spacing1',            'Spacing',             0 ],
    '-spacing2'            => [ 'spacing2',            'Spacing',             0 ],
    '-spacing3'            => [ 'spacing3',            'Spacing',             0 ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-tabs'                => [ 'tabs',                'Tabs',                '' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-undo'                => [ 'undo',                'Undo',                0 ],
    '-width'               => [ 'width',               'Width',               80 ],
    '-wrap'                => [ 'wrap',                'Wrap',                'char' ],
    '-xscrollcommand'      => [ 'xScrollCommand',      'ScrollCommand',       '' ],
    '-yscrollcommand'      => [ 'yScrollCommand',      'ScrollCommand',       '' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-tabs -xscrollcommand -yscrollcommand) };
}

sub _core_defaults {
    return (
        -background        => '#d9d9d9',
        -borderwidth       => 2,
        -font              => 'Courier -12',
        -foreground        => 'Black',
        -highlightcolor    => 'Black',
        -insertbackground  => 'Black',
        -selectborderwidth => 1,
        -selectforeground  => 'Black',
    );
}

my %ALIASES = (
    Compare         => ['compare'],
    Count           => ['count'],
    Debug           => ['debug'],
    delete          => ['delete'],
    Delete          => ['delete'],
    dLineInfo       => ['dlineinfo'],
    dlineinfo       => ['dlineinfo'],
    Edit            => ['edit'],
    editModified    => [ 'edit', 'modified' ],
    editRedo        => [ 'edit', 'redo' ],
    editReset       => [ 'edit', 'reset' ],
    editSeparator   => [ 'edit', 'separator' ],
    editUndo        => [ 'edit', 'undo' ],
    Get             => ['get'],
    imageCget       => [ 'image', 'cget' ],
    imageConfigure  => [ 'image', 'configure' ],
    imageCreate     => [ 'image', 'create' ],
    imageNames      => [ 'image', 'names' ],
    Index           => ['index'],
    Insert          => ['insert'],
    markGravity     => [ 'mark', 'gravity' ],
    markNames       => [ 'mark', 'names' ],
    markNext        => [ 'mark', 'next' ],
    markPrevious    => [ 'mark', 'previous' ],
    markSet         => [ 'mark', 'set' ],
    markUnset       => [ 'mark', 'unset' ],
    peerCreate      => [ 'peer', 'create' ],
    scanDragto      => [ 'scan', 'dragto' ],
    scanMark        => [ 'scan', 'mark' ],
    peerNames       => [ 'peer', 'names' ],
    Replace         => ['replace'],
    Search          => ['search'],
    See             => ['see'],
    tagAdd          => [ 'tag',    'add' ],
    tagBind         => [ 'tag',    'bind' ],
    tagCget         => [ 'tag',    'cget' ],
    tagConfigure    => [ 'tag',    'configure' ],
    tagDelete       => [ 'tag',    'delete' ],
    tagLower        => [ 'tag',    'lower' ],
    tagNames        => [ 'tag',    'names' ],
    tagNextRange    => [ 'tag',    'nextrange' ],
    tagNextrange    => [ 'tag',    'nextrange' ],
    tagPrevRange    => [ 'tag',    'prevrange' ],
    tagPrevrange    => [ 'tag',    'prevrange' ],
    tagRaise        => [ 'tag',    'raise' ],
    tagRanges       => [ 'tag',    'ranges' ],
    tagRemove       => [ 'tag',    'remove' ],
    windowCget      => [ 'window', 'cget' ],
    windowConfigure => [ 'window', 'configure' ],
    windowCreate    => [ 'window', 'create' ],
    windowNames     => [ 'window', 'names' ],
    XView           => ['xview'],
    xviewMoveto     => [ 'xview', 'moveto' ],
    xviewScroll     => [ 'xview', 'scroll' ],
    YView           => ['yview'],
    yviewMoveto     => [ 'yview', 'moveto' ],
    yviewScroll     => [ 'yview', 'scroll' ],
);

sub bbox ( $self, @args ) {
    return Tk86::list_result ( scalar $self->_dispatch ( 'bbox', @args ) );
}

sub compare ( $self, @args ) {
    return $self->_dispatch ( 'compare', @args );
}

sub count ( $self, @args ) {
    return $self->_dispatch ( 'count', @args );
}

sub debug ( $self, @args ) {
    return Tk86::list_result ( scalar $self->_dispatch ( 'debug', @args ) );
}

sub dlineinfo ( $self, @args ) {
    return Tk86::list_result ( scalar $self->_dispatch ( 'dlineinfo', @args ) );
}

sub dump ( $self, @args ) {
    $self->_require_alive;
    my @cleanup;
    for ( my $index = 0 ; $index + 1 < @args ; $index++ ) {
        next unless !ref( $args[$index] ) && $args[$index] eq '-command';
        my $callback = $args[ $index + 1 ];
        next
            unless ref($callback) eq 'CODE'
            || ref($callback) eq 'ARRAY'
            || ( blessed ($callback) && $callback->can ('Call') );
        my ( $command, $value ) = $self->_option_callback_command ( '-command', $callback );
        push @cleanup, $command;
        $args[ $index + 1 ] = $value;
        $index++;
    }
    my $result = eval { scalar $self->_dispatch ( 'dump', @args ) };
    my $error  = $@;
    $self->_delete_callback ($_) for @cleanup;
    die $error if $error;
    return Tk86::list_result ($result);
}

sub edit ( $self, @args ) {
    my $op = @args ? $args[0] : '';
    if ( $op eq 'modified' && @args == 1 ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'edit', @args ) );
    }
    return $self->_dispatch_void ( 'edit', @args );
}

sub get ( $self, @args ) {
    return $self->_dispatch ( 'get', @args );
}

sub _list_query ( $self, $method, @args ) {
    my $result = scalar $self->_dispatch ( $method, @args );
    my @items  = Tk86::splitList ( defined($result) ? $result : '' );
    return Tk86::list_result ( \@items );
}

sub image ( $self, @args ) {
    my $op = @args ? $args[0] : '';
    if ( $op eq 'names' ) {
        return $self->_list_query ( 'image', @args );
    }
    if ( $op eq 'create' ) {
        return $self->_dispatch ( 'image', @args );
    }
    if ( $op eq 'cget' ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'image', @args ) );
    }
    if ( $op eq 'configure' ) {
        return $self->_list_query    ( 'image', @args ) if @args <= 3;
        return $self->_dispatch_void ( 'image', @args );
    }
    return $self->_dispatch ( 'image', @args );
}

sub index ( $self, @args ) {
    return $self->_dispatch ( 'index', @args );
}

sub insert ( $self, @args ) {
    return $self->_dispatch_void ( 'insert', @args );
}

sub delete ( $self, @args ) {
    return $self->_dispatch_void ( 'delete', @args );
}

sub mark ( $self, @args ) {
    my $op = @args ? $args[0] : '';
    if ( $op eq 'names' ) {
        return $self->_list_query ( 'mark', @args );
    }
    if ( $op eq 'next' || $op eq 'previous' || ( $op eq 'gravity' && @args == 2 ) ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'mark', @args ) );
    }
    return $self->_dispatch_void ( 'mark', @args );
}

sub peer ( $self, @args ) {
    return $self->_list_query ( 'peer', @args )
        if @args && $args[0] eq 'names';
    return $self->_dispatch ( 'peer', @args );
}

sub replace ( $self, @args ) {
    return $self->_dispatch_void ( 'replace', @args );
}

sub scan ( $self, @args ) {
    return $self->_dispatch_void ( 'scan', @args );
}

sub search ( $self, @args ) {
    return Tk86::list_result ( scalar $self->_dispatch ( 'search', @args ) );
}

sub see ( $self, @args ) {
    return $self->_dispatch_void ( 'see', @args );
}

sub tag ( $self, @args ) {
    my $op = @args ? $args[0] : '';
    if (   $op eq 'add'
        || $op eq 'remove'
        || $op eq 'delete'
        || $op eq 'lower'
        || $op eq 'raise'
        || ( $op eq 'configure' && @args >= 4 )
        || ( $op eq 'bind'      && @args >= 4 ) )
    {
        return $self->_dispatch_void ( 'tag', @args );
    }
    if ( $op eq 'cget' || ( $op eq 'bind' && @args == 3 ) ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'tag', @args ) );
    }
    if (   $op eq 'names'
        || $op eq 'ranges'
        || $op eq 'nextrange'
        || $op eq 'prevrange'
        || ( $op eq 'configure' && @args <= 3 )
        || ( $op eq 'bind'      && @args == 2 ) )
    {
        return $self->_list_query ( 'tag', @args );
    }
    return $self->_dispatch ( 'tag', @args );
}

sub tagAdd       { my $self = shift; return $self->tag ( 'add',       @_ ); }
sub tagRemove    { my $self = shift; return $self->tag ( 'remove',    @_ ); }
sub tagConfigure { my $self = shift; return $self->tag ( 'configure', @_ ); }
sub tagCget      { my $self = shift; return $self->tag ( 'cget',      @_ ); }
sub tagDelete    { my $self = shift; return $self->tag ( 'delete',    @_ ); }
sub tagLower     { my $self = shift; return $self->tag ( 'lower',     @_ ); }
sub tagRaise     { my $self = shift; return $self->tag ( 'raise',     @_ ); }

sub tagBind ( $self, $tag, @args ) {
    $self->_require_alive;
    my $key = $tag;
    if ( !@args ) {
        return Tk86::splitList ( $self->_dispatch ( 'tag', 'bind', $tag ) );
    }
    if ( @args == 1 ) {
        my $stored_key = "$key\0$args[0]";
        my $entry      = $self->{_tag_bind_callbacks}{$stored_key};
        my $current =
            eval { $self->_dispatch ( 'tag', 'bind', $tag, $args[0] ) };
        $current = '' unless defined $current;
        if ( ref($entry) eq 'ARRAY' ) {
            return $entry->[1]
                if defined( $entry->[0] ) && $current eq $entry->[0];
            delete $self->{_tag_bind_callbacks}{$stored_key};
            $self->_delete_callback ( Tk86::Widget::_callback_cleanup ($entry) );
        }
        return undef if !defined($current) || ( !ref($current) && $current eq '' );
        return $current;
    }
    my $sequence   = $args[0];
    my $callback   = $args[1];
    my $stored_key = "$key\0$sequence";
    my $old        = $self->{_tag_bind_callbacks}{$stored_key};
    my $old_delete = Tk86::Widget::_callback_cleanup ($old);
    if ( ref($old) eq 'ARRAY' ) {
        my $current = eval { $self->_dispatch ( 'tag', 'bind', $tag, $sequence ) };
        $current = '' unless defined $current;
        if ( !defined( $old->[0] ) || $current ne $old->[0] ) {
            delete $self->{_tag_bind_callbacks}{$stored_key};
            $self->_delete_callback ($old_delete);
            undef $old_delete;
        }
    }
    my @cleanup;
    my $command = $self->_bind_command ( $callback, \@cleanup );
    my $ok      = eval { $self->_dispatch ( 'tag', 'bind', $tag, $sequence, $command ); 1 };

    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        Carp::croak ($error);
    }
    $self->_delete_callback ($old_delete);
    if ( ref($callback) eq 'CODE' || ref($callback) eq 'ARRAY' ) {
        $self->{_tag_bind_callbacks}{$stored_key} =
            [ $command, $callback, $cleanup[0] ];
    }
    else {
        delete $self->{_tag_bind_callbacks}{$stored_key};
    }
    return;
}

sub _clear_callbacks ($self) {
    for my $entry ( values %{ $self->{_tag_bind_callbacks} // {} } ) {
        $self->_delete_callback ( Tk86::Widget::_callback_cleanup ($entry) );
    }
    $self->{_tag_bind_callbacks} = {};
    return $self->SUPER::_clear_callbacks;
}

sub window ( $self, @args ) {
    my $op = @args ? $args[0] : '';
    if ( $op eq 'names' ) {
        return $self->_list_query ( 'window', @args );
    }
    if ( $op eq 'create' ) {
        return $self->_dispatch ( 'window', @args );
    }
    if ( $op eq 'cget' ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'window', @args ) );
    }
    if ( $op eq 'configure' ) {
        return $self->_list_query    ( 'window', @args ) if @args <= 3;
        return $self->_dispatch_void ( 'window', @args );
    }
    return $self->_dispatch ( 'window', @args );
}

sub xview ( $self, @args ) {
    return $self->_dispatch_void ( 'xview', @args ) if @args;
    return Tk86::list_result ( scalar $self->_dispatch ('xview') );
}

sub yview ( $self, @args ) {
    return $self->_dispatch_void ( 'yview', @args ) if @args;
    return Tk86::list_result ( scalar $self->_dispatch ('yview') );
}

sub _normalize_text_args ( $class, %args ) {
    my $aliases = $class->_option_aliases;
    for my $alias ( keys %{$aliases} ) {
        my $canonical = $aliases->{$alias};
        if ( exists $args{$alias} && !exists $args{$canonical} ) {
            $args{$canonical} = delete $args{$alias};
        }
        else {
            delete $args{$alias};
        }
    }
    my %defaults = $class->_core_defaults;
    for my $option ( keys %defaults ) {
        $args{$option} = $defaults{$option} unless exists $args{$option};
    }
    return %args;
}

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub _ensure_text_dispatch {
    my ($mw) = @_;
    my $existing = eval { Tk86::invoke ( 'info', 'commands', '::tk86TextAction' ) };
    return if defined($existing) && length($existing);
    my $command = Tk86::callback (
        sub {
            my ( $command_name, $action, $path, @args ) = @_;
            my $widget = $mw->_find_widget ($path) or return '';
            if ( $action eq 'F1' ) {
                $widget->clipboardColumnCopy;
            }
            elsif ( $action eq 'F2' ) {
                $widget->clipboardColumnCut;
            }
            elsif ( $action eq 'F3' ) {
                $widget->clipboardColumnPaste;
            }
            elsif ( $action eq 'BR2' ) {
                $widget->ButtonRelease2 (@args);
            }
            elsif ( $action eq 'B3' ) {
                $widget->PostPopupMenu (@args);
            }
            elsif ( $action eq 'Destroy' ) {
                $widget->Destroy;
            }
            elsif ( $action eq 'Undo' ) {
                $widget->undo;
            }
            elsif ( $action eq 'Redo' ) {
                $widget->redo;
            }
            elsif ( $action =~
                /\A(?:IndentSelectedLines|UnindentSelectedLines|CommentSelectedLines|UncommentSelectedLines)\z/
                )
            {
                $widget->$action;
            }
            return '';
        }
    );
    Tk86::invoke ( 'rename', $command, '::tk86TextAction' );
    return;
}

sub _text_action_script {
    my ($action) = @_;
    return '::tk86TextAction B3 %W %X %Y'         if $action eq 'B3';
    return '::tk86TextAction BR2 %W %x %y; break' if $action eq 'BR2';
    return "::tk86TextAction $action %W";
}

sub _bind_text_class_actions {
    my ( $class, $mw, $readonly ) = @_;
    return $class unless defined($mw);
    _ensure_text_dispatch ($mw);
    my @actions = ( [ '<Button-3>', 'B3' ], [ '<Destroy>', 'Destroy' ] );
    push @actions,
        ( [ '<F1>', 'F1' ], [ '<F2>', 'F2' ], [ '<F3>', 'F3' ], [ '<ButtonRelease-2>', 'BR2' ] )
        unless $readonly;
    for my $spec (@actions) {
        $mw->bindClass ( $class, $spec->[0], _text_action_script ( $spec->[1] ) );
    }
    return $class;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    return _bind_text_class_actions ( $class, $mw, 0 );
}

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk86::invoke_list ( $self->{_path}, @{$command},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

sub bindRdOnly ( $class, $mw ) {
    return $class unless defined($mw);
    for my $sequence (
        qw(
        <Meta-B1-Motion> <Meta-1> <Alt-KeyPress> <Meta-KeyPress>
        <Delete> <Control-h> <Control-d> <Control-k>
        <Control-o> <Control-t> <Control-v> <Control-x> <Shift-Insert>
        <ButtonPress-2> <ButtonRelease-2>
        )
        )
    {
        $mw->bindClass ( $class, $sequence, 'break' );
    }
    $mw->bindClass ( $class, '<KeyPress>',
        'if {"%K" ni {Left Right Up Down Home End Prior Next Shift_L Shift_R Control_L Control_R Alt_L Alt_R Meta_L Meta_R}} {break}'
    );
    $mw->bindClass ( $class, '<Escape>',            '%W tag remove sel 1.0 end' );
    $mw->bindClass ( $class, '<Control-slash>',     '%W tag add sel 1.0 end' );
    $mw->bindClass ( $class, '<Control-backslash>', '%W tag remove sel 1.0 end' );
    return $class;
}

sub _text_raw_insert ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'insert', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub _text_raw_delete ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'delete', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub _raw_delete_tag ( $self, $tag ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
    for ( my $index = $#ranges - 1 ; $index >= 0 ; $index -= 2 ) {
        $self->_text_raw_delete ( $ranges[$index], $ranges[ $index + 1 ] );
    }
    return;
}

sub SeeInsert ($self) {
    $self->See ('insert');
    return;
}

sub SetCursor ( $self, $pos = 'insert' ) {
    $pos = 'end-1c' if $self->compare ( $pos, '==', 'end' );
    $self->markSet ( 'insert', $pos );
    $self->unselectAll;
    $self->See ('insert');
    return;
}

sub clipboardColumnCopy ($self) {
    $self->_column_copy_or_cut (0);
    return;
}

sub clipboardColumnCut ($self) {
    $self->_column_copy_or_cut (1);
    return;
}

sub Column_Copy_or_Cut ( $self, $cut = 0 ) {
    $self->_column_copy_or_cut ( $cut ? 1 : 0 );
    return;
}

sub clipboardPaste ($self) {
    my $text = eval { $self->clipboardGet };
    $self->Insert ($text) if defined($text) && length($text);
    return;
}

sub _column_copy_or_cut ( $self, $cut ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ('sel') );
    unless ( @ranges == 2 ) {
        $self->bell;
        return;
    }
    my ( $start_line, $start_column ) = split /\./, $ranges[0];
    my ( $end_line,   $end_column )   = split /\./, $ranges[1];

    my $start_text = $self->Get ( $start_line . '.0', $start_line . '.0 lineend' );
    $start_text = substr( $start_text, 0, $start_column );
    my $tab_start_column = length( Text::Tabs::expand ($start_text) );

    my $end_text = $self->Get ( $end_line . '.0', $end_line . '.0 lineend' );
    $end_text = substr( $end_text, 0, $end_column );
    my $tab_end_column = length( Text::Tabs::expand ($end_text) );

    my $length  = $tab_end_column - $tab_start_column;
    my $padding = ' ' x ( $tab_end_column + $length + 1 );

    $self->clipboardClear;
    for my $line ( $start_line .. $end_line ) {
        my $line_text = $self->Get ( $line . '.0', $line . '.0 lineend' );
        my $expanded  = Text::Tabs::expand ($line_text) . $padding;
        my $clip      = substr( $expanded, $tab_start_column, $length );
        $clip = '' unless defined($clip);
        $self->clipboardAppend ( $clip . "\n" );
        next unless $cut;
        my $start_string = Text::Tabs::unexpand ( substr( $expanded, 0, $tab_start_column ) );
        my $end_string   = Text::Tabs::unexpand ( substr( $expanded, 0, $tab_end_column ) );
        $self->_text_raw_delete ( $line . '.' . length($start_string),
            $line . '.' . length($end_string) );
    }
    return;
}

sub clipboardColumnPaste ($self) {
    my @ranges = Tk86::splitList ( $self->tagRanges ('sel') );
    if (@ranges) {
        $self->bell;
        return;
    }
    my $clipboard_text = eval { $self->SelectionGet ( '-selection', 'CLIPBOARD' ) };
    return unless defined($clipboard_text) && length($clipboard_text);

    my ( $current_line, $current_column ) = split /\./, $self->Index ('insert');
    my $prefix = $self->Get ( $current_line . '.0', $current_line . '.' . $current_column );
    $current_column = length( Text::Tabs::expand ($prefix) );

    for my $clipboard_line ( split /\n/, $clipboard_text ) {
        if ( $self->OverstrikeMode ) {
            my $line_text = $self->Get ( $current_line . '.0', $current_line . '.0 lineend' );
            $line_text = Text::Tabs::expand ($line_text);
            my $start_string = Text::Tabs::unexpand ( substr( $line_text, 0, $current_column ) );
            my $end_string   = Text::Tabs::unexpand (
                substr( $line_text, 0, $current_column + length($clipboard_line) ) );
            $self->_text_raw_delete (
                $current_line . '.' . length($start_string),
                $current_line . '.' . length($end_string)
            );
        }
        my $line_text = $self->Get ( $current_line . '.0', $current_line . '.0 lineend' );
        $line_text = Text::Tabs::expand ($line_text);
        my $insert_column =
            length( Text::Tabs::unexpand ( substr( $line_text, 0, $current_column ) ) );
        $self->_text_raw_insert ( $current_line . '.' . $insert_column,
            Text::Tabs::unexpand ($clipboard_line) );
        $current_line++;
    }
    return;
}

sub Insert ( $self, @args ) {
    if ( @args == 1 ) {
        my $string = $args[0];
        return unless defined($string) && length($string);
        my @ranges = Tk86::splitList ( $self->tag ( 'ranges', 'sel' ) );
        if (@ranges) {
            my $insert = $self->index ('insert');
            while (@ranges) {
                my ( $first, $last ) = splice @ranges, 0, 2;
                if (   $self->compare ( $first, '<=', $insert )
                    && $self->compare ( $last, '>=', $insert ) )
                {
                    $self->ReplaceSelectionsWith ($string);
                    return;
                }
            }
        }
        $self->insert ( 'insert', $string );
        $self->see    ('insert');
        return;
    }
    $self->insert (@args);
    return;
}

sub selectAll ($self) {
    $self->tagAdd ( 'sel', '1.0', 'end' );
    return;
}

sub unselectAll ($self) {
    $self->tagRemove ( 'sel', '1.0', 'end' );
    return;
}

sub selectLine ($self) {
    $self->tagRemove ( 'sel', '1.0', 'end' );
    $self->tagAdd    ( 'sel', 'insert linestart', 'insert lineend' );
    return;
}

sub selectWord ($self) {
    $self->tagRemove ( 'sel', '1.0', 'end' );
    $self->tagAdd    ( 'sel', 'insert wordstart', 'insert wordend' );
    return;
}

sub GetTextTaggedWith ( $self, $tag ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
    my @text;
    while (@ranges) {
        my $first = shift @ranges;
        my $last  = shift @ranges;
        push @text, $self->Get ( $first, $last );
    }
    return join( "\n", @text );
}

sub DeleteTextTaggedWith ( $self, $tag ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ($tag) );
    for ( my $index = $#ranges - 1 ; $index >= 0 ; $index -= 2 ) {
        $self->Delete ( $ranges[$index], $ranges[ $index + 1 ] );
    }
    return;
}

sub getSelected ($self) {
    return $self->GetTextTaggedWith ('sel');
}

sub deleteSelected ($self) {
    $self->DeleteTextTaggedWith ('sel');
    return;
}

sub InsertSelection ($self) {
    my $text = eval { $self->SelectionGet };
    $self->Insert ($text) if defined($text) && length($text);
    return;
}

sub deleteBefore ($self) {
    if ( $self->compare ( 'insert', '!=', '1.0' ) ) {
        $self->Delete ('insert-1c');
        $self->See    ('insert');
    }
    return;
}

sub Backspace ($self) {
    if ( @{ [ Tk86::splitList ( $self->tagRanges ('sel') ) ] } ) {
        $self->deleteSelected;
    }
    else {
        $self->deleteBefore;
    }
    return;
}

sub OverstrikeMode ( $self, $mode = undef ) {
    $self->{OVERSTRIKE_MODE} = 0 unless exists $self->{OVERSTRIKE_MODE};
    $self->{OVERSTRIKE_MODE} = $mode if defined($mode);
    return $self->{OVERSTRIKE_MODE};
}

sub ToggleInsertMode ($self) {
    $self->OverstrikeMode ( !$self->OverstrikeMode );
    return $self->OverstrikeMode;
}

sub InsertKeypress ( $self, $char ) {
    return unless defined($char) && length($char);
    if ( $self->OverstrikeMode ) {
        my $current = $self->Get ('insert');
        $self->Delete ('insert') unless $current eq "\n";
    }
    $self->Insert ($char);
    return;
}

sub Transpose ($self) {
    my $position = 'insert';
    $position = $self->index ("$position + 1 char")
        if $self->compare ( $position, '!=', "$position lineend" );
    return if $self->compare ( "$position - 1 char", '==', '1.0' );
    my $new = $self->get ("$position - 1 char") . $self->get ("$position - 2 char");
    $self->delete ( "$position - 2 char", $position );
    $self->insert ( 'insert', $new );
    $self->see    ('insert');
    return;
}

sub MenuLabels {
    return qw[~File ~Edit ~Search ~View];
}

sub SearchMenuItems ($self) {
    return [
        [ 'command' => '~Find', -command => [ $self => 'FindPopUp' ] ],
        [
            'command' => 'Find ~Next',
            -command  => [ $self => 'FindSelectionNext' ]
        ],
        [
            'command' => 'Find ~Previous',
            -command  => [ $self => 'FindSelectionPrevious' ]
        ],
        [
            'command' => '~Replace',
            -command  => [ $self => 'FindAndReplacePopUp' ]
        ],
    ];
}

sub GetMenu ($self) {
    return $self->menu;
}

sub TIEHANDLE ( $class, $object ) {
    return $object;
}

sub PRINT {
    my $self       = shift;
    my @view       = Tk86::splitList ( $self->yview );
    my $follow_end = @view >= 2 && $view[1] == 1.0;
    $self->insert ( 'end', $_ ) for @_;
    $self->see    ('end') if $follow_end;
    return $self;
}

sub PRINTF {
    my $self   = shift;
    my $format = shift;
    return $self->PRINT ( sprintf( $format, @_ ) );
}

sub WRITE {
    my ( $self, $scalar, $length, $offset ) = @_;
    $length //= length($scalar);
    $offset //= 0;
    return $self->PRINT ( substr( $scalar, $offset, $length ) );
}

sub Contents ( $self, @text ) {
    if (@text) {
        $self->delete ( '1.0', 'end' );
        $self->insert ( 'end', $_ ) for @text;
        return;
    }
    return $self->get ( '1.0', 'end -1c' );
}

sub SelectTo ( $self, $index, $mode = undef ) {
    $self->{_select_mode} = $mode if defined($mode);
    my $current = $self->index ($index);
    my $anchor  = eval { $self->index ('anchor') };
    if ( !defined($anchor) ) {
        $self->markSet ( 'anchor', $anchor = $current );
        $self->{_mouse_moved} = 0;
    }
    elsif ( $self->compare ( $current, '!=', $anchor ) ) {
        $self->{_mouse_moved} = 1;
    }
    $self->{_select_mode} //= 'char';
    my $selection_mode = $self->{_select_mode};
    my ( $first, $last );
    if ( $selection_mode eq 'word' ) {
        if ( $self->compare ( $current, '<', $anchor ) ) {
            $first = $self->index ("$current wordstart");
            $last  = $self->index ('anchor - 1c wordend');
        }
        else {
            $first = $self->index ('anchor wordstart');
            $last  = $self->index ("$current wordend");
        }
    }
    elsif ( $selection_mode eq 'line' ) {
        if ( $self->compare ( $current, '<', $anchor ) ) {
            $first = $self->index ("$current linestart");
            $last  = $self->index ('anchor - 1c lineend + 1c');
        }
        else {
            $first = $self->index ('anchor linestart');
            $last  = $self->index ("$current lineend + 1c");
        }
    }
    else {
        if ( $self->compare ( $current, '<', $anchor ) ) {
            ( $first, $last ) = ( $current, $anchor );
        }
        else {
            ( $first, $last ) = ( $anchor, $current );
        }
    }
    if ( $self->{_mouse_moved} || $selection_mode ne 'char' ) {
        $self->tagRemove ( 'sel', '1.0', $first );
        $self->tagAdd    ( 'sel', $first, $last );
        $self->tagRemove ( 'sel', $last, 'end' );
    }
    return;
}

sub ResetAnchor ( $self, $index ) {
    my @ranges = Tk86::splitList ( $self->tag ( 'ranges', 'sel' ) );
    if ( !@ranges ) {
        $self->markSet ( 'anchor', $index );
        return;
    }
    my $a = $self->index ($index);
    my $b = $self->index ('sel.first');
    my $c = $self->index ('sel.last');
    if ( $self->compare ( $a, '<', $b ) ) {
        $self->markSet ( 'anchor', 'sel.last' );
        return;
    }
    if ( $self->compare ( $a, '>', $c ) ) {
        $self->markSet ( 'anchor', 'sel.first' );
        return;
    }
    my ($line_a) = split /\./, $a;
    my ($line_b) = split /\./, $b;
    my ($line_c) = split /\./, $c;
    if ( $line_b < $line_c + 2 ) {
        my $total = length( $self->get ( $b, $c ) );
        return if $total <= 2;
        if ( length( $self->get ( $b, $a ) ) < $total / 2 ) {
            $self->markSet ( 'anchor', 'sel.last' );
        }
        else {
            $self->markSet ( 'anchor', 'sel.first' );
        }
        return;
    }
    if ( $line_a - $line_b < $line_c - $line_a ) {
        $self->markSet ( 'anchor', 'sel.last' );
    }
    else {
        $self->markSet ( 'anchor', 'sel.first' );
    }
    return;
}

sub Tag ( $self, $name, @args ) {
    Carp::croak ('Text Tag requires a tag name')
        unless defined($name) && length($name);
    $self->{_Tags_} //= {};
    $self->{_Tags_}{$name} //= do {
        require Tk86::Text::Tag;
        Tk86::Text::Tag->new ( $self, $name );
    };
    $self->{_Tags_}{$name}->configure (@args) if @args;
    return $self->{_Tags_}{$name};
}

sub Tags ( $self, @filter ) {
    my @names = Tk86::splitList ( $self->tagNames (@filter) );
    return map { $self->Tag ($_) } @names;
}

sub Button1 ( $self, $x, $y ) {
    $self->{_select_mode} = 'char';
    $self->{_mouse_moved} = 0;
    $self->SetCursor ( '@' . $x . ',' . $y );
    $self->markSet   ( 'anchor', 'insert' );
    my $state = eval { $self->cget ('-state') } // 'normal';
    $self->focus if $state eq 'normal';
    return;
}

sub B1_Motion ( $self, $x, $y ) {
    return unless defined $self->{_mouse_moved};
    $self->{_mouse_moved} = 1;
    $self->{_motion_x}    = $x;
    $self->{_motion_y}    = $y;
    $self->SelectTo ( '@' . $x . ',' . $y );
    return;
}

sub Button2 ( $self, $x, $y ) {
    $self->scan ( 'mark', $x, $y );
    $self->{_scan_x}      = $x;
    $self->{_scan_y}      = $y;
    $self->{_mouse_moved} = 0;
    return;
}

sub Motion2 ( $self, $x, $y ) {
    if (   !defined( $self->{_scan_x} )
        || $x != $self->{_scan_x}
        || $y != $self->{_scan_y} )
    {
        $self->{_mouse_moved} = 1;
    }
    $self->scan ( 'dragto', $x, $y ) if $self->{_mouse_moved};
    return;
}

sub ButtonRelease2 ( $self, $x = undef, $y = undef ) {
    unless ( $self->{_mouse_moved} ) {
        if ( !defined($y) ) {
            my $event = $self->XEvent or return;
            ( $x, $y ) = ( $event->x, $event->y );
        }
        my $index = '@' . $x . ',' . $y;
        $self->mark ( 'set', 'insert', $index );
        my $selected = eval { $self->SelectionGet };
        $self->insert ( $index, $selected )
            if defined($selected) && length($selected);
        my $state = eval { $self->cget ('-state') } // 'normal';
        $self->focus if $state eq 'normal';
    }
    return;
}

sub AutoScan ( $self, $x = undef, $y = undef ) {
    if ( !defined($y) && $self->{_autoscan} ) {
        ( $x, $y ) = @{ $self->{_autoscan} };
    }
    return unless defined($x) && defined($y);
    my $height = $self->Height;
    my $width  = $self->Width;
    if ( $y >= $height ) {
        $self->yview ( 'scroll', 2, 'units' );
    }
    elsif ( $y < 0 ) {
        $self->yview ( 'scroll', -2, 'units' );
    }
    elsif ( $x >= $width ) {
        $self->xview ( 'scroll', 2, 'units' );
    }
    elsif ( $x < 0 ) {
        $self->xview ( 'scroll', -2, 'units' );
    }
    else {
        $self->{_autoscan_after}->cancel if $self->{_autoscan_after};
        delete $self->{_autoscan_after};
        delete $self->{_autoscan};
        return;
    }
    my $has_anchor = eval { $self->index ('anchor'); 1 };
    $self->markSet  ( 'anchor', 'insert' ) unless $has_anchor;
    $self->SelectTo ( '@' . $x . ',' . $y, 'char' );
    $self->{_autoscan} = [ $x, $y ];
    $self->{_autoscan_after}->cancel if $self->{_autoscan_after};
    $self->{_autoscan_after} = $self->repeat ( 50, sub { $self->AutoScan } );
    return;
}

sub B1_Leave ( $self, $x = undef, $y = undef ) {
    if ( !defined($y) ) {
        my $event = $self->XEvent or return;
        ( $x, $y ) = ( $event->x, $event->y );
    }
    $self->{_autoscan} = [ $x, $y ];
    $self->AutoScan ( $x, $y );
    return;
}

sub KeySelect ( $self, $new ) {
    my @selection_ranges = Tk86::splitList ( $self->tag ( 'ranges', 'sel' ) );
    if ( !@selection_ranges ) {
        $self->markSet ( 'anchor', 'insert' );
        if ( $self->compare ( $new, '<', 'insert' ) ) {
            $self->tagAdd ( 'sel', $new, 'insert' );
        }
        else {
            $self->tagAdd ( 'sel', 'insert', $new );
        }
    }
    else {
        my ( $first, $last ) =
            $self->compare ( $new, '<', 'anchor' )
            ? ( $new, 'anchor' )
            : ( 'anchor', $new );
        $self->tagRemove ( 'sel', '1.0', $first );
        $self->tagAdd    ( 'sel', $first, $last );
        $self->tagRemove ( 'sel', $last, 'end' );
    }
    $self->markSet ( 'insert', $new );
    $self->see     ('insert');
    return;
}

sub Delete ( $self, @args ) {
    if (@args) {
        $self->_dispatch_void ( 'delete', @args );
        return;
    }
    my @ranges = Tk86::splitList ( $self->tag ( 'ranges', 'sel' ) );
    if (@ranges) {
        $self->delete ( $ranges[0], $ranges[1] );
    }
    else {
        $self->delete ('insert');
        $self->see    ('insert');
    }
    return;
}

sub markExists ( $self, $name ) {
    return unless defined($name) && length($name);
    return scalar grep { $_ eq $name } Tk86::splitList ( $self->mark ('names') );
}

sub insertTab ($self) {
    $self->Insert ("\t");
    $self->focus;
    return 'break';
}

sub deleteToEndofLine ($self) {
    if ( $self->compare ( 'insert', '==', 'insert lineend' ) ) {
        $self->Delete ('insert');
    }
    else {
        $self->Delete ( 'insert', 'insert lineend' );
    }
    return;
}

sub openLine ($self) {
    $self->Insert  ("\n");
    $self->markSet ( 'insert', 'insert-1c' );
    return;
}

sub NextPara ( $self, $start = undef ) {
    $start = 'insert' unless defined($start);
    my $pos = $self->index ("$start linestart + 1 line");
    while ( $self->get ($pos) ne "\n" ) {
        return $self->index ('end - 1c') if $self->compare ( $pos, '==', 'end' );
        $pos = $self->index ("$pos + 1 line");
    }
    while ( $self->get ($pos) eq "\n" ) {
        $pos = $self->index ("$pos + 1 line");
        return $self->index ('end - 1c') if $self->compare ( $pos, '==', 'end' );
    }
    my $string = $self->get ( $pos, "$pos lineend" );
    if ( $string =~ /^(\s+)/ ) {
        return $self->index ( "$pos + " . length($1) . ' chars' );
    }
    return $pos;
}

sub UpDownLine ( $self, $n ) {
    $n //= 1;
    $self->see ('insert');
    my $current = $self->Index ('insert');
    my @bbox    = Tk86::splitList ( eval { $self->bbox ($current) }      // '' );
    my @line    = Tk86::splitList ( eval { $self->dlineinfo ($current) } // '' );
    return $current unless @bbox >= 4 && @line >= 4;
    my ( $bx, $by, $bw, $bh ) = @bbox;
    my ( $lx, $ly, $lw, $lh ) = @line;

    if ( $n == -1 && $by <= $bh ) {
        $self->yview ( 'scroll', -1, 'units' );
        my @view = Tk86::splitList ( $self->yview );
        return $current unless @view && $view[0];
        @bbox = Tk86::splitList ( eval { $self->bbox ($current) }      // '' );
        @line = Tk86::splitList ( eval { $self->dlineinfo ($current) } // '' );
        return $current unless @bbox >= 4 && @line >= 4;
        ( $bx, $by, $bw, $bh ) = @bbox;
        ( $lx, $ly, $lw, $lh ) = @line;
    }
    elsif ( $n == 1 ) {
        my $borderwidth = eval { $self->cget ('-bd') }                 // 0;
        my $highlight   = eval { $self->cget ('-highlightthickness') } // 0;
        my $limit       = $self->Height - 2 * $borderwidth - 2 * $highlight - $lh + 1;
        if ( $ly + $lh > $limit ) {
            $self->yview ( 'scroll', 1, 'units' );
            @bbox = Tk86::splitList ( eval { $self->bbox ($current) } // '' );
            @line =
                Tk86::splitList ( eval { $self->dlineinfo ($current) } // '' );
            return $current unless @bbox >= 4 && @line >= 4;
            ( $bx, $by, $bw, $bh ) = @bbox;
            ( $lx, $ly, $lw, $lh ) = @line;
        }
    }
    my $offset = $n == -1 ? $by - $ly + 1 : $ly + $lh + 1 - $by;
    my $test_y = $by + $offset * $n;
    my $orig_x =
        ( !defined( $self->{_updown_origx} ) || ( $self->{_updown_last} // '' ) ne $current )
        ? $bx
        : $self->{_updown_origx};
    $self->{_updown_origx} = $orig_x;
    my $test_x    = $orig_x;
    my $candidate = $self->index ( '@' . $test_x . ',' . $test_y );
    $self->see ($candidate);
    my @new_bbox = Tk86::splitList ( eval { $self->bbox ($candidate) } // '' );

    if ( @new_bbox >= 3 && $test_x > $new_bbox[0] + $new_bbox[2] / 2 ) {
        $test_x = $new_bbox[0] + $new_bbox[2] + 1;
    }
    my $new_index = $self->index ( '@' . $test_x . ',' . $test_y );
    if (   $self->compare ( $new_index, '==', 'end - 1 char' )
        && @new_bbox >= 2
        && $new_bbox[1] == $ly )
    {
        return $current;
    }
    $self->{_updown_last} = $new_index;
    $self->see ($new_index);
    return $new_index;
}

sub adjustSelect ( $self, $index = undef ) {
    if ( !defined($index) ) {
        my $event = $self->XEvent or return;
        $index = eval { $event->xy };
        $index = '@' . $event->x . ',' . $event->y if !defined($index);
    }
    $self->ResetAnchor ($index);
    $self->SelectTo    ( $index, 'char' );
    return;
}

sub PrevPara ( $self, $pos = undef ) {
    $pos = $self->index ( defined($pos) ? "$pos linestart" : 'insert linestart' );
    while (1) {
        my $previous      = $self->index ("$pos - 1 line");
        my $previous_char = $self->get ($previous);
        if ( ( $previous_char eq "\n" && $self->get ($pos) ne "\n" )
            || $pos eq '1.0' )
        {
            my $string = $self->get ( $pos, "$pos lineend" );
            if ( $string =~ /^(\s+)/ ) {
                $pos = $self->index ( "$pos + " . length($1) . ' chars' );
            }
            return $pos
                if $self->compare ( $pos, '!=', 'insert' ) || $pos eq '1.0';
        }
        last if $pos eq '1.0';
        $pos = $previous;
    }
    return $pos;
}

sub ScrollPages ( $self, $count ) {
    my @bbox = Tk86::splitList ( eval { $self->bbox ('insert') } // '' );
    $self->yview ( 'scroll', $count, 'pages' );
    if ( !@bbox ) {
        return $self->index ( '@' . int( $self->Height / 2 ) . ',0' );
    }
    my $x = int( $bbox[0] + $bbox[2] / 2 );
    my $y = int( $bbox[1] + $bbox[3] / 2 );
    return $self->index ( '@' . $x . ',' . $y );
}

sub GotoLineNumber ( $self, $line_number ) {
    return unless defined($line_number);
    $line_number =~ s/\A\s+|\s+\z//g;
    return if $line_number =~ /\D/;
    my ($last_line) = split /\./, $self->Index ('end');
    $line_number = $last_line if $line_number > $last_line;
    $self->{LAST_GOTO_LINE} = $line_number;
    $self->markSet ( 'insert', $line_number . '.0' );
    $self->See     ('insert');
    return;
}

sub Destroy ($self) {
    delete $self->{_Tags_};
    return $self;
}

sub WhatLineNumberPopUp ($self) {
    my ( $line, $column ) = split /\./, $self->Index ('insert');
    my $popup = $self->{WHAT_LINE_NUMBER_POPUP};
    unless ( defined($popup) && $popup->Exists ) {
        require Tk86::DialogBox;
        $popup = Tk86::DialogBox->new (
            $self,
            -buttons => ['OK'],
            -title   => 'What Line Number',
        );
        $self->{WHAT_LINE_NUMBER_POPUP} = $popup;
        my $frame = $popup->Subwidget ('top');
        my $label = $frame->Label ( -text => '' );
        $label->pack      ( -side => 'left', -padx => 6, -pady => 6 );
        $popup->Advertise ( message => $label );
    }
    $popup->Subwidget ('message')
        ->configure ( -text => "The cursor is on line $line (column is $column)" );
    my $result = $popup->Show;
    return defined($result) ? lc($result) : undef;
}

sub GotoLineNumberPopUp ($self) {
    my $popup = $self->{GOTO_LINE_NUMBER_POPUP};
    unless ( defined $self->{LAST_GOTO_LINE} ) {
        my ($line) = split /\./, $self->Index ('insert');
        $self->{LAST_GOTO_LINE} = $line;
    }
    my $selected = eval { $self->SelectionGet ( -selection => 'PRIMARY' ) };
    if ( defined($selected) && length($selected) && $selected !~ /\D/ ) {
        $self->{LAST_GOTO_LINE} = $selected;
    }
    unless ( defined($popup) && $popup->Exists ) {
        require Tk86::DialogBox;
        $popup = Tk86::DialogBox->new (
            $self,
            -buttons => [ 'Ok', 'Cancel' ],
            -title   => 'Goto Line Number',
        );
        $self->{GOTO_LINE_NUMBER_POPUP} = $popup;
        my $frame = $popup->Subwidget ('top');
        $frame->Label ( -text => 'Enter line number: ' )->pack ( -side => 'left' );
        my $entry = $frame->Entry ( -background => 'white', -width => 25 );
        $entry->pack      ( -side => 'left', -fill => 'x' );
        $popup->Advertise ( entry => $entry );
        $entry->bind ( '<Return>', sub { $popup->Subwidget ('B_Ok')->invoke; return 'break' } );
    }
    my $entry = $popup->Subwidget ('entry');
    $entry->delete ( 0, 'end' );
    $entry->insert ( 0, $self->{LAST_GOTO_LINE} );
    my $result = $popup->Show;
    if ( defined($result) && $result eq 'Ok' ) {
        $self->GotoLineNumber ( $entry->Get );
    }
    return;
}

sub _search_next_index ( $self, $direction, $mode, $case, $pattern, $start, $wrap = 0 ) {
    my $count_name = '::tk86SearchCount';
    Tk86::eval ("set $count_name 0");
    my @args = grep { defined($_) && length($_) } ( $direction, $mode );
    push @args, '-nocase' if defined($case) && $case eq '-nocase';
    push @args, '-count', $count_name, '--', $pattern, $start;
    unless ($wrap) {
        my $stop = defined($direction) && $direction =~ /\A-b/ ? '1.0' : 'end';
        push @args, $stop;
    }
    my $index = $self->Search (@args);
    my $count = Tk86::eval ("set $count_name");
    return unless defined($index) && length($index);
    return ( $index, 0 + $count );
}

sub _find_next ( $self, $direction, $mode, $case, $pattern, $wrap ) {
    my $forward = defined($direction) && $direction =~ /\A-f/;
    eval {
        if ($forward) {
            $self->markSet ( 'insert',  'sel.last' );
            $self->markSet ( 'current', 'sel.last' );
        }
        else {
            $self->markSet ( 'insert',  'sel.first' );
            $self->markSet ( 'current', 'sel.first' );
        }
    };
    my $saved_index = $self->Index ('insert');
    $self->unselectAll;
    my ( $index, $count ) =
        $self->_search_next_index ( $direction, $mode, $case, $pattern, $saved_index, $wrap );
    return 0 unless defined($index) && length($index);
    my ( $line, $column ) = split /\./, $index;
    my $end = $line . '.' . ( $column + $count );
    $self->tagAdd ( 'sel', $index, $end );
    $self->See    ($index);
    my $new_index = $forward ? $end : $index;
    $self->markSet ( 'insert',  $new_index );
    $self->markSet ( 'current', $new_index );
    my $compared_index = $self->Index ('insert');
    return $compared_index eq $saved_index ? 0 : 1;
}

sub FindNext ( $self, $direction, $mode, $case, $pattern ) {
    return $self->_find_next ( $direction, $mode, $case, $pattern, 1 );
}

sub FindSelectionNext ($self) {
    my $selected = eval { $self->SelectionGet ( -selection => 'PRIMARY' ) };
    return unless defined($selected) && length($selected);
    return $self->FindNext ( '-forward', '-exact', '-case', $selected );
}

sub FindSelectionPrevious ($self) {
    my $selected = eval { $self->SelectionGet ( -selection => 'PRIMARY' ) };
    return unless defined($selected) && length($selected);
    return $self->FindNext ( '-backward', '-exact', '-case', $selected );
}

sub FindAll ( $self, $mode, $case, $pattern ) {
    $self->unselectAll;
    my $start = '1.0';
    my $found = 0;
    while (1) {
        my ( $index, $count ) =
            $self->_search_next_index ( '-forward', $mode, $case, $pattern, $start );
        last unless defined($index);
        my ( $line, $column ) = split /\./, $index;
        my $end = $line . '.' . ( $column + $count );
        $self->tagAdd ( 'sel', $index, $end );
        $start = $end;
        $found++;
    }
    return $found;
}

sub _replace_selections_with ( $self, $text ) {
    my @ranges = Tk86::splitList ( $self->tagRanges ('sel') );
    return unless @ranges;
    for ( my $index = 0 ; $index < @ranges ; $index++ ) {
        $self->markSet ( 'mark_sel_' . $index, $ranges[$index] );
    }
    for ( my $index = 0 ; $index < @ranges ; $index += 2 ) {
        my $first = $self->index ( 'mark_sel_' . $index );
        my $last  = $self->index ( 'mark_sel_' . ( $index + 1 ) );
        Tk86::invoke ( $self->{_path}, 'insert', $last,  $text );
        Tk86::invoke ( $self->{_path}, 'delete', $first, $last );
    }
    $self->markSet ( 'insert', $self->index ( 'mark_sel_' . ($#ranges) ) );
    for ( my $index = 0 ; $index < @ranges ; $index++ ) {
        $self->markUnset ( 'mark_sel_' . $index );
    }
    return;
}

sub ReplaceSelectionsWith ( $self, $text ) {
    $self->_replace_selections_with ($text);
    return;
}

sub FindAndReplaceAll ( $self, $mode, $case, $find, $replace ) {
    $self->markSet ( 'insert', '1.0' );
    $self->unselectAll;
    my $count = 0;
    while ( $self->_find_next ( '-forward', $mode, $case, $find, 0 ) ) {
        $self->_replace_selections_with ($replace);
        $count++;
    }
    return $count;
}

sub findandreplacepopup ( $self, $find_only = 0 ) {
    if ( $self->{FIND_POPUP} && $self->{FIND_POPUP}->Exists ) {
        $self->{FIND_POPUP}->destroy;
    }
    my $popup = $self->Toplevel ( -title => $find_only ? 'Find' : 'Find and Replace' );
    $popup->wmTransient ( $self->toplevel );
    $popup->wmResizable ( 'yes', 'no' );
    my $frame = $popup->Frame;
    $frame->pack ( -fill => 'both', -expand => 1, -padx => 4, -pady => 4 );
    my $find_entry = $frame->Entry ( -width => 30 );
    $find_entry->pack ( -fill => 'x' );
    my $replace_entry;

    if ( !$find_only ) {
        $replace_entry = $frame->Entry ( -width => 30 );
        $replace_entry->pack ( -fill => 'x' );
    }
    my $buttons = $popup->Frame;
    $buttons->pack ( -fill => 'x' );
    my $find = sub {
        return $self->FindNext ( '-forward', '-exact', '-case', $find_entry->Get );
    };
    $frame->Button ( -text => 'Find', -command => $find )->pack ( -side => 'left' );
    $frame->Button (
        -text    => 'Find All',
        -command => sub { $self->FindAll ( '-exact', '-case', $find_entry->Get ) },
    )->pack ( -side => 'left' );
    if ($replace_entry) {
        $frame->Button (
            -text    => 'Replace',
            -command => sub { $self->ReplaceSelectionsWith ( $replace_entry->Get ) },
        )->pack ( -side => 'left' );
        $frame->Button (
            -text    => 'Replace All',
            -command => sub {
                $self->FindAndReplaceAll ( '-exact', '-case',
                    $find_entry->Get, $replace_entry->Get );
            },
        )->pack ( -side => 'left' );
    }
    my $cancel = sub { $popup->destroy };
    $frame->Button    ( -text => 'Cancel', -command => $cancel )->pack ( -side => 'left' );
    $find_entry->bind ( '<Return>', $find );
    $find_entry->bind ( '<Escape>', $cancel );
    $find_entry->focus;
    $self->{FIND_POPUP} = $popup;
    return $popup;
}

sub FindPopUp ($self) {
    return $self->findandreplacepopup (1);
}

sub FindAndReplacePopUp ($self) {
    return $self->findandreplacepopup (0);
}

sub ViewMenuItems ($self) {
    my $wrap = $self->cget ('-wrap');
    return [
        [
            'command', 'Goto ~Line...', -command => [ $self, 'GotoLineNumberPopUp' ]
        ],
        [
            'command', '~Which Line?', -command => [ $self, 'WhatLineNumberPopUp' ]
        ],
        [
            'cascade'  => 'Wrap',
            -tearoff   => 0,
            -menuitems => [
                [
                    'radiobutton',
                    'Word',
                    -variable => \$wrap,
                    -value    => 'word',
                    -command  => sub { $self->configure ( -wrap => 'word' ) },
                ],
                [
                    'radiobutton',
                    'Character',
                    -variable => \$wrap,
                    -value    => 'char',
                    -command  => sub { $self->configure ( -wrap => 'char' ) },
                ],
                [
                    'radiobutton',
                    'None',
                    -variable => \$wrap,
                    -value    => 'none',
                    -command  => sub { $self->configure ( -wrap => 'none' ) },
                ],
            ],
        ],
    ];
}

sub EditMenuItems ($self) {
    my @items;
    for my $operation ( $self->clipEvents ) {
        push @items, [ 'command', "~$operation", -command => [ $self, "clipboard$operation" ] ];
    }
    push @items,
        '-',
        [ 'command', 'Select All',   -command => [ $self, 'selectAll' ] ],
        [ 'command', 'Unselect All', -command => [ $self, 'unselectAll' ] ];
    return \@items;
}

sub tagNextrange {
    my $self = shift;
    return Tk86::list_result ( scalar $self->tag ( 'nextrange', @_ ) );
}

sub tagNextRange {
    my $self = shift;
    return Tk86::list_result ( scalar $self->tag ( 'nextrange', @_ ) );
}

sub tagPrevrange {
    my $self = shift;
    return Tk86::list_result ( scalar $self->tag ( 'prevrange', @_ ) );
}

sub tagPrevRange {
    my $self = shift;
    return Tk86::list_result ( scalar $self->tag ( 'prevrange', @_ ) );
}

sub tagRanges {
    my $self   = shift;
    my @ranges = Tk86::splitList ( $self->tag ( 'ranges', @_ ) );
    return Tk86::list_result ( \@ranges );
}

sub tagNames {
    my $self = shift;
    return Tk86::list_result ( scalar $self->tag ( 'names', @_ ) );
}

sub markNames {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'markNames', @_ ) );
}

sub imageNames {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'imageNames', @_ ) );
}

sub windowNames {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'windowNames', @_ ) );
}

sub peerNames {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'peerNames', @_ ) );
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

1;
