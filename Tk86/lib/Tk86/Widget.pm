package Tk86::Widget;
use v5.44;
use utf8;
use Carp;
use Tk86 ();
use Tk86::Submethods (
    'winfo' => [
        qw(
            class depth exists geometry height id ismapped manager parent
            reqheight reqwidth rootx rooty screen toplevel width x y
        )
    ]
);

my %WIDGETS = map { $_ => 1 } qw(
    Button Canvas Checkbutton Entry Frame Label Labelframe Listbox Message
    Panedwindow Radiobutton Scale Scrollbar Spinbox Text
);
my %CALLBACK_OPTION_ALIASES = (
    '-vcmd'   => '-validatecommand',
    '-invcmd' => '-invalidcommand',
);
my %CORE_OPTION_ALIASES = (
    %CALLBACK_OPTION_ALIASES,
    '-bd' => '-borderwidth',
    '-bg' => '-background',
    '-fg' => '-foreground',
);
our $AUTOLOAD;
my @BIND_EVENT_FIELDS = split //, '#abcdfhikmopstvxyABDEKNPRSTWXY';

sub _callback_option_name ( $self, $option ) {
    return $CALLBACK_OPTION_ALIASES{ lc($option) } // $option;
}

sub _canonical_option_name ( $self, $option ) {
    return $CORE_OPTION_ALIASES{ lc($option) } // $option;
}

sub _color_option_name ( $self, $option ) {
    return unless defined $option;
    my $name = lc($option);
    return '-background' if $name eq '-background' || $name eq '-bg';
    return '-foreground' if $name eq '-foreground' || $name eq '-fg';
    return;
}

sub _tcl_value ($value) {
    return $value->Name
        if blessed ($value) && $value->isa ('Tk86::Variable');
    return $value->Name
        if blessed ($value) && $value->isa ('Tk86::Image');
    return scalar $value->Name
        if blessed ($value) && $value->isa ('Tk86::Font');
    return $value->PathName
        if blessed ($value) && $value->isa ('Tk86::Widget');
    return $value
        if blessed ($value) && $value->isa ('Tk86::Binary');
    return $value->as_string
        if blessed ($value) && $value->isa ('Tk86::Ev');
    return $value->as_string
        if blessed ($value) && $value->isa ('Tk86::Callback');
    return Tk86::callback ($value) if ref($value) eq 'CODE';
    return Tk86::list ( map { _tcl_value ($_) } @{$value} )
        if ref($value) eq 'ARRAY';
    croak ("unsupported Tk86 option value reference") if ref($value);
    return defined($value) ? $value : '';
}

sub _tcl_callback_value ($value) {
    my @parts = @{$value};
    return Tk86::list () unless @parts;
    if ( !ref( $parts[0] ) && @parts > 1 ) {
        my $target = $parts[1];
        if ( blessed ($target) || ( !ref($target) && defined($target) && $target =~ /^\./ ) ) {
            @parts = ( $target, $parts[0], @parts[ 2 .. $#parts ] );
        }
    }
    return Tk86::list ( map { _tcl_value ($_) } @parts );
}

sub _options (%args) {
    my @options;
    for my $name ( sort keys %args ) {
        push @options, $name, _tcl_value ( $args{$name} );
    }
    return @options;
}

sub _delete_callback ( $self, $command ) {
    Tk86::callbackDelete ($command) if defined($command);
    return;
}

sub _expand_ev_format ( $self, $ev, $event ) {
    return undef unless defined($event);
    my $format = $ev->format;
    return undef unless defined($format);
    if ( length($format) == 1 ) {
        return $event->Info ($format);
    }
    my $out    = '';
    my $index  = 0;
    my $length = length($format);
    while ( $index < $length ) {
        my $percent = index( $format, '%', $index );
        if ( $percent < 0 ) {
            $out .= substr( $format, $index );
            last;
        }
        $out .= substr( $format, $index, $percent - $index );
        my $code = substr( $format, $percent + 1, 1 );
        if ( length($code) ) {
            my $value = $event->Info ($code);
            $out .= defined($value) ? "$value" : '';
            $index = $percent + 2;
        }
        else {
            $out .= '%';
            $index = $percent + 1;
        }
    }
    return $out;
}

sub _expand_bind_arg ( $self, $arg, $widget, $event ) {
    if ( blessed ($arg) && $arg->isa ('Tk86::Ev') ) {
        if ( $arg->kind eq 'callback' ) {
            return $self->_invoke_bind_parts ( $arg->parts, $widget, $event );
        }
        return ( $self->_expand_ev_format ( $arg, $event ) );
    }
    return ($arg);
}

sub _expand_bind_args ( $self, $args, $widget, $event ) {
    my @expanded;
    for my $arg ( @{$args} ) {
        push @expanded, $self->_expand_bind_arg ( $arg, $widget, $event );
    }
    return @expanded;
}

sub _invoke_bind_parts ( $self, $parts, $widget, $event, @tcl_args ) {
    my @parts = @{$parts};
    return unless @parts;
    my $first = $parts[0];
    if ( ref($first) eq 'CODE' ) {
        shift @parts;
        my @args = $self->_expand_bind_args ( \@parts, $widget, $event );
        return $first-> ( $widget, @args, @tcl_args );
    }
    if ( blessed ($first) && !$first->isa ('Tk86::Ev') ) {
        if ( @parts >= 2 && !ref( $parts[1] ) && length( $parts[1] // '' ) ) {
            my ( $target, $method, @extra ) = @parts;
            my @args = $self->_expand_bind_args ( \@extra, $widget, $event );
            return $target->$method ( @args, @tcl_args );
        }
        if ( $first->can ('Call') ) {
            my @extra = @parts[ 1 .. $#parts ];
            my @args  = $self->_expand_bind_args ( \@extra, $widget, $event );
            return $first->Call ( @args, @tcl_args );
        }
    }
    if ( !ref($first) ) {
        my $method = shift @parts;
        my @args   = $self->_expand_bind_args ( \@parts, $widget, $event );
        return $widget->$method ( @args, @tcl_args );
    }
    return;
}

sub _invoke_bind_callback ( $self, $callback, $widget, $event, @tcl_args ) {
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $widget, @tcl_args );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        return $self->_invoke_bind_parts ( $callback, $widget, $event, @tcl_args );
    }
    if ( blessed ($callback) && $callback->can ('Call') ) {
        return $callback->Call ( $widget, @tcl_args );
    }
    return;
}

sub _invoke_option_callback ( $self, $callback, @args ) {
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> (@args);
    }
    if ( blessed ($callback) && $callback->can ('Call') ) {
        return $callback->Call (@args);
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my @parts = @{$callback};
        return unless @parts;
        my $first = $parts[0];
        if ( ref($first) eq 'CODE' ) {
            my $code = shift @parts;
            return $code-> ( @parts, @args );
        }
        if ( blessed ($first) ) {
            if ( @parts >= 2 && !ref( $parts[1] ) && length( $parts[1] // '' ) ) {
                my ( $target, $method, @extra ) = @parts;
                return $target->$method ( @extra, @args );
            }
            if ( $first->can ('Call') ) {
                return $first->Call ( @parts[ 1 .. $#parts ], @args );
            }
        }
        if ( !ref($first) && @parts >= 2 && blessed ( $parts[1] ) ) {
            my ( $method, $target, @extra ) = @parts;
            return $target->$method ( @extra, @args );
        }
        if ( !ref($first) ) {
            my $method = shift @parts;
            return $self->$method ( @parts, @args );
        }
    }
    return;
}

sub _option_callback_command ( $self, $name, $callback ) {
    $name = $self->_callback_option_name ($name);
    my $validate = $name eq '-validatecommand' || $name eq '-invalidcommand';
    my $wrapper  = sub {
        my ( $command, @args ) = @_;
        if ( $validate && @args >= 5 ) {
            my $type = $args[4];
            $args[4] = 8 if defined($type) && $type eq '1';
            $args[4] = 7 if defined($type) && $type eq '0';
            $args[4] = 6 if defined($type) && $type eq '-1';
        }
        return $self->_invoke_option_callback ( $callback, @args );
    };
    my $command = Tk86::callback ($wrapper);
    if ($validate) {
        return ( $command, "$command %P %S %s %i %d" );
    }
    if ( $name eq '-command' && $self->isa ('Tk86::Spinbox') ) {
        return ( $command, "$command %s %d" );
    }
    return ( $command, $command );
}

sub _bind_command ( $self, $callback, $cleanup, $for_bind = 1 ) {
    my $command = '';
    my $delete;
    if ( defined($callback) ) {
        if (   ref($callback) eq 'CODE'
            || ref($callback) eq 'ARRAY'
            || ( blessed ($callback) && $callback->can ('Call') ) )
        {
            my $wrapper = $for_bind
                ? sub {
                my ( $command_name, @values ) = @_;
                my %fields;
                @fields{@BIND_EVENT_FIELDS} = @values;
                for my $code ( keys %fields ) {
                    $fields{$code} = undef
                        if defined( $fields{$code} )
                        && !ref( $fields{$code} )
                        && $fields{$code} eq '??';
                }
                require Tk86::XEvent;
                my $event  = Tk86::XEvent->new ( \%fields, $self->MainWindow );
                my $widget = $event->Info ('W');
                $widget = $self unless blessed ($widget) && eval { $widget->Exists };
                if ( eval { $widget->can ('PassEvent') } ) {
                    $widget->PassEvent ($event);
                }
                my $result = $self->_invoke_bind_callback ( $callback, $widget, $event );
                return defined($result) ? $result : '';
                }
                : sub {
                my ( $command_name, @args ) = @_;
                return $self->_invoke_option_callback ( $callback, @args );
                };
            my $callback_command = Tk86::callback ($wrapper);
            if ($for_bind) {
                $command = join( ' ', $callback_command, map { "%$_" } @BIND_EVENT_FIELDS );
            }
            else {
                $command = $callback_command;
            }
            $delete = $callback_command;
        }
        elsif ( ref($callback) && $callback->can ('as_string') ) {
            $command = $callback->as_string;
            $delete  = $command if blessed ($callback) && $callback->isa ('Tk86::Callback');
        }
        else {
            $command = $callback;
        }
    }
    push @{$cleanup}, $delete if $delete;
    return $command;
}

sub _callback_cleanup ($entry) {
    return undef unless ref($entry) eq 'ARRAY';
    return $entry->[2] if defined( $entry->[2] );
    return $entry->[0] if ref( $entry->[1] ) eq 'CODE';
    return undef;
}

sub _clear_callbacks ($self) {
    $_->_clear_callbacks for values %{ $self->{_children}      // {} };
    $_->cancel           for values %{ $self->{_after_objects} // {} };
    $self->{_after_objects} = {};
    if ( my $protocols = delete $self->{_protocol_callbacks} ) {
        $self->_delete_callback ( $_->[0] ) for values %{$protocols};
    }
    $self->_delete_callback ($_) for values %{ $self->{_option_callbacks} // {} };
    for my $stored ( values %{ $self->{_bind_callbacks} // {} } ) {
        my $cleanup = _callback_cleanup ($stored);
        $self->_delete_callback ($cleanup);
    }
    for my $key ( keys %{ $self->{_tag_bindings} // {} } ) {
        my ( $tag, $sequence ) = split /\0/, $key, 2;
        my $stored  = $self->{_tag_bindings}{$key};
        my $current = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
        if ( defined($current) && defined( $stored->[0] ) && $current eq $stored->[0] ) {
            eval { Tk86::invoke ( 'bind', $tag, $sequence, '' ) };
        }
        $self->_delete_callback ( _callback_cleanup ($stored) );
    }
    for my $stored ( values %{ $self->{_selection_handlers} // {} } ) {
        $self->_delete_callback ( _callback_cleanup ($stored) );
    }
    for my $stored ( values %{ $self->{_selection_lost} // {} } ) {
        $self->_delete_callback ( _callback_cleanup ($stored) );
    }
    $self->{_option_callbacks}     = {};
    $self->{_option_callback_defs} = {};
    $self->{_bind_callbacks}       = {};
    $self->{_tag_bindings}         = {};
    $self->{_selection_handlers}   = {};
    $self->{_selection_lost}       = {};
    return;
}

sub _clear_variables ($self) {
    $_->_clear_variables for values %{ $self->{_children}  // {} };
    $_->Release          for values %{ $self->{_variables} // {} };
    $self->{_variables} = {};
    return;
}

sub _prepare_options ( $self, $newCallbacks, $newVariables, $newDefs, %args ) {
    my @options;
    my $ok = eval {
        for my $name ( sort keys %args ) {
            my $canonical = $self->_callback_option_name ($name);
            my $value     = $args{$name};
            if (
                   ref($value) eq 'CODE'
                || ( ref($value) eq 'ARRAY' && $canonical =~ /(?:command|cmd)\z/i )
                || (   blessed ($value)
                    && $value->can ('Call')
                    && $canonical =~ /(?:command|cmd)\z/i )
                )
            {
                my ( $command, $tcl_value ) =
                    $self->_option_callback_command ( $canonical, $value );
                $newCallbacks->{$canonical} = $command;
                $newDefs->{$canonical}      = $value;
                push @options, $canonical, $tcl_value;
            }
            elsif ( $canonical =~ /variable\z/i
                && ref($value) =~ /^(?:SCALAR|REF|ARRAY|HASH)$/ )
            {
                my $variable = Tk86::variable ($value);
                $newVariables->{$canonical} = $variable;
                push @options, $canonical, $variable->Name;
            }
            else {
                push @options, $canonical, _tcl_value ($value);
            }
        }
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for values %{$newCallbacks};
        $_->Release for values %{$newVariables};
        croak ($error);
    }
    return @options;
}

sub new ( $class, $parent, %args ) {
    croak ("parent must be a Tk86::Widget")
        unless blessed ($parent) && $parent->isa ('Tk86::Widget');

    my ($command) = $class =~ /([^:]+)$/;
    $command = lcfirst($command);
    return $class->_create ( $parent, $command, $command, %args );
}

sub _unique_path ( $parent, $command, $pathName, $name ) {
    my $leaf = defined($name) ? $name : $pathName;
    $leaf =~ s/[^a-z0-9_#]+/_/ig;
    $leaf = lcfirst($leaf);
    my $index = $parent->{_name_counts}{$leaf} // 0;
    my $base  = $parent->{_path};
    my $path;
    do {
        $path = $base eq '.' ? ".$leaf" : "$base.$leaf";
        $path .= $index if $index;
        $index++;
    } while ( $parent->{_children}{$path}
        || Tk86::invoke ( 'winfo', 'exists', $path ) );
    $parent->{_name_counts}{$leaf} = $index;
    return $path;
}

sub _set_bindtags ($self) {
    my $class = Tk86::invoke ( 'winfo', 'class',    $self->{_path} );
    my $top   = Tk86::invoke ( 'winfo', 'toplevel', $self->{_path} );
    Tk86::invoke ( 'bindtags', $self->{_path},
        Tk86::list ( ref($self), $class, $self->{_path}, $top, 'all' ) );
    return;
}

sub _create ( $class, $parent, $command, $pathName, %args ) {
    my $name = delete $args{Name};
    my $path = _unique_path ( $parent, $command, $pathName, $name );
    my $self = bless {
        _parent               => $parent,
        _path                 => $path,
        _command              => $command,
        _destroyed            => 0,
        _option_callbacks     => {},
        _option_callback_defs => {},
        _bind_callbacks       => {},
        _tag_bindings         => {},
        _variables            => {},
    }, $class;

    my %newCallbacks;
    my %newVariables;
    my %newDefs;
    my @options = $self->_prepare_options ( \%newCallbacks, \%newVariables, \%newDefs, %args );
    my $ok      = eval { Tk86::invoke ( $command, $path, @options ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for values %newCallbacks;
        $_->Release for values %newVariables;
        croak ($error);
    }
    $self->{_option_callbacks}     = \%newCallbacks;
    $self->{_option_callback_defs} = \%newDefs;
    $self->{_variables}            = \%newVariables;
    $self->_set_bindtags;
    $self->InitObject ( \%args ) if $self->isa ('Tk86::Derived');
    $parent->{_children}{$path} = $self;
    return $self;
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->_autoload_widget ( $method, @args );
}

sub _autoload_widget ( $self, $method, @args ) {
    if ( $method eq 'Photo' ) {
        require Tk86::Photo;
        return Tk86::Photo->new ( $self, @args );
    }
    if ( $method eq 'Pixmap' || $method eq 'TixPixmap' ) {
        require Tk86::Pixmap;
        return Tk86::Pixmap->new ( $self, @args );
    }
    if ( $method eq 'Bitmap' ) {
        require Tk86::Bitmap;
        return Tk86::Bitmap->new ( $self, @args );
    }
    if ( $method =~ /\AScrl(\w+)\z/ ) {
        my $type = $1;
        return $self->Scrolled ( $type, @args );
    }
    if ( $method eq 'SrclTixGrid' ) {
        return $self->Scrolled ( 'TixGrid', @args );
    }
    if ( $method eq 'Toplevel' ) {
        require Tk86::Toplevel;
        return Tk86::Toplevel->new ( $self, @args );
    }
    if ( $method eq 'Menu' ) {
        require Tk86::Menu;
        return Tk86::Menu->new ( $self, @args );
    }
    if ( $method eq 'Menubutton' ) {
        require Tk86::Menubutton;
        return Tk86::Menubutton->new ( $self, @args );
    }
    if ( $method eq 'Optionmenu' ) {
        require Tk86::Optionmenu;
        return Tk86::Optionmenu->new ( $self, @args );
    }
    if ( $method eq 'ROText' ) {
        require Tk86::ROText;
        return Tk86::ROText->new ( $self, @args );
    }
    if ( $method eq 'TextUndo' ) {
        require Tk86::TextUndo;
        return Tk86::TextUndo->new ( $self, @args );
    }
    if ( $method eq 'DialogBox' ) {
        require Tk86::DialogBox;
        return Tk86::DialogBox->new ( $self, @args );
    }
    if ( $method eq 'Dialog' ) {
        require Tk86::Dialog;
        return Tk86::Dialog->new ( $self, @args );
    }
    if ( $method eq 'ErrorDialog' ) {
        require Tk86::ErrorDialog;
        return Tk86::ErrorDialog->new ( $self, @args );
    }
    if ( $method eq 'ColorSelect' ) {
        require Tk86::ColorSelect;
        return Tk86::ColorSelect->new ( $self, @args );
    }
    if ( $method eq 'ColorDialog' ) {
        require Tk86::ColorDialog;
        return 'Tk86::ColorDialog'->new ( $self, @args );
    }
    if ( $method eq 'FileSelect' ) {
        require Tk86::FileSelect;
        return Tk86::FileSelect->new ( $self, @args );
    }
    if ( $method eq 'Font' ) {
        require Tk86::Font;
        return Tk86::Font->new ( $self, @args );
    }
    if ( $method eq 'LabEntry' ) {
        require Tk86::LabEntry;
        return Tk86::LabEntry->new ( $self, @args );
    }
    if ( $method eq 'LabRadiobutton' ) {
        require Tk86::LabRadiobutton;
        return Tk86::LabRadiobutton->new ( $self, @args );
    }
    if ( $method eq 'LabFrame' ) {
        require Tk86::LabFrame;
        return Tk86::LabFrame->new ( $self, @args );
    }
    if ( $method eq 'BrowseEntry' ) {
        require Tk86::BrowseEntry;
        return Tk86::BrowseEntry->new ( $self, @args );
    }
    if ( $method eq 'ProgressBar' ) {
        require Tk86::ProgressBar;
        return Tk86::ProgressBar->new ( $self, @args );
    }
    if ( $method eq 'MsgBox' ) {
        require Tk86::MsgBox;
        return Tk86::MsgBox->new ( $self, @args );
    }
    if ( $method eq 'Table' ) {
        require Tk86::Table;
        return Tk86::Table->new ( $self, @args );
    }
    if ( $method eq 'NoteBook' ) {
        require Tk86::NoteBook;
        return Tk86::NoteBook->new ( $self, @args );
    }
    if ( $method eq 'TextEdit' ) {
        require Tk86::TextEdit;
        return Tk86::TextEdit->new ( $self, @args );
    }
    if ( $method eq 'Tiler' ) {
        require Tk86::Tiler;
        return Tk86::Tiler->new ( $self, @args );
    }
    if ( $method eq 'Adjuster' ) {
        require Tk86::Adjuster;
        return Tk86::Adjuster->new ( $self, @args );
    }
    if ( $method eq 'IconList' ) {
        require Tk86::IconList;
        return Tk86::IconList->new ( $self, @args );
    }
    if ( $method eq 'ColorEditor' ) {
        require Tk86::ColorEditor;
        return Tk86::ColorEditor->new ( $self, @args );
    }
    if ( $method eq 'TList' ) {
        require Tk86::TList;
        return Tk86::TList->new ( $self, @args );
    }
    if ( $method eq 'HList' ) {
        require Tk86::HList;
        return Tk86::HList->new ( $self, @args );
    }
    if ( $method eq 'FloatEntry' ) {
        require Tk86::FloatEntry;
        return Tk86::FloatEntry->new ( $self, @args );
    }
    if ( $method eq 'ItemStyle' ) {
        require Tk86::ItemStyle;
        return Tk86::ItemStyle->new ( $self, @args );
    }
    if ( $method eq 'TixGrid' ) {
        require Tk86::TixGrid;
        return Tk86::TixGrid->new ( $self, @args );
    }
    if ( $method eq 'Tree' ) {
        require Tk86::Tree;
        return Tk86::Tree->new ( $self, @args );
    }
    if ( $method eq 'DirTree' ) {
        require Tk86::DirTree;
        return Tk86::DirTree->new ( $self, @args );
    }
    if ( $method eq 'Dirlist' ) {
        require Tk86::Dirlist;
        return Tk86::Dirlist->new ( $self, @args );
    }
    if ( $method eq 'DirTreeDialog' ) {
        require Tk86::DirTreeDialog;
        return Tk86::DirTreeDialog->new ( $self, @args );
    }
    if ( $method eq 'Balloon' ) {
        require Tk86::Balloon;
        return Tk86::Balloon->new ( $self, @args );
    }
    if ( $method eq 'NBFrame' ) {
        require Tk86::NBFrame;
        return Tk86::NBFrame->new ( $self, @args );
    }
    if ( $method eq 'Menubar' ) {
        require Tk86::Menubar;
        return Tk86::Menubar->new ( $self, @args );
    }
    if ( $method eq 'Pane' ) {
        require Tk86::Pane;
        return Tk86::Pane->new ( $self, @args );
    }
    if ( $method eq 'TextList' ) {
        require Tk86::TextList;
        return Tk86::TextList->new ( $self, @args );
    }
    if ( $method eq 'Animation' ) {
        require Tk86::Animation;
        return Tk86::Animation->new ( $self, @args );
    }
    if ( $method =~ /\AReindexed(?:RO)?Text\z/ ) {
        require "Tk86/$method.pm";
        return "Tk86::$method"->new ( $self, @args );
    }
    if ( $method eq 'FBox' || $method eq 'FDialog' ) {
        require Tk86::FBox;
        return Tk86::FBox->new ( $self, @args );
    }
    if ( $method eq 'X11Font' ) {
        require Tk86::X11Font;
        return Tk86::X11Font->new ( $self, @args );
    }
    if ( $method eq 'InputO' ) {
        require Tk86::InputO;
        return Tk86::InputO->new ( $self, @args );
    }
    if ( $method eq 'Compound' ) {
        require Tk86::Compound;
        return Tk86::Compound->new ( $self, @args );
    }
    if ( $WIDGETS{$method} ) {
        my $file = "Tk86/$method.pm";
        require $file;
        return "Tk86::$method"->new ( $self, @args );
    }
    if ( $method =~ /^Ttk([A-Z]\w*)$/ ) {
        my $widget = $1;
        require "Tk86/Ttk/$widget.pm";
        return "Tk86::Ttk::$widget"->new ( $self, @args );
    }
    if ( $self->can ('_delegate_for') ) {
        my $delegate = $self->_delegate_for ($method);
        return $delegate->$method (@args) if $delegate && $delegate != $self;
    }

    return $self->_dispatch ( $method, @args );
}

sub _require_alive ($self) {
    croak ("cannot operate on a destroyed widget") if $self->{_destroyed};
    return;
}

sub _invoke_parts ( $self, $subcommand, @args ) {
    $self->_require_alive;
    return Tk86::invoke_list ( $self->{_path}, $subcommand, map { _tcl_value ($_) } @args );
}

sub _dispatch ( $self, $method, @args ) {
    return $self->_invoke_parts ( $method, @args );
}

sub _dispatch_void ( $self, $method, @args ) {
    $self->_dispatch ( $method, @args );
    return;
}

sub _install_aliases ( $class, $aliases ) {
    no strict 'refs';
    for my $method ( sort keys %{$aliases} ) {
        next if defined &{"${class}::${method}"};
        my $spec = $aliases->{$method};
        my ( $target, @prefix );
        if ( ref($spec) eq 'ARRAY' && @{$spec} ) {
            ( $target, @prefix ) = @{$spec};
        }
        else {
            $target = lcfirst($method);
        }
        if ( defined($target) && $target ne $method && $class->can ($target) ) {
            *{"${class}::${method}"} = sub {
                my $self = shift;
                return $self->$target ( @prefix, @_ );
            };
            next;
        }
        *{"${class}::${method}"} = sub {
            my $self = shift;
            return $self->_dispatch ( $method, @_ );
        };
    }
    return;
}

sub _custom_option_names ($self) {
    require Tk86::WidgetOptions;
    return Tk86::WidgetOptions::names ( ref($self) );
}

sub _custom_option_registered ( $self, $option ) {
    require Tk86::WidgetOptions;
    return Tk86::WidgetOptions::registered ( ref($self), $option );
}

sub _custom_option_row ( $self, $option ) {
    return unless $self->_custom_option_registered ($option);
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my $name = $option =~ s/\A-//r;
    my ( $db, $class, $default ) = ( $name, ucfirst($name), undef );
    my $native =
        eval { [ Tk86::splitList ( Tk86::invoke ( $self->{_path}, 'configure', $option ) ) ]; };
    if (   ref($native) eq 'ARRAY'
        && @{$native} >= 5
        && defined( $native->[0] )
        && $native->[0] =~ /\A-/ )
    {
        ( $db, $class, $default ) = @{$native}[ 1 .. 3 ];
    }
    elsif ( $self->can ('_custom_option_meta') ) {
        my @meta = eval { $self->_custom_option_meta ($option) };
        ( $db, $class, $default ) = @meta[ 0 .. 2 ] if @meta >= 3;
    }
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %present = map { $_->[0] => 1 } grep { ref($_) eq 'ARRAY' } @rows;
    for my $option ( $self->_custom_option_names ) {
        next if $present{$option};
        push @rows, $self->_custom_option_row ($option);
    }
    return @rows;
}

sub _exposed_option_set ( $self, $option, $value ) {
    $self->{_exposed_options}{$option} = $value;
    return $self;
}

sub _composite_color_children ( $self, $option ) {
    return grep {
        defined($_) && ref($_) && eval { $_->can ('configure') }
    } $self->children;
}

sub _propagate_color_options ( $self, @options ) {
    my %seen;
    for my $requested (@options) {
        my $option = $self->_color_option_name ($requested);
        next unless defined($option) && !$seen{$option}++;
        my $value = eval { $self->cget ($option) };
        next if $@ || !defined($value);
        for my $child ( $self->_composite_color_children ($option) ) {
            next unless eval { $child->can ('configure') } && eval { $child->Exists };
            eval { $child->configure ( $option => $value ); 1 };
        }
    }
    return $self;
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( !@args ) {
        my $raw   = Tk86::invoke ( $self->{_path}, 'configure' );
        my @items = map { [ Tk86::splitList ($_) ] } Tk86::splitList ($raw);
        my %rows_by_option;
        my %rows_by_db;
        for my $fields (@items) {
            next unless @{$fields} >= 5;
            next unless defined( $fields->[0] ) && $fields->[0] =~ /\A-/;
            my $row = [ @{$fields}[ 0 .. 4 ] ];
            $row->[4]                      = $self->_convert_option_value ( $row->[0], $row->[4] );
            $rows_by_option{ $row->[0] }   = $row;
            $rows_by_db{ lc( $row->[1] ) } = $row
                if defined( $row->[1] ) && length( $row->[1] );
        }
        my %seen;
        my @rows;
        for my $fields (@items) {
            if ( @{$fields} >= 5 ) {
                my $name = $fields->[0];
                next unless defined($name) && $name =~ /\A-/;
                next if $self->_custom_option_registered ($name);
                next if $seen{$name}++;
                push @rows, $rows_by_option{$name};
                next;
            }
            next unless @{$fields} == 2;
            my ( $alias, $target ) = @{$fields};
            next unless defined($alias) && $alias =~ /\A-/;
            next if $self->_custom_option_registered ($alias);
            next if $seen{$alias}++;
            my $row;
            if ( defined($target) && length($target) ) {
                if ( $target =~ /\A-/ ) {
                    $row = $rows_by_option{$target};
                }
                else {
                    $row = $rows_by_db{ lc($target) } // $rows_by_option{"-$target"};
                }
            }
            if ( !$row ) {
                my $full = eval {
                    [ Tk86::splitList ( Tk86::invoke ( $self->{_path}, 'configure', $alias ) ) ];
                };
                if ( ref($full) eq 'ARRAY' && @{$full} >= 5 ) {
                    $full->[4] =
                        $self->_convert_option_value ( $full->[0], $full->[4] );
                    $row = $full;
                }
            }
            next unless $row;
            push @rows, [ $alias, @{$row}[ 1 .. 4 ] ];
        }
        @rows = $self->_merge_custom_option_rows (@rows);
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
            return Tk86::list_result ($row);
        }
        my $raw  = Tk86::invoke ( $self->{_path}, 'configure', $args[0] );
        my @item = Tk86::splitList ($raw);
        $item[4] = $self->_convert_option_value ( $item[0], $item[4] )
            if @item >= 5;
        return Tk86::list_result ( \@item );
    }
    croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %normalized;
    for my $name ( keys %args ) {
        $normalized{ $self->_callback_option_name ($name) } = delete $args{$name};
    }
    %args = %normalized;
    for my $option ( keys %args ) {
        next unless $self->_custom_option_registered ($option);
        my $native = eval {
            Tk86::invoke ( $self->{_path}, 'configure', $option );
            1;
        };
        next if $native;
        $self->_exposed_option_set ( $option, delete $args{$option} );
    }
    my %newCallbacks;
    my %newVariables;
    my %newDefs;
    my @options = $self->_prepare_options ( \%newCallbacks, \%newVariables, \%newDefs, %args );
    my $ok      = eval { Tk86::invoke ( $self->{_path}, 'configure', @options ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for values %newCallbacks;
        $_->Release for values %newVariables;
        croak ($error);
    }
    for my $name ( keys %args ) {
        $self->_delete_callback ( delete $self->{_option_callbacks}{$name} );
        $self->{_option_callbacks}{$name} = $newCallbacks{$name}
            if exists $newCallbacks{$name};
        if ( exists $newDefs{$name} ) {
            $self->{_option_callback_defs}{$name} = $newDefs{$name};
        }
        else {
            delete $self->{_option_callback_defs}{$name};
        }
        if ( my $oldVariable = delete $self->{_variables}{$name} ) {
            $oldVariable->Release;
        }
        $self->{_variables}{$name} = $newVariables{$name}
            if exists $newVariables{$name};
    }
    return $self;
}

sub _find_image_wrapper ( $self, $name ) {
    my $main  = $self->MainWindow;
    my @stack = ($main);
    my %seen;
    while (@stack) {
        my $widget = shift @stack;
        next unless ref($widget);
        my $key = "$widget";
        next if $seen{$key}++;
        if ( my $image = $widget->{_images}{$name} ) {
            return $image
                if ref($image)
                && !$image->{_destroyed}
                && eval { $image->_image_exists };
        }
        push @stack, values %{ $widget->{_children} // {} };
    }
    require Tk86::Image;
    return Tk86::Image->new_existing ( $self, $name );
}

sub _convert_option_value ( $self, $option, $value ) {
    my $canonical = $self->_callback_option_name ($option);
    if ( defined($value) && !ref($value) && length($value) ) {
        my $def     = $self->{_option_callback_defs}{$canonical};
        my $command = $self->{_option_callbacks}{$canonical};
        if ( defined($def) && defined($command) && $value =~ /^\Q$command\E(?:\s|\z)/ ) {
            require Tk86::Callback;
            return Tk86::Callback->new ($def);
        }
    }
    return $value unless defined($value) && !ref($value) && length($value);
    if ( $option =~ /font\z/i ) {
        require Tk86::Font;
        return Tk86::Font->new_named ( $self, $value );
    }
    if ( $option =~ /image\z/i ) {
        my $image = $self->_find_image_wrapper ($value);
        return defined($image) ? $image : $value;
    }
    if ( $option eq '-menu' ) {
        my $menu = eval { $self->MainWindow->_find_widget ($value) };
        return $menu if $menu && eval { $menu->isa ('Tk86::Menu') };
    }
    return $value;
}

sub cget ( $self, $option ) {
    $self->_require_alive;
    if ( $self->_custom_option_registered ($option) ) {
        my $value = eval { Tk86::invoke ( $self->{_path}, 'cget', $option ) };
        return $value unless $@;
        return $self->{_exposed_options}{$option};
    }
    my $value = Tk86::invoke ( $self->{_path}, 'cget', $option );
    if ( $option =~ /variable\z/i && defined($value) ) {
        require Tk86::Variable;
        if ( my $variable = Tk86::Variable->Lookup ($value) ) {
            return $variable->Ref;
        }
    }
    if ( $option eq '-cursor' && defined($value) && !ref($value) ) {
        if ( $value =~ /\A(\@\S+)\s+(.+)\z/ ) {
            return [ $1, $2 ];
        }
    }
    return $self->_convert_option_value ( $option, $value );
}

sub pack ( $self, @args ) {
    $self->_require_alive;
    if (   @args
        && !ref( $args[0] )
        && $args[0] =~ /\A(?:configure|forget|info|propagate|slaves)\z/ )
    {
        my $subcommand = shift @args;
        return $self->packConfigure (@args) if $subcommand eq 'configure';
        return $self->packInfo      (@args) if $subcommand eq 'info';
        return $self->packSlaves    (@args) if $subcommand eq 'slaves';
        return $self->packPropagate (@args) if $subcommand eq 'propagate';
        Tk86::invoke ( 'pack', 'forget', $self->{_path} );
        return;
    }
    Tk86::invoke ( 'pack', 'configure', $self->{_path}, map { _tcl_value ($_) } @args );
    return $self;
}

sub gridAdjust ( $self, %args ) {
    $self->_require_alive;
    require Tk86::Adjuster;
    my $delay = delete $args{-delay};
    $delay = 1 unless defined($delay);
    my $side = delete $args{-side} // 'top';
    $self->grid (%args) unless $self->manager;
    my %info     = $self->gridInfo;
    my $master   = $info{-in}     // $self->Parent;
    my $row      = $info{-row}    // 0;
    my $column   = $info{-column} // 0;
    my $adjuster = Tk86::Adjuster->new (
        $master,
        -widget => $self,
        -side   => $side,
        -delay  => $delay,
    );

    if ( $side eq 'top' || $side eq 'bottom' ) {
        $adjuster->grid ( -row => $row + 1, -column => $column, -sticky => 'ew' );
    }
    else {
        $adjuster->grid ( -row => $row, -column => $column + 1, -sticky => 'ns' );
    }
    $self->{_adjuster} = $adjuster;
    return $self;
}

sub packAdjust ( $self, %args ) {
    $self->_require_alive;
    require Tk86::Adjuster;
    my $parent   = $self->Parent;
    my $adjuster = Tk86::Adjuster->new ( $parent, -widget => $self, %args );
    $self->pack ( -side => 'top', -expand => 1, -fill => 'both' ) unless $self->manager;
    $adjuster->pack ( -side => 'top', -fill => 'x' );
    $self->{_adjuster} = $adjuster;
    return $self;
}

sub adjuster ($self) {
    return $self->{_adjuster};
}

sub grid ( $self, @args ) {
    $self->_require_alive;
    if (   @args
        && !ref( $args[0] )
        && $args[0] =~
        /\A(?:bbox|columnconfigure|configure|forget|info|location|propagate|remove|rowconfigure|size|slaves)\z/
        )
    {
        my $subcommand = shift @args;
        return $self->gridBbox            (@args) if $subcommand eq 'bbox';
        return $self->gridConfigure       (@args) if $subcommand eq 'configure';
        return $self->gridInfo            (@args) if $subcommand eq 'info';
        return $self->gridLocation        (@args) if $subcommand eq 'location';
        return $self->gridPropagate       (@args) if $subcommand eq 'propagate';
        return $self->gridRemove          (@args) if $subcommand eq 'remove';
        return $self->gridSize            (@args) if $subcommand eq 'size';
        return $self->gridSlaves          (@args) if $subcommand eq 'slaves';
        return $self->gridColumnconfigure (@args) if $subcommand eq 'columnconfigure';
        return $self->gridRowconfigure    (@args) if $subcommand eq 'rowconfigure';
        Tk86::invoke ( 'grid', 'forget', $self->{_path} );
        return;
    }
    Tk86::invoke ( 'grid', 'configure', $self->{_path}, map { _tcl_value ($_) } @args );
    return $self;
}

sub place ( $self, @args ) {
    $self->_require_alive;
    if (   @args
        && !ref( $args[0] )
        && $args[0] =~ /\A(?:configure|forget|info|slaves)\z/ )
    {
        my $subcommand = shift @args;
        return $self->placeConfigure (@args) if $subcommand eq 'configure';
        return $self->placeInfo      (@args) if $subcommand eq 'info';
        return $self->placeSlaves    (@args) if $subcommand eq 'slaves';
        Tk86::invoke ( 'place', 'forget', $self->{_path} );
        return;
    }
    Tk86::invoke ( 'place', 'configure', $self->{_path}, map { _tcl_value ($_) } @args );
    return $self;
}

sub packConfigure ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'pack', 'configure', $self->{_path}, map { _tcl_value ($_) } @args );
    return;
}

sub placeConfigure ( $self, @args ) {
    $self->_require_alive;
    if (@args) {
        Tk86::invoke ( 'place', 'configure', $self->{_path}, map { _tcl_value ($_) } @args );
        return;
    }
    my %current = $self->placeInfo;
    my @spec    = (
        [ '-anchor',     'nw' ],
        [ '-bordermode', 'inside' ],
        [ '-height',     '' ],
        [ '-in',         '' ],
        [ '-relheight',  '' ],
        [ '-relwidth',   '' ],
        [ '-relx',       '0' ],
        [ '-rely',       '0' ],
        [ '-width',      '' ],
        [ '-x',          '0' ],
        [ '-y',          '0' ],
    );
    my %empty_is_undef = map { $_ => 1 } qw(-height -relheight -relwidth -width);
    my @rows;
    for my $spec (@spec) {
        my ( $option, $default ) = @{$spec};
        my $value = exists $current{$option} ? $current{$option} : undef;
        $value = undef
            if $empty_is_undef{$option}
            && defined($value)
            && !ref($value)
            && $value eq '';
        push @rows, [ $option, undef, undef, $default, $value ];
    }
    return Tk86::list_result ( \@rows );
}

sub gridBbox ( $self, @args ) {
    $self->_require_alive;
    my @values = Tk86::splitList (
        Tk86::invoke ( 'grid', 'bbox', $self->{_path}, map { _tcl_value ($_) } @args ) );
    return Tk86::list_result ( \@values );
}

sub gridColumnconfigure ( $self, @args ) {
    $self->_require_alive;
    my ( $index, @rest ) = @args;
    if ( @rest == 0 ) {
        my $result =
            Tk86::invoke ( 'grid', 'columnconfigure', $self->{_path},
            map { _tcl_value ($_) } @args );
        my @values = Tk86::splitList ($result);
        return Tk86::list_result ( \@values );
    }
    if ( @rest == 1 && !ref( $rest[0] ) && $rest[0] =~ /\A-/ ) {
        return Tk86::invoke ( 'grid', 'columnconfigure', $self->{_path},
            map { _tcl_value ($_) } @args );
    }
    Tk86::invoke ( 'grid', 'columnconfigure', $self->{_path}, map { _tcl_value ($_) } @args );
    return;
}

sub gridConfigure ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'grid', 'configure', $self->{_path}, map { _tcl_value ($_) } @args );
    return;
}

sub gridLocation ( $self, @args ) {
    $self->_require_alive;
    my @values = Tk86::splitList (
        Tk86::invoke ( 'grid', 'location', $self->{_path}, map { _tcl_value ($_) } @args ) );
    return Tk86::list_result ( \@values );
}

sub gridRemove ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'grid', 'remove', $self->{_path}, map { _tcl_value ($_) } @args );
    return;
}

sub gridRowconfigure ( $self, @args ) {
    $self->_require_alive;
    my ( $index, @rest ) = @args;
    if ( @rest == 0 ) {
        my $result =
            Tk86::invoke ( 'grid', 'rowconfigure', $self->{_path}, map { _tcl_value ($_) } @args );
        my @values = Tk86::splitList ($result);
        return Tk86::list_result ( \@values );
    }
    if ( @rest == 1 && !ref( $rest[0] ) && $rest[0] =~ /\A-/ ) {
        return Tk86::invoke ( 'grid', 'rowconfigure', $self->{_path},
            map { _tcl_value ($_) } @args );
    }
    Tk86::invoke ( 'grid', 'rowconfigure', $self->{_path}, map { _tcl_value ($_) } @args );
    return;
}

sub gridSize ( $self, @args ) {
    $self->_require_alive;
    my @values = Tk86::splitList (
        Tk86::invoke ( 'grid', 'size', $self->{_path}, map { _tcl_value ($_) } @args ) );
    return Tk86::list_result ( \@values );
}

sub eventAdd ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'event', 'add', map { _tcl_value ($_) } @args );
    return;
}

sub eventDelete ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'event', 'delete', map { _tcl_value ($_) } @args );
    return;
}

sub eventInfo ( $self, @args ) {
    $self->_require_alive;
    my $result = Tk86::invoke ( 'event', 'info', map { _tcl_value ($_) } @args );
    return wantarray ? Tk86::splitList ($result) : $result;
}

sub grabGlobal ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'grab', '-global', @args ? map { _tcl_value ($_) } @args : $self->{_path} );
    return;
}

sub focusLastfor ( $self, $window = undef ) {
    $self->_require_alive;
    my $path = Tk86::invoke ( 'focus', '-lastfor',
        defined($window) ? _tcl_value ($window) : $self->{_path} );
    return unless defined($path) && length($path);
    return $self->MainWindow->_find_widget ($path) // $path;
}

sub _prune_bind_callback ( $self, $sequence ) {
    my $stored  = $self->{_bind_callbacks}{$sequence};
    my $current = eval { Tk86::invoke ( 'bind', $self->{_path}, $sequence ) };
    $current = '' unless defined $current;
    if ( ref($stored) eq 'ARRAY' ) {
        if ( defined( $stored->[0] ) && $current eq $stored->[0] ) {
            return ( 1, $current );
        }
        delete $self->{_bind_callbacks}{$sequence};
        $self->_delete_callback ( _callback_cleanup ($stored) );
    }
    return ( 0, $current );
}

sub bind {
    my ( $self, $sequence, @args ) = @_;
    $self->_require_alive;
    if ( !@args ) {
        my ( $tracked, $current ) = $self->_prune_bind_callback ($sequence);
        if ($tracked) {
            require Tk86::Callback;
            return Tk86::Callback->new ( $self->{_bind_callbacks}{$sequence}[1] );
        }
        if ( defined($current) && length($current) ) {
            require Tk86::Callback;
            return Tk86::Callback->new ($current);
        }
        return;
    }
    $self->_prune_bind_callback ($sequence);
    my $callback   = $args[0];
    my $old        = $self->{_bind_callbacks}{$sequence};
    my $oldCommand = _callback_cleanup ($old);
    my @cleanup;
    my $command = $self->_bind_command ( $callback, \@cleanup );
    my $ok      = eval { Tk86::invoke ( 'bind', $self->{_path}, $sequence, $command ); 1 };

    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        croak ($error);
    }
    $self->_delete_callback ($oldCommand);
    if ( ref($callback) eq 'CODE' || ref($callback) eq 'ARRAY' ) {
        $self->{_bind_callbacks}{$sequence} = [ $command, $callback, $cleanup[0] ];
    }
    else {
        delete $self->{_bind_callbacks}{$sequence};
    }
    return;
}

sub _tag_bind ( $self, $tag, $sequence, $callback ) {
    $self->_require_alive;
    my $key = "$tag\0$sequence";
    if ( my $old = $self->{_tag_bindings}{$key} ) {
        my $cleanup = _callback_cleanup ($old);
        $self->_delete_callback ($cleanup);
        delete $self->{_tag_bindings}{$key};
    }
    my @cleanup;
    my $command = $self->_bind_command ( $callback, \@cleanup );
    my $ok      = eval { Tk86::invoke ( 'bind', $tag, $sequence, $command ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        croak ($error);
    }
    $self->{_tag_bindings}{$key} = [ $command, $callback, $cleanup[0] ];
    return $self;
}

sub bindClass ( $self, $class, $sequence, $callback ) {
    return $self->_tag_bind ( $class, $sequence, $callback );
}

sub bindAll ( $self, $sequence, $callback ) {
    return $self->_tag_bind ( 'all', $sequence, $callback );
}

sub _tag_unbind ( $self, $tag, $sequence ) {
    my $key     = "$tag\0$sequence";
    my $stored  = delete $self->{_tag_bindings}{$key};
    my $current = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    my $ours    = $stored ? $stored->[0] : '';
    eval { Tk86::invoke ( 'bind', $tag, $sequence, '' ) }
        if !$stored || ( defined($current) && $current eq $ours );
    $self->_delete_callback ( _callback_cleanup ($stored) ) if $stored;
    return $self;
}

sub unbindClass ( $self, $class, $sequence ) {
    return $self->_tag_unbind ( $class, $sequence );
}

sub unbindAll ( $self, $sequence ) {
    return $self->_tag_unbind ( 'all', $sequence );
}

sub unbind ( $self, $sequence ) {
    $self->_require_alive;
    $self->_prune_bind_callback ($sequence);
    Tk86::invoke ( 'bind', $self->{_path}, $sequence, '' );
    my $stored = delete $self->{_bind_callbacks}{$sequence};
    $self->_delete_callback ( _callback_cleanup ($stored) ) if $stored;
    return;
}

sub eventGenerate ( $self, $event, %options ) {
    $self->_require_alive;
    my @eventOptions = _options (%options);
    Tk86::invoke ( 'event', 'generate', $self->{_path}, $event, @eventOptions );
    return;
}

sub event ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'event', map { _tcl_value ($_) } @args );
}

sub tk ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', map { _tcl_value ($_) } @args );
}

sub caret ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', 'caret', $self->{_path}, map { _tcl_value ($_) } @args );
}

sub fontActual ( $self, $font, @args ) {
    $self->_require_alive;
    my $result =
        Tk86::invoke ( 'font', 'actual', _tcl_value ($font), map { _tcl_value ($_) } @args );
    return @args
        ? ( wantarray ? Tk86::splitList ($result) : $result )
        : Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub fontConfigure ( $self, $font, @args ) {
    $self->_require_alive;
    my $result =
        Tk86::invoke ( 'font', 'configure', _tcl_value ($font), map { _tcl_value ($_) } @args );
    return @args
        ? ( wantarray ? Tk86::splitList ($result) : $result )
        : Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub fontCreate ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'font', 'create', map { _tcl_value ($_) } @args );
}

sub fontDelete ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'font', 'delete', map { _tcl_value ($_) } @args );
}

sub fontFamilies ($self) {
    $self->_require_alive;
    my $result = Tk86::invoke ( 'font', 'families' );
    return Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub fontMeasure ( $self, $font, $text ) {
    $self->_require_alive;
    return Tk86::invoke ( 'font', 'measure', _tcl_value ($font), _tcl_value ($text) );
}

sub fontMetrics ( $self, $font, @args ) {
    $self->_require_alive;
    my $result =
        Tk86::invoke ( 'font', 'metrics', _tcl_value ($font), map { _tcl_value ($_) } @args );
    return @args
        ? ( wantarray ? Tk86::splitList ($result) : $result )
        : Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub fontNames ($self) {
    $self->_require_alive;
    my $result = Tk86::invoke ( 'font', 'names' );
    return Tk86::list_result ( scalar Tk86::splitList ($result) );
}

sub scaling ( $self, $factor = undef ) {
    $self->_require_alive;
    require Tk86::Tk;
    return Tk86::Tk->scaling ($factor);
}

sub appname ( $self, $name = undef ) {
    $self->_require_alive;
    require Tk86::Tk;
    return Tk86::Tk->appname ($name);
}

sub windowingsystem ($self) {
    $self->_require_alive;
    require Tk86::Tk;
    return Tk86::Tk->windowingsystem;
}

sub inactive ( $self, @args ) {
    $self->_require_alive;
    require Tk86::Tk;
    return Tk86::Tk->inactive (@args);
}

sub useinputmethods ( $self, $value = undef ) {
    $self->_require_alive;
    require Tk86::Tk;
    return Tk86::Tk->useinputmethods ($value);
}

sub option ( $self, @args ) {
    $self->_require_alive;
    if ( @args && $args[0] eq 'get' ) {
        my ( $subcommand, @query ) = @args;
        my $value =
            Tk86::invoke ( 'option', 'get', $self->{_path}, map { _tcl_value ($_) } @query );
        return length($value) ? $value : undef;
    }
    Tk86::invoke ( 'option', map { _tcl_value ($_) } @args );
    return;
}

sub optionAdd ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'option', 'add', map { _tcl_value ($_) } @args );
    return;
}

sub optionGet ( $self, $name, $class_name = undef ) {
    $self->_require_alive;
    my $value = Tk86::invoke (
        'option', 'get', $self->{_path},
        _tcl_value ($name),
        _tcl_value ( defined($class_name) ? $class_name : $name )
    );
    return length($value) ? $value : undef;
}

sub optionClear ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'option', 'clear' );
    return;
}

sub optionReadfile ( $self, $file, $priority = 'interactive' ) {
    $self->_require_alive;
    Tk86::invoke ( 'option', 'readfile', _tcl_value ($file), _tcl_value ($priority) );
    return;
}

sub grab ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'grab', @args ? map { _tcl_value ($_) } @args : $self->{_path} );
    return;
}

sub grabCurrent ( $self, $window = undef ) {
    $self->_require_alive;
    my $path = Tk86::invoke ( 'grab', 'current', defined($window) ? _tcl_value ($window) : () );
    return unless defined($path) && length($path);
    return $self->MainWindow->_find_widget ($path) // $path;
}

sub grabRelease ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'grab', 'release', @args ? map { _tcl_value ($_) } @args : $self->{_path} );
    return;
}

sub grabSet ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'grab', 'set', @args ? map { _tcl_value ($_) } @args : $self->{_path} );
    return;
}

sub grabStatus ( $self, $window = undef ) {
    $self->_require_alive;
    return Tk86::invoke ( 'grab', 'status',
        defined($window) ? _tcl_value ($window) : $self->{_path} );
}

sub focusCurrent ($self) {
    $self->_require_alive;
    my $path = Tk86::invoke ( 'focus', '-displayof', $self->{_path} );
    return unless defined($path) && length($path);
    return $self->MainWindow->_find_widget ($path) // $path;
}

sub focusSave ($self) {
    my $focus = $self->focusCurrent;
    return sub { return }
        unless defined($focus);
    if ( blessed ($focus) && $focus->isa ('Tk86::Widget') ) {
        return sub {
            eval { $focus->focus } if $focus->Exists;
            return;
        };
    }
    return sub {
        eval { Tk86::invoke ( 'focus', $focus ) };
        return;
    };
}

sub tabFocus ($self) {
    $self->_require_alive;
    $self->focus;
    return;
}

sub grabSave ($self) {
    $self->_require_alive;
    my $grab = $self->grabCurrent;
    return sub { return }
        unless defined $grab;
    my $method = ( eval { $grab->grabStatus } // '' ) eq 'global' ? 'grabGlobal' : 'grab';
    return sub {
        eval { $grab->$method };
        return;
    };
}

sub tkwait ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'tkwait', map { _tcl_value ($_) } @args );
}

sub waitVisibility ( $self, $window = undef ) {
    $self->_require_alive;
    $window //= $self;
    return $self->tkwait ( 'visibility', $window );
}

sub waitVariable ( $self, $variable ) {
    $self->_require_alive;
    Croak::croak ('waitVariable requires a variable') unless defined($variable);
    my $name;
    if ( blessed ($variable) && $variable->isa ('Tk86::Variable') ) {
        $name = $variable->Name;
    }
    elsif ( ref($variable) ) {
        $name = Tk86::variable ($variable)->Name;
    }
    else {
        $name = $variable;
    }
    return $self->tkwait ( 'variable', $name );
}

sub waitWindow ( $self, $window = undef ) {
    $self->_require_alive;
    $window //= $self;
    return $self->tkwait ( 'window', $window );
}

sub focusNext ( $self, $window = undef ) {
    $self->_require_alive;
    my $start = $self;
    if ( defined $window ) {
        $start = $self->_resolve_widget ($window) // $window;
    }
    my $next = eval { $start->getNextFocus };
    $next->tabFocus if $next && eval { $next->can ('tabFocus') };
    return;
}

sub focusPrev ( $self, $window = undef ) {
    $self->_require_alive;
    my $start = $self;
    if ( defined $window ) {
        $start = $self->_resolve_widget ($window) // $window;
    }
    my $prev = eval { $start->getPrevFocus };
    $prev->tabFocus if $prev && eval { $prev->can ('tabFocus') };
    return;
}

sub focusFollowsMouse ($self) {
    $self->_require_alive;
    $self->bindAll (
        '<Enter>',
        sub {
            my ($target) = @_;
            $target->EnterFocus if ref($target);
            return;
        }
    );
    return;
}

sub focusForce ( $self, $window = undef ) {
    $self->_require_alive;
    Tk86::invoke ( 'focus', '-force', defined($window) ? _tcl_value ($window) : $self->{_path} );
    return;
}

sub busyHold ( $self, @windows ) {
    $self->_require_alive;
    Tk86::invoke ( 'tk', 'busy', 'hold', $self->PathName, map { _tcl_value ($_) } @windows );
    return;
}

sub busyForget ( $self, @windows ) {
    $self->_require_alive;
    Tk86::invoke ( 'tk', 'busy', 'forget', $self->PathName, map { _tcl_value ($_) } @windows );
    return;
}

sub busyIsPresent ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', 'busy', 'status', $self->PathName );
}

sub fileevent ( $self, $file, $mode, $callback = undef ) {
    $self->_require_alive;
    return Tk86::fileevent ( $file, $mode, $callback );
}

sub fileeventCancel ( $self, $file, $mode = undef ) {
    $self->_require_alive;
    return Tk86::fileeventCancel ( $file, $mode );
}

sub fileeventInfo ( $self, $file ) {
    $self->_require_alive;
    return Tk86::fileeventInfo ($file);
}

sub doOneEvent ( $self, $flags = Tk86::ALL_EVENTS ) {
    $self->_require_alive;
    return Tk86::doOneEvent ($flags);
}

sub _after_callback_runner ( $self, $callback, @args ) {
    if ( ref($callback) eq 'ARRAY' ) {
        return sub { return Tk86::_after_callback ( $self, $callback, @args ) };
    }
    if ( ref($callback) && eval { $callback->can ('Call') } ) {
        return sub { return $callback->Call (@args) };
    }
    if ( !ref($callback) && defined($callback) ) {
        return sub { return $self->$callback (@args) };
    }
    Carp::croak ('invalid Tk86 after callback') if ref($callback) ne 'CODE';
    return sub { return $callback-> (@args) };
}

sub after ( $self, @args ) {
    $self->_require_alive;
    my $milliseconds = shift @args;
    if ( !@args ) {
        return Tk86::after ($milliseconds);
    }
    if ( defined($milliseconds) && $milliseconds eq 'cancel' ) {
        $self->afterCancel ($_) for @args;
        return;
    }
    my $callback = shift @args;
    my $runner   = $self->_after_callback_runner ( $callback, @args );
    require Tk86::Callback;
    require Tk86::After;
    my $wrapper = Tk86::Callback->new ($runner);
    return Tk86::After->new ( $self, $milliseconds, $wrapper );
}

sub afterIdle ( $self, $callback, @args ) {
    $self->_require_alive;
    my $runner = $self->_after_callback_runner ( $callback, @args );
    require Tk86::Callback;
    require Tk86::After;
    my $wrapper = Tk86::Callback->new ($runner);
    return Tk86::After->new ( $self, 'idle', $wrapper );
}

sub repeat ( $self, $milliseconds, $callback ) {
    $self->_require_alive;
    require Tk86::After;
    my $after = Tk86::After->new ( $self, $milliseconds, $callback );
    $after->repeat;
    return $after;
}

sub CancelRepeat ($self) {
    my $main  = $self->MainWindow;
    my $after = delete $main->{_repeat_after};
    eval { $after->cancel } if $after;
    my $own = delete $self->{_autoscan};
    eval { $own->cancel } if $own;
    return;
}

sub RepeatId ( $self, $id ) {
    my $main = $self->MainWindow;
    $main->CancelRepeat;
    $main->{_repeat_after} = $id;
    return $id;
}

sub afterCancel ( $self, $id ) {
    $self->_require_alive;
    if ( ref($id) && eval { $id->can ('cancel') } ) {
        return $id->cancel;
    }
    return Tk86::afterCancel ($id);
}

sub afterInfo ( $self, $id = undef ) {
    $self->_require_alive;
    if ( !defined($id) ) {
        my @ids = sort keys %{ $self->{_after_objects} // {} };
        return wantarray ? @ids : undef;
    }
    if ( blessed ($id) && $id->isa ('Tk86::After') ) {
        my $mode = $id->{repeat} ? 'repeat' : 'once';
        return wantarray ? ( $id->{method}, $id->{time}, $mode ) : $mode;
    }
    return Tk86::afterInfo ($id);
}

sub _install_busy_bindings ($self) {
    return if Tk86::invoke ( 'bind', 'Busy' );
    Tk86::invoke ( 'bind', 'Busy', '<Any-KeyPress>',      'bell; break' );
    Tk86::invoke ( 'bind', 'Busy', '<Any-KeyRelease>',    'break' );
    Tk86::invoke ( 'bind', 'Busy', '<Any-ButtonPress>',   'bell; break' );
    Tk86::invoke ( 'bind', 'Busy', '<Any-ButtonRelease>', 'break' );
    Tk86::invoke ( 'bind', 'Busy', '<Any-Motion>',        'break' );
    return;
}

sub BusyRecurse {
    my ( $restore, $widget, $cursor, $recurse, $top ) = @_;
    return $restore
        unless ref($restore) eq 'ARRAY'
        && blessed ($widget)
        && $widget->isa ('Tk86::Widget');
    $widget->_busy_recurse ( $cursor, $recurse, $top, $restore );
    return $restore;
}

sub _busy_recurse ( $self, $cursor, $recurse, $top, $restore ) {
    my @tags       = $self->bindtags;
    my $old_cursor = eval { $self->cget ('-cursor') };
    my $change_cursor =
           $top
        || ( defined($old_cursor) && length($old_cursor) )
        || $self->isa ('Tk86::Toplevel');
    if ($change_cursor) {
        push @{$restore}, sub {
            return unless $self->Exists;
            eval { $self->configure ( -cursor => $old_cursor ) };
            eval { $self->bindtags ( \@tags ) };
            return;
        };
        eval { $self->configure ( -cursor => $cursor ) };
    }
    else {
        push @{$restore}, sub {
            return unless $self->Exists;
            eval { $self->bindtags ( \@tags ) };
            return;
        };
    }
    eval { $self->bindtags ( [ 'Busy', @tags ] ) };
    if ($recurse) {
        for my $child ( $self->children ) {
            $child->_busy_recurse ( $cursor, $recurse, 0, $restore );
        }
    }
    return;
}

sub Busy ( $self, @args ) {
    $self->_require_alive;
    my ( $callback, %options );
    for ( my $index = 0 ; $index < @args ; $index++ ) {
        if ( ref( $args[$index] ) eq 'CODE' ) {
            Carp::croak ('multiple code definitions in Busy')
                if defined($callback);
            $callback = $args[$index];
        }
        else {
            my $name = $args[$index];
            $options{$name} = $args[ ++$index ];
        }
    }
    my $cursor  = delete $options{-cursor};
    my $recurse = delete $options{-recurse};
    $cursor = 'watch' unless defined($cursor);
    return unless $self->winfo ('viewable');

    $self->_install_busy_bindings;
    unless ( $self->{_busy_restore} ) {
        my @restore;
        my $old_grab = eval { $self->grabCurrent };
        my $old_path = ref($old_grab) ? $old_grab->PathName : $old_grab;
        my $old_global =
            defined($old_path)
            && length($old_path)
            ? ( eval { $self->grabStatus ($old_path) } // '' ) eq 'global'
            : 0;
        push @restore, sub {
            return unless defined($old_path) && length($old_path);
            my @command = $old_global ? ( '-global', $old_path ) : ($old_path);
            eval { Tk86::invoke ( 'grab', @command ) };
            return;
        };
        my @saved_config;
        for my $key ( keys %options ) {
            my $value = eval { $self->cget ($key) };
            push @saved_config, $key => $value unless $@;
        }
        if (%options) {
            push @restore, sub {
                return unless $self->Exists && @saved_config;
                eval { $self->configure (@saved_config) };
                return;
            };
            $self->configure (%options);
        }
        $self->_busy_recurse ( $cursor, $recurse, 1, \@restore );
        $self->{_busy_restore} = \@restore;
    }

    my $current      = eval { $self->grabCurrent };
    my $current_path = ref($current) ? $current->PathName : $current;
    if ( defined($current_path) && length($current_path) ) {
        eval { Tk86::invoke ( 'grab', 'release', $current_path ) };
    }
    $self->update;
    eval { $self->grab } if $self->Exists;
    $self->update;

    if ($callback) {
        my $ok    = eval { $callback-> (); 1 };
        my $error = $@;
        $self->Unbusy;
        die $error if !$ok;
    }
    return;
}

sub Unbusy ($self) {
    $self->_require_alive;
    $self->update;
    eval { $self->grabRelease };
    my $restore = delete $self->{_busy_restore};
    if ($restore) {
        while ( @{$restore} ) {
            my $code = pop @{$restore};
            eval { $code-> () };
        }
    }
    $self->update if $self->Exists;
    return;
}

sub clipEvents ($self) { return qw(Copy Cut Paste) }

sub clipboardClear ($self) {
    Tk86::invoke ( 'clipboard', 'clear' );
    return;
}

sub clipboardAppend ( $self, @data ) {
    shift @data if @data && $data[0] eq '--';
    Tk86::invoke ( 'clipboard', 'append', @data );
    return;
}

sub clipboardSet ( $self, @data ) {
    $self->clipboardClear;
    $self->clipboardAppend (@data);
    return;
}

sub _selection_options ( $self, $method, @args ) {
    my %options;
    if ( @args == 1 && defined( $args[0] ) && !ref( $args[0] ) && $args[0] !~ /\A-/ ) {
        $options{-selection} = $args[0];
        return %options;
    }
    Carp::croak ("$method requires option/value pairs") if @args % 2;
    while (@args) {
        my ( $name, $value ) = splice( @args, 0, 2 );
        Carp::croak ("$method option must start with '-'") if !defined($name) || $name !~ /\A-/;
        $options{ lc($name) } = $value;
    }
    return %options;
}

sub SelectionGet ( $self, @args ) {
    $self->_require_alive;
    my $selection = 'PRIMARY';
    my $target    = undef;
    my @items     = @args;
    while (@items) {
        my $item = shift @items;
        my $text = defined($item) ? "$item" : '';
        if ( length($text) && $text !~ /\A-/ ) {
            Carp::croak ("bad SelectionGet target: $text") if defined $target;
            $target = _tcl_value ($item);
        }
        elsif ( $text =~ /\A-type/ ) {
            Carp::croak ("SelectionGet -type requires a value") if !@items;
            $target = _tcl_value ( shift @items );
        }
        elsif ( $text =~ /\A-selection/ ) {
            Carp::croak ("SelectionGet -selection requires a value") if !@items;
            $selection = _tcl_value ( shift @items );
        }
        else {
            Carp::croak ("Bad SelectionGet option '$text'");
        }
    }
    if ( defined($target) ) {
        return Tk86::invoke ( 'selection', 'get', '-selection', $selection, '-type', $target );
    }
    my $text = eval {
        Tk86::invoke ( 'selection', 'get', '-selection', $selection, '-type', 'UTF8_STRING' );
    };
    return $text if !$@;
    my $first_error = $@;
    $text =
        eval { Tk86::invoke ( 'selection', 'get', '-selection', $selection, '-type', 'STRING' ); };
    return $text if !$@;
    Carp::croak ( $first_error . $@ );
}

sub SelectionHandle ( $self, @args ) {
    $self->_require_alive;
    my ( $selection, $target, $format, $callback ) = ( 'PRIMARY', 'STRING', 'STRING', undef );
    if (   @args >= 2
        && defined( $args[0] )
        && !ref( $args[0] )
        && $args[0] !~ /\A-/
        && defined( $args[1] )
        && !ref( $args[1] )
        && $args[1] !~ /\A-/ )
    {
        Carp::croak ("SelectionHandle positional form requires selection, target, callback")
            if @args > 4;
        $selection = shift @args;
        $target    = shift @args;
        $format    = shift @args if @args == 2;
        $callback  = pop @args;
    }
    else {
        Carp::croak ("SelectionHandle requires a callback") if !@args || @args % 2 == 0;
        $callback = pop @args;
        my %options = $self->_selection_options ( 'SelectionHandle', @args );
        for my $name ( keys %options ) {
            if ( $name eq '-selection' || $name eq '-type' || $name eq '-format' ) {
                next;
            }
            Carp::croak ("unknown SelectionHandle option: $name");
        }
        $selection = $options{-selection} if defined $options{-selection};
        $target    = $options{-type}      if defined $options{-type};
        $format    = $options{-format}    if defined $options{-format};
    }
    $selection //= 'PRIMARY';
    $target    //= 'STRING';
    $format    //= 'STRING';
    my $key = join( "\0", $selection, $target, $format );
    my @cleanup;
    my $command = $self->_bind_command ( $callback, \@cleanup, 0 );
    my $old     = $self->{_selection_handlers}{$key};
    my $ok      = eval {
        Tk86::invoke (
            'selection', 'handle', '-selection',   $selection, '-type', $target,
            '-format',   $format,  $self->{_path}, $command
        );
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        Carp::croak ($error);
    }
    if ($old) {
        $self->_delete_callback ( _callback_cleanup ($old) );
    }
    if ( defined($command) && length($command) ) {
        $self->{_selection_handlers}{$key} = [ $command, $callback, $cleanup[0] ];
    }
    else {
        delete $self->{_selection_handlers}{$key};
    }
    return;
}

sub SelectionOwn ( $self, @args ) {
    $self->_require_alive;
    my %options = $self->_selection_options ( 'SelectionOwn', @args );
    for my $name ( keys %options ) {
        next if $name eq '-selection' || $name eq '-command' || $name eq '-displayof';
        Carp::croak ("unknown SelectionOwn option: $name");
    }
    my $selection = $options{-selection} // 'PRIMARY';
    my $callback  = $options{-command};
    my @cleanup;
    my $command;
    if ( defined($callback) ) {
        $command = $self->_bind_command ( $callback, \@cleanup, 0 );
    }
    my $old  = $self->{_selection_lost}{$selection};
    my @call = ( 'selection', 'own', '-selection', $selection );
    push @call, '-command', $command if defined($command) && length($command);
    push @call, $self->{_path};
    my $ok = eval { Tk86::invoke (@call); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        Carp::croak ($error);
    }
    if ($old) {
        $self->_delete_callback ( _callback_cleanup ($old) );
    }
    if ( defined($command) && length($command) ) {
        $self->{_selection_lost}{$selection} = [ $command, $callback, $cleanup[0] ];
    }
    else {
        delete $self->{_selection_lost}{$selection};
    }
    return;
}

sub SelectionOwner ( $self, @args ) {
    $self->_require_alive;
    my %options = $self->_selection_options ( 'SelectionOwner', @args );
    for my $name ( keys %options ) {
        next if $name eq '-selection' || $name eq '-displayof';
        Carp::croak ("unknown SelectionOwner option: $name");
    }
    my $selection = $options{-selection} // 'PRIMARY';
    my $result    = Tk86::invoke ( 'selection', 'own', '-selection', $selection );
    return undef unless defined($result) && length($result);
    return $self->MainWindow->_find_widget ($result) // $result;
}

sub SelectionExists ( $self, @args ) {
    $self->_require_alive;
    my %options = $self->_selection_options ( 'SelectionExists', @args );
    for my $name ( keys %options ) {
        next if $name eq '-selection' || $name eq '-displayof';
        Carp::croak ("unknown SelectionExists option: $name");
    }
    my $selection = $options{-selection} // 'PRIMARY';
    my $owner     = Tk86::x11_selection_owner ( $self->{_path}, $selection );
    return undef unless $owner;
    my $result = eval { Tk86::invoke ( 'selection', 'own', '-selection', $selection ) };
    if ( defined($result) && length($result) ) {
        return $self->MainWindow->_find_widget ($result) // $result;
    }
    return 0 + $owner;
}

sub SelectionClear ( $self, @args ) {
    $self->_require_alive;
    my %options = $self->_selection_options ( 'SelectionClear', @args );
    for my $name ( keys %options ) {
        next if $name eq '-selection' || $name eq '-displayof';
        Carp::croak ("unknown SelectionClear option: $name");
    }
    my $selection = $options{-selection} // 'PRIMARY';
    Tk86::invoke ( 'selection', 'clear', '-selection', $selection );
    if ( my $old = delete $self->{_selection_lost}{$selection} ) {
        $self->_delete_callback ( _callback_cleanup ($old) );
    }
    return;
}

sub bell ( $self, @args ) {
    $self->_require_alive;
    Tk86::invoke ( 'bell', map { _tcl_value ($_) } @args );
    return;
}

sub clipboardGet ( $self, @args ) {
    return $self->SelectionGet ( '-selection', 'CLIPBOARD', @args );
}

sub getSelected ($self) {
    my $value = eval { $self->get ( 'sel.first', 'sel.last' ) };
    return $@ ? undef : $value;
}

sub deleteSelected ($self) {
    eval { $self->delete ( 'sel.first', 'sel.last' ) };
    return;
}

sub clipboardCopy ($self) {
    my $value = $self->getSelected;
    $self->clipboardSet ( '--', $value ) if defined($value);
    return $value;
}

sub clipboardCut ($self) {
    my $value = $self->clipboardCopy;
    $self->deleteSelected if defined($value);
    return $value;
}

sub clipboardPaste ($self) {
    local $@;
    eval {
        $self->insert ( 'insert', $self->clipboardGet );
        $self->SeeInsert if $self->can ('SeeInsert');
        1;
    };
    return;
}

sub Scrolled ( $self, $type, @args ) {
    require Tk86::Scrolled;
    return Tk86::Scrolled->new ( $self, $type, @args );
}

sub XDNDRegister ( $self, $callback ) {
    $self->_require_alive;
    return Tk86::xdnd_register ( $self->{_path}, $callback );
}

sub XDNDUnregister ($self) {
    return Tk86::xdnd_unregister ( $self->{_path} );
}

sub XDNDBegin ( $self, $text, $root_x, $root_y ) {
    $self->_require_alive;
    $self->SelectionOwn    ('XdndSelection');
    $self->SelectionHandle ( 'XdndSelection', 'UTF8_STRING', sub { return $text } );
    return Tk86::xdnd_source_start ( $self->{_path}, $text, $root_x, $root_y );
}

sub XDNDMotion ( $self, $root_x, $root_y ) {
    $self->_require_alive;
    return Tk86::xdnd_source_motion ( $self->{_path}, $root_x, $root_y );
}

sub XDNDDrop ($self) {
    $self->_require_alive;
    return Tk86::xdnd_source_drop ( $self->{_path} );
}

sub XDNDCancel ($self) {
    $self->_require_alive;
    return Tk86::xdnd_source_cancel ( $self->{_path} );
}

sub XDNDActive ($self) {
    return Tk86::xdnd_source_active ();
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

sub _menubar ( $self, @args ) {
    $self->_require_alive;
    my $menu = eval { $self->cget ('-menu') };
    if ( defined($menu) && !ref($menu) && length("$menu") ) {
        my $resolved = eval { $self->MainWindow->_find_widget ("$menu") };
        $menu = $resolved if defined($resolved);
    }
    if ( ref($menu) && eval { $menu->can ('configure') } ) {
        $menu->configure (@args) if @args;
    }
    else {
        $menu = $self->Menu ( -type => 'menubar', @args );
        $self->configure ( -menu => $menu );
    }
    $self->Advertise ( 'menubar' => $menu );
    return $menu;
}

sub PathName   ($self) { return $self->{_path} }
sub TkPathName ($self) { return $self->{_path} }

sub MainWindow ($self) {
    my $widget = $self;
    $widget = $widget->{_parent} while defined $widget->{_parent};
    return $widget;
}

sub _find_widget ( $self, $path ) {
    return $path if blessed ($path) && $path->isa ('Tk86::Widget');
    return undef unless defined($path);
    return $self if defined( $self->{_path} ) && $self->{_path} eq $path;
    for my $child ( values %{ $self->{_children} // {} } ) {
        my $found = $child->_find_widget ($path);
        return $found if $found;
    }
    return;
}

sub Parent ($self) { return $self->{_parent} }
sub parent ($self) { return $self->{_parent} }

sub toplevel ($self) {
    return $self
        if $self->isa ('Tk86::MainWindow')
        || $self->isa ('Tk86::Toplevel');
    my $widget = $self;
    while ( defined( $widget->{_parent} ) ) {
        $widget = $widget->{_parent};
        last
            if $widget->isa ('Tk86::MainWindow')
            || $widget->isa ('Tk86::Toplevel');
    }
    return $widget;
}

sub FocusChildren ($self) {
    return $self->children;
}

sub ManageGeometry ( $self, $widget ) {
    return $self unless blessed ($widget) && $widget->can ('PathName');
    $self->{_managed_geometry}{ $widget->PathName } = $widget;
    return $self;
}

sub UnmanageGeometry ( $self, $widget = undef ) {
    if ( blessed ($widget) && $widget->can ('PathName') ) {
        delete $self->{_managed_geometry}{ $widget->PathName };
    }
    else {
        $self->{_managed_geometry} = {};
    }
    return $self;
}

sub GeometryRequest ( $self, $width, $height ) {
    $self->_require_alive;
    eval { $self->configure ( -width => $width, -height => $height ) };
    return $self;
}

sub MoveWindow ( $self, $x, $y ) {
    $self->_require_alive;
    eval { $self->place ( -x => $x, -y => $y ) };
    return $self;
}

sub ResizeWindow ( $self, $width, $height ) {
    $self->_require_alive;
    eval { $self->place ( -width => $width, -height => $height ) };
    return $self;
}

sub MapWindow   ($self) { return $self }
sub UnmapWindow ($self) { return $self }

sub children ($self) {
    my @children =
        sort { $a->{_path} cmp $b->{_path} }
        grep { $_->Exists } values %{ $self->{_children} // {} };
    return Tk86::list_result ( \@children );
}

my %WINFO_LIST = map { $_ => 1 } qw(pointerxy rgb visualsavailable);

sub winfo ( $self, $subcommand, @args ) {
    $self->_require_alive;
    return $self->children if $subcommand eq 'children';
    my $result =
        Tk86::invoke ( 'winfo', $subcommand, $self->{_path}, map { _tcl_value ($_) } @args );
    if ( $subcommand eq 'parent' || $subcommand eq 'toplevel' ) {
        my $widget = $self->MainWindow->_find_widget ($result);
        return $widget // $result;
    }
    if ( $WINFO_LIST{$subcommand} ) {
        my @values = Tk86::splitList ($result);
        return Tk86::list_result ( \@values );
    }
    return $result;
}

sub _winfo_value ( $self, $subcommand, @args ) {
    $self->_require_alive;
    my $result =
        Tk86::invoke ( 'winfo', $subcommand, $self->{_path}, map { _tcl_value ($_) } @args );
    if ( $WINFO_LIST{$subcommand} ) {
        my @values = Tk86::splitList ($result);
        return Tk86::list_result ( \@values );
    }
    return $result;
}

BEGIN {
    no strict 'refs';
    for my $name (
        qw(
        cells class colormapfull depth fpixels geometry height id ismapped
        name pixels pointerx pointery pointerxy reqheight reqwidth rgb
        screenmmheight screenmmwidth screencells screendepth screenvisual
        server viewable visual visualsavailable vrootheight vrootwidth
        vrootx vrooty width
        )
        )
    {
        next if defined &{$name};
        *{$name} = sub {
            my $self = shift;
            return $self->_winfo_value ( $name, @_ );
        };
    }
}

sub manager ($self) {
    $self->_require_alive;
    return 'form' if $self->{_form_master};
    return Tk86::invoke ( 'winfo', 'manager', $self->{_path} );
}

sub IsMapped ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'ismapped', $self->{_path} );
}

sub idletasks ($self) {
    $self->_require_alive;
    Tk86::invoke ( 'update', 'idletasks' );
    return;
}

sub update ($self) {
    $self->_require_alive;
    Tk86::invoke ('update');
    return;
}

sub updateIdletasks ($self) {
    $self->_require_alive;
    Tk86::invoke ( 'update', 'idletasks' );
    return;
}

sub _geometry_info ( $self, $manager ) {
    $self->_require_alive;
    my @values = Tk86::splitList ( Tk86::invoke ( $manager, 'info', $self->{_path} ) );
    for ( my $i = 0 ; $i < @values ; $i += 2 ) {
        next unless $values[$i] eq '-in';
        next unless defined $values[ $i + 1 ];
        my $master = $self->MainWindow->_find_widget ( $values[ $i + 1 ] );
        $values[ $i + 1 ] = $master if $master;
    }
    return Tk86::list_result ( \@values );
}

sub _geometry_slaves ( $self, $manager ) {
    $self->_require_alive;
    my @slaves = map { $self->MainWindow->_find_widget ($_) // $_ }
        Tk86::splitList ( Tk86::invoke ( $manager, 'slaves', $self->{_path} ) );
    return Tk86::list_result ( \@slaves );
}

sub _geometry_forget ( $self, $manager ) {
    $self->_require_alive;
    Tk86::invoke ( $manager, 'forget', $self->{_path} );
    return;
}

sub _geometry_propagate ( $self, $manager, $value = undef ) {
    $self->_require_alive;
    if ( defined($value) ) {
        Tk86::invoke ( $manager, 'propagate', $self->{_path}, _tcl_value ($value) );
        return;
    }
    return Tk86::invoke ( $manager, 'propagate', $self->{_path} );
}

sub packInfo    ($self) { return $self->_geometry_info ('pack') }
sub gridInfo    ($self) { return $self->_geometry_info ('grid') }
sub placeInfo   ($self) { return $self->_geometry_info ('place') }
sub packSlaves  ($self) { return $self->_geometry_slaves ('pack') }
sub gridSlaves  ($self) { return $self->_geometry_slaves ('grid') }
sub placeSlaves ($self) { return $self->_geometry_slaves ('place') }
sub packForget  ($self) { return $self->_geometry_forget ('pack') }
sub gridForget  ($self) { return $self->_geometry_forget ('grid') }
sub placeForget ($self) { return $self->_geometry_forget ('place') }

sub packPropagate ( $self, $value = undef ) {
    return $self->_geometry_propagate ( 'pack', $value );
}

sub gridPropagate ( $self, $value = undef ) {
    return $self->_geometry_propagate ( 'grid', $value );
}

sub bindtags ( $self, $tags = undef ) {
    $self->_require_alive;
    if ( defined($tags) ) {
        my @tags = ref($tags) eq 'ARRAY' ? @{$tags} : ($tags);
        Tk86::invoke ( 'bindtags', $self->{_path}, Tk86::list (@tags) );
        return;
    }
    my @tags = Tk86::splitList ( Tk86::invoke ( 'bindtags', $self->{_path} ) );
    return wantarray ? @tags : \@tags;
}

sub UnderlineAmpersand ( $self, $text ) {
    $text = '' unless defined($text);
    my $mapped = $text;
    $mapped =~ s/&&/\x00/g;
    $mapped =~ s/&/\x{FEFF}/g;
    my $underline = index( $mapped, "\x{FEFF}" );
    $mapped =~ s/\x{FEFF}//g;
    $mapped =~ s/\x00/&/g;
    return ( $mapped, $underline );
}

sub SetAmpText ( $self, $text ) {
    my ( $mapped, $underline ) = $self->UnderlineAmpersand ($text);
    $self->configure ( -text => $mapped, -underline => $underline );
    return;
}

sub PriorNextBind ( $self, $class ) {
    $self->_require_alive;
    $self->bindClass ( $class, '<Next>',  '%W yview scroll  1 pages' );
    $self->bindClass ( $class, '<Prior>', '%W yview scroll -1 pages' );
    return;
}

sub XMouseWheelBind ( $self, $class ) {
    $self->_require_alive;
    $self->bindClass ( $class, '<Shift-4>', '%W xview scroll -1 units' );
    $self->bindClass ( $class, '<Shift-5>', '%W xview scroll  1 units' );
    return;
}

sub YMouseWheelBind ( $self, $class ) {
    $self->_require_alive;
    $self->bindClass ( $class, '<4>', '%W yview scroll -1 units' );
    $self->bindClass ( $class, '<5>', '%W yview scroll  1 units' );
    return;
}

sub MouseWheelBind ( $self, $class ) {
    $self->_require_alive;
    $self->bindClass ( $class, '<MouseWheel>', '%W yview scroll [expr {-(%D / 40)}] units' );
    if ( $self->windowingsystem eq 'x11' ) {
        $self->bindClass ( $class, '<4>', '%W yview scroll -3 units' );
        $self->bindClass ( $class, '<5>', '%W yview scroll  3 units' );
    }
    return;
}

sub XscrollBind ( $self, $class ) {
    $self->_require_alive;
    $self->bindClass ( $class, '<Left>',          '%W xview scroll -1 units' );
    $self->bindClass ( $class, '<Control-Left>',  '%W xview scroll -1 pages' );
    $self->bindClass ( $class, '<Control-Prior>', '%W xview scroll -1 pages' );
    $self->bindClass ( $class, '<Right>',         '%W xview scroll  1 units' );
    $self->bindClass ( $class, '<Control-Right>', '%W xview scroll  1 pages' );
    $self->bindClass ( $class, '<Control-Next>',  '%W xview scroll  1 pages' );
    $self->bindClass ( $class, '<Home>',          '%W xview moveto 0' );
    $self->bindClass ( $class, '<End>',           '%W xview moveto 1' );
    $self->XMouseWheelBind ($class);
    return;
}

sub YscrollBind ( $self, $class ) {
    $self->_require_alive;
    $self->PriorNextBind   ($class);
    $self->bindClass       ( $class, '<Up>',   '%W yview scroll -1 units' );
    $self->bindClass       ( $class, '<Down>', '%W yview scroll  1 units' );
    $self->YMouseWheelBind ($class);
    return;
}

sub XYscrollBind ( $self, $class ) {
    $self->_require_alive;
    $self->YscrollBind ($class);
    $self->XscrollBind ($class);
    return;
}

sub AddBindTag ( $self, $tag ) {
    $self->_require_alive;
    $tag = _tcl_value ($tag) unless ref($tag);
    my @tags = $self->bindtags;
    return if grep { $_ eq $tag } @tags;
    push @tags, $tag;
    $self->bindtags ( \@tags );
    return;
}

sub SetBindtags ($self) {
    $self->_require_alive;
    my @tags = ( ref($self), $self->class, $self->PathName, $self->toplevel->PathName, 'all' );
    $self->bindtags ( \@tags );
    return;
}

sub Walk ( $self, $callback, @args ) {
    Carp::croak ('Walk requires a code reference')
        unless defined($callback) && ref($callback) eq 'CODE';
    for my $child ( $self->children ) {
        $child->Walk ( $callback, @args );
        $callback-> ( $child, @args );
    }
    return;
}

sub Descendants ( $self, $class = undef ) {
    my @widgets;
    $self->Walk (
        sub {
            my ( $widget, $wanted, $found ) = @_;
            push @{$found}, $widget
                if !defined($wanted) || $widget->class eq $wanted;
            return;
        },
        $class,
        \@widgets,
    );
    return @widgets;
}

sub ColorOptions ( $self, $args = undef ) {
    $args = {} unless defined($args);
    for my $option (
        qw(-foreground -background -disabledforeground
        -activebackground -activeforeground)
        )
    {
        next if exists $args->{$option};
        my $value = eval { $self->cget ($option) };
        $args->{$option} = $value unless $@;
    }
    return wantarray ? %{$args} : $args;
}

sub RecolorTree ( $self, $colors ) {
    Carp::croak ('RecolorTree requires a hash reference')
        unless ref($colors) eq 'HASH';
    my @add_option_db;
    for my $name ( keys %{$colors} ) {
        my $option = '-' . lc($name);
        my $row    = eval { $self->configure ($option) };
        next unless ref($row) eq 'ARRAY' && @{$row} >= 5;
        my $default = $row->[3];
        my $current = $row->[4];
        next unless defined($default) && length($default);
        next unless defined($current) && length($current);
        my $default_rgb = join ',', $self->rgb ($default);
        my $current_rgb = join ',', $self->rgb ($current);
        next unless $default_rgb eq $current_rgb;
        push @add_option_db, [ '*' . $self->class . ".$name", $colors->{$name}, 60 ];
        my $ok = eval { $self->configure ( $option => $colors->{$name} ); 1 };
        next unless $ok;
    }
    for my $child ( $self->children ) {
        my $result = $child->RecolorTree ($colors);
        push @add_option_db, @{ $result->{addOptionDB} }
            if $result->{addOptionDB};
    }
    return { addOptionDB => \@add_option_db };
}

sub Darken ( $self, $color, $percent ) {
    my @rgb = $self->rgb ($color);
    my @dark;
    for my $component (@rgb) {
        my $value = int( $component / 256 * $percent / 100 );
        $value = 0   if $value < 0;
        $value = 255 if $value > 255;
        push @dark, $value;
    }
    return sprintf( '#%02x%02x%02x', @dark );
}

sub Palette ($self) {
    my $main = $self->MainWindow;
    return $main->{_Palette_} if exists $main->{_Palette_};
    my $check   = $main->Checkbutton;
    my $entry   = $main->Entry;
    my $bar     = $main->Scrollbar;
    my %palette = (
        activeBackground    => $check->configure ('-activebackground')->[3],
        activeForeground    => $check->configure ('-activeforeground')->[3],
        background          => $check->configure ('-background')->[3],
        disabledForeground  => $check->configure ('-disabledforeground')->[3],
        foreground          => $check->configure ('-foreground')->[3],
        highlightBackground => $check->configure ('-highlightbackground')->[3],
        highlightColor      => $check->configure ('-highlightcolor')->[3],
        insertBackground    => $entry->configure ('-insertbackground')->[3],
        selectColor         => $check->configure ('-selectcolor')->[3],
        selectBackground    => $entry->configure ('-selectbackground')->[3],
        selectForeground    => $entry->configure ('-selectforeground')->[3],
        troughColor         => $bar->configure ('-troughcolor')->[3],
    );
    $check->destroy;
    $entry->destroy;
    $bar->destroy;
    $main->{_Palette_} = \%palette;
    return $main->{_Palette_};
}

sub setPalette ( $self, @args ) {
    return $self->MainWindow->setPalette (@args);
}

sub bisque ($self) {
    require Tk86::Tk;
    return Tk86::Tk->bisque;
}

sub BalloonInfo ( $self, $balloon, $x, $y, @options ) {
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        return $info if defined($info) && !$@;
    }
    return;
}

sub FindAltKeyTarget ( $self, $char ) {
    return unless defined($char) && length($char);
    $char = lc $char;
    if ( $self->isa ('Tk86::Button') || $self->isa ('Tk86::Label') ) {
        my $text      = $self->cget ('-text');
        my $underline = $self->cget ('-underline');
        return unless defined($text) && defined($underline) && $underline =~ /\A\d+\z/;
        return $self if $char eq lc substr( $text, $underline, 1 );
        return;
    }
    for my $child ( $self->gridSlaves, $self->packSlaves, $self->placeSlaves ) {
        my $target = $child->FindAltKeyTarget ($char);
        return $target if $target;
    }
    return;
}

sub AltKeyInDialog ( $self, $key ) {
    my $target = $self->FindAltKeyTarget ($key);
    return unless $target;
    $target->eventGenerate ('<<AltUnderlined>>');
    return;
}

sub SaveGrabInfo ($self) {
    $self->_require_alive;
    my $grab = $self->grabCurrent;
    my $main = $self->MainWindow;
    $main->{_saved_grab} = $grab;
    if ( defined $grab ) {
        my $status = eval { $grab->grabStatus } // '';
        $main->{_saved_grab_status} = $status;
        return $status;
    }
    $main->{_saved_grab_status} = undef;
    return '';
}

sub _resolve_widget ( $self, $window ) {
    return $window
        if blessed ($window) && $window->isa ('Tk86::Widget');
    return unless defined($window) && length($window);
    return $self->MainWindow->_find_widget ($window);
}

sub SetFocusGrab ( $self, $grab, $focus ) {
    $self->_require_alive;
    my $grab_widget  = $self->_resolve_widget ($grab);
    my $focus_widget = $self->_resolve_widget ($focus);
    return unless $grab_widget && $focus_widget;
    my $main       = $self->MainWindow;
    my $key        = $grab_widget->PathName . ',' . $focus_widget->PathName;
    my $stack      = ( $main->{_focus_grab_stack}{$key} ||= [] );
    my $old_focus  = eval { $grab_widget->focusCurrent };
    my $old_path   = eval { $grab_widget->grabCurrent };
    my $old_grab   = $self->_resolve_widget ($old_path);
    my $old_status = $old_grab ? ( eval { $old_grab->grabStatus } // '' ) : undef;
    push @{$stack}, [ $old_focus, $old_grab, $old_status ];
    eval { $grab_widget->grab };
    eval { $focus_widget->focus } if $focus_widget->Exists;
    return;
}

sub RestoreFocusGrab ( $self, $grab, $focus, $destroy = undef ) {
    $self->_require_alive;
    my $grab_widget  = $self->_resolve_widget ($grab);
    my $focus_widget = $self->_resolve_widget ($focus);
    return unless $grab_widget && $focus_widget;
    $destroy = 'destroy' unless defined($destroy) && length($destroy);
    my $main  = $self->MainWindow;
    my $key   = $grab_widget->PathName . ',' . $focus_widget->PathName;
    my $stack = $main->{_focus_grab_stack}{$key};
    my $data  = $stack && @{$stack} ? pop @{$stack} : undef;
    delete $main->{_focus_grab_stack}{$key}
        if $stack && !@{$stack};
    my ( $old_focus, $old_grab, $old_status ) = $data ? @{$data} : ();

    if ($old_focus) {
        if ( blessed ($old_focus) && $old_focus->can ('Exists') ) {
            eval { $old_focus->focus } if $old_focus->Exists;
        }
        else {
            eval { Tk86::invoke ( 'focus', _tcl_value ($old_focus) ) };
        }
    }
    if ( $grab_widget->Exists ) {
        eval { $grab_widget->grabRelease };
        if ( $destroy eq 'withdraw' ) {
            eval { $grab_widget->withdraw };
        }
        else {
            eval { $grab_widget->destroy };
        }
    }
    if ( $old_grab && $old_grab->Exists && $old_grab->ismapped ) {
        if ( defined($old_status) && $old_status eq 'global' ) {
            eval { $old_grab->grabGlobal };
        }
        else {
            eval { $old_grab->grab };
        }
    }
    return;
}

sub AmpWidget ( $self, $class, %args ) {
    $self->_require_alive;
    my @options;
    for my $name ( sort keys %args ) {
        if ( $name eq '-text' ) {
            my ( $text, $underline ) = $self->UnderlineAmpersand ( $args{$name} );
            push @options, -text => $text, -underline => $underline;
        }
        else {
            push @options, $name => $args{$name};
        }
    }
    my $widget = $self->$class (@options);
    $widget->AmpWidgetPostHook
        if $widget->can ('AmpWidgetPostHook');
    return $widget;
}

sub MenuLabels ($self) {
    return qw(~File ~Help);
}

sub FileMenuItems ($self) {
    return [ [ 'command', 'E~xit', -command => [ $self, 'WmDeleteWindow' ] ] ];
}

sub _tilde_item ( $self, $item ) {
    return $item unless ref($item) eq 'ARRAY';
    my @copy  = @{$item};
    my $label = $copy[1];
    return \@copy unless defined($label);
    my %args;
    for ( my $index = 2 ; $index < $#copy ; $index += 2 ) {
        $args{ $copy[$index] } = $copy[ $index + 1 ];
    }
    return \@copy if defined( $args{-underline} );
    my $clean = $label;
    if ( $clean =~ s/^(.*)~/$1/ ) {
        $copy[1] = $clean;
        push @copy, -underline => length($1);
    }
    return \@copy;
}

sub FillMenu ( $self, $menu, @labels ) {
    $self->_require_alive;
    for my $label (@labels) {
        my $method = $label;
        $method =~ s/~//g;
        $method =~ s/[\s-]+/_/g;
        $method .= 'MenuItems';
        next unless $self->can ($method);
        my $items = $self->$method ();
        next unless ref($items) eq 'ARRAY';
        my @converted = map { $self->_tilde_item ($_) } @{$items};
        my $submenu   = $menu->Menu ( -tearoff => 0 );
        $submenu->AddItems (@converted);
        my %cascade = ( -label => $label, -tearoff => 0, -menu => $submenu );

        if ( $label =~ s/^(.*)~/$1/ ) {
            $cascade{-label}     = $label;
            $cascade{-underline} = length($1);
        }
        $menu->Cascade (%cascade);
    }
    return $menu;
}

sub menu ( $self, @args ) {
    $self->_require_alive;
    if (@args) {
        $self->{_menu_object} = $args[0];
        return $args[0];
    }
    unless ( $self->{_menu_object} ) {
        my $object = $self->Menu ( -tearoff => 0 );
        $self->FillMenu ( $object, $self->MenuLabels );
        $self->{_menu_object} = $object;
    }
    return $self->{_menu_object};
}

sub PostPopupMenu ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    return unless defined($x) && defined($y);
    my $menu = $self->menu;
    return unless $menu;
    $menu->Post ( $x, $y );
    return $menu;
}

sub clipboardKeysyms ( $self, @keys ) {
    $self->_require_alive;
    require Tk86::Ev;
    my $class   = ref($self) ? $self->class : $self;
    my @methods = qw(clipboardCopy clipboardCut clipboardPaste);
    for my $index ( 0 .. 2 ) {
        my $key = $keys[$index];
        next unless defined($key) && length($key);
        my $method = $methods[$index];
        $self->bindClass (
            $class, "<$key>",
            [
                sub {
                    my ( $command, $path ) = @_;
                    my $widget = $self->MainWindow->_find_widget ($path);
                    return unless $widget && $widget->can ($method);
                    $widget->$method ();
                    return;
                },
                Tk86::Ev->new ('W'),
            ]
        );
    }
    return $self;
}

sub pathname ( $self, $id ) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'pathname', '-displayof', $self->{_path}, $id );
}

sub ScrlListbox ( $self, @args ) {
    return $self->Scrolled ( 'Listbox', -scrollbars => 'w', @args );
}

sub ScrlHList ( $self, @args ) {
    require Tk86::HList;
    return $self->Scrolled ( 'HList', @args );
}

sub ScrlTree ( $self, @args ) {
    require Tk86::Tree;
    return $self->Scrolled ( 'Tree', @args );
}

sub EventType ( $self, $type = undef ) {
    $self->{_EventType_} = $type if defined($type);
    return $self->{_EventType_};
}

sub EventWidget ($self) {
    return $self->{_EventWidget_};
}

sub Popwidget ( $self, $method, $widget, @args ) {
    $widget->{_EventWidget_} = $self;
    return $widget->$method (@args);
}

sub send ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'send', map { _tcl_value ($_) } @args );
}

sub atom ( $self, $name ) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'atom', '-displayof', $self->{_path}, _tcl_value ($name) );
}

sub atomname ( $self, $id ) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'atomname', '-displayof', $self->{_path}, _tcl_value ($id) );
}

sub containing ( $self, $x, $y ) {
    $self->_require_alive;
    my $path = Tk86::invoke (
        'winfo', 'containing', '-displayof', $self->{_path},
        _tcl_value ($x),
        _tcl_value ($y)
    );
    return unless defined($path) && length($path);
    return $self->_resolve_widget ($path);
}

sub Containing ( $self, $x, $y ) {
    return $self->containing ( $x, $y );
}

sub Widget ( $self, $path ) {
    return $self->_resolve_widget ($path);
}

sub ASkludge ( $hash, $sense ) {
    return unless ref($hash) eq 'HASH';
    for my $key ( keys %{$hash} ) {
        next unless $key =~ /-.*variable/ && ref( $hash->{$key} ) eq 'SCALAR';
        if ($sense) {
            my $value = ${ $hash->{$key} };
            require Tie::Scalar;
            tie ${ $hash->{$key} }, 'Tie::StdScalar';
            ${ $hash->{$key} } = $value;
        }
        else {
            untie ${ $hash->{$key} };
        }
    }
    return;
}

sub Callback ( $self, $name, @args ) {
    $self->_require_alive;
    return unless defined($name) && length($name);
    if ( my $stored = $self->{_option_callbacks}{$name} ) {
        return Tk86::invoke ( $stored, @args );
    }
    my $value = eval { $self->cget ($name) };
    return if $@ || !defined($value);
    return $value-> ( $self, @args ) if ref($value) eq 'CODE';
    return $value->Call (@args) if ref($value) && $value->can ('Call');
    return $self->$value (@args)
        if !ref($value) && length($value) && $self->can ($value);
    if ( !ref($value) && length($value) ) {
        my @parts = Tk86::splitList ($value);
        return @parts > 1
            ? Tk86::invoke ( $parts[0], @parts[ 1 .. $#parts ], @args )
            : Tk86::invoke ( $value, @args );
    }
    return;
}

sub ConfigSpecs ($self) {
    $self->_require_alive;
    my $rows = $self->configure;
    my %specs;
    for my $row ( ref($rows) eq 'ARRAY' ? @{$rows} : () ) {
        next unless ref($row) eq 'ARRAY' && @{$row} >= 5;
        $specs{ $row->[0] } = [ $self, @{$row}[ 1 .. 4 ] ];
    }
    return wantarray ? %specs : \%specs;
}

sub PrintConfig ($self) {
    $self->_require_alive;
    require Tk86::Pretty;
    my $rows = $self->configure;
    for my $row ( ref($rows) eq 'ARRAY' ? @{$rows} : () ) {
        next unless ref($row) eq 'ARRAY';
        my $pretty = Tk86::Pretty::Pretty ( @{$row} );
        print $pretty, "\n";
    }
    return $self;
}

sub IS ( $self, $other ) {
    return 0 unless blessed ($other);
    return $self == $other ? 1 : 0;
}

sub TkHash ( $self, $key ) {
    return $self->{_tk_hashes}{$key} //= {};
}

sub privateData ( $self, $key = undef ) {
    $key //= caller;
    return $self->{_private_data}{$key} //= {};
}

sub ClassInit ( $class, $mw = undef ) {
    return $class;
}

sub Install ( $class, $mw = undef ) {
    return $class;
}

sub CreateOptions ($class) {
    return ();
}

sub CreateArgs ( $class, $parent, $args ) {
    Carp::croak ('CreateArgs requires an option hash reference')
        unless ref($args) eq 'HASH';
    my @result;
    my $class_name = delete $args->{-class};
    ($class_name) = $class =~ /([A-Za-z0-9_]+)\z/ unless defined($class_name);
    $class_name = ucfirst($class_name) if defined($class_name);
    push @result, ( -class => $class_name ) if defined($class_name);
    for my $option ( $class->CreateOptions ) {
        push @result, $option => delete $args->{$option}
            if exists $args->{$option};
    }
    return @result;
}

sub True  ( $self = undef ) { return 1 }
sub False ( $self = undef ) { return 0 }

sub FindMenu ( $self, $char = undef ) { return undef }

sub _find_menu_child ( $self, $char = undef ) {
    for my $child ( $self->children ) {
        my $match = $child->FindMenu ($char);
        return $match if defined($match);
    }
    return undef;
}
sub MasterMenu ($self) { return }

sub XEvent ($self) {
    return $self->{_XEvent_};
}

sub PassEvent ( $self, $event ) {
    $self->{_XEvent_} = $event;
    return $self;
}

sub ForwardEvent ( $self, $target ) {
    my $event = $self->XEvent;
    return $self unless defined($event);
    return $self unless ref($target) && eval { $target->can ('PassEvent') };
    $target->PassEvent ($event);
    return $self;
}

sub _find_tag_callback ( $self, $tag, $binding, $script ) {
    my $key    = "$tag\0$binding";
    my $stored = $self->{_tag_bindings}{$key};
    if ( $stored && defined( $stored->[0] ) && defined($script) && $stored->[0] eq $script ) {
        return $stored->[1];
    }
    for my $entry ( values %{ $self->{_tag_bindings} // {} } ) {
        if ( $entry && defined( $entry->[0] ) && defined($script) && $entry->[0] eq $script ) {
            return $entry->[1];
        }
    }
    for my $child ( values %{ $self->{_children} // {} } ) {
        my $found = $child->_find_tag_callback ( $tag, $binding, $script );
        return $found if defined($found);
    }
    return;
}

sub _bind_dump_callback ( $self, $tag, $binding, $script ) {
    if ( defined($tag) && defined($script) && defined( $self->{_path} ) && $tag eq $self->{_path} )
    {
        my $stored = $self->{_bind_callbacks}{$binding};
        if ( $stored && defined( $stored->[0] ) && $stored->[0] eq $script ) {
            return $stored->[1];
        }
        for my $entry ( values %{ $self->{_bind_callbacks} // {} } ) {
            if ( $entry && defined( $entry->[0] ) && $entry->[0] eq $script ) {
                return $entry->[1];
            }
        }
    }
    my $found = $self->_find_tag_callback ( $tag, $binding, $script );
    return $found if defined($found);
    my $main = $self->MainWindow;
    if ( $main && $main != $self ) {
        my $in_main = $main->_find_tag_callback ( $tag, $binding, $script );
        return $in_main if defined($in_main);
    }
    return;
}

sub _bind_dump_arg_text ($arg) {
    return $arg unless ref($arg);
    if ( blessed ($arg) && $arg->isa ('Tk86::Ev') ) {
        return $arg->as_string;
    }
    return "$arg";
}

sub bindDump ($self) {
    $self->_require_alive;
    my @bindtags = $self->bindtags;
    my $digits   = length( scalar @bindtags );
    my $format1  = "%${digits}d.";
    my $format2  = ' ' x ( $digits + 2 );
    my ( $spc1, $spc2 ) = ( $digits + 33, $digits + 35 );
    my $number = 0;
    my @out;
    push @out, sprintf( "\n## Binding information for '%s', %s ##", $self->PathName, ref($self) );

    for my $tag (@bindtags) {
        $number++;
        my @bindings = Tk86::splitList ( Tk86::invoke ( 'bind', $tag ) );
        if ( !@bindings ) {
            push @out, sprintf( "\n$format1 Binding tag '$tag' has no bindings.\n", $number );
            next;
        }
        push @out, sprintf( "\n$format1 Binding tag '$tag' has these bindings:\n", $number );
        for my $binding (@bindings) {
            my $script = eval { Tk86::invoke ( 'bind', $tag, $binding ) };
            $script = '' unless defined($script);
            my $callback = $self->_bind_dump_callback ( $tag, $binding, $script );
            push @out, sprintf( "$format2%27s : %-40s\n", $binding, $script );
            my @parts;
            if ( ref($callback) eq 'ARRAY' ) {
                @parts = @{$callback};
            }
            elsif ( ref($callback) eq 'CODE' ) {
                @parts = ($callback);
            }
            elsif ( blessed ($callback) && $callback->isa ('Tk86::Callback') ) {
                @parts = ($callback);
            }
            next unless @parts;
            my $first = shift @parts;
            if ( ref($first) ) {
                push @out, sprintf( "%s %s\n", ' ' x $spc1, _bind_dump_arg_text ($first) );
            }
            else {
                push @out, sprintf( "%s '%s'\n", ' ' x $spc1, $first );
            }
            for my $arg (@parts) {
                if ( ref($arg) ) {
                    push @out, sprintf( "%s %-40s", ' ' x $spc2, _bind_dump_arg_text ($arg) );
                }
                else {
                    push @out, sprintf( "%s '%s'", ' ' x $spc2, $arg );
                }
                if ( blessed ($arg) && $arg->isa ('Tk86::Ev') ) {
                    if ( $arg->kind eq 'format' ) {
                        push @out, sprintf( ": '%s'", $arg->format );
                    }
                    else {
                        push @out, sprintf( ": '%s'", join( "' '", @{ $arg->parts } ) );
                    }
                }
                push @out, "\n";
            }
        }
    }
    push @out, "\n";
    return @out;
}

my @IMAGE_TYPES  = qw(xpm gif ppm xbm);
my %IMAGE_METHOD = (
    xpm => 'Pixmap',
    gif => 'Photo',
    ppm => 'Photo',
    xbm => 'Bitmap',
);

sub ImageMethod {
    shift @_ if @_ % 2;
    while (@_) {
        my ( $extension, $method ) = splice( @_, 0, 2 );
        next unless defined($extension) && defined($method);
        push @IMAGE_TYPES, $extension unless exists $IMAGE_METHOD{$extension};
        $IMAGE_METHOD{$extension} = $method;
    }
    return;
}

sub Getimage ( $self, $name ) {
    Carp::croak ("Usage \$widget->Getimage('name')") unless defined($name);
    my $main  = $self->MainWindow;
    my $cache = ( $main->{_getimage_cache} ||= {} );
    return $cache->{$name} if $cache->{$name};

    require Tk86::Resources;
    for my $extension (@IMAGE_TYPES) {
        my $method = $IMAGE_METHOD{$extension};
        next unless defined($method) && length($method);
        my $file = eval { Tk86::Resources::image_path ("$name.$extension") };
        next unless defined($file) && -f $file;
        my $image = $self->$method ( -file => $file );
        $cache->{$name} = $image;
        return $image;
    }
    Carp::croak ("cannot find image resource $name");
}

sub imageNames ($self) {
    return Tk86::splitList ( Tk86::invoke ( 'image', 'names' ) );
}

sub imageTypes ($self) {
    require Tk86::Image;
    return Tk86::Image->types;
}

sub Exists ($self) {
    return 0 if $self->{_destroyed};
    return Tk86::invoke ( 'winfo', 'exists', $self->{_path} );
}

sub exists ($self) { return $self->Exists }

sub image ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'image', map { _tcl_value ($_) } @args );
}

sub fontSubfonts ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'font', 'subfonts', map { _tcl_value ($_) } @args );
}

sub x ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'x', $self->{_path} );
}

sub y ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'y', $self->{_path} );
}

sub rootx ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'rootx', $self->{_path} );
}

sub rooty ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'rooty', $self->{_path} );
}

sub screenwidth ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'screenwidth', $self->{_path} );
}

sub screenheight ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'screenheight', $self->{_path} );
}

sub screen ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'screen', $self->{_path} );
}

sub Width ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'width', $self->{_path} );
}

sub Height ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'height', $self->{_path} );
}

sub ReqWidth ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'reqwidth', $self->{_path} );
}

sub ReqHeight ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'winfo', 'reqheight', $self->{_path} );
}

sub focus ($self) {
    $self->_require_alive;
    Tk86::invoke ( 'focus', $self->{_path} );
    return;
}

sub lift ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'raise', $self->{_path} );
}

sub lower ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'lower', $self->{_path} );
}

sub _mark_destroyed ($self) {
    return if $self->{_destroyed};
    $self->{_destroyed} = 1;
    $_->_mark_destroyed for values %{ $self->{_children} // {} };
    return;
}

sub InitObject ( $self, $args = undef ) {
    return $self;
}

sub Populate ( $self, $args = undef ) {
    return $self;
}

sub OnDestroy ( $self, $callback ) {
    push @{ $self->{_on_destroy} }, $callback;
    return $self;
}

sub _OnDestroy ( $self, @callbacks ) {
    $self->OnDestroy ($_) for @callbacks;
    return $self;
}

sub _Destroyed ($self) {
    return $self->_run_on_destroy;
}

sub _run_on_destroy ($self) {
    my $callbacks = delete $self->{_on_destroy} // [];
    for my $callback ( @{$callbacks} ) {
        eval {
            if ( ref($callback) eq 'CODE' ) {
                $callback-> ();
            }
            elsif ( ref($callback) eq 'ARRAY' ) {
                my ( $target, $method, @args ) = @{$callback};
                $target->$method (@args);
            }
            elsif ( ref($callback) && $callback->can ('Call') ) {
                $callback->Call;
            }
            elsif ( !ref($callback) && length($callback) ) {
                $self->$callback;
            }
        };
    }
    return;
}

sub _run_on_destroy_tree ($self) {
    for my $child ( values %{ $self->{_children} // {} } ) {
        $child->_run_on_destroy_tree;
    }
    $self->_run_on_destroy;
    return;
}

sub destroy ($self) {
    return if $self->{_destroyed} || $self->{_destroying};
    $self->{_destroying} = 1;
    my $ok = eval { Tk86::invoke ( 'destroy', $self->{_path} ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->{_destroying} = 0;
        croak ($error);
    }
    $self->_run_on_destroy_tree;
    $self->_clear_callbacks;
    $self->_clear_variables;
    $self->{_destroying} = 0;
    delete $self->{_parent}{_children}{ $self->{_path} } if $self->{_parent};
    if ( my $master = delete $self->{_form_master} ) {
        delete $master->{_form_slaves}{ $self->{_path} }
            if $master->{_form_slaves};
    }
    if ( my $slaves = $self->{_form_slaves} ) {
        for my $slave ( values %{$slaves} ) {
            delete $slave->{_form_master} if $slave && ref($slave);
        }
        delete $self->{_form_slaves};
    }
    $self->_mark_destroyed;
    return;
}

sub Delegates ( $self, @args ) {
    $self->{_delegates} //= {};
    while (@args) {
        my $key   = shift @args;
        my $value = shift @args;
        $self->{_delegates}{$key} = $value if defined $key;
    }
    return $self->{_delegates};
}

sub _delegate_for ( $self, $method ) {
    my $delegates = $self->{_delegates}   // {};
    my $widget    = $delegates->{$method} // $delegates->{DEFAULT};
    return unless defined $widget;
    $widget = $self->Subwidget ($widget) if !ref($widget);
    return $widget;
}

sub DelegateFor ( $self, $method ) {
    my $widget = $self;
    my %seen;
    while ( ref($widget) && exists $widget->{_delegates} ) {
        my $next = $widget->_delegate_for ($method);
        last unless defined($next) && ref($next);
        my $key = "$next";
        last if $seen{$key}++;
        last if $next == $widget;
        $widget = $next;
    }
    return $widget;
}

sub Construct ( $base, $name ) {
    my $class = ( caller(0) )[0];
    no strict 'refs';
    *{ $base . '::Is' . $name }  = \&False;
    *{ $class . '::Is' . $name } = \&True;
    *{ $base . '::' . $name }    = sub {
        my $self = shift;
        return $class->new ( $self->DelegateFor ('Construct'), @_ );
    };
    return $class;
}

sub _AutoloadTkWidget ( $self, $method ) {
    my $file = "Tk86/$method.pm";
    require $file;
    return "Tk86::Widget::$method";
}

sub _busy ( $self, $flag = 0 ) {
    $self->bell if $flag;
    return;
}

sub TraverseToMenu ( $self, $char ) {
    return unless defined($char) && $char ne '';
    return $self->toplevel->FindMenu ($char);
}

sub FirstMenu ($self) {
    return $self->toplevel->FindMenu ('');
}

sub _custom_autoload_package ($self) {
    my $class = ref($self) || $self;
    my @queue = ($class);
    my %seen;
    no strict 'refs';
    while (@queue) {
        my $package = shift @queue;
        next            if $seen{$package}++;
        next            if $package eq 'Tk86::Widget';
        return $package if defined &{"${package}::AUTOLOAD"};
        push @queue, @{"${package}::ISA"} if @{"${package}::ISA"};
    }
    return;
}

sub _explicit_widget_method ( $self, $name, @args ) {
    if ( my $package = _custom_autoload_package ($self) ) {
        no strict 'refs';
        no warnings 'once';
        local ${"${package}::AUTOLOAD"} = "${package}::$name";
        return $self->AUTOLOAD (@args);
    }
    return $self->_autoload_widget ( $name, @args );
}

sub ScrlText ( $self, @args ) {
    return $self->_explicit_widget_method ( 'ScrlText', @args );
}

sub ScrlROText ( $self, @args ) {
    return $self->_explicit_widget_method ( 'ScrlROText', @args );
}

sub ScrlTiler ( $self, @args ) {
    return $self->_explicit_widget_method ( 'ScrlTiler', @args );
}

sub SrclTixGrid ( $self, @args ) {
    return $self->_explicit_widget_method ( 'SrclTixGrid', @args );
}

for my $name (
    qw(Button Canvas Checkbutton Compound Entry Frame InputO Label Labelframe Listbox Menu
    Menubutton Message Optionmenu Panedwindow Photo Pixmap Bitmap
    Radiobutton Scale Scrollbar Spinbox Text Toplevel)
    )
{
    no strict 'refs';
    *{$name} = sub {
        my ( $self, @args ) = @_;
        return $self->_explicit_widget_method ( $name, @args );
    };
}

sub property {
    my ( $self, @args ) = @_;
    my $sub        = shift @args;
    my %operations = (
        g => 'get',
        e => 'exists',
        d => 'delete',
        l => 'list',
        s => 'set',
    );
    my $cmd = $operations{ lc( substr( defined($sub) ? $sub : '', 0, 1 ) ) }
        // croak ("bad option \"$sub\": must be get, exists, list, delete or set");
    my ( $target, @call );
    if ( $cmd eq 'list' ) {
        $target = @args ? shift @args : $self->PathName;
    }
    elsif ( $cmd eq 'get' || $cmd eq 'exists' || $cmd eq 'delete' ) {
        my $prop = shift @args;
        $target = @args ? shift @args : $self->PathName;
        @call   = ($prop);
    }
    elsif ( $cmd eq 'set' ) {
        my $prop = shift @args;
        my $type = shift @args;
        my $fmt  = shift @args;
        my $val  = shift @args;
        $target = @args ? shift @args : $self->PathName;
        @call   = ( $prop, $type, $fmt, $val );
    }
    $target = $target->PathName if blessed ($target) && $target->can ('PathName');
    my $result = Tk86::x11_property ( $target, $cmd, @call );
    if ( ( $cmd eq 'list' || $cmd eq 'get' ) && ref($result) eq 'ARRAY' ) {
        return wantarray ? @{$result} : $result;
    }
    return $result;
}

sub propertyRoot {
    my $self = shift;
    return $self->property ( @_, 'root' );
}

sub _form_pixels ( $master, $value ) {
    return 0 unless defined $value;
    return int($value) if !ref($value) && $value =~ /\A-?\d+(?:\.\d+)?\z/;
    my $pixels = eval { $master->pixels ($value) };
    return defined($pixels) ? $pixels : 0;
}

sub _form_parse_attachment ( $master, $slave, $value, $side, $master_dim, $seen ) {
    return undef unless defined $value;
    my $offset = 0;
    if ( ref($value) eq 'ARRAY' ) {
        my ( $anchor, $extra ) = @{$value};
        $offset = _form_pixels ( $master, $extra ) if defined $extra;
        $value  = $anchor;
    }
    if ( !ref($value) && $value =~ /\A%\s*(-?\d+(?:\.\d+)?)(?:([+-])(\d+(?:\.\d+)?))?\z/ ) {
        my ( $percent, $sign, $extra ) = ( $1, $2, $3 );
        my $position = $master_dim * $percent / 100;
        $position += ( $sign eq '-' ? -1 : 1 ) * $extra if defined $extra;
        return $position + $offset;
    }
    my $anchor;
    if ( ref($value) && eval { $value->isa ('Tk86::Widget') } ) {
        $anchor = $value;
    }
    elsif ( !ref($value) ) {
        $anchor = $master->_find_widget ($value) // $master->MainWindow->_find_widget ($value)
            // $master->Widget ($value);
    }
    return undef unless ref($anchor) && eval { $anchor->isa ('Tk86::Widget') };
    if ( $anchor->{_form_master} && $anchor->{_form_master} == $master ) {
        $master->_form_compute_slave ( $anchor, $seen );
    }
    my ( $x, $y, $width, $height );
    if ( my $geometry = $anchor->{_form_geom} ) {
        ( $x, $y, $width, $height ) = @{$geometry};
    }
    else {
        $x      = eval { $anchor->winfo ('x') }      // 0;
        $y      = eval { $anchor->winfo ('y') }      // 0;
        $width  = eval { $anchor->winfo ('width') }  // 0;
        $height = eval { $anchor->winfo ('height') } // 0;
        $width  = eval { $anchor->ReqWidth }         // 1 if $width <= 0;
        $height = eval { $anchor->ReqHeight }        // 1 if $height <= 0;
    }
    return $x + $width + $offset  if $side eq 'left';
    return $x + $offset           if $side eq 'right';
    return $y + $height + $offset if $side eq 'top';
    return $y + $offset;
}

sub _form_compute_slave ( $master, $slave, $seen ) {
    return unless ref($slave) && eval { $slave->isa ('Tk86::Widget') };
    my $key = $slave->PathName;
    return if $seen->{$key}++;
    my $options       = $slave->{_form_options} // {};
    my $master_width  = eval { $master->Width }  // 0;
    my $master_height = eval { $master->Height } // 0;
    $master_width  = eval { $master->ReqWidth }  // 1 if $master_width <= 1;
    $master_height = eval { $master->ReqHeight } // 1 if $master_height <= 1;
    my $left =
        _form_parse_attachment ( $master, $slave, $options->{-left}, 'left', $master_width, $seen );
    my $right =
        _form_parse_attachment ( $master, $slave, $options->{-right}, 'right', $master_width,
        $seen );
    my $top =
        _form_parse_attachment ( $master, $slave, $options->{-top}, 'top', $master_height, $seen );
    my $bottom =
        _form_parse_attachment ( $master, $slave, $options->{-bottom}, 'bottom', $master_height,
        $seen );
    my $required_width  = eval { $slave->ReqWidth }  // 1;
    my $required_height = eval { $slave->ReqHeight } // 1;
    $required_width  = 1 if $required_width <= 0;
    $required_height = 1 if $required_height <= 0;
    my ( $x, $width );

    if ( defined($left) && defined($right) ) {
        $x     = $left;
        $width = $right - $left;
    }
    elsif ( defined($left) ) {
        $x     = $left;
        $width = $required_width;
    }
    elsif ( defined($right) ) {
        $width = $required_width;
        $x     = $right - $width;
    }
    else {
        $x     = 0;
        $width = $required_width;
    }
    my ( $y, $height );
    if ( defined($top) && defined($bottom) ) {
        $y      = $top;
        $height = $bottom - $top;
    }
    elsif ( defined($top) ) {
        $y      = $top;
        $height = $required_height;
    }
    elsif ( defined($bottom) ) {
        $height = $required_height;
        $y      = $bottom - $height;
    }
    else {
        $y      = 0;
        $height = $required_height;
    }
    my $padx = _form_pixels ( $master, $options->{-padx} );
    my $pady = _form_pixels ( $master, $options->{-pady} );
    if ($padx) {
        $x     += $padx;
        $width -= 2 * $padx;
    }
    if ($pady) {
        $y      += $pady;
        $height -= 2 * $pady;
    }
    $x                   = int($x);
    $y                   = int($y);
    $width               = int($width);
    $height              = int($height);
    $width               = 1 if $width < 1;
    $height              = 1 if $height < 1;
    $slave->{_form_geom} = [ $x, $y, $width, $height ];
    return $slave->{_form_geom};
}

sub _form_layout_all ($master) {
    my $slaves = $master->{_form_slaves} or return;
    my %seen;
    for my $slave ( values %{$slaves} ) {
        next unless ref($slave) && $slave->Exists;
        my $geometry = $master->_form_compute_slave ( $slave, \%seen ) or next;
        my ( $x, $y, $width, $height ) = @{$geometry};
        eval {
            Tk86::invoke (
                'place',   $slave->{_path}, '-x',     $x,
                '-y',      $y,              '-width', $width,
                '-height', $height
            );
        };
    }
    return;
}

sub _form_configure ( $slave, @args ) {
    my %options = @args;
    my $master  = delete $options{-in};
    if ( defined($master) && !ref($master) ) {
        $master = $slave->MainWindow->_find_widget ($master) // $slave->Parent;
    }
    $master //= $slave->{_form_master} // $slave->Parent;
    croak ('form requires a master widget')
        unless ref($master) && eval { $master->isa ('Tk86::Widget') };
    if ( $slave->{_form_master} && $slave->{_form_master} != $master ) {
        delete $slave->{_form_master}{_form_slaves}{ $slave->{_path} };
    }
    $slave->{_form_master} = $master;
    $master->{_form_slaves} //= {};
    $master->{_form_slaves}{ $slave->{_path} } = $slave;
    $slave->{_form_options} //= {};
    my %abbreviation = (
        '-t'  => '-top',
        '-b'  => '-bottom',
        '-l'  => '-left',
        '-r'  => '-right',
        '-tp' => '-padtop',
        '-bp' => '-padbottom',
        '-lp' => '-padleft',
        '-rp' => '-padright',
        '-ts' => '-topspring',
        '-bs' => '-bottomspring',
        '-ls' => '-leftspring',
        '-rs' => '-rightspring',
    );
    my %normalized;
    for my $option ( keys %options ) {
        my $name = $abbreviation{$option} // $option;
        $normalized{$name} = $options{$option};
    }
    %{ $slave->{_form_options} } =
        ( %{ $slave->{_form_options} }, %normalized );
    unless ( $master->{_form_configure_bound} ) {
        $master->{_form_configure_bound} = 1;
        $master->bind (
            '<Configure>',
            sub {
                $master->_form_layout_all;
                return;
            }
        );
    }
    $master->_form_layout_all;
    return $slave;
}

sub _form_command ( $self, $subcommand, @args ) {
    if ( $subcommand eq 'configure' ) {
        return $self->form (@args);
    }
    if ( $subcommand eq 'info' ) {
        my $option = shift @args;
        my $master = $self->{_form_master};
        return unless $master;
        my %info = ( '-in' => $master, %{ $self->{_form_options} // {} } );
        return $info{$option} if defined $option;
        return wantarray ? %info : \%info;
    }
    if ( $subcommand eq 'forget' ) {
        my $master = delete $self->{_form_master};
        if ($master) {
            delete $master->{_form_slaves}{ $self->{_path} };
        }
        delete $self->{_form_options};
        delete $self->{_form_geom};
        eval { Tk86::invoke ( 'place', 'forget', $self->{_path} ) };
        return $self;
    }
    if ( $subcommand eq 'slaves' ) {
        my @slaves = values %{ $self->{_form_slaves} // {} };
        return wantarray ? @slaves : \@slaves;
    }
    if ( $subcommand eq 'grid' ) {
        if ( @args >= 2 ) {
            $self->{_form_grid} = [ $args[0], $args[1] ];
        }
        my $grid = $self->{_form_grid} // [ 100, 100 ];
        return wantarray ? @{$grid} : $grid;
    }
    if ( $subcommand eq 'check' ) {
        return 0;
    }
    croak ("unknown form subcommand '$subcommand'");
}

sub form {
    my ( $self, @args ) = @_;
    $self->_require_alive;
    if (   @args
        && defined( $args[0] )
        && !ref( $args[0] )
        && $args[0] =~ /\A(?:configure|check|forget|grid|info|slaves)\z/ )
    {
        my $subcommand = shift @args;
        return $self->_form_command ( $subcommand, @args );
    }
    return $self->_form_configure (@args);
}

sub formConfigure ( $self, @args ) { return $self->form ( 'configure', @args ) }
sub formCheck     ( $self, @args ) { return $self->form ( 'check',     @args ) }
sub formForget    ( $self, @args ) { return $self->form ( 'forget',    @args ) }
sub formGrid      ( $self, @args ) { return $self->form ( 'grid',      @args ) }
sub formInfo      ( $self, @args ) { return $self->form ( 'info',      @args ) }
sub formSlaves    ( $self, @args ) { return $self->form ( 'slaves',    @args ) }

sub Tk_cmd ($class) {
    my $package = ref($class) || $class;
    return sub {
        my ( $parent, $path, @args ) = @_;
        croak ('Tk_cmd requires a parent widget')
            unless blessed ($parent) && $parent->isa ('Tk86::Widget');
        my $leaf;
        if ( defined($path) && length($path) ) {
            my $parent_path = $parent->PathName;
            my $prefix      = $parent_path eq '.' ? '.' : "$parent_path.";
            if ( $path =~ /\A\Q$prefix\E(.+)\z/ ) {
                $leaf = $1;
            }
            else {
                $leaf = $path;
                $leaf =~ s/\A\.//;
            }
        }
        my @named  = defined($leaf) && length($leaf) ? ( Name => $leaf ) : ();
        my $widget = $package->new ( $parent, @named, @args );
        return $widget->PathName;
    };
}

sub WidgetMethod ( $self, $name, @args ) {
    return $self->_dispatch ( $name, @args );
}

*Tk86::Widget::FocusOK           = \&Tk86::FocusOK;
*Tk86::Widget::getNextFocus      = \&Tk86::getNextFocus;
*Tk86::Widget::getPrevFocus      = \&Tk86::getPrevFocus;
*Tk86::Widget::EnterFocus        = \&Tk86::EnterFocus;
*Tk86::Widget::BackTrace         = \&Tk86::BackTrace;
*Tk86::Widget::SplitString       = \&Tk86::SplitString;
*Tk86::Widget::TranslateFileName = \&Tk86::TranslateFileName;
*Tk86::Widget::findINC           = \&Tk86::findINC;
*Tk86::Widget::getEncoding       = \&Tk86::getEncoding;
*Tk86::Widget::updateWidgets     = \&Tk86::updateWidgets;
*Tk86::Widget::interps           = \&Tk86::interps;
*Tk86::Widget::ImageNames        = \&Tk86::ImageNames;
*Tk86::Widget::ImageTypes        = \&Tk86::ImageTypes;
*Tk86::Widget::Receive           = \&Tk86::Receive;

sub Error ( $self, @args ) {
    require Tk86::ErrorDialog;
    return Tk86::Error ( $self, @args );
}

*Tk86::Widget::backtrace      = \&Tk86::backtrace;
*Tk86::Widget::die_with_trace = \&Tk86::die_with_trace;

sub DESTROY ($self) { return }

1;
