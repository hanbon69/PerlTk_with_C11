package Tk86::Menu;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Widget';
use Scalar::Util qw(refaddr);
use overload
    '""'     => sub { $_[0]->PathName },
    '0+'     => sub { refaddr ( $_[0] ) },
    fallback => 1;
use Tk86 ();

my %META = (
    '-borderwidth' => [ 'borderWidth', 'BorderWidth', 2 ],
    '-selectcolor' => [ 'selectColor', 'Background',  '#b03060' ],
    '-foreground'  => [ 'foreground',  undef,         undef ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    if ( $option eq '-bd' ) {
        my $value = eval { $self->cget ('-borderwidth') };
        return [ '-borderwidth', 'borderWidth', 'BorderWidth', 2, $value ];
    }
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $row->[0] eq '-bd' )
        {
            next if $placed{'-bd'}++;
            my $value = eval { $self->cget ('-borderwidth') };
            push @out, [ '-bd', 'borderWidth', 'BorderWidth', 2, $value ];
        }
        elsif (ref($row) eq 'ARRAY'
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

sub CreateArgs {
    my ( $package, $parent, $args ) = @_;
    my @result;
    for my $option (qw(-type -screen -visual -colormap)) {
        my $value = delete $args->{$option};
        push @result, $option => $value if defined($value);
    }
    return @result;
}

sub new ( $class, $parent, %args ) {
    my $items = delete $args{-menuitems};
    my %popup;
    for my $option (qw(-popover -popanchor -overanchor)) {
        $popup{$option} = delete $args{$option} if exists $args{$option};
    }
    $args{-borderwidth} = 2         unless exists $args{-borderwidth} || exists $args{-bd};
    $args{-selectcolor} = '#b03060' unless exists $args{-selectcolor};
    my $self = $class->_create ( $parent, 'menu', 'menu', %args );
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    $self->AddItems ( @{$items} ) if defined($items);
    return $self;
}

sub InitObject ( $self, $args ) {
    my $items = delete $args->{-menuitems};
    if ( %{$args} ) {
        $self->configure ( %{$args} );
        %{$args} = ();
    }
    $self->AddItems ( @{$items} ) if defined($items);
    return $self;
}

sub _command_callback ( $self, $callback ) {
    return $callback if !ref($callback);
    if (   ref($callback) eq 'CODE'
        || ref($callback) eq 'ARRAY'
        || ( blessed ($callback) && $callback->can ('Call') ) )
    {
        my ($command) = $self->_option_callback_command ( '-command', $callback );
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
    return;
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
            elsif ( @row && $row[0] eq '-menu' ) {
                $row[4] = $self->_menu_from_entry_value ( $row[4] );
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
        my $row    = [
            $option,
            $option =~ s/\A-//r,
            ucfirst( $option =~ s/\A-//r ),
            undef, $self->entrycget ( $index, $option )
        ];
        return Tk86::list_result ($row);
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
    return;
}

sub _menu_from_entry_value ( $self, $value ) {
    return $value unless defined($value) && !ref($value) && length($value);
    my $menu = eval { $self->MainWindow->_find_widget ($value) };
    return $menu if $menu && eval { $menu->isa ('Tk86::Menu') };
    return $value;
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
    my $value = Tk86::invoke ( $self->{_path}, 'entrycget', $index, $option );
    return $self->_menu_from_entry_value ($value) if $option eq '-menu';
    return $value;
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
    my $result = Tk86::invoke ( $self->{_path}, 'invoke', $index );
    return defined($result) && length($result) ? $result : undef;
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
    Tk86::invoke ( $self->{_path}, 'activate', $self->index ($index) );
    return;
}

sub type ( $self, $index ) {
    $self->_require_alive;
    return Tk86::invoke ( $self->{_path}, 'type', $self->index ($index) );
}

sub _is_menu ($value) {
    return 0 unless ref($value);
    return eval { $value->isa ('Tk86::Menu') } ? 1 : 0;
}

sub _entry_menu ( $self, $index ) {
    my $value = eval { $self->entrycget ( $index, '-menu' ) };
    return $value                 if _is_menu ($value);
    return $self->Widget ($value) if defined($value) && !ref($value) && length($value);
    return undef;
}

sub _menu_event_coords ( $self, $x = undef, $y = undef, $state = undef ) {
    my $event = $self->XEvent;
    if ($event) {
        $x     = eval { $event->x } if !defined($x);
        $y     = eval { $event->y } if !defined($y);
        $state = eval { $event->s } if !defined($state);
    }
    return ( $x, $y, $state // 0 );
}

sub UpArrow ($self) {
    my $type = eval { $self->cget ('-type') } // 'normal';
    return $type eq 'menubar' ? $self->NextMenu ('left') : $self->NextEntry (-1);
}

sub DownArrow ($self) {
    my $type = eval { $self->cget ('-type') } // 'normal';
    return $type eq 'menubar' ? $self->NextMenu ('right') : $self->NextEntry (1);
}

sub LeftArrow ($self) {
    my $type = eval { $self->cget ('-type') } // 'normal';
    return $type eq 'menubar' ? $self->NextEntry (-1) : $self->NextMenu ('left');
}

sub RightArrow ($self) {
    my $type = eval { $self->cget ('-type') } // 'normal';
    return $type eq 'menubar' ? $self->NextEntry (1) : $self->NextMenu ('right');
}

sub NextMenu ( $self, $direction = 'right' ) {
    $self->_require_alive;
    $direction = 'right' unless defined($direction) && length($direction);
    if ( $direction eq 'right' ) {
        if ( $self->typeIS ( 'active', 'cascade' ) ) {
            $self->postcascade ('active');
            my $submenu = $self->_entry_menu ('active');
            $submenu->FirstEntry if _is_menu ($submenu);
            return $self;
        }
        my $parent = $self->parent;
        while ($parent) {
            if ( _is_menu ($parent) && ( eval { $parent->cget ('-type') } // '' ) eq 'menubar' ) {
                $parent->SetFocus;
                $parent->NextEntry (1);
                return $self;
            }
            last unless eval { $parent->can ('parent') };
            my $next = $parent->parent;
            last if !$next || $next == $parent;
            $parent = $next;
        }
    }
    else {
        my $parent = $self->parent;
        if ( _is_menu ($parent) ) {
            $self->activate ('none');
            $self->GenerateMenuSelect;
            $parent->SetFocus;
            $parent->postcascade ('none');
            return $self if ( eval { $parent->cget ('-type') } // '' ) ne 'menubar';
        }
    }
    my $parent = $self->parent;
    if ( _is_menu ($parent) && ( eval { $parent->cget ('-type') } // '' ) eq 'menubar' ) {
        $parent->SetFocus;
        $parent->NextEntry ( $direction eq 'right' ? 1 : -1 );
    }
    return $self;
}

sub Motion ( $self, $x = undef, $y = undef, $state = undef ) {
    $self->_require_alive;
    ( $x, $y, $state ) = $self->_menu_event_coords ( $x, $y, $state );
    return $self unless defined($x) && defined($y);
    $self->{_menu_window} = 1;
    my $active = eval { $self->index ( '@' . $x . ',' . $y ) };
    if ( defined $active && $active ne 'none' && $active ne '' ) {
        $self->activate ( '@' . $x . ',' . $y );
        $self->GenerateMenuSelect;
    }
    if ( $state & 0x1f00 ) {
        eval { $self->postcascade ('active') };
    }
    return $self;
}

sub Enter ( $self, $x = undef, $y = undef, $state = undef ) {
    $self->_require_alive;
    ( $x, $y, $state ) = $self->_menu_event_coords ( $x, $y, $state );
    $self->{_menu_window} = 1;
    if ( ( eval { $self->cget ('-type') } // '' ) eq 'tearoff' ) {
        eval { $self->SetFocus };
    }
    $self->Motion ( $x, $y, $state ) if defined($x) && defined($y);
    return $self;
}

sub Leave ( $self, $rootx = undef, $rooty = undef, $state = undef ) {
    $self->_require_alive;
    my $event = $self->XEvent;
    if ($event) {
        $rootx = eval { $event->X }     if !defined($rootx);
        $rootx = eval { $event->rootx } if !defined($rootx);
        $rooty = eval { $event->Y }     if !defined($rooty);
        $rooty = eval { $event->rooty } if !defined($rooty);
        $state = eval { $event->s }     if !defined($state);
    }
    delete $self->{_menu_window};
    my $active = eval { $self->index ('active') };
    return $self unless defined($active) && $active ne 'none';
    if ( $self->typeIS ( 'active', 'cascade' ) ) {
        my $submenu = $self->_entry_menu ('active');
        if ( _is_menu ($submenu) && defined($rootx) && defined($rooty) ) {
            my $containing = $self->Containing ( $rootx, $rooty );
            return $self if $containing && $containing == $submenu;
        }
    }
    $self->activate ('none');
    $self->GenerateMenuSelect;
    return $self;
}

sub ButtonDown ($self) {
    $self->_require_alive;
    return $self unless eval { $self->viewable };
    $self->postcascade ('active');
    return $self;
}

sub Invoke ( $self, $release = 0 ) {
    $self->_require_alive;
    if ( $release && !$self->{_menu_window} ) {
        $self->postcascade ('none');
        $self->activate    ('none');
        $self->GenerateMenuSelect;
        $self->Unpost;
        return $self;
    }
    my $type = eval { $self->type ('active') } // '';
    if ( $type eq 'cascade' ) {
        $self->postcascade ('active');
        my $submenu = $self->_entry_menu ('active');
        $submenu->FirstEntry if _is_menu ($submenu);
    }
    elsif ( $type eq 'tearoff' ) {
        $self->tearOffMenu;
        $self->Unpost;
    }
    elsif ( $type eq 'menubar' ) {
        $self->postcascade ('none');
        $self->activate    ('none');
        $self->GenerateMenuSelect;
        $self->Unpost;
    }
    else {
        $self->Unpost;
        $self->invoke ('active');
    }
    return $self;
}

sub Escape ($self) {
    $self->_require_alive;
    my $parent = $self->parent;
    if ( !( _is_menu ($parent) ) ) {
        $self->Unpost;
    }
    elsif ( ( eval { $parent->cget ('-type') } // '' ) eq 'menubar' ) {
        $self->Unpost;
        $self->RestoreOldGrab;
    }
    else {
        $self->NextMenu (-1);
    }
    return $self;
}

sub RestoreOldGrab ($self) {
    my $main   = $self->MainWindow;
    my $old    = delete $main->{_menu_old_grab};
    my $global = delete $main->{_menu_old_grab_global};
    return $self unless $old && eval { $old->Exists };
    eval                             { $global ? $old->grabGlobal : $old->grab };
    return $self;
}

sub tearOffMenu ( $self, $x = 0, $y = 0 ) {
    $self->_require_alive;
    $x = $self->rootx if !$x;
    $y = $self->rooty if !$y;
    my $parent = $self->parent;
    while ( $parent && ( $parent->toplevel != $parent || _is_menu ($parent) ) ) {
        last unless eval { $parent->can ('parent') };
        my $next = $parent->parent;
        last if !$next || $next == $parent;
        $parent = $next;
    }
    $parent //= $self->MainWindow;
    my $menu  = $self->clone ( $parent, -tearoff => 1 );
    my $title = eval { $self->cget ('-title') };
    if ( !defined($title) || !length($title) ) {
        my $p = $self->parent;
        if ( $p && eval { $p->isa ('Tk86::Menubutton') } ) {
            $title = eval { $p->cget ('-text') };
        }
        elsif ( _is_menu ($p) ) {
            $title = eval { $p->entrycget ( 'active', '-label' ) };
        }
    }
    eval { $menu->title ($title) } if defined($title) && length($title);
    $menu->post ( $x, $y );
    return $menu;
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
            my $submenu = $self->_entry_menu ($index);
            $submenu->FirstEntry if _is_menu ($submenu);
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
    if ( ( eval { $self->cget ('-type') } // '' ) eq 'menubar'
        && $self->typeIS ( $index, 'cascade' ) )
    {
        my $cascade = $self->_entry_menu ($index);
        eval { $self->postcascade ($index) };
        $cascade->FirstEntry if _is_menu ($cascade);
    }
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

sub tkMenuDup {
    my ( $src, $path, $type ) = @_;
    $type //= eval { $src->cget ('-type') } // 'normal';
    my ( $parent_path, $name );
    if ( defined($path) && $path =~ /^(.*)\.([^\.]*)$/ ) {
        ( $parent_path, $name ) = ( $1, $2 );
    }
    elsif ( defined($path) && length($path) && $path !~ /\./ ) {
        $name = $path;
    }
    if ( !defined($name) || !length($name) ) {
        my @parts = split /\./, $src->PathName;
        $name = $parts[-1];
    }
    my $main   = $src->MainWindow;
    my $parent = $main;
    if ( defined($parent_path) && length($parent_path) ) {
        $parent = eval { $main->_find_widget ($parent_path) }
            // eval { $main->Widget ($parent_path) } // $main;
    }
    my %args        = ( Name => $name, -type => $type );
    my @config_rows = eval { $src->configure };
    for my $row (@config_rows) {
        next unless ref($row) eq 'ARRAY' && @{$row} >= 5;
        my $option = $row->[0];
        next unless defined($option) && $option ne '-type';
        next if exists $args{$option};
        $args{$option} = $row->[4];
    }
    my $dst = ref($src)->new ( $parent, %args );
    eval { $_[1] = $dst };
    if ( ( $type // '' ) eq 'tearoff' && $parent ) {
        my $top = eval { $parent->toplevel };
        eval { $dst->transient ($top) } if $top;
    }
    my $last = eval { $src->index ('last') } // 'none';
    if ( defined($last) && $last ne 'none' ) {
        my $start = eval { $src->cget ('-tearoff') } ? 1 : 0;
        for my $index ( $start .. $last ) {
            my $entry_type = eval { $src->type ($index) };
            next unless defined($entry_type) && length($entry_type);
            my %options;
            if ( $entry_type eq 'cascade' ) {
                my $source_submenu = $src->_entry_menu ($index);
                if ($source_submenu) {
                    my @parts    = split /\./, $source_submenu->PathName;
                    my $sub_path = $dst->PathName . '.' . $parts[-1];
                    my $sub_type = eval { $source_submenu->cget ('-type') } // 'normal';
                    my $submenu  = tkMenuDup ( $source_submenu, $sub_path, $sub_type );
                    $options{-menu} = $submenu if $submenu;
                }
            }
            for my $option (
                qw(-label -accelerator -underline -state -image -compound -columnbreak
                -variable -value -onvalue -offvalue -indicatoron -selectcolor
                -background -foreground -font -activebackground -activeforeground
                -hidemargin -bitmap)
                )
            {
                my $value = eval { $src->entrycget ( $index, $option ) };
                next unless defined($value);
                next unless ref($value) || length($value);
                $options{$option} = $value;
            }
            my $callback = $src->{_entry_callbacks}{$index}{-command};
            $options{-command} = $callback->[1] if $callback && $entry_type ne 'separator';
            $dst->add ( $entry_type, %options );
        }
    }
    my @bindtags = eval { $src->bindtags };
    if (@bindtags) {
        my $source_path = $src->PathName;
        for my $tag (@bindtags) {
            $tag = $dst if defined($tag) && $tag eq $source_path;
        }
        eval { $dst->bindtags ( \@bindtags ) };
    }
    return $dst;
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

sub Menubutton ( $self, %args ) {
    $self->_require_alive;
    my $name = delete( $args{-text} ) || $args{-label};
    $args{-label} = $name if defined($name);
    my $items = delete $args{-menuitems};
    for my $option (qw(-pack -after -before -side -padx -ipadx -pady -ipady -fill)) {
        delete $args{$option};
    }
    if ( defined($name) && !defined( $args{-underline} ) ) {
        my $underline = ( $name =~ s/^(.*)~/$1/ ) ? length($1) : undef;
        if ( defined($underline) && $underline >= 0 ) {
            $args{-underline} = $underline;
            $args{-label}     = $name;
        }
    }
    my $hash = $self->TkHash ('MenuButtons');
    my $mb   = $hash->{$name};
    if ( defined($mb) ) {
        delete $args{-tearoff};
        $mb->configure (%args) if %args;
    }
    else {
        $mb = $self->Cascade (%args);
        $hash->{$name} = $mb if defined($name);
    }
    $mb->menu->AddItems ( @{$items} ) if defined($items) && @{$items};
    return $mb;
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

sub separator ( $self, @args ) { return $self->Separator (@args) }

sub command ( $self, %args ) {
    if ( exists $args{-button} ) {
        my $button = delete $args{-button};
        $button = [ 'Misc', -underline => 0 ] unless defined($button);
        my @button_args;
        ( $button, @button_args ) = @{$button}
            if ref($button) && ref($button) eq 'ARRAY';
        $self = $self->Menubutton ( -label => $button, @button_args );
        return $self->command (%args);
    }
    return $self->Command (%args);
}
sub checkbutton ( $self, %args ) { return $self->Checkbutton (%args) }
sub radiobutton ( $self, %args ) { return $self->Radiobutton (%args) }
sub cascade     ( $self, %args ) { return $self->Cascade (%args) }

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

sub index       { my $self = shift; return $self->_dispatch ( 'index',       @_ ); }
sub postcascade { my $self = shift; return $self->_dispatch ( 'postcascade', @_ ); }

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -popover -popanchor -overanchor -borderwidth -selectcolor -foreground ) );

1;
