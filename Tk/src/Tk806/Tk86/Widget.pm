package Tk::Tk86::Widget;
use v5.44;
use utf8;
use Carp;
use Tk::Tk86 ();

my %WIDGETS = map { $_ => 1 } qw(
    Button Canvas Checkbutton Entry Frame Label Labelframe Listbox Message
    Panedwindow Radiobutton Scale Scrollbar Spinbox Text
);
our $AUTOLOAD;

sub _tcl_value ($value) {
    return $value->Name
        if blessed ($value) && $value->isa ('Tk::Tk86::Variable');
    return $value->Name
        if blessed ($value) && $value->isa ('Tk::Tk86::Image');
    return $value->Name
        if blessed ($value) && $value->isa ('Tk::Tk86::Font');
    return $value->PathName
        if blessed ($value) && $value->isa ('Tk::Tk86::Widget');
    return $value
        if blessed ($value) && $value->isa ('Tk::Tk86::Binary');
    return Tk::Tk86::callback ($value) if ref($value) eq 'CODE';
    return Tk::Tk86::list ( map { _tcl_value ($_) } @{$value} )
        if ref($value) eq 'ARRAY';
    croak ("unsupported Tk86 option value reference") if ref($value);
    return defined($value) ? $value : '';
}

sub _options (%args) {
    my @options;
    for my $name ( sort keys %args ) {
        push @options, $name, _tcl_value ( $args{$name} );
    }
    return @options;
}

sub _delete_callback ( $self, $command ) {
    Tk::Tk86::callbackDelete ($command) if defined($command);
    return;
}

sub _clear_callbacks ($self) {
    $_->_clear_callbacks for values %{ $self->{_children} // {} };
    $self->_delete_callback ($_) for values %{ $self->{_option_callbacks} // {} };
    $self->_delete_callback ($_) for values %{ $self->{_bind_callbacks}   // {} };
    $self->{_option_callbacks} = {};
    $self->{_bind_callbacks}   = {};
    return;
}

sub _clear_variables ($self) {
    $_->_clear_variables for values %{ $self->{_children}  // {} };
    $_->Release          for values %{ $self->{_variables} // {} };
    $self->{_variables} = {};
    return;
}

sub _prepare_options ( $self, $newCallbacks, $newVariables, %args ) {
    my @options;
    my $ok = eval {
        for my $name ( sort keys %args ) {
            my $value = $args{$name};
            if ( ref($value) eq 'CODE' ) {
                my $command = Tk::Tk86::callback ($value);
                $newCallbacks->{$name} = $command;
                push @options, $name, $command;
            }
            elsif ( $name =~ /variable\z/i && ref($value) =~ /^(?:SCALAR|REF|ARRAY|HASH)$/ ) {
                my $variable = Tk::Tk86::variable ($value);
                $newVariables->{$name} = $variable;
                push @options, $name, $variable->Name;
            }
            else {
                push @options, $name, _tcl_value ($value);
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
    croak ("parent must be a Tk::Tk86::Widget")
        unless blessed ($parent) && $parent->isa ('Tk::Tk86::Widget');

    my ($command) = $class =~ /([^:]+)$/;
    $command = lcfirst($command);
    return $class->_create ( $parent, $command, $command, %args );
}

sub _create ( $class, $parent, $command, $pathName, %args ) {
    my $count  = $parent->{_child_counts}{$command}++;
    my $suffix = $count ? $count : '';
    my $base   = $parent->{_path};
    my $path   = $base eq '.' ? ".$pathName$suffix" : "$base.$pathName$suffix";
    my $self   = bless {
        _parent           => $parent,
        _path             => $path,
        _command          => $command,
        _destroyed        => 0,
        _option_callbacks => {},
        _bind_callbacks   => {},
        _variables        => {},
    }, $class;

    my %newCallbacks;
    my %newVariables;
    my @options = $self->_prepare_options ( \%newCallbacks, \%newVariables, %args );
    my $ok      = eval { Tk::Tk86::invoke ( $command, $path, @options ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for values %newCallbacks;
        $_->Release for values %newVariables;
        croak ($error);
    }
    $self->{_option_callbacks}  = \%newCallbacks;
    $self->{_variables}         = \%newVariables;
    $parent->{_children}{$path} = $self;
    return $self;
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;

    if ( $method eq 'Photo' ) {
        require Tk::Tk86::Photo;
        return Tk::Tk86::Photo->new ( $self, @args );
    }
    if ( $method eq 'Bitmap' ) {
        require Tk::Tk86::Bitmap;
        return Tk::Tk86::Bitmap->new ( $self, @args );
    }
    if ( $method eq 'Toplevel' ) {
        require Tk::Tk86::Toplevel;
        return Tk::Tk86::Toplevel->new ( $self, @args );
    }
    if ( $method eq 'Menu' ) {
        require Tk::Tk86::Menu;
        return Tk::Tk86::Menu->new ( $self, @args );
    }
    if ( $method eq 'Menubutton' ) {
        require Tk::Tk86::Menubutton;
        return Tk::Tk86::Menubutton->new ( $self, @args );
    }
    if ( $method eq 'Optionmenu' ) {
        require Tk::Tk86::Optionmenu;
        return Tk::Tk86::Optionmenu->new ( $self, @args );
    }
    if ( $method eq 'ROText' ) {
        require Tk::Tk86::ROText;
        return Tk::Tk86::ROText->new ( $self, @args );
    }
    if ( $method eq 'TextUndo' ) {
        require Tk::Tk86::TextUndo;
        return Tk::Tk86::TextUndo->new ( $self, @args );
    }
    if ( $method eq 'DialogBox' ) {
        require Tk::Tk86::DialogBox;
        return Tk::Tk86::DialogBox->new ( $self, @args );
    }
    if ( $method eq 'Dialog' ) {
        require Tk::Tk86::Dialog;
        return Tk::Tk86::Dialog->new ( $self, @args );
    }
    if ( $method eq 'ErrorDialog' ) {
        require Tk::Tk86::ErrorDialog;
        return Tk::Tk86::ErrorDialog->new ( $self, @args );
    }
    if ( $method eq 'ColorSelect' ) {
        require Tk::Tk86::ColorSelect;
        return Tk::Tk86::ColorSelect->new ( $self, @args );
    }
    if ( $method eq 'ColorDialog' ) {
        require Tk::Tk86::ColorDialog;
        return Tk::Tk86::ColorDialog->new ( $self, @args );
    }
    if ( $method eq 'FileSelect' ) {
        require Tk::Tk86::FileSelect;
        return Tk::Tk86::FileSelect->new ( $self, @args );
    }
    if ( $method eq 'Font' ) {
        require Tk::Tk86::Font;
        return Tk::Tk86::Font->new ( $self, @args );
    }
    if ( $WIDGETS{$method} ) {
        my $file = "Tk/Tk86/$method.pm";
        require $file;
        return "Tk::Tk86::$method"->new ( $self, @args );
    }
    if ( $method =~ /^Ttk([A-Z]\w*)$/ ) {
        my $widget = $1;
        require "Tk/Tk86/Ttk/$widget.pm";
        return "Tk::Tk86::Ttk::$widget"->new ( $self, @args );
    }

    return $self->_dispatch ( $method, @args );
}

sub _require_alive ($self) {
    croak ("cannot operate on a destroyed widget") if $self->{_destroyed};
    return;
}

sub _invoke_parts ( $self, $subcommand, @args ) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( $self->{_path}, $subcommand, map { _tcl_value ($_) } @args );
}

sub _dispatch ( $self, $method, @args ) {
    return $self->_invoke_parts ( $method, @args );
}

sub configure ( $self, %args ) {
    $self->_require_alive;
    my %newCallbacks;
    my %newVariables;
    my @options = $self->_prepare_options ( \%newCallbacks, \%newVariables, %args );
    my $ok      = eval { Tk::Tk86::invoke ( $self->{_path}, 'configure', @options ); 1 };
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
        if ( my $oldVariable = delete $self->{_variables}{$name} ) {
            $oldVariable->Release;
        }
        $self->{_variables}{$name} = $newVariables{$name}
            if exists $newVariables{$name};
    }
    return $self;
}

sub cget ( $self, $option ) {
    $self->_require_alive;
    my $value = Tk::Tk86::invoke ( $self->{_path}, 'cget', $option );
    if ( $option =~ /variable\z/i && defined($value) ) {
        require Tk::Tk86::Variable;
        if ( my $variable = Tk::Tk86::Variable->Lookup ($value) ) {
            return $variable->Ref;
        }
    }
    return $value;
}

sub pack ( $self, @args ) {
    $self->_require_alive;
    Tk::Tk86::invoke ( 'pack', $self->{_path}, map { _tcl_value ($_) } @args );
    return $self;
}

sub grid ( $self, @args ) {
    $self->_require_alive;
    Tk::Tk86::invoke ( 'grid', $self->{_path}, map { _tcl_value ($_) } @args );
    return $self;
}

sub place ( $self, @args ) {
    $self->_require_alive;
    Tk::Tk86::invoke ( 'place', $self->{_path}, map { _tcl_value ($_) } @args );
    return $self;
}

sub bind ( $self, $sequence, $callback ) {
    $self->_require_alive;
    my $oldCommand = $self->{_bind_callbacks}{$sequence};
    my $command    = '';
    if ( defined($callback) ) {
        $command =
            ref($callback) eq 'CODE'
            ? Tk::Tk86::callback ($callback)
            : $callback;
    }
    my $ok = eval { Tk::Tk86::invoke ( 'bind', $self->{_path}, $sequence, $command ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($command) if ref($callback) eq 'CODE';
        croak ($error);
    }
    $self->_delete_callback ($oldCommand);
    if ( ref($callback) eq 'CODE' ) {
        $self->{_bind_callbacks}{$sequence} = $command;
    }
    else {
        delete $self->{_bind_callbacks}{$sequence};
    }
    return $self;
}

sub eventGenerate ( $self, $event, %options ) {
    $self->_require_alive;
    my @eventOptions = _options (%options);
    Tk::Tk86::invoke ( 'event', 'generate', $self->{_path}, $event,
        @eventOptions ? ( '--', @eventOptions ) : () );
    return $self;
}

sub busyHold ( $self, @windows ) {
    $self->_require_alive;
    Tk::Tk86::invoke ( 'tk', 'busy', 'hold', $self->PathName, map { _tcl_value ($_) } @windows );
    return $self;
}

sub busyForget ( $self, @windows ) {
    $self->_require_alive;
    Tk::Tk86::invoke ( 'tk', 'busy', 'forget', $self->PathName, map { _tcl_value ($_) } @windows );
    return $self;
}

sub busyIsPresent ($self) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'tk', 'busy', 'status', $self->PathName );
}

sub fileevent ( $self, $file, $mode, $callback = undef ) {
    $self->_require_alive;
    return Tk::Tk86::fileevent ( $file, $mode, $callback );
}

sub fileeventCancel ( $self, $file, $mode = undef ) {
    $self->_require_alive;
    return Tk::Tk86::fileeventCancel ( $file, $mode );
}

sub fileeventInfo ( $self, $file ) {
    $self->_require_alive;
    return Tk::Tk86::fileeventInfo ($file);
}

sub doOneEvent ( $self, $flags = Tk::Tk86::ALL_EVENTS ) {
    $self->_require_alive;
    return Tk::Tk86::doOneEvent ($flags);
}

sub after ( $self, $milliseconds, $callback ) {
    $self->_require_alive;
    return Tk::Tk86::after ( $milliseconds, sub { return $callback-> (@_) } );
}

sub afterCancel ( $self, $id ) {
    $self->_require_alive;
    return Tk::Tk86::afterCancel ($id);
}

sub afterInfo ( $self, $id = undef ) {
    $self->_require_alive;
    return Tk::Tk86::afterInfo ($id);
}

sub clipEvents ($self) { return qw(Copy Cut Paste) }

sub clipboardClear ($self) {
    Tk::Tk86::invoke ( 'clipboard', 'clear' );
    return;
}

sub clipboardAppend ( $self, @data ) {
    shift @data if @data && $data[0] eq '--';
    Tk::Tk86::invoke ( 'clipboard', 'append', @data );
    return;
}

sub clipboardSet ( $self, @data ) {
    $self->clipboardClear;
    $self->clipboardAppend (@data);
    return;
}

sub SelectionGet ( $self, @args ) {
    return Tk::Tk86::invoke ( 'selection', 'get', @args );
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
    my $value = $self->clipboardGet;
    $self->insert ( 'insert', $value );
    $self->SeeInsert if $self->can ('SeeInsert');
    return;
}

sub Scrolled ( $self, $type, @args ) {
    require Tk::Tk86::Scrolled;
    return Tk::Tk86::Scrolled->new ( $self, $type, @args );
}

sub PathName   ($self) { return $self->{_path} }
sub TkPathName ($self) { return $self->{_path} }

sub imageNames ($self) {
    return Tk::Tk86::splitList ( Tk::Tk86::invoke ( 'image', 'names' ) );
}

sub imageTypes ($self) {
    return map { ucfirst($_) } Tk::Tk86::splitList ( Tk::Tk86::invoke ( 'image', 'types' ) );
}

sub Exists ($self) {
    return 0 if $self->{_destroyed};
    return Tk::Tk86::invoke ( 'winfo', 'exists', $self->{_path} );
}

sub Width ($self) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'winfo', 'width', $self->{_path} );
}

sub Height ($self) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'winfo', 'height', $self->{_path} );
}

sub focus ($self) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'focus', $self->{_path} );
}

sub lift ($self) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'lift', $self->{_path} );
}

sub lower ($self) {
    $self->_require_alive;
    return Tk::Tk86::invoke ( 'lower', $self->{_path} );
}

sub _mark_destroyed ($self) {
    return if $self->{_destroyed};
    $self->{_destroyed} = 1;
    $_->_mark_destroyed for values %{ $self->{_children} // {} };
    return;
}

sub destroy ($self) {
    return if $self->{_destroyed} || $self->{_destroying};
    $self->{_destroying} = 1;
    my $ok = eval { Tk::Tk86::invoke ( 'destroy', $self->{_path} ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->{_destroying} = 0;
        croak ($error);
    }
    $self->_clear_callbacks;
    $self->_clear_variables;
    $self->{_destroying} = 0;
    delete $self->{_parent}{_children}{ $self->{_path} } if $self->{_parent};
    $self->_mark_destroyed;
    return;
}

sub DESTROY ($self) { return }

1;
