package Tk86::Menu;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Widget';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $items = delete $args{-menuitems};
    my $self  = $class->_create ( $parent, 'menu', 'menu', %args );
    $self->AddItems ( @{$items} ) if defined($items);
    return $self;
}

sub _command_callback ( $self, $callback ) {
    return $callback if !ref($callback);
    if ( ref($callback) eq 'CODE' ) {
        return [ Tk86::callback ($callback), $callback ];
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        my $command = Tk86::callback ( sub { return $target->$method (@extra) } );
        return [ $command, $callback ];
    }
    if ( $callback->can ('Call') ) {
        my $target  = $callback;
        my $command = Tk86::callback ( sub { return $target->Call } );
        return [ $command, $callback ];
    }
    croak ('invalid Tk86 menu command callback');
}

sub _entry_options ( $self, $args ) {
    my ( @options, %callbacks, %variables );
    for my $name ( keys %{$args} ) {
        my $value = $args->{$name};
        if ( $name eq '-command' && defined($value) && ref($value) ) {
            $callbacks{$name} = $self->_command_callback ($value);
            push @options, $name, $callbacks{$name}[0];
        }
        elsif ( $name =~ /variable\z/
            && ref($value) =~ /\A(?:SCALAR|REF|ARRAY|HASH)\z/ )
        {
            my $variable = Tk86::variable ($value);
            $variables{$name} = $variable;
            push @options, $name, $variable->Name;
        }
        else {
            push @options, $name, Tk86::Widget::_tcl_value ($value);
        }
    }
    return ( \@options, \%callbacks, \%variables );
}

sub _delete_new_callbacks ( $self, $callbacks ) {
    $self->_delete_callback ( $_->[0] ) for values %{$callbacks};
    return;
}

sub _expand_menuitems ( $self, $type, $args ) {
    return unless $type eq 'cascade' && exists $args->{-menuitems};
    my $items   = delete $args->{-menuitems};
    my $tearoff = delete $args->{-tearoff};
    $tearoff = 0 unless defined($tearoff);
    my $submenu = $self->Menu ( -tearoff => $tearoff );
    $submenu->AddItems ( @{$items} ) if ref($items) eq 'ARRAY';
    $args->{-menu} = $submenu unless exists $args->{-menu};
    return;
}

sub add ( $self, $type, %args ) {
    $self->_require_alive;
    $self->_expand_menuitems ( $type, \%args );
    my ( $options, $callbacks, $variables ) = $self->_entry_options ( \%args );
    my $index;
    my $ok = eval { $index = Tk86::invoke ( $self->{_path}, 'add', $type, @{$options} ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_new_callbacks ($callbacks);
        $_->Release for values %{$variables};
        croak ($error);
    }
    $index                            = $self->index ('end') if !defined($index) || $index eq '';
    $self->{_entry_callbacks}{$index} = $callbacks           if %{$callbacks};
    $self->{_entry_variables}{$index} = $variables           if %{$variables};
    return $index;
}

sub insert ( $self, $index, $type, %args ) {
    $self->_require_alive;
    $self->_expand_menuitems ( $type, \%args );
    my ( $options, $callbacks, $variables ) = $self->_entry_options ( \%args );
    my $ok = eval {
        Tk86::invoke ( $self->{_path}, 'insert', $index, $type, @{$options} );
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_new_callbacks ($callbacks);
        $_->Release for values %{$variables};
        croak ($error);
    }
    my $numericIndex = $self->index ($index);
    if ( $numericIndex =~ /^\d+\z/ ) {
        for my $slot (qw(_entry_callbacks _entry_variables)) {
            my $current = $self->{$slot} // {};
            my %shifted;
            for my $key ( keys %{$current} ) {
                $shifted{ $key >= $numericIndex ? $key + 1 : $key } = $current->{$key};
            }
            $self->{$slot} = \%shifted;
        }
        $self->{_entry_callbacks}{$numericIndex} = $callbacks if %{$callbacks};
        $self->{_entry_variables}{$numericIndex} = $variables if %{$variables};
        return $numericIndex;
    }
    return;
}

sub entryconfigure ( $self, $index, @args ) {
    $self->_require_alive;
    $index = $self->index ($index);
    if ( !@args ) {
        my $raw   = Tk86::invoke ( $self->{_path}, 'entryconfigure', $index );
        my $count = Tk86::invoke ( 'llength', $raw );
        my @rows;
        for my $position ( 0 .. $count - 1 ) {
            my $spec = Tk86::invoke ( 'lindex', $raw, $position );
            my @row  = Tk86::splitList ($spec);
            if ( @row && $row[0] eq '-command' ) {
                $row[4] = $self->entrycget ( $index, '-command' );
            }
            elsif ( @row && $row[0] =~ /variable\z/ ) {
                $row[4] = $self->entrycget ( $index, $row[0] );
            }
            push @rows, \@row;
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return [
            $option,
            $option =~ s/\A-//r,
            ucfirst( $option =~ s/\A-//r ),
            undef, $self->entrycget ( $index, $option )
        ];
    }
    Carp::croak ('Menu entryconfigure requires option pairs') if @args % 2;
    my %args = @args;
    my ( $options, $callbacks, $variables ) = $self->_entry_options ( \%args );
    my $ok = eval { Tk86::invoke ( $self->{_path}, 'entryconfigure', $index, @{$options} ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_new_callbacks ($callbacks);
        $_->Release for values %{$variables};
        croak ($error);
    }
    my $current = $self->{_entry_callbacks}{$index} //= {};
    for my $name ( keys %args ) {
        if ( my $old = delete $current->{$name} ) {
            $self->_delete_callback ( $old->[0] );
        }
        $current->{$name} = $callbacks->{$name} if exists $callbacks->{$name};
    }
    delete $self->{_entry_callbacks}{$index} unless %{$current};
    my $current_vars = $self->{_entry_variables}{$index} //= {};
    for my $name ( keys %args ) {
        if ( my $old = delete $current_vars->{$name} ) {
            $old->Release;
        }
        $current_vars->{$name} = $variables->{$name} if exists $variables->{$name};
    }
    delete $self->{_entry_variables}{$index} unless %{$current_vars};
    return $self;
}

sub entrycget ( $self, $index, $option ) {
    $self->_require_alive;
    $index = $self->index ($index);
    if ( $option eq '-command' ) {
        my $callback = $self->{_entry_callbacks}{$index}{-command};
        return $callback->[1] if $callback;
    }
    if ( $option =~ /variable\z/ ) {
        my $variable = $self->{_entry_variables}{$index}{$option};
        return $variable->Ref if $variable;
    }
    return Tk86::invoke ( $self->{_path}, 'entrycget', $index, $option );
}

sub delete ( $self, $first, $last = undef ) {
    $self->_require_alive;
    my $firstIndex = $self->index ($first);
    my $lastIndex  = defined($last) ? $self->index ($last) : $firstIndex;
    Tk86::invoke ( $self->{_path}, 'delete', $first, defined($last) ? ($last) : () );
    if ( $firstIndex =~ /^\d+\z/ ) {
        $lastIndex = $firstIndex unless defined($lastIndex) && $lastIndex =~ /^\d+\z/;
        my $current = $self->{_entry_callbacks} // {};
        my @removed = grep { $_ >= $firstIndex && $_ <= $lastIndex } keys %{$current};
        for my $key (@removed) {
            my $callbacks = delete $current->{$key};
            $self->_delete_callback ( $_->[0] ) for values %{$callbacks};
        }
        my $removed = $lastIndex - $firstIndex + 1;
        my %shifted;
        for my $key ( keys %{$current} ) {
            $shifted{ $key > $lastIndex ? $key - $removed : $key } = $current->{$key};
        }
        $self->{_entry_callbacks} = \%shifted;
        my $vars = $self->{_entry_variables} // {};
        for my $key ( grep { $_ >= $firstIndex && $_ <= $lastIndex } keys %{$vars} ) {
            my $variables = delete $vars->{$key};
            $_->Release for values %{$variables};
        }
        my %shifted_vars;
        for my $key ( keys %{$vars} ) {
            $shifted_vars{ $key > $lastIndex ? $key - $removed : $key } = $vars->{$key};
        }
        $self->{_entry_variables} = \%shifted_vars;
    }
    return;
}

sub invoke ( $self, $index ) {
    $self->_require_alive;
    $index = $self->index ($index);
    return Tk86::invoke ( $self->{_path}, 'invoke', $index );
}

sub post ( $self, $x, $y ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'post', $x, $y );
}

sub unpost ($self) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'unpost' );
}

sub Post ( $self, @args ) {
    $self->_require_alive;
    my $main = $self->MainWindow;
    if ( my $old = $main->{_posted_menu} ) {
        eval { $old->Unpost } if $old != $self && $old->Exists;
    }
    my $focus = eval { $self->focusCurrent };
    my $save  = eval { $self->grabSave };
    $self->PostOverPoint (@args);
    if ( $self->windowingsystem eq 'x11' ) {
        $self->{_post_focus_save} = $focus if $focus;
        $self->{_post_grab_save}  = $save  if $save;
        eval { $self->grabGlobal };
        eval { $self->focus };
        $main->{_posted_menu} = $self;
    }
    return $self;
}

sub Unpost ($self) {
    $self->_require_alive;
    my $main = $self->MainWindow;
    my $posted =
           $self->{_post_grab_save}
        || $self->{_post_focus_save}
        || ( $main->{_posted_menu} && $main->{_posted_menu} == $self );
    return $self->unpost unless $posted;
    eval { $self->grabRelease };
    my $focus = delete $self->{_post_focus_save};
    if ( $focus && ref($focus) && $focus->can ('Exists') && $focus->Exists ) {
        eval { $focus->focus };
    }
    my $save = delete $self->{_post_grab_save};
    $save-> () if ref($save) eq 'CODE';
    delete $main->{_posted_menu}
        if $main->{_posted_menu} && $main->{_posted_menu} == $self;
    return $self->unpost;
}

sub xposition ( $self, $index ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'xposition', $self->index ($index) );
}

sub yposition ( $self, $index ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'yposition', $self->index ($index) );
}

sub GenerateMenuSelect ($self) {
    $self->_require_alive;
    $self->eventGenerate ('<<MenuSelect>>');
    return $self;
}

sub SetFocus ($self) {
    $self->_require_alive;
    $self->focus;
    return $self;
}

sub PostOverPoint ( $self, $x, $y, $entry = undef ) {
    $self->_require_alive;
    Carp::croak ('PostOverPoint requires x and y')
        unless defined($x) && defined($y);
    if ( defined($entry) ) {
        my $last = $self->index ('last');
        if ( $entry == $last ) {
            $y -= ( $self->yposition ($entry) + $self->height ) / 2;
        }
        else {
            $y -= ( $self->yposition ($entry) + $self->yposition ( $entry + 1 ) ) / 2;
        }
        $x -= $self->ReqWidth / 2;
    }
    $x = int($x);
    $y = int($y);
    $self->post ( $x, $y );
    if ( defined($entry) ) {
        my $state = eval { $self->entrycget ( $entry, '-state' ) } // '';
        if ( $state ne 'disabled' ) {
            $self->activate ($entry);
            $self->GenerateMenuSelect;
        }
    }
    return $self;
}

sub activate ( $self, $index ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'activate', $self->index ($index) );
}

sub type ( $self, $index ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'type', $self->index ($index) );
}

sub BalloonInfo ( $self, $balloon, $x = undef, $y = undef, @options ) {
    my $index = eval { $self->index ('active') };
    if ( !defined($index) || $index eq 'none' ) {
        return '' unless defined($y);
        my $relative_y = $y - $self->rooty;
        $index = eval { $self->index ( '@' . $relative_y ) };
    }
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        next if $@;
        if ( $option =~ /\A-(?:statusmsg|balloonmsg)\z/ && ref($info) eq 'ARRAY' ) {
            $balloon->Subclient ($index);
            return '' if !defined($index) || $index eq 'none';
            return defined( $info->[$index] ) ? $info->[$index] : '';
        }
        return $info if defined($info);
    }
    return;
}

sub AmpArgs ( $self, $add, $type, %args ) {
    my @options;
    while ( my ( $option, $value ) = each %args ) {
        if ( $option eq '-label' ) {
            my ( $text, $underline ) = $self->UnderlineAmpersand ($value);
            push @options, -label => $text, -underline => $underline;
        }
        else {
            push @options, $option, $value;
        }
    }
    $self->$type (@options);
    return $self;
}

sub MasterMenu ($self) {
    my $pathname = $self->PathName;
    return undef unless $pathname =~ m{#};
    my $master_pathname = ( split m{\.}, $pathname )[-1];
    $master_pathname =~ s{#}{.}g;
    return $self->Widget ($master_pathname);
}

sub FindMenu ( $self, $char = undef ) {
    my $type = eval { $self->cget ('-type') };
    return undef unless defined($type) && $type eq 'menubar';
    if ( !defined($char) || $char eq '' ) {
        $self->FirstEntry;
    }
    else {
        $self->TraverseWithinMenu ($char);
    }
    return $self;
}

sub TraverseWithinMenu ( $self, $char ) {
    return $self unless defined($char) && length($char);
    $char = lc $char;
    my $last = $self->index ('last');
    return $self if !defined($last) || $last eq 'none';
    for my $index ( 0 .. $last ) {
        my $label = eval { $self->entrycget ( $index, '-label' ) };
        next unless defined($label);
        my $underline = eval { $self->entrycget ( $index, '-underline' ) };
        next unless defined($underline) && $underline >= 0;
        next unless substr( lc($label), $underline, 1 ) eq $char;
        if ( ( eval { $self->type ($index) } // '' ) eq 'cascade' ) {
            eval { $self->postcascade ($index) };
            $self->activate ($index);
            my $submenu = eval { $self->entrycget ( $index, '-menu' ) };
            $submenu->FirstEntry
                if defined($submenu) && ref($submenu) && $submenu->can ('FirstEntry');
        }
        else {
            $self->Unpost;
            $self->invoke ($index);
        }
        return $self;
    }
    return $self;
}

sub typeIS ( $self, $index, $type ) {
    my $actual = eval { $self->type ($index) };
    return defined($actual) && defined($type) && $actual eq $type;
}

sub FindName ( $self, $name ) {
    return unless defined($name);
    if ( $name !~ /\A(?:active|last|none|\d|@)/ ) {
        my $index = eval { $self->index ($name) };
        return $index if defined($index) && !$@;
    }
    my $last = $self->index ('last');
    return if !defined($last) || $last eq 'none';
    for my $index ( 0 .. $last ) {
        my $label = eval { $self->entrycget ( $index, '-label' ) };
        return $index if defined($label) && $label eq $name;
    }
    return;
}

sub FirstEntry ($self) {
    $self->SetFocus;
    return $self if $self->index ('active') ne 'none';
    my $last = $self->index ('last');
    return $self if !defined($last) || $last eq 'none';
    for my $index ( 0 .. $last ) {
        my $state = eval { $self->entrycget ( $index, '-state' ) };
        next if defined($state) && $state eq 'disabled';
        next if $self->typeIS ( $index, 'tearoff' );
        $self->activate ($index);
        $self->GenerateMenuSelect;
        last;
    }
    return $self;
}

sub NextEntry ( $self, $count = 1 ) {
    my $last = $self->index ('last');
    return $self if !defined($last) || $last eq 'none';
    my $length = $last + 1;
    my $quit   = $length;
    my $active = $self->index ('active');
    my $index  = $active eq 'none' ? 0 : $active + $count;
    while (1) {
        return $self if $quit <= 0;
        $index += $length while $index < 0;
        $index -= $length while $index >= $length;
        my $state = eval { $self->entrycget ( $index, '-state' ) };
        last         if defined($state)   && $state ne 'disabled';
        return $self if $active ne 'none' && $index == $active;
        $index += $count;
        $quit--;
    }
    $self->activate ($index);
    $self->GenerateMenuSelect;
    return $self;
}

sub clone ( $self, $parent = undef, %args ) {
    $self->_require_alive;
    $parent //= $self->Parent;
    $args{-tearoff} //= 0;
    my $new  = ref($self)->new ( $parent, %args );
    my $last = $self->index ('end');
    for my $index ( 0 .. $last ) {
        my $type = eval { Tk86::invoke ( $self->{_path}, 'type', $index ) };
        next unless defined($type) && length($type) && $type ne 'tearoff';
        my %options;
        for my $option (
            qw(-label -accelerator -underline -state -image -compound -columnbreak
            -variable -value -onvalue -offvalue -indicatoron -selectcolor -menu
            -background -foreground -font -activebackground -activeforeground
            -hidemargin -bitmap)
            )
        {
            my $value = eval { $self->entrycget ( $index, $option ) };
            $options{$option} = $value if defined($value) && length($value);
        }
        my $callback = $self->{_entry_callbacks}{$index}{-command};
        $options{-command} = $callback->[1] if $callback;
        $new->add ( $type, %options );
    }
    return $new;
}

sub AddItems ( $self, @items ) {
    for my $item (@items) {
        if ( !ref($item) ) {
            $self->separator;
            next;
        }
        my ( $type, $label, %args ) = @{$item};
        $args{-label} = $label if defined($label) && !exists $args{-label};
        $self->$type (%args);
    }
    return $self;
}

sub Button ( $self, @args ) {
    require Tk86::Menu::Item;
    my $class = 'Tk86::Menu::Button';
    return $class->new ( $self, @args );
}

sub Command ( $self, @args ) {
    require Tk86::Menu::Item;
    my $class = 'Tk86::Menu::Button';
    return $class->new ( $self, @args );
}

sub Separator ( $self, @args ) {
    require Tk86::Menu::Item;
    my $class = 'Tk86::Menu::Separator';
    return $class->new ( $self, @args );
}

sub Cascade ( $self, @args ) {
    require Tk86::Menu::Item;
    my $class = 'Tk86::Menu::Cascade';
    return $class->new ( $self, @args );
}

sub Checkbutton ( $self, @args ) {
    require Tk86::Menu::Item;
    my $class = 'Tk86::Menu::Checkbutton';
    return $class->new ( $self, @args );
}

sub Radiobutton ( $self, @args ) {
    require Tk86::Menu::Item;
    my $class = 'Tk86::Menu::Radiobutton';
    return $class->new ( $self, @args );
}

sub separator   ($self)          { return $self->add ('separator') }
sub command     ( $self, %args ) { return $self->add ( 'command',     %args ) }
sub checkbutton ( $self, %args ) { return $self->add ( 'checkbutton', %args ) }
sub radiobutton ( $self, %args ) { return $self->add ( 'radiobutton', %args ) }
sub cascade     ( $self, %args ) { return $self->add ( 'cascade',     %args ) }

sub _clear_callbacks ($self) {
    my $entries = delete $self->{_entry_callbacks} // {};
    for my $callbacks ( values %{$entries} ) {
        $self->_delete_callback ( $_->[0] ) for values %{$callbacks};
    }
    my $variables = delete $self->{_entry_variables} // {};
    for my $entry ( values %{$variables} ) {
        $_->Release for values %{$entry};
    }
    return $self->SUPER::_clear_callbacks;
}

1;
