package Tk86::FileSelect;
use v5.44;
use utf8;
use Carp;
use Cwd            qw(abs_path);
use File::Basename qw(fileparse);
use File::Spec;
use Time::HiRes qw(sleep);
use parent 'Tk86::Toplevel';
use Tk86 ();

our @EXPORT_OK = qw(glob_to_re);

my @LABEL_DELEGATE_NAMES = qw(
    Activebackground Activeforeground Anchor Background Bitmap Borderwidth Compound
    Cursor Disabledforeground Font Foreground Height Highlightbackground
    Highlightcolor Highlightthickness Image Justify Padx Pady Relief State
    Takefocus Underline Width Wraplength
);
my %LABEL_DELEGATE         = map { ( "-label$_" => '-' . lcfirst($_) ) } @LABEL_DELEGATE_NAMES;
my @LISTBOX_DELEGATE_NAMES = qw(
    -state -selectmode -exportselection -font -disabledforeground
    -selectbackground -selectborderwidth -selectforeground -setgrid
    -activestyle -listvariable -xscrollcommand -yscrollcommand
);
my %LISTBOX_DELEGATE    = map { $_ => 1 } @LISTBOX_DELEGATE_NAMES;
my %TEXT_OPTION_DEFAULT = (
    '-acceptlabel'   => 'Accept',
    '-cancellabel'   => 'Cancel',
    '-resetlabel'    => 'Reset',
    '-homelabel'     => 'Home',
    '-filelabel'     => 'File',
    '-filelistlabel' => 'Files',
    '-dirlabel'      => 'Directory',
    '-dirlistlabel'  => 'Directories',
);

my %META = (
    '-width'            => [ 'width',            'Width',            14 ],
    '-height'           => [ 'height',           'Height',           14 ],
    '-directory'        => [ 'directory',        'Directory',        '.' ],
    '-initialdir'       => [ '-directory',       'Directory',        '.' ],
    '-filelabel'        => [ 'fileLabel',        'FileLabel',        'File' ],
    '-initialfile'      => [ 'initialfile',      'Initialfile',      '' ],
    '-filelistlabel'    => [ 'filelistlabel',    'Filelistlabel',    'Files' ],
    '-filter'           => [ 'filter',           'Filter',           undef ],
    '-defaultextension' => [ 'defaultextension', 'Defaultextension', undef ],
    '-regexp'           => [ 'regexp',           'Regexp',           undef ],
    '-dirlistlabel'     => [ 'dirlistlabel',     'Dirlistlabel',     'Directories' ],
    '-dirlabel'         => [ 'dirlabel',         'Dirlabel',         'Directory' ],
    '-accept'           => [ 'accept',           'Accept',           undef ],
    '-command'          => [ 'command',          'Command',          undef ],
    '-transient'        => [ 'transient',        'Transient',        1 ],
    '-verify'           => [ 'verify',           'Verify',           ['!-d'] ],
    '-create'           => [ 'create',           'Create',           0 ],
    '-acceptlabel'      => [ 'acceptlabel',      'Acceptlabel',      'Accept' ],
    '-cancellabel'      => [ 'cancellabel',      'Cancellabel',      'Cancel' ],
    '-resetlabel'       => [ 'resetlabel',       'Resetlabel',       'Reset' ],
    '-homelabel'        => [ 'homelabel',        'Homelabel',        'Home' ],
    '-scrollbars'       => [ 'scrollbars',       'Scrollbars',       'se' ],
    '-filetypes'        => [ 'filetypes',        'Filetypes',        undef ],
    '-selectmode'       => [ 'selectMode',       'SelectMode',       'browse' ],
    '-multiple'         => [ 'multiple',         'Multiple',         0 ],
    '-confirmoverwrite' => [ 'confirmoverwrite', 'Confirmoverwrite', 0 ],
    '-directoryonly'    => [ 'directoryonly',    'Directoryonly',    0 ],
    '-typevariable'     => [ 'typevariable',     'Typevariable',     undef ],
    '-title'            => [ 'title',            'Title',            'FileSelect' ],
    '-type'             => [ 'type',             'Type',             'open' ],
    '-force'            => [ 'force',            'Force',            0 ],
    '-sortcmd'          => [ 'sortcmd',          'Sortcmd',          undef ],
);

sub translate ( $prefix, $char ) {
    return "\\$char" if length($prefix);
    return '.*'      if $char eq '*';
    return '.'       if $char eq '?';
    return quotemeta($char);
}

sub glob_to_re ($glob) {
    my $regex = quotemeta($glob);
    $regex =~ s/\\\*/.*/g;
    $regex =~ s/\\\?/./g;
    return sub { return $_[0] =~ /^$regex\z/ };
}

sub new ( $class, $parent, %args ) {
    my $directory   = delete $args{-directory}   // delete $args{-initialdir} // '.';
    my $initialFile = delete $args{-initialfile} // '';
    my $filter      = delete $args{-filter}      // '*';
    my $regexp      = delete $args{-regexp};
    my $create      = delete $args{-create} // 0;
    my $verify      = delete $args{-verify} // ['!-d'];
    my $accept      = delete $args{-accept};
    my $command     = delete $args{-command};
    my $transient   = delete $args{-transient} // 1;
    my $multiple    = delete $args{-multiple}  // 0;
    my $filetypes   = delete $args{-filetypes};
    my $typevar     = delete $args{-typevariable};
    my $confirm     = delete $args{-confirmoverwrite} // 0;
    my $default_ext = delete $args{-defaultextension};
    my $dir_only    = delete $args{-directoryonly} // 0;
    my $title       = delete $args{-title};
    my $scrollbars  = delete $args{-scrollbars} // 'se';
    my $width       = delete $args{-width}      // 14;
    my $height      = delete $args{-height}     // 14;

    my $foreground;
    my $has_foreground = 0;
    if ( exists $args{-foreground} ) {
        $foreground     = delete $args{-foreground};
        $has_foreground = 1;
    }
    if ( exists $args{-fg} ) {
        $foreground     = delete $args{-fg};
        $has_foreground = 1;
    }
    my %popup;
    for my $option (qw(-popover -popanchor -overanchor)) {
        $popup{$option} = delete $args{$option} if exists $args{$option};
    }
    my %text_options;
    for my $option ( keys %TEXT_OPTION_DEFAULT ) {
        $text_options{$option} =
            exists $args{$option} ? delete $args{$option} : $TEXT_OPTION_DEFAULT{$option};
    }
    my %label_options;
    for my $option ( keys %LABEL_DELEGATE ) {
        $label_options{$option} = delete $args{$option} if exists $args{$option};
    }
    my $label_text = delete $args{-label};
    my $label_var  = delete $args{-labelVariable};
    my $label_pack = delete $args{-labelPack};
    my %listbox_options;
    for my $option (@LISTBOX_DELEGATE_NAMES) {
        $listbox_options{$option} = delete $args{$option} if exists $args{$option};
    }

    my $self = $class->_create ( $parent, 'toplevel', 'fileselect', %args );
    $self->title ( defined($title) ? $title : 'FileSelect' );
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    $self->_exposed_option_set ( -foreground => $foreground ) if $has_foreground;
    $self->{_exposed_options}{-foreground} //= '#000000';
    $self->{_directory}        = $directory;
    $self->{_initialfile}      = $initialFile;
    $self->{_filter}           = $filter;
    $self->{_regexp}           = $regexp;
    $self->{_create}           = $create;
    $self->{_verify}           = $verify;
    $self->{_accept}           = $accept;
    $self->{_command}          = $command;
    $self->{_transient}        = $transient;
    $self->{_multiple}         = $multiple;
    $self->{_filetypes}        = $filetypes;
    $self->{_typevariable}     = $typevar;
    $self->{_confirmoverwrite} = $confirm;
    $self->{_directory_only}   = $dir_only ? 1 : 0;
    $self->{_selected}         = undef;
    $self->{_done}             = 0;
    $self->{_dir_text}         = $directory;
    $self->{_scrollbars}       = $scrollbars;
    $self->{_width}            = $width;
    $self->{_height}           = $height;

    for my $option ( keys %text_options ) {
        my $key = $option;
        $key =~ s/\A-//;
        $self->{"_$key"} = $text_options{$option};
    }
    $self->transient ( $parent->PathName );
    $self->withdraw;

    my $dirRow = $self->Frame;
    $dirRow->pack ( -side => 'top', -fill => 'x' );
    $self->{_dir_label} = $self->Label ( -text => "$text_options{-dirlabel}:" );
    $self->{_dir_label}->pack ( -in => $dirRow, -side => 'left' );
    my $dirEntry = $self->Entry ( -textvariable => \$self->{_dir_text} );
    $dirEntry->pack ( -in => $dirRow, -side => 'right', -expand => 1, -fill => 'x' );
    $dirEntry->bind ( '<Return>', sub { return $self->validateDir ( $self->{_dir_text} ) } );

    my $middle = $self->Frame;
    $middle->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $dirList = $self->Scrolled (
        'Listbox',
        -scrollbars      => $scrollbars,
        -width           => $width,
        -height          => $height,
        -exportselection => 0
    );
    $dirList->pack ( -in => $middle, -side => 'left', -expand => 1, -fill => 'both' );
    my %file_list_args = (
        -scrollbars      => $scrollbars,
        -width           => $width,
        -height          => $height,
        -exportselection => 0,
        -selectmode      => $multiple ? 'extended' : 'browse',
        %listbox_options,
    );
    my $fileList = $self->Scrolled ( 'Listbox', %file_list_args );
    $fileList->pack ( -in => $middle, -side => 'right', -expand => 1, -fill => 'both' );
    $dirList->bind (
        '<Double-Button-1>',
        sub {
            my @selected = Tk86::splitList (
                $dirList->Subwidget ('scrolled')->get ( 'sel.first', 'sel.last' ) );
            return $self->Accept_dir ( $selected[0] ) if @selected;
            return;
        }
    );
    $fileList->bind ( '<Double-Button-1>', sub { return $self->Accept } );

    require Tk86::Label;
    my $label_widget;
    {
        my %label_args =
            ( -text => defined($label_text) ? $label_text : $text_options{-filelistlabel} );
        $label_args{-textvariable} = $label_var if defined($label_var);
        for my $option ( keys %label_options ) {
            $label_args{ $LABEL_DELEGATE{$option} } = $label_options{$option};
        }
        $label_widget = Tk86::Label->new ( $fileList, %label_args );
        if ( ref($label_pack) eq 'ARRAY' && @{$label_pack} ) {
            $label_widget->pack ( @{$label_pack} );
        }
        else {
            $label_widget->pack ( -side => 'top', -fill => 'x' );
        }
        $self->{_label} = $label_widget;
        $self->Advertise ( 'label' => $label_widget );
    }

    my $buttons = $self->Frame;
    $buttons->pack ( -side => 'right', -fill => 'y' );
    for my $button (
        [ 'Accept', $text_options{-acceptlabel}, sub { return $self->Accept } ],
        [ 'Cancel', $text_options{-cancellabel}, sub { return $self->Cancel } ],
        [ 'Reset',  $text_options{-resetlabel},  sub { return $self->directory ('.') } ],
        [
            'Home', $text_options{-homelabel}, sub { return $self->directory ( $ENV{HOME} // '.' ) }
        ]
        )
    {
        my $widget = $self->Button ( -text => $button->[1], -command => $button->[2] );
        $widget->pack ( -in => $buttons, -side => 'top', -fill => 'x', -expand => 1 );
        $self->{_buttons}{ $button->[0] } = $widget;
    }

    my $fileRow = $self->Frame;
    $fileRow->pack ( -side => 'bottom', -fill => 'x' );
    $self->{_file_label} = $self->Label ( -text => "$text_options{-filelabel}:" );
    $self->{_file_label}->pack ( -in => $fileRow, -side => 'left' );
    my $fileEntry = $self->Entry ( -textvariable => \$self->{_initialfile} );
    $fileEntry->pack ( -in => $fileRow, -side => 'right', -expand => 1, -fill => 'x' );
    $fileEntry->bind ( '<Return>', sub { return $self->validateFile ( $self->{_initialfile} ) } );

    my $typeRow = $self->Frame;
    $typeRow->pack ( -side => 'bottom', -fill => 'x' );
    $self->Label ( -text => 'File type:' )->pack ( -in => $typeRow, -side => 'left' );
    my $filetypeMenu = $self->Optionmenu (
        -command => sub {
            return if $self->{_updating_filetype};
            return $self->filetype ( $_[0] );
        }
    );
    $filetypeMenu->pack ( -in => $typeRow, -side => 'right', -expand => 1, -fill => 'x' );
    $self->{_filetype_menu} = $filetypeMenu;

    $self->{_dir_list}   = $dirList;
    $self->{_file_list}  = $fileList;
    $self->{_dir_entry}  = $dirEntry;
    $self->{_file_entry} = $fileEntry;
    $self->Advertise ( 'dir_list'      => $dirList );
    $self->Advertise ( 'file_list'     => $fileList );
    $self->Advertise ( 'dir_entry'     => $dirEntry );
    $self->Advertise ( 'file_entry'    => $fileEntry );
    $self->Advertise ( 'filetype_menu' => $filetypeMenu );
    my $errorDialog = $self->Dialog (
        -title   => 'File Select Error',
        -bitmap  => 'error',
        -buttons => ['Dismiss']
    );
    $self->{_error_dialog} = $errorDialog;
    $self->Advertise                ( 'dialog' => $errorDialog );
    $self->protocol                 ( 'WM_DELETE_WINDOW', sub { return $self->Cancel } );
    $self->filetypes                ($filetypes)   if defined($filetypes);
    $self->defaultextension         ($default_ext) if defined($default_ext);
    $self->directory                ($directory);
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub Advertise ( $self, $name, $widget = undef ) {
    if ( defined($widget) ) {
        $self->{_advertised}{$name} = $widget;
    }
    return $self->{_advertised}{$name};
}

sub Subwidget ( $self, $name ) {
    return $self->{_advertised}{$name};
}

sub filetypes ( $self, $types = undef ) {
    if ( defined($types) ) {
        Carp::croak ('-filetypes requires an array reference') unless ref($types) eq 'ARRAY';
        $self->{_filetypes} = $types;
        if ( @{$types} && ref( $types->[0] ) eq 'ARRAY' && @{ $types->[0] } > 1 ) {
            my $patterns = $types->[0][1];
            my $first    = ref($patterns) eq 'ARRAY' ? $patterns->[0] : $patterns;
            $self->filter ($first) if defined($first) && !defined( $self->{_filter_set} );
        }
        $self->_update_typevariable;
        $self->_update_filetype_menu;
        $self->reread;
    }
    return $self->{_filetypes} // [];
}

sub _update_filetype_menu ($self) {
    my $menu    = $self->{_filetype_menu} or return;
    my @types   = grep { ref($_) eq 'ARRAY' && @{$_} } @{ $self->{_filetypes} // [] };
    my @options = map  { [ $_->[0], $_->[0] ] } @types;
    $menu->options ( \@options );
    return unless @types;
    my $target = $self->{_typevariable};
    my $label  = defined($target) && ref($target) eq 'SCALAR' ? $$target : $types[0][0];
    $label = $types[0][0] unless grep { $_->[0] eq $label } @types;
    $self->{_updating_filetype} = 1;
    $menu->setOption ( $label, $label );
    delete $self->{_updating_filetype};
    return;
}

sub _update_typevariable ($self) {
    my $target = $self->{_typevariable};
    return unless defined($target) && ref($target) eq 'SCALAR';
    my $types = $self->{_filetypes} // [];
    $$target = @{$types} && ref( $types->[0] ) eq 'ARRAY' ? $types->[0][0] : '';
    return;
}

sub filetype ( $self, $which = undef ) {
    my $types = $self->{_filetypes} // [];
    return unless @{$types};
    my $entry;
    if ( !defined($which) ) {
        $entry = $types->[0];
    }
    elsif ( $which =~ /\A\d+\z/ ) {
        $entry = $types->[$which];
    }
    else {
        ($entry) = grep { ref($_) eq 'ARRAY' && $_->[0] eq $which } @{$types};
    }
    return unless $entry && ref($entry) eq 'ARRAY';
    my $patterns = $entry->[1];
    my $first    = ref($patterns) eq 'ARRAY' ? $patterns->[0] : $patterns;
    if ( defined($first) ) {
        $self->{_filter}     = $first;
        $self->{_filter_set} = 1;
        $self->reread;
    }
    my $target = $self->{_typevariable};
    $$target = $entry->[0] if defined($target) && ref($target) eq 'SCALAR';
    if ( my $menu = $self->{_filetype_menu} ) {
        $self->{_updating_filetype} = 1;
        $menu->setOption ( $entry->[0], $entry->[0] );
        delete $self->{_updating_filetype};
    }
    return $entry->[0];
}

sub confirm_overwrite ( $self, $path ) {
    return 1 unless $self->{_confirmoverwrite} && -e $path;
    my $box = $self->MsgBox (
        -type    => 'yesno',
        -message => "File exists:\n$path\nOverwrite?",
    );
    return $box->Show eq 'yes';
}

sub multiple ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_multiple} = $value ? 1 : 0;
        $self->{_file_list}->Subwidget ('scrolled')
            ->configure ( -selectmode => $self->{_multiple} ? 'extended' : 'browse' );
    }
    return $self->{_multiple};
}

sub _matches ( $self, $name ) {
    return $name =~ /^$self->{_regexp}\z/ if defined $self->{_regexp};
    my $matcher = glob_to_re ( $self->{_filter} // '*' );
    return $matcher-> ($name);
}

sub _accept_path ( $self, $path ) {
    my $callback = $self->{_accept};
    return 1 unless defined($callback);
    return $callback-> ($path) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $path );
    }
    return $callback->Call ($path) if $callback->can ('Call');
    croak ('invalid Tk86 FileSelect accept callback');
}

sub _verify_path ( $self, $path ) {
    my %tests = (
        '-e' => sub { return -e $_[0] },
        '-f' => sub { return -f $_[0] },
        '-d' => sub { return -d $_[0] },
        '-r' => sub { return -r $_[0] },
        '-w' => sub { return -w $_[0] },
        '-x' => sub { return -x $_[0] },
        '-s' => sub { return -s $_[0] },
        '-z' => sub { return -z $_[0] },
        '-l' => sub { return -l $_[0] },
        '-T' => sub { return -T $_[0] },
        '-B' => sub { return -B $_[0] },
    );
    for my $stored ( @{ $self->{_verify} } ) {
        my $spec = $stored;
        if ( ref($spec) eq 'ARRAY' && ref( $spec->[0] ) eq 'CODE' ) {
            my ( $code, @extra ) = @{$spec};
            return 'failed verification' unless $code-> ( $self, $path, @extra );
            next;
        }
        if ( ref($spec) eq 'CODE' ) {
            return 'failed verification' unless $spec-> ( $self, $path );
            next;
        }
        my $negate = $spec =~ s/^!//;
        my $test   = $tests{$spec};
        return "failed '$spec' test" unless $test;
        my $result = $test-> ($path);
        $result = !$result if $negate;
        return "failed '$spec' test" unless $result;
    }
    return;
}

sub _invoke_command ($self) {
    my $callback = $self->{_command};
    return unless defined($callback);
    my @selected = @{ $self->{_selected} };
    return $callback-> (@selected) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @selected );
    }
    return $callback->Call (@selected) if $callback->can ('Call');
    croak ('invalid Tk86 FileSelect command callback');
}

sub Error ( $self, $message ) {
    my $dialog = $self->Subwidget ('dialog');
    $dialog->configure ( -text => $message );
    return $dialog->Show;
}

sub Accept ($self) {
    $self->_require_alive;
    if ( $self->{_directory_only} ) {
        $self->{_selected} = [ $self->{_directory} ];
        $self->{_done}     = 1;
        $self->_invoke_command;
        return;
    }
    my $dir   = $self->{_directory};
    my @names = ( $self->{_initialfile} );
    if ( $self->{_multiple} ) {
        my $list     = $self->{_file_list}->Subwidget ('scrolled');
        my @selected = $list->curselection;
        if (@selected) {
            @names = map { $list->get ($_) } @selected;
        }
    }
    my @selected;
    for my $name (@names) {
        next unless defined($name) && length($name);
        if ( $self->{_create} ) {
            my $ext = $self->defaultextension;
            $name .= $ext if defined($ext) && $ext ne '' && $name !~ /\Q$ext\E\z/;
        }
        my $path = File::Spec->file_name_is_absolute ($name) ? $name : "$dir/$name";
        if ( $self->{_create} && -e $path && !$self->confirm_overwrite ($path) ) {
            return;
        }
        if ( !-e $path ) {
            if ( $self->{_create} && -w $dir ) {
                if ( !$self->_matches ($name) ) {
                    $self->Error ("'$name' does not match the current filter");
                    return;
                }
            }
            else {
                $self->Error ("'$name' does not exist");
                return;
            }
        }
        else {
            my $error = $self->_verify_path ($path);
            if ($error) {
                $self->Error ("'$name' $error");
                return;
            }
        }
        if ( !$self->_accept_path ($path) ) {
            $self->Error ("'$name' is not acceptable");
            return;
        }
        push @selected, $path;
    }
    if (@selected) {
        $self->{_selected} = \@selected;
        $self->{_done}     = 1;
        $self->_invoke_command;
    }
    return;
}

sub Cancel ($self) {
    $self->{_selected} = undef;
    $self->{_done}     = 1;
    $self->withdraw unless $self->{_transient};
    return 1;
}

sub Accept_dir ( $self, $name = undef ) {
    return unless defined($name);
    return $self->directory ( File::Spec->catfile ( $self->{_directory}, $name ) );
}

sub directory ( $self, $dir = undef ) {
    if ( defined($dir) ) {
        if ( $dir eq '~' ) {
            $dir = $ENV{HOME} // '.';
        }
        elsif ( $dir =~ m{^~/} ) {
            $dir = ( $ENV{HOME} // '' ) . substr( $dir, 1 );
        }
        my $absolute = abs_path ($dir);
        $dir = $absolute if defined($absolute);
        croak ("cannot open Tk86 directory: $dir") unless defined($absolute) && -d $absolute;
        $self->{_directory} = $absolute;
        $self->{_dir_text}  = $absolute;
        $self->reread;
    }
    return $self->{_directory};
}

sub filter ( $self, $glob = undef ) {
    if ( defined($glob) ) {
        $self->{_filter}     = $glob;
        $self->{_filter_set} = 1;
        $self->reread;
    }
    return $self->{_filter};
}

sub regexp ( $self, $regexp = undef ) {
    if ( defined($regexp) ) {
        $self->{_regexp} = $regexp;
        $self->reread;
    }
    return $self->{_regexp};
}

sub defaultextension ( $self, $extension = undef ) {
    if ( defined($extension) ) {
        $extension = ".$extension" if $extension !~ /^\./;
        return $self->filter ("*$extension");
    }
    my ($ext) = ( $self->{_filter} // '' ) =~ /(\.[^.]*)\z/;
    return $ext;
}

sub reread ($self) {
    my $dir      = $self->{_directory};
    my $dirList  = $self->{_dir_list}->Subwidget ('scrolled');
    my $fileList = $self->{_file_list}->Subwidget ('scrolled');
    $dirList->delete  ( 0, 'end' );
    $fileList->delete ( 0, 'end' );
    if ( opendir( my $dh, $dir ) ) {
        my @entries = sort readdir($dh);
        closedir($dh);
        my ( @dirs, @files );
        for my $name (@entries) {
            next if $name eq '.' || $name eq '..';
            my $path = "$dir/$name";
            if ( -d $path ) {
                push @dirs, $name;
            }
            elsif ( $self->_matches ($name) && $self->_accept_path ($path) ) {
                push @files, $name;
            }
        }
        $dirList->insert  ( 'end', @dirs )  if @dirs;
        $fileList->insert ( 'end', @files ) if @files;
        if ( $self->{_initialfile} ne '' && grep { $_ eq $self->{_initialfile} } @files ) {
            my $index = 0;
            $index++ while $files[$index] ne $self->{_initialfile};
            $fileList->selection ( 'set', $index );
            $fileList->see       ($index);
        }
    }
    $self->{_dir_text} = $dir;
    return;
}

sub validateDir ( $self, $name ) {
    my ( $leaf, $base ) = fileparse ($name);
    if ( $leaf =~ /[*?]/ ) {
        $self->directory ($base);
        $self->filter    ($leaf);
    }
    else {
        $self->directory ($name);
    }
    return wantarray ? () : [];
}

sub validateFile ( $self, $name ) {
    my $count = $self->{_file_list}->Subwidget ('scrolled')->index ('end');
    for my $index ( 0 .. $count - 1 ) {
        if ( $self->{_file_list}->Subwidget ('scrolled')->get ($index) eq $name ) {
            $self->{_file_list}->Subwidget ('scrolled')->selection ( 'set', $index );
            return $self->Accept;
        }
    }
    return $self->Accept if $self->{_create};
    return 0;
}

sub Selected ($self) {
    return unless defined $self->{_selected};
    return wantarray ? @{ $self->{_selected} } : $self->{_selected}[0];
}

sub Show ( $self, @args ) {
    $self->configure (@args) if @args;
    $self->_require_alive;
    $self->deiconify;
    return $self unless $self->{_transient};
    $self->{_selected} = undef;
    $self->{_done}     = 0;
    $self->safeGrab;
    my $flags = Tk86::WINDOW_EVENTS | Tk86::FILE_EVENTS | Tk86::TIMER_EVENTS | Tk86::DONT_WAIT;

    while ( !$self->{_done} ) {
        my $events = Tk86::doOneEvent ($flags);
        sleep(0.005) unless $events;
    }
    $self->safeGrabRelease;
    $self->withdraw if $self->Exists;
    return $self->Selected;
}

sub _apply_scrollbars ( $self, $value ) {
    $self->{_scrollbars} = $value;
    for my $list ( $self->{_file_list}, $self->{_dir_list} ) {
        next unless $list;
        eval { $list->scrollbars ($value) };
    }
    return $self->{_scrollbars};
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure (@args) if !@args || @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args   = @args;
    my @colors = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    my %label_options;
    for my $option ( keys %LABEL_DELEGATE ) {
        $label_options{$option} = delete $args{$option} if exists $args{$option};
    }
    my $has_label_text = exists $args{-label};
    my $label_text     = delete $args{-label} if $has_label_text;
    my $has_label_var  = exists $args{-labelVariable};
    my $label_var      = delete $args{-labelVariable} if $has_label_var;
    my $has_label_pack = exists $args{-labelPack};
    my $label_pack     = delete $args{-labelPack} if $has_label_pack;
    my %text_updates;

    for my $option ( keys %TEXT_OPTION_DEFAULT ) {
        $text_updates{$option} = delete $args{$option} if exists $args{$option};
    }
    if ( exists $args{-scrollbars} ) {
        $self->_apply_scrollbars ( delete $args{-scrollbars} );
    }
    for my $option (@LISTBOX_DELEGATE_NAMES) {
        next unless exists $args{$option};
        my $value = delete $args{$option};
        $self->{_file_list}->Subwidget ('scrolled')->configure ( $option => $value );
    }
    if (%text_updates) {
        for my $option ( keys %text_updates ) {
            my $value = $text_updates{$option};
            my $key   = $option;
            $key =~ s/\A-//;
            $self->{"_$key"} = $value;
            if ( $option eq '-acceptlabel' && $self->{_buttons}{Accept} ) {
                $self->{_buttons}{Accept}->configure ( -text => $value );
            }
            elsif ( $option eq '-cancellabel' && $self->{_buttons}{Cancel} ) {
                $self->{_buttons}{Cancel}->configure ( -text => $value );
            }
            elsif ( $option eq '-resetlabel' && $self->{_buttons}{Reset} ) {
                $self->{_buttons}{Reset}->configure ( -text => $value );
            }
            elsif ( $option eq '-homelabel' && $self->{_buttons}{Home} ) {
                $self->{_buttons}{Home}->configure ( -text => $value );
            }
            elsif ( $option eq '-dirlabel' && $self->{_dir_label} ) {
                $self->{_dir_label}->configure ( -text => "$value:" );
            }
            elsif ( $option eq '-filelabel' && $self->{_file_label} ) {
                $self->{_file_label}->configure ( -text => "$value:" );
            }
            elsif ( $option eq '-filelistlabel' && $self->{_label} ) {
                $self->{_label}->configure ( -text => $value );
            }
        }
    }
    if ( my $label = $self->{_label} ) {
        $label->configure ( -text => $label_text ) if $has_label_text;
        if ($has_label_var) {
            $self->{_label_variable} = $label_var;
            $label->configure ( -textvariable => $label_var );
        }
        for my $option ( keys %label_options ) {
            $label->configure ( $LABEL_DELEGATE{$option} => $label_options{$option} );
        }
        if ($has_label_pack) {
            if ( ref($label_pack) eq 'ARRAY' ) {
                if ( @{$label_pack} ) {
                    $label->pack ( @{$label_pack} );
                }
                else {
                    $label->pack ( -side => 'top', -fill => 'x' );
                }
            }
            elsif ( defined($label_pack) ) {
                $label->pack ($label_pack);
            }
        }
    }
    $self->directory ( delete $args{-directory} )  if exists $args{-directory};
    $self->directory ( delete $args{-initialdir} ) if exists $args{-initialdir};
    $self->{_initialfile} = $args{-initialfile} if exists $args{-initialfile};
    $self->filter ( delete $args{-filter} ) if exists $args{-filter};
    $self->regexp ( delete $args{-regexp} ) if exists $args{-regexp};
    $self->defaultextension ( delete $args{-defaultextension} )
        if exists $args{-defaultextension};
    $self->{_directory_only} = $args{-directoryonly} ? 1 : 0
        if exists $args{-directoryonly};

    if ( exists $args{-width} || exists $args{-height} ) {
        my $width  = delete $args{-width};
        my $height = delete $args{-height};
        $self->{_width}  = $width  if defined($width);
        $self->{_height} = $height if defined($height);
        for my $list ( $self->{_file_list}, $self->{_dir_list} ) {
            next unless $list;
            my $lb = $list->Subwidget ('scrolled');
            eval { $lb->configure ( -width  => $self->{_width} ) }  if defined($width);
            eval { $lb->configure ( -height => $self->{_height} ) } if defined($height);
        }
    }
    $self->{_create}    = $args{-create}    if exists $args{-create};
    $self->{_verify}    = $args{-verify}    if exists $args{-verify};
    $self->{_accept}    = $args{-accept}    if exists $args{-accept};
    $self->{_command}   = $args{-command}   if exists $args{-command};
    $self->{_transient} = $args{-transient} if exists $args{-transient};
    $self->multiple  ( $args{-multiple} )  if exists $args{-multiple};
    $self->filetypes ( $args{-filetypes} ) if exists $args{-filetypes};
    $self->{_typevariable}     = $args{-typevariable}     if exists $args{-typevariable};
    $self->{_confirmoverwrite} = $args{-confirmoverwrite} if exists $args{-confirmoverwrite};
    delete @args{
        qw(-initialfile -defaultextension -multiple -filetypes -typevariable -confirmoverwrite)};
    my $result = $self->SUPER::configure (%args);
    $self->_propagate_color_options (@colors) if @colors;
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    if ( exists $TEXT_OPTION_DEFAULT{$option} ) {
        my $key = $option;
        $key =~ s/\A-//;
        return $self->{"_$key"};
    }
    if ( my $target = $LABEL_DELEGATE{$option} ) {
        return $self->{_label} ? $self->{_label}->cget ($target) : undef;
    }
    return $self->{_label}->cget ('-text') if $option eq '-label' && $self->{_label};
    return $self->{_label_variable}        if $option eq '-labelVariable';
    if ( $option eq '-labelPack' ) {
        my @info = $self->{_label} ? eval { $self->{_label}->packInfo } : ();
        return \@info;
    }
    return $self->{_scrollbars} if $option eq '-scrollbars';
    if (   $LISTBOX_DELEGATE{$option}
        && $self->{_file_list} )
    {
        return $self->{_file_list}->Subwidget ('scrolled')->cget ($option);
    }
    return $self->directory           if $option eq '-directory' || $option eq '-initialdir';
    return $self->{_initialfile}      if $option eq '-initialfile';
    return $self->filter              if $option eq '-filter';
    return $self->regexp              if $option eq '-regexp';
    return $self->defaultextension    if $option eq '-defaultextension';
    return $self->{_create}           if $option eq '-create';
    return $self->{_verify}           if $option eq '-verify';
    return $self->{_accept}           if $option eq '-accept';
    return $self->{_command}          if $option eq '-command';
    return $self->{_transient}        if $option eq '-transient';
    return $self->{_multiple}         if $option eq '-multiple';
    return $self->filetypes           if $option eq '-filetypes';
    return $self->{_typevariable}     if $option eq '-typevariable';
    return $self->{_confirmoverwrite} if $option eq '-confirmoverwrite';
    return $self->{_directory_only}   if $option eq '-directoryonly';
    return $self->{_width}            if $option eq '-width';
    return $self->{_height}           if $option eq '-height';
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

sub _run_dialog {
    my ( $class, %args ) = @_;
    my $parent  = delete $args{-parent};
    my $created = 0;
    if ( !defined($parent) ) {
        require Tk86::MainWindow;
        $parent = Tk86::MainWindow->new;
        $parent->withdraw;
        $created = 1;
    }
    my $dialog = $class->new ( $parent, %args );
    my $want   = wantarray;
    my ( @result, $scalar );
    my $ok = eval {
        if   ($want) { @result = $dialog->Show }
        else         { $scalar = $dialog->Show }
        1;
    };
    my $error = $@;
    eval { $dialog->destroy if $dialog->Exists };
    eval { $parent->destroy if $created && $parent->Exists };
    die $error unless $ok;
    return $want ? @result : $scalar;
}

sub FDialog {
    my ( $cmd, %args ) = @_;
    $cmd //= '';
    if ( $cmd =~ /Save/ ) {
        $args{-create} = 1;
        $args{-verify} = [qw(!-d -w)];
    }
    delete $args{-filetypes};
    delete $args{-force};
    return Tk86::DialogWrapper ( 'FileSelect', $cmd, %args );
}

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    if ( my $target = $LABEL_DELEGATE{$option} ) {
        if ( my $label = $self->{_label} ) {
            my @row = eval { $label->configure ($target) };
            return @row[ 1 .. 3 ] if @row >= 5;
        }
    }
    if ( $LISTBOX_DELEGATE{$option} && $self->{_file_list} ) {
        my @row = eval { $self->{_file_list}->Subwidget ('scrolled')->configure ($option) };
        return @row[ 1 .. 3 ] if @row >= 5;
    }
    return;
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = $self->_custom_option_meta ($option);
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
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

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -accept -command -confirmoverwrite -create -defaultextension -directory -directoryonly -filter -filetypes -initialdir -initialfile -multiple -regexp -transient -typevariable -verify ),
    keys %TEXT_OPTION_DEFAULT,
    keys %LABEL_DELEGATE,
    @LISTBOX_DELEGATE_NAMES,
    qw( -label -labelPack -labelVariable -scrollbars )
);

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return wantarray ? () : [];
    };
}

# Tk86 option cget wrapper
{
    my $tk86_original_cget = \&cget;
    no warnings 'redefine';
    *cget = sub {
        my ( $self, $option ) = @_;
        if ( $self->_custom_option_registered ($option) ) {
            my $value = eval { $self->$tk86_original_cget ($option) };
            return $value unless $@;
            return $self->{_exposed_options}{$option};
        }
        return $self->$tk86_original_cget ($option);
    };
}

1;
