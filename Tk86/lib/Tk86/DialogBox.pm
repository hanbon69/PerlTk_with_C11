package Tk86::DialogBox;
use v5.44;
use utf8;
use Carp;
use Scalar::Util qw(blessed);
use Time::HiRes  qw(sleep);
use parent 'Tk86::Toplevel';
use Tk86 ();

my %META = (
    '-title'          => [ 'title',          'Title',          'DialogBox' ],
    '-buttons'        => [ 'buttons',        'Buttons',        ['OK'] ],
    '-default_button' => [ 'default_button', 'Default_button', 'OK' ],
    '-cancel_button'  => [ 'cancel_button',  'Cancel_button',  undef ],
    '-command'        => [ 'command',        'Command',        undef ],
    '-showcommand'    => [ 'showCommand',    'ShowCommand',    undef ],
    '-focus'          => [ 'focus',          'Focus',          undef ],
    '-foreground'     => [ 'foreground',     'Foreground',     'black' ],
    '-background'     => [ 'background',     'Background',     undef ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    if ( $option eq '-title' ) {
        return [ '-title', undef, undef, $self->{_default_title}, $self->cget ('-title') ];
    }
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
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

sub new ( $class, $parent, %args ) {
    my $default_class = ref($class) || $class;
    $default_class =~ s/.*:://;
    my $title = delete $args{-title};
    $title = $default_class unless defined($title);
    my $buttons       = delete $args{-buttons}        // ['OK'];
    my $defaultButton = delete $args{-default_button} // $buttons->[0];
    my $cancelButton  = delete $args{-cancel_button};
    $cancelButton = $buttons->[0] if !defined($cancelButton) && @{$buttons} == 1;
    my $command     = delete $args{-command};
    my $showCommand = delete $args{-showcommand};
    my $focus       = delete $args{-focus};
    my $foreground  = delete $args{-foreground};

    if ( exists $args{-fg} ) {
        my $fg = delete $args{-fg};
        $foreground = $fg unless defined($foreground);
    }
    my $background = delete $args{-background};
    my %popup;
    for my $option (qw(-popover -popanchor -overanchor)) {
        $popup{$option} = delete $args{$option} if exists $args{$option};
    }
    my $self = $class->_create ( $parent, 'toplevel', 'dialog', %args );
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    $self->{_dialog_title}        = $title;
    $self->{_dialog_foreground}   = defined($foreground) ? $foreground : 'black';
    $self->{_dialog_background}   = $background;
    $self->title ($title);
    $self->{_dialog_command}      = $command;
    $self->{_show_command}        = $showCommand;
    $self->{_dialog_focus}        = $focus;
    $self->{_default_title}       = $default_class;
    $self->{_selected_button}     = undef;
    $self->{selected_button}      = '';
    $self->{_dialog_done}         = 0;
    $self->{_buttons}             = [ @{$buttons} ];
    $self->{_default_button_name} = $defaultButton;
    $self->{_cancel_button_name}  = $cancelButton;
    $self->{_button_widgets}      = {};

    my $top    = $self->Frame ( -relief => 'raised', -bd => 1 );
    my $bottom = $self->Frame ( -relief => 'raised', -bd => 1 );
    $top->pack       ( -side => 'top',    -fill => 'both', -expand => 1, -ipadx => 3, -ipady => 3 );
    $bottom->pack    ( -side => 'bottom', -fill => 'both', -ipadx  => 3, -ipady => 3 );
    $self->Advertise ( 'top'    => $top );
    $self->Advertise ( 'bottom' => $bottom );

    my %known = map { $_ => 1 } @{$buttons};
    warn "Default button `$defaultButton' does not exist.\n"
        if defined($defaultButton) && !$known{$defaultButton};
    warn "Cancel button `$cancelButton' does not exist.\n"
        if defined($cancelButton) && !$known{$cancelButton};

    for my $label ( @{$buttons} ) {
        my $button = $bottom->Button (
            -text    => $label,
            -default => $label eq ( $defaultButton // '' ) ? 'active' : 'normal',
            -command => sub { return $self->SelectButton ($label) }
        );
        $button->bind    ( '<Return>', sub { return $button->invoke } );
        $button->pack    ( -side => 'left', -expand => 1, -padx => 1, -pady => 1 );
        $self->Advertise ( "B_$label" => $button );
        $self->{_button_widgets}{$label} = $button;
        $self->{_default_button} = $button if defined($defaultButton) && $label eq $defaultButton;
        $self->{_cancel_button}  = $button if defined($cancelButton)  && $label eq $cancelButton;
    }
    $self->{default_button} = $self->{_default_button}
        if defined $self->{_default_button};
    $self->{cancel_button} = $self->{_cancel_button}
        if defined $self->{_cancel_button};
    $self->bind ( '<Return>', sub { return $self->_invoke_default_button } )
        if $self->{_default_button};
    $self->bind     ( '<Escape>', sub { return $self->Cancel } );
    $self->protocol ( 'WM_DELETE_WINDOW', sub { return $self->Cancel } );
    $self->bind (
        '<Destroy>',
        sub {
            $self->{_dialog_done} = 1;
            return;
        }
    );
    $self->transient ( $parent->PathName );
    $self->withdraw;
    $self->_apply_dialog_colors;
    return $self;
}

sub _apply_widget_colors ( $self, $widget ) {
    return unless blessed ($widget) && eval { $widget->Exists };
    my $foreground = $self->{_dialog_foreground};
    my $background = $self->{_dialog_background};
    eval { $widget->configure ( -foreground => $foreground ) } if defined $foreground;
    eval { $widget->configure ( -background => $background ) } if defined $background;
    for my $child ( $widget->children ) {
        $self->_apply_widget_colors ($child);
    }
    return;
}

sub _apply_dialog_colors ($self) {
    my $top    = $self->Subwidget ('top');
    my $bottom = $self->Subwidget ('bottom');
    $self->_apply_widget_colors ($_) for grep { defined } ( $top, $bottom );
    if ( defined $self->{_dialog_background} ) {
        eval { Tk86::Widget::configure ( $self, -background => $self->{_dialog_background} ) };
    }
    if ( defined $self->{_dialog_foreground} ) {
        eval { Tk86::Widget::configure ( $self, -foreground => $self->{_dialog_foreground} ) };
    }
    return $self;
}

sub _invoke_default_button ($self) {
    my $focus = eval { $self->focusCurrent };
    if ( blessed ($focus) && $focus->isa ('Tk86::Button') ) {
        for my $button ( values %{ $self->{_button_widgets} // {} } ) {
            return $button->invoke if $button == $focus;
        }
    }
    return $self->{_default_button}->invoke if $self->{_default_button};
    return;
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

sub add ( $self, $type, @args ) {
    my $widget = $self->Subwidget ('top')->$type (@args);
    $self->Advertise            ( lc($type) => $widget );
    $self->_apply_widget_colors ($widget);
    return $widget;
}

sub SelectButton ( $self, $label ) {
    $self->{_selected_button} = $label;
    $self->{selected_button}  = $label;
    $self->{_dialog_done}     = 1;
    return $label;
}

sub Cancel ($self) {
    if ( $self->{_cancel_button} ) {
        return $self->{_cancel_button}->invoke;
    }
    $self->{_selected_button} = undef;
    $self->{selected_button}  = undef;
    $self->{_dialog_done}     = 1;
    return undef;
}

sub Exit ($self) {
    return $self->SelectButton ( $self->{_default_button_name} );
}

sub _invoke_dialog_callback ( $self, $key, @args ) {
    my $callback = $self->{$key};
    return unless defined($callback);
    return $callback-> (@args) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my @parts = @{$callback};
        my $head  = shift @parts;
        return $head-> ( @parts, @args ) if ref($head) eq 'CODE';
        if ( blessed ($head) && $head->can ('Call') ) {
            return $head->Call ( @parts, @args );
        }
        if ( ref($head) ) {
            my $method = shift @parts;
            return $head->$method ( @parts, @args );
        }
        if ( defined($head) ) {
            if ( @parts && blessed ( $parts[0] ) && $parts[0]->can ($head) ) {
                my $target = shift @parts;
                return $target->$head ( @parts, @args );
            }
            return $self->$head ( @parts, @args ) if $self->can ($head);
        }
    }
    return $callback->Call (@args) if blessed ($callback) && $callback->can ('Call');
    croak ("invalid Tk86 dialog callback: $key");
}

sub Wait ($self) {
    $self->_require_alive;
    $self->_invoke_dialog_callback ( '_show_command', $self );
    my $flags = Tk86::WINDOW_EVENTS | Tk86::FILE_EVENTS | Tk86::TIMER_EVENTS | Tk86::IDLE_EVENTS |
        Tk86::DONT_WAIT;
    while ( !$self->{_dialog_done} ) {
        my $events = Tk86::doOneEvent ($flags);
        sleep(0.005) unless $events;
    }
    $self->safeGrabRelease;
    $self->withdraw if $self->Exists;
    my $selected = $self->{_selected_button};
    $self->{_dialog_done} = 0;
    $self->_invoke_dialog_callback ( '_dialog_command', $selected );
    return $selected;
}

sub Show ( $self, @args ) {
    my $grab;
    if ( @args && defined( $args[0] ) && !ref( $args[0] ) && $args[0] =~ /global/ ) {
        $grab = shift @args;
    }
    $self->_require_alive;
    my $old_focus = $self->focusSave;
    my $old_grab  = $self->grabSave;
    if ( $self->can ('Popup') ) {
        $self->Popup (@args);
    }
    else {
        $self->configure (@args) if @args;
        $self->deiconify;
    }
    my ( $result, $error );
    my $ok = eval {
        if ( $self->Exists ) {
            if ( defined($grab) && $grab =~ /global/ ) {
                my $grab_ok = eval { $self->grabGlobal; 1 };
                $self->safeGrab unless $grab_ok;
            }
            else {
                $self->safeGrab;
            }
            my $focus = $self->{_dialog_focus};
            if ( defined($focus) && !ref($focus) ) {
                $focus = $self->MainWindow->_find_widget ("$focus") // $focus;
            }
            if ( blessed ($focus) && $focus->can ('focus') ) {
                eval { $focus->focus };
            }
            elsif ( $self->{_default_button} ) {
                $self->{_default_button}->focus;
            }
            else {
                eval { $self->focus };
            }
            $result = $self->Wait;
        }
        else {
            $result = $self->{_selected_button};
        }
        1;
    };
    $error = $@ unless $ok;
    eval { $old_focus-> () } if ref($old_focus) eq 'CODE';
    eval { $old_grab-> () }  if ref($old_grab) eq 'CODE';
    die $error unless $ok;
    return $result;
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure ( $args[0] ) if @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    if ( exists $args{-title} ) {
        my $title = delete $args{-title};
        $self->{_dialog_title} = $title;
        $self->title ($title) if $self->Exists;
    }
    my $colors_changed = 0;
    if ( exists $args{-foreground} ) {
        $self->{_dialog_foreground} = delete $args{-foreground};
        $colors_changed = 1;
    }
    if ( exists $args{-background} ) {
        $self->{_dialog_background} = delete $args{-background};
        $colors_changed = 1;
    }
    $self->{_dialog_command} = delete $args{-command}     if exists $args{-command};
    $self->{_show_command}   = delete $args{-showcommand} if exists $args{-showcommand};
    $self->{_dialog_focus}   = delete $args{-focus}       if exists $args{-focus};
    $self->SUPER::configure (%args) if %args;
    $self->_apply_dialog_colors     if $colors_changed;
    return $self;
}

sub cget ( $self, $option ) {
    return [ @{ $self->{_buttons} } ]    if $option eq '-buttons';
    return $self->{_default_button_name} if $option eq '-default_button';
    return $self->{_cancel_button_name}  if $option eq '-cancel_button';
    return $self->{_dialog_command}      if $option eq '-command';
    return $self->{_show_command}        if $option eq '-showcommand';
    return $self->{_dialog_focus}        if $option eq '-focus';
    return $self->{_dialog_title}        if $option eq '-title';
    return $self->{_dialog_foreground}   if $option eq '-foreground';

    if ( $option eq '-background' ) {
        return $self->{_dialog_background}
            if defined $self->{_dialog_background};
        return $self->SUPER::cget ($option);
    }
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -buttons -cancel_button -command -default_button -focus -showcommand -title -foreground -background )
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
        my $value = eval { $self->$tk86_original_cget ($option) };
        return $value unless $@;
        return undef if $@ =~ /unknown option/i;
        die $@;
    };
}

1;
