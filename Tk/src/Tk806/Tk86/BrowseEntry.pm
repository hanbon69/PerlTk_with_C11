package Tk::Tk86::BrowseEntry;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86           ();
use Tk::Tk86::Button   ();
use Tk::Tk86::LabEntry ();
use Tk::Tk86::Scrolled ();
use Tk::Tk86::Toplevel ();

our $AUTOLOAD;

sub new ( $class, $parent, %args ) {
    my $choices       = delete $args{-choices} // delete $args{-options};
    my $listcmd       = delete $args{-listcmd};
    my $browsecmd     = delete $args{-browsecmd} // delete $args{-command};
    my $browse2cmd    = delete $args{-browse2cmd};
    my $state         = delete $args{-state} // 'normal';
    my $style         = delete $args{-style} // 'unix';
    my $listwidth     = delete $args{-listwidth};
    my $listheight    = delete $args{-listheight};
    my $autolistwidth = delete $args{-autolistwidth};
    my $autolimit     = delete $args{-autolimitheight};
    my $label         = delete $args{-label};
    my $labelPack     = delete $args{-labelPack};

    for my $key (
        qw(-labelFont -labelForeground -labelBackground -arrowimage
        -buttontakefocus -colorstate)
        )
    {
        delete $args{$key};
    }

    my $self      = $class->_create ( $parent, 'frame', 'browseEntry' );
    my %entryArgs = %args;
    $entryArgs{-label}     = $label     if defined($label);
    $entryArgs{-labelPack} = $labelPack if defined($labelPack);
    my $entry = Tk::Tk86::LabEntry->new ( $self, %entryArgs );
    my $arrow = Tk::Tk86::Button->new   ( $self, -text => 'v', -width => 2 );
    $arrow->pack ( -side => 'right', -padx => 1 );
    $entry->pack ( -side => 'right', -expand => 1, -fill => 'x' );

    my $top = Tk::Tk86::Toplevel->new ( $self, -bd => 2, -relief => 'raised' );
    $top->overrideredirect (1);
    $top->withdraw;
    my $sl =
        Tk::Tk86::Scrolled->new ( $top, 'Listbox', -selectmode => 'browse', -scrollbars => 'e' );
    my $list = $sl->Subwidget ('scrolled');
    $sl->Advertise ( listbox => $list );
    $sl->pack      ( -expand => 1, -fill => 'both' );

    $self->Advertise ( entry    => $entry );
    $self->Advertise ( arrow    => $arrow );
    $self->Advertise ( choices  => $top );
    $self->Advertise ( slistbox => $sl );

    $self->{_entry}         = $entry;
    $self->{_arrow}         = $arrow;
    $self->{_top}           = $top;
    $self->{_scrolled}      = $sl;
    $self->{_listbox}       = $list;
    $self->{_listcmd}       = $listcmd;
    $self->{_browsecmd}     = $browsecmd;
    $self->{_browse2cmd}    = $browse2cmd;
    $self->{_listwidth}     = $listwidth;
    $self->{_listheight}    = $listheight;
    $self->{_autolistwidth} = $autolistwidth;
    $self->{_autolimit}     = $autolimit;
    $self->{_style}         = $style;
    $self->{_popped}        = 0;
    $self->{_state}         = $state;
    $arrow->configure ( -command => sub { $self->BtnDown } );
    $self->_set_state ($state);
    $self->choices    ($choices) if ref($choices) eq 'ARRAY';
    return $self;
}

sub _set_state ( $self, $state ) {
    $self->{_state} = $state;
    $self->{_entry}->configure ( -state => $state ) if $state ne 'readonly';
    $self->{_arrow}->configure ( -state => $state eq 'disabled' ? 'disabled' : 'normal' );
    return;
}

sub _callback ( $self, $callback, @args ) {
    return unless $callback;
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, @args );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @saved ) = @{$callback};
        return $target->$method ( @saved, @args );
    }
    return;
}

sub choices ( $self, $values = undef ) {
    if ( defined($values) ) {
        Carp::croak ('choices requires an array reference') unless ref($values) eq 'ARRAY';
        $self->{_listbox}->delete ( 0, 'end' );
        $self->{_listbox}->insert ( 'end', @{$values} ) if @{$values};
        $self->{_choices} = [ @{$values} ];
    }
    return $self->{_choices} // [];
}

sub insert ( $self, @args ) {
    $self->{_listbox}->insert (@args);
    return $self;
}

sub delete ( $self, @args ) {
    $self->{_listbox}->delete (@args);
    return $self;
}

sub get ( $self, @args ) {
    return $self->{_listbox}->get (@args);
}

sub size ($self) {
    return $self->{_listbox}->Size;
}

sub PopupChoices ($self) {
    return if $self->{_popped};
    $self->_callback ( $self->{_listcmd} );
    my $list   = $self->{_listbox};
    my $top    = $self->{_top};
    my $x      = $self->winfoRootx;
    my $y      = $self->winfoRooty + $self->Height + 2;
    my $width  = $self->{_listwidth}  // $self->Width;
    my $height = $self->{_listheight} // $list->ReqHeight + 4;
    $height = $list->ReqHeight + 4 if $self->{_autolimit};
    my $screenWidth  = Tk::Tk86::invoke ( 'winfo', 'screenwidth',  $self->{_path} );
    my $screenHeight = Tk::Tk86::invoke ( 'winfo', 'screenheight', $self->{_path} );
    $width = $self->Width                if $self->{_autolistwidth};
    $x     = $screenWidth - $width       if $x + $width > $screenWidth;
    $y     = $self->winfoRooty - $height if $y + $height > $screenHeight;
    $top->geometry ( sprintf( '%dx%d+%d+%d', $width, $height, $x, $y ) );
    $top->deiconify;
    $top->lift;
    $self->{_popped} = 1;
    return;
}

sub Popdown ($self) {
    return unless $self->{_popped};
    $self->{_top}->withdraw;
    $self->{_popped} = 0;
    return;
}

sub BtnDown ($self) {
    return if $self->{_state} eq 'disabled';
    if ( $self->{_popped} ) {
        $self->Popdown;
    }
    else {
        $self->PopupChoices;
    }
    return;
}

sub LbChoose ( $self, $index = undef ) {
    my $list = $self->{_listbox};
    if ( !defined($index) ) {
        my @selected = $list->curselection;
        $index = $selected[0];
    }
    return $self->Popdown unless defined($index);
    my ($value) = $list->get ($index);
    my $entry = $self->{_entry};
    $entry->delete   ( 0, 'end' );
    $entry->insert   ( 0, $value );
    $self->_callback ( $self->{_browsecmd},  $value );
    $self->_callback ( $self->{_browse2cmd}, $index, $value );
    $self->Popdown;
    return $value;
}

sub state ( $self, $state = undef ) {
    $self->_set_state ($state) if defined($state);
    return $self->{_state};
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args          = @args;
        my $choices       = delete $args{-choices};
        my $has_listcmd   = exists $args{-listcmd};
        my $listcmd       = delete $args{-listcmd};
        my $has_browsecmd = exists $args{-browsecmd};
        my $browsecmd     = delete $args{-browsecmd};
        my $state         = delete $args{-state};
        my $variable      = delete $args{-variable};
        $self->choices ($choices) if defined($choices);
        $self->{_listcmd}   = $listcmd   if $has_listcmd;
        $self->{_browsecmd} = $browsecmd if $has_browsecmd;
        $self->_set_state ($state) if defined($state);
        $self->{_entry}->configure ( -textvariable => $variable ) if defined($variable);
        $self->{_entry}->configure (%args)                        if %args;
        return $self;
    }
    return $self->{_entry}->configure (@args);
}

sub cget ( $self, $option ) {
    return $self->choices          if $option eq '-choices' || $option eq '-options';
    return $self->{_state}         if $option eq '-state';
    return $self->{_listcmd}       if $option eq '-listcmd';
    return $self->{_browsecmd}     if $option eq '-browsecmd' || $option eq '-command';
    return $self->{_browse2cmd}    if $option eq '-browse2cmd';
    return $self->{_listwidth}     if $option eq '-listwidth';
    return $self->{_listheight}    if $option eq '-listheight';
    return $self->{_autolistwidth} if $option eq '-autolistwidth';
    return $self->{_autolimit}     if $option eq '-autolimitheight';
    return $self->{_style}         if $option eq '-style';
    return $self->{_entry}->cget ('-label')        if $option eq '-label';
    return $self->{_entry}->cget ('-labelPack')    if $option eq '-labelPack';
    return $self->{_entry}->cget ('-textvariable') if $option eq '-variable';
    return $self->{_entry}->cget ($option);
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_entry}->$method (@args);
}

sub DESTROY ($self) { return }

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -font -listwidth -listheight -listcmd -autolistwidth -autolimitheight -browsecmd -browse2cmd -choices -state -arrowimage -variable -colorstate -command -options -label -labelPack )
);

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk::Tk86::Widget::configure ($self)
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
