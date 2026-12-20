package Tk86::FBox;
use v5.44;
use Carp           ();
use Cwd            ();
use File::Basename ();
use Scalar::Util   qw(blessed);
use parent 'Tk86::FileSelect';
use Tk86 ();

sub _default_title ($type) {
    return 'Choose Directory' if $type eq 'dir';
    return 'Save As'          if $type eq 'save';
    return 'Open';
}

sub _apply_type ( $self, $type ) {
    $type //= 'open';
    Carp::croak ("bad -type value \"$type\"") unless $type =~ /\A(?:open|save|dir)\z/;
    $self->{_type} = $type;
    if ( $type eq 'save' ) {
        $self->{_create}         = 1;
        $self->{_directory_only} = 0;
    }
    elsif ( $type eq 'dir' ) {
        $self->{_directory_only} = 1;
    }
    else {
        $self->{_directory_only} = 0;
    }
    if ( $type ne 'open' && $self->{_multiple} ) {
        $self->multiple (0);
    }
    if ( !$self->{_title_explicit} ) {
        $self->{_fbox_title} = _default_title ($type);
        $self->title ( $self->{_fbox_title} ) if $self->Exists;
    }
    return $self;
}

sub new ( $class, $parent, %args ) {
    my $title   = delete $args{-title};
    my $type    = delete $args{-type};
    my $sortcmd = delete $args{-sortcmd};
    my $force   = delete $args{-force};
    my $self    = $class->SUPER::new ( $parent, %args );
    $self->{_title_explicit} = defined($title);
    $self->{_fbox_title}     = $title;
    $self->{_sortcmd} =
        defined($sortcmd) ? $sortcmd : sub { return lc( $_[0] ) cmp lc( $_[1] ) };
    $self->{_force}         = $force ? 1 : 0;
    $self->{_type}          = 'open';
    $self->{ent}            = $self->{_file_entry};
    $self->{dirMenu}        = $self->{_dir_entry};
    $self->{okBtn}          = $self->{_buttons}{Accept};
    $self->{cancelBtn}      = $self->{_buttons}{Cancel};
    $self->{selectPath}     = $self->{_directory};
    $self->{selectFile}     = $self->{_multiple} ? [] : undef;
    $self->{selectFilePath} = undef;

    if ( $self->{okBtn} ) {
        $self->{okBtn}->configure ( -command => sub { $self->OkCmd; return } );
    }
    if ( $self->{cancelBtn} ) {
        $self->{cancelBtn}->configure ( -command => sub { $self->CancelCmd; return } );
    }
    if ( $self->{_file_entry} ) {
        $self->{_file_entry}->bind ( '<Return>',   sub { $self->ActivateEnt; return } );
        $self->{_file_entry}->bind ( '<FocusIn>',  sub { $self->EntFocusIn;  return } );
        $self->{_file_entry}->bind ( '<FocusOut>', sub { $self->EntFocusOut; return } );
    }
    $self->bind ( '<Escape>', sub { $self->CancelCmd; return } );
    $self->OnDestroy (
        sub {
            if ( my $id = delete $self->{updateId} ) {
                eval { Tk86::afterCancel ($id) };
            }
            return;
        }
    );
    $self->_apply_type ( defined($type)  ? $type  : 'open' );
    $self->title       ( defined($title) ? $title : $self->{_fbox_title} );
    $self->_update_ok_label;
    return $self;
}

sub _update_ok_label ($self) {
    my $button = $self->{okBtn} or return;
    my $type   = $self->{_type} // 'open';
    my $text   = $type eq 'save' ? 'Save' : 'Open';
    eval { $button->configure ( -text => $text ) };
    return;
}

sub _custom_option_meta ( $self, $option ) {
    if ( $option eq '-title' ) {
        return ( 'title', 'Title', 'Open' );
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure (@args) if @args == 1;
    if ( !@args ) {
        my @rows = $self->SUPER::configure;
        return wantarray ? @rows : \@rows;
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    if ( exists $args{-title} ) {
        my $title = delete $args{-title};
        $self->{_title_explicit} = defined($title);
        $self->{_fbox_title} =
            defined($title) ? $title : _default_title ( $self->{_type} // 'open' );
        $self->title ( $self->{_fbox_title} ) if $self->Exists;
    }
    if ( exists $args{-type} ) {
        $self->_apply_type ( delete $args{-type} );
    }
    if ( exists $args{-sortcmd} ) {
        $self->{_sortcmd} = delete $args{-sortcmd};
    }
    if ( exists $args{-force} ) {
        $self->{_force} = delete( $args{-force} ) ? 1 : 0;
    }
    $self->SUPER::configure (%args) if %args;
    $self->_update_ok_label;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_fbox_title} if $option eq '-title';
    return $self->{_type}       if $option eq '-type';
    return $self->{_sortcmd}    if $option eq '-sortcmd';
    return $self->{_force}      if $option eq '-force';
    return $self->SUPER::cget ($option);
}

sub getOpenFile ( $self, @args ) {
    $self->_apply_type ('open');
    $self->configure   (@args) if @args;
    my $selected = $self->Show;
    return $selected;
}

sub getSaveFile ( $self, @args ) {
    $self->_apply_type ('save');
    $self->{_create} = 1;
    $self->configure (@args) if @args;
    my $selected = $self->Show;
    return $selected;
}

sub getExistingDirectory ( $self, @args ) {
    $self->_apply_type ('dir');
    $self->configure   (@args) if @args;
    my $selected = $self->Show;
    return $selected;
}

sub _entry ($self) {
    return $self->{ent} // $self->{_file_entry};
}

sub _listbox ( $self, $which ) {
    my $scrolled = $self->{"_${which}_list"};
    return unless defined $scrolled;
    return $scrolled->can ('Subwidget') ? $scrolled->Subwidget ('scrolled') : $scrolled;
}

sub UpdateWhenIdle ($self) {
    return if exists $self->{updateId} && defined $self->{updateId};
    $self->{updateId} = $self->afterIdle (
        sub {
            delete $self->{updateId};
            $self->Update;
            return;
        }
    );
    return $self;
}

sub Update ($self) {
    delete $self->{updateId};
    return unless eval { $self->Exists };
    my $path = $self->{selectPath};
    if ( defined($path) && length($path) && $path ne $self->{_directory} ) {
        my $ok = eval { $self->directory ($path); 1 };
        if ( !$ok ) {
            $self->Error ( 'Cannot change to the directory "' . $path . '".' );
            return;
        }
    }
    else {
        $self->reread;
    }
    $self->{selectPath} = $self->{_directory};
    return $self;
}

sub SetPathSilently ( $self, $path ) {
    $self->{selectPath} = $path;
    $self->{_directory} = $path;
    $self->{_dir_text}  = $path;
    eval { $self->{_dir_entry}->delete ( 0, 'end' ) };
    eval { $self->{_dir_entry}->insert ( 0, $path ) };
    return $self;
}

sub directory ( $self, $dir = undef ) {
    my $result = $self->SUPER::directory ($dir);
    $self->{selectPath} = $result if defined($dir);
    return $result;
}

sub SetPath ( $self, $path = undef ) {
    $self->directory ($path) if defined($path);
    $self->{selectPath} = $self->{_directory};
    $self->UpdateWhenIdle;
    return $self;
}

sub SetFilter ( $self, $title, $filter ) {
    $self->filter ($filter) if defined($filter);
    if ( defined($title) && $self->{_filetype_menu} ) {
        $self->{_updating_filetype} = 1;
        eval { $self->{_filetype_menu}->setOption ( $title, $title ) };
        delete $self->{_updating_filetype};
    }
    $self->UpdateWhenIdle;
    return $self;
}

sub _get_from_icons ( $self, $item ) {
    my $name = $item;
    if ( defined( $self->{icons} ) && $self->{icons}->can ('Get') ) {
        $name = $self->{icons}->Get ($item);
    }
    elsif ( defined($item) && $item =~ /\A\d+\z/ ) {
        my $list = $self->_listbox ('file');
        $name = $list->get ($item) if $list;
    }
    return $self->_encode_filename ($name);
}

sub _get_select_path ($self) {
    my $path = defined( $self->{selectPath} ) ? $self->{selectPath} : $self->{_directory};
    return $self->_encode_filename ($path);
}

sub _encode_filename ( $self, $filename ) {
    return '' unless defined($filename);
    if ( defined( $self->{encoding} ) && $self->{encoding}->can ('encode') ) {
        return $self->{encoding}->encode ($filename);
    }
    return $filename;
}

sub _get_homedir {
    my ($user) = @_;
    if ( !defined($user) ) {
        return eval {
            local $SIG{__DIE__};
            ( getpwuid($<) )[7];
        } || $ENV{HOME} || undef;
    }
    return eval {
        local $SIG{__DIE__};
        ( getpwnam($user) )[7];
    };
}

sub _cwd {
    return Cwd::getcwd ();
}

sub _untaint {
    my $s = shift;
    $s =~ /^(.*)$/;
    return $1;
}

sub _rx_to_glob {
    my $arg = shift;
    $arg =~ s!([.+^()|\${}\[\]\\])!\\$1!g;
    $arg = join( '|', map { "^$_\\z" } split( ' ', $arg ) );
    $arg =~ s!\*!.*!g;
    $arg =~ s!\?!.!g;
    return qr/$arg/s;
}

sub ext_chdir {
    my $dir = shift;
    return 1 unless defined($dir) && length($dir);
    if ( $dir eq '~' ) {
        my $home = _get_homedir ();
        return 0 unless defined $home;
        return chdir($home);
    }
    if ( $dir =~ m{^~/(.*)\z}s ) {
        my $home = _get_homedir ();
        return 0 unless defined $home;
        return chdir("$home/$1");
    }
    if ( $dir =~ m{^~([^/]+)(/.*)?\z}s ) {
        my ( $user, $rest ) = ( $1, $2 // '' );
        my $home = _get_homedir ($user);
        return 0 unless defined $home;
        return chdir("$home$rest");
    }
    return chdir($dir);
}

sub TclFileJoin (@parts) {
    my $path = '';
    for my $part (@parts) {
        next unless defined $part;
        if ( $part =~ m|^/| || $part =~ m|^[a-z]:/|i ) {
            $path = $part;
        }
        elsif ( $part eq '~' ) {
            $path = _get_homedir () // '~';
        }
        elsif ( $part =~ m|^~/(.*)|s ) {
            $path = ( _get_homedir () // '~' ) . "/$1";
        }
        elsif ( $part =~ m|^~([^/]+)(.*)|s ) {
            my ( $user, $rest ) = ( $1, $2 );
            my $dir = _get_homedir ($user);
            $path = defined($dir) ? "$dir$rest" : "~$user$rest";
        }
        elsif ( $path eq '/' || $path eq '' ) {
            $path .= $part;
        }
        else {
            $path .= "/$part";
        }
    }
    return $path;
}

sub TclFileSplit ($path) {
    $path = '' unless defined $path;
    my @components;
    $path =~ s|/+|/|g;
    if ( $path =~ m|^/| ) {
        push @components, '/';
        $path = substr( $path, 1 );
    }
    push @components, split /\//, $path;
    return @components;
}

sub JoinFile ( $path, $file ) {
    $file = '' unless defined $file;
    if ( $file =~ /^~/ && -e "$path/$file" ) {
        return TclFileJoin ( $path, "./$file" );
    }
    return TclFileJoin ( $path, $file );
}

sub ResolveFile ( $context, $text, $defaultext ) {
    my $appPWD = _cwd ();
    my $path   = JoinFile ( $context, $text );
    if ( !-d $path && $text !~ /\..+$/s && defined $defaultext && $defaultext ne '' ) {
        $path = "$path$defaultext";
    }
    my ( $directory, $file, $flag );
    if ( -e $path ) {
        if ( -d $path ) {
            if ( !ext_chdir ($path) ) {
                return ( 'CHDIR', $path, '' );
            }
            $directory = _cwd ();
            $file      = '';
            $flag      = 'OK';
            ext_chdir ($appPWD);
        }
        else {
            my $dirname = File::Basename::dirname ($path);
            if ( !ext_chdir ($dirname) ) {
                return ( 'CHDIR', $dirname, '' );
            }
            $directory = _cwd ();
            $file      = File::Basename::basename ($path);
            $flag      = 'OK';
            ext_chdir ($appPWD);
        }
    }
    else {
        my $dirname = File::Basename::dirname ($path);
        if ( -e $dirname ) {
            if ( !ext_chdir ($dirname) ) {
                return ( 'CHDIR', $dirname, '' );
            }
            $directory = _cwd ();
            $file      = File::Basename::basename ($path);
            $flag      = $file =~ /[*?]/ ? 'PATTERN' : 'FILE';
            ext_chdir ($appPWD);
        }
        else {
            $directory = $dirname;
            $file      = File::Basename::basename ($path);
            $flag      = 'PATH';
        }
    }
    return ( $flag, $directory, $file );
}

sub GetFileTypes {
    my $in = shift;
    Carp::croak ('-filetypes must be an array reference') unless ref($in) eq 'ARRAY';
    my %fileTypes;
    for my $t ( @{$in} ) {
        if ( ref($t) ne 'ARRAY' || @{$t} < 2 || @{$t} > 3 ) {
            Carp::croak ( 'bad file type "'
                    . ( ref($t) ? $t : defined($t) ? $t : '' )
                    . '", should be "typeName [extension ?extensions ...?] ?[macType ?macTypes ...?]?"'
            );
        }
        push @{ $fileTypes{ $t->[0] } }, ref( $t->[1] ) eq 'ARRAY' ? @{ $t->[1] } : $t->[1];
    }
    my ( @types, %hasDoneType, %hasGotExt );
    for my $t ( @{$in} ) {
        my $label = $t->[0];
        my @exts;
        next if $hasDoneType{$label}++;
        my $name = "$label (";
        my $sep  = '';
        for my $ext ( @{ $fileTypes{$label} } ) {
            next if !defined($ext) || $ext eq '';
            $ext =~ s/^\./*./;
            if ( !$hasGotExt{$label}{$ext}++ ) {
                $name .= "$sep$ext";
                push @exts, $ext;
            }
            $sep = ',';
        }
        $name .= ')';
        push @types, [ $name, \@exts ];
    }
    return @types;
}

sub EntFocusIn ($self) {
    my $ent = $self->_entry;
    if ( defined($ent) && $ent->get ne '' ) {
        $ent->selectionRange ( 0, 'end' );
        $ent->icursor        ('end');
    }
    elsif ( defined $ent ) {
        $ent->selectionClear;
    }
    $self->_update_ok_label;
    return $self;
}

sub EntFocusOut ($self) {
    my $ent = $self->_entry;
    $ent->selectionClear if defined $ent;
    return $self;
}

sub ActivateEnt ($self) {
    my $multiple = $self->cget ('-multiple');
    if ($multiple) {
        my $list  = $self->_listbox ('file');
        my @items = $list ? $list->curselection : ();
        $self->{selectFile} = [];
        my @names = @items ? map { $self->_get_from_icons ($_) } @items : ();
        if ( !@names && defined $self->_entry ) {
            my $text = $self->_encode_filename ( $self->_entry->get );
            @names = ($text) if length $text;
        }
        local $self->{_batch_verify} = 1;
        for my $name (@names) {
            $self->VerifyFileName ($name);
        }
        $self->Done if @names;
    }
    else {
        my $ent  = $self->_entry;
        my $text = defined($ent) ? $self->_encode_filename ( $ent->get ) : '';
        $self->VerifyFileName ($text);
    }
    return $self;
}

sub VerifyFileName ( $self, $text ) {
    my ( $flag, $path, $file ) =
        ResolveFile ( $self->_get_select_path, $text, $self->cget ('-defaultextension') );
    my $ent  = $self->_entry;
    my $type = $self->cget ('-type') // 'open';
    if ( $flag eq 'OK' ) {
        if ( $file eq '' ) {
            $self->SetPath ($path);
            $ent->delete   ( 0, 'end' ) if defined $ent;
        }
        else {
            $self->SetPathSilently ($path);
            if ( $self->cget ('-multiple') ) {
                $self->{selectFile} //= [];
                push @{ $self->{selectFile} }, $file;
            }
            else {
                $self->{selectFile} = $file;
            }
            $self->Done unless $self->{_batch_verify};
        }
    }
    elsif ( $flag eq 'PATTERN' ) {
        $self->SetPath   ($path);
        $self->configure ( -filter => $file );
    }
    elsif ( $flag eq 'FILE' ) {
        if ( $type eq 'open' ) {
            $self->Error ( 'File "' . TclFileJoin ( $path, $file ) . '" does not exist.' );
            if ( defined $ent ) {
                $ent->selectionRange ( 0, 'end' );
                $ent->icursor        ('end');
            }
        }
        elsif ( $type eq 'save' ) {
            $self->SetPathSilently ($path);
            if ( $self->cget ('-multiple') ) {
                $self->{selectFile} //= [];
                push @{ $self->{selectFile} }, $file;
            }
            else {
                $self->{selectFile} = $file;
            }
            $self->Done unless $self->{_batch_verify};
        }
    }
    elsif ( $flag eq 'PATH' ) {
        $self->Error ("Directory '$path' does not exist.");
        if ( defined $ent ) {
            $ent->selectionRange ( 0, 'end' );
            $ent->icursor        ('end');
        }
    }
    elsif ( $flag eq 'CHDIR' ) {
        $self->Error ("Cannot change to the directory \"$path\".\nPermission denied.");
        if ( defined $ent ) {
            $ent->selectionRange ( 0, 'end' );
            $ent->icursor        ('end');
        }
    }
    elsif ( $flag eq 'ERROR' ) {
        $self->Error ("Invalid file name \"$path\".");
        if ( defined $ent ) {
            $ent->selectionRange ( 0, 'end' );
            $ent->icursor        ('end');
        }
    }
    return $self;
}

sub InvokeBtn ( $self, $key ) {
    my $okBtn = $self->{okBtn} or return;
    $okBtn->invoke if eval { $okBtn->cget ('-text') } eq ( $key // '' );
    return $self;
}

sub UpDirCmd ($self) {
    my $path = $self->_get_select_path;
    $self->SetPath ( File::Basename::dirname ($path) ) unless $path eq '/';
    return $self;
}

sub ListBrowse ($self) {
    my $list     = $self->_listbox ('file') or return $self;
    my @selected = map { $self->_get_from_icons ($_) } $list->curselection;
    return $self unless @selected;
    my @files;
    my $is_dir = 0;
    if ( @selected > 1 ) {
        for my $name (@selected) {
            push @files, $name unless -d JoinFile ( $self->_get_select_path, $name );
        }
    }
    else {
        $is_dir = -d JoinFile ( $self->_get_select_path, $selected[0] );
        @files  = @selected unless $is_dir;
    }
    my $ent = $self->_entry;
    if ( defined($ent) && @files ) {
        $ent->delete ( 0, 'end' );
        $ent->insert ( 0, join( ' ', @files ) );
    }
    $self->_update_ok_label;
    return $self;
}

sub ListInvoke ( $self, @filenames ) {
    return $self unless @filenames;
    my $path = $self->_get_select_path;
    my $file = JoinFile ( $path, $filenames[0] );
    if ( -d $file ) {
        my $appPWD = _cwd ();
        if ( !ext_chdir ($file) ) {
            $self->Error ("Cannot change to the directory \"$file\".\nPermission denied.");
        }
        else {
            ext_chdir ($appPWD);
            $self->SetPath ($file);
        }
    }
    else {
        if ( $self->cget ('-multiple') ) {
            $self->{selectFile} = [@filenames];
        }
        else {
            $self->{selectFile} = $file;
        }
        $self->Done;
    }
    return $self;
}

sub OkCmd ( $self, $from = 'button' ) {
    my @filenames;
    my $list = $self->_listbox ('file');
    if ($list) {
        @filenames = map { $self->_get_from_icons ($_) } $list->curselection;
    }
    my $filename = @filenames ? $filenames[0] : '';
    my $type     = $self->cget ('-type') // 'open';
    if ( $type eq 'dir' && $from ne 'iconlist' ) {
        my @dirs;
        my $dirsList = $self->_listbox ('dir');
        if ($dirsList) {
            @dirs = map { $dirsList->get ($_) } $dirsList->curselection;
        }
        my $selected = @dirs ? $dirs[0] : '';
        my $file =
            $selected ne ''
            ? JoinFile ( $self->_get_select_path, $selected )
            : $self->_get_select_path;
        $self->Done ($file);
        return $self;
    }
    if ( @filenames && !$self->cget ('-multiple') ) {
        my $file = JoinFile ( $self->_get_select_path, $filename );
        if ( -d $file ) {
            $self->ListInvoke ($filename);
            return $self;
        }
    }
    $self->ActivateEnt;
    return $self;
}

sub CancelCmd ($self) {
    $self->Cancel;
    return $self;
}

sub Done ( $self, $selectFilePath = undef ) {
    my $type = $self->cget ('-type') // 'open';
    if ( !defined($selectFilePath) || $selectFilePath eq '' ) {
        my $path = $self->_get_select_path;
        if ( $self->cget ('-multiple') ) {
            my @files    = @{ $self->{selectFile} // [] };
            my @selected = map { JoinFile ( $path, $_ ) } @files;
            return $self unless @selected;
            $selectFilePath = \@selected;
        }
        else {
            my $file = $self->{selectFile};
            $file = '' unless defined $file;
            $selectFilePath = $file eq '' && $type eq 'dir' ? $path : JoinFile ( $path, $file );
            if ( $type eq 'save' && -e $selectFilePath && !$self->{_force} ) {
                my $reply = $self->MsgBox (
                    -icon    => 'warning',
                    -type    => 'yesno',
                    -message =>
                        "File \"$selectFilePath\" already exists.\nDo you want to overwrite it?",
                );
                my $answer = $reply->Show;
                return $self unless defined($answer) && lc($answer) eq 'yes';
            }
        }
    }
    my $selected = ref($selectFilePath) eq 'ARRAY' ? $selectFilePath : [$selectFilePath];
    $self->{selectFilePath} = $selectFilePath;
    $self->{_selected}      = $selected;
    $self->{_done}          = 1;
    $self->_invoke_command;
    return $self;
}

sub FDialog ( $first, @args ) {
    if (   defined($first)
        && !ref($first)
        && $first->can ('new')
        && @args
        && defined( $args[0] )
        && blessed ( $args[0] )
        && $args[0]->isa ('Tk86::Widget') )
    {
        my $class  = $first;
        my $parent = shift @args;
        return $class->new ( $parent, @args );
    }
    my $cmd  = defined($first) ? $first : 'tk_getOpenFile';
    my %args = @args;
    if ( $cmd =~ /Save/ ) {
        $args{-type} = 'save';
    }
    elsif ( $cmd =~ /Directory/ ) {
        $args{-type} = 'dir';
    }
    else {
        $args{-type} //= 'open';
    }
    return Tk86::FileSelect::_run_dialog ( 'Tk86::FBox', %args );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -title -type -force -sortcmd -directoryonly -initialdir -initialfile -filetypes -multiple -defaultextension -confirmoverwrite -typevariable -create -filter -directory )
);

1;
