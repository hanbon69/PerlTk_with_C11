package Tk86::DialogBox;
use v5.44;
use utf8;
use Carp;
use Time::HiRes qw(sleep);
use parent 'Tk86::Toplevel';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $title         = delete $args{-title}          // 'Dialog';
    my $buttons       = delete $args{-buttons}        // ['OK'];
    my $defaultButton = delete $args{-default_button} // $buttons->[0];
    my $cancelButton  = delete $args{-cancel_button};
    $cancelButton = $buttons->[0] if !defined($cancelButton) && @{$buttons} == 1;
    my $command     = delete $args{-command};
    my $showCommand = delete $args{-showcommand};
    my $focus       = delete $args{-focus};
    my $self        = $class->_create ( $parent, 'toplevel', 'dialog', %args );
    $self->title ($title);
    $self->{_dialog_command}      = $command;
    $self->{_show_command}        = $showCommand;
    $self->{_dialog_focus}        = $focus;
    $self->{_selected_button}     = undef;
    $self->{_dialog_done}         = 0;
    $self->{_buttons}             = [ @{$buttons} ];
    $self->{_default_button_name} = $defaultButton;
    $self->{_cancel_button_name}  = $cancelButton;

    my $top    = $self->Frame ( -relief => 'raised', -bd => 1 );
    my $bottom = $self->Frame ( -relief => 'raised', -bd => 1 );
    $top->pack       ( -side => 'top',    -fill => 'both', -expand => 1, -ipadx => 3, -ipady => 3 );
    $bottom->pack    ( -side => 'bottom', -fill => 'both', -ipadx  => 3, -ipady => 3 );
    $self->Advertise ( 'top'    => $top );
    $self->Advertise ( 'bottom' => $bottom );

    for my $label ( @{$buttons} ) {
        my $button = $bottom->Button (
            -text    => $label,
            -command => sub { return $self->SelectButton ($label) }
        );
        $button->pack    ( -side => 'left', -expand => 1, -padx => 1, -pady => 1 );
        $self->Advertise ( "B_$label" => $button );
        $self->{_default_button} = $button if $label eq $defaultButton;
        $self->{_cancel_button}  = $button if defined($cancelButton) && $label eq $cancelButton;
    }
    $self->bind ( '<Return>', sub { return $self->{_default_button}->invoke } )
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

sub add ( $self, $type, @args ) {
    my $widget = $self->Subwidget ('top')->$type (@args);
    $self->Advertise ( lc($type) => $widget );
    return $widget;
}

sub SelectButton ( $self, $label ) {
    $self->{_selected_button} = $label;
    $self->{_dialog_done}     = 1;
    return;
}

sub Cancel ($self) {
    if ( $self->{_cancel_button} ) {
        return $self->{_cancel_button}->invoke;
    }
    $self->{_selected_button} = undef;
    $self->{_dialog_done}     = 1;
    return;
}

sub Exit ($self) {
    return $self->SelectButton ( $self->{_default_button_name} );
}

sub _invoke_dialog_callback ( $self, $key, @args ) {
    my $callback = $self->{$key};
    return unless defined($callback);
    return $callback-> (@args) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @args );
    }
    return $callback->Call (@args) if $callback->can ('Call');
    croak ("invalid Tk86 dialog callback: $key");
}

sub Wait ($self) {
    $self->_require_alive;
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
    $self->configure (@args) if @args;
    $self->_require_alive;
    $self->deiconify;
    $self->safeGrab;
    $self->_invoke_dialog_callback ( '_show_command', $self );
    if ( $self->{_dialog_focus} ) {
        $self->{_dialog_focus}->focus;
    }
    elsif ( $self->{_default_button} ) {
        $self->{_default_button}->focus;
    }
    return $self->Wait;
}

my @CUSTOM_OPTIONS = qw(
    -buttons -default_button -cancel_button -command -showcommand -focus
);

sub _custom_option_row ( $self, $option ) {
    return unless defined($option);
    my %known = map { $_ => 1 } @CUSTOM_OPTIONS;
    return unless $known{$option};
    my $name  = $option =~ s/\A-//r;
    my $value = $self->cget ($option);
    return [ $option, $name, ucfirst($name), undef, $value ];
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = $self->SUPER::configure ();
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        push @rows, map { $self->_custom_option_row ($_) } @CUSTOM_OPTIONS;
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $row = $self->_custom_option_row ( $args[0] );
        return $row if $row;
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    $self->{_dialog_command} = $args{-command}     if exists $args{-command};
    $self->{_show_command}   = $args{-showcommand} if exists $args{-showcommand};
    $self->{_dialog_focus}   = $args{-focus}       if exists $args{-focus};
    delete @args{qw(-command -showcommand -focus)};
    return $self->SUPER::configure (%args);
}

sub cget ( $self, $option ) {
    return [ @{ $self->{_buttons} } ]    if $option eq '-buttons';
    return $self->{_default_button_name} if $option eq '-default_button';
    return $self->{_cancel_button_name}  if $option eq '-cancel_button';
    return $self->{_dialog_command}      if $option eq '-command';
    return $self->{_show_command}        if $option eq '-showcommand';
    return $self->{_dialog_focus}        if $option eq '-focus';
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -buttons -cancel_button -command -default_button -focus -showcommand -title ) );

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
                return $row;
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
        return $self;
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
