package Tk86::BrowseEntry;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86           ();
use Tk86::Button   ();
use Tk86::LabEntry ();
use Tk86::Ev       ();
use Tk86::Scrolled ();
use Tk86::Toplevel ();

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
    my $arrowimage    = delete $args{-arrowimage};

    my %label_options;
    my %label_map = (
        -labelFont       => '-font',
        -labelForeground => '-foreground',
        -labelBackground => '-background',
    );
    for my $key ( keys %label_map ) {
        $label_options{ $label_map{$key} } = delete $args{$key}
            if exists $args{$key};
    }
    delete $args{-buttontakefocus};
    delete $args{-colorstate};

    my $self      = $class->_create ( $parent, 'frame', 'browseEntry' );
    my %entryArgs = %args;
    $entryArgs{-label}     = $label     if defined($label);
    $entryArgs{-labelPack} = $labelPack if defined($labelPack);
    my $entry = Tk86::LabEntry->new ( $self, %entryArgs );
    if ( my $label_widget = $entry->Subwidget ('label') ) {
        $label_widget->configure (%label_options) if %label_options;
    }
    my $arrow = Tk86::Button->new ( $self, -text => 'v', -width => 2 );
    $arrow->pack ( -side => 'right', -padx => 1 );
    $entry->pack ( -side => 'right', -expand => 1, -fill => 'x' );

    my $top = Tk86::Toplevel->new (
        $self,
        -bd     => 2,
        -relief => ( $style eq 'MSWin32' ? 'solid' : 'raised' ),
    );
    $top->overrideredirect (1);
    $top->withdraw;
    my $sl = Tk86::Scrolled->new ( $top, 'Listbox', -selectmode => 'browse', -scrollbars => 'e' );

    if ( $style eq 'MSWin32' && $^O eq 'MSWin32' ) {
        $sl->configure ( -background => 'SystemWindow', -relief => 'flat' );
    }
    my $list = $sl->Subwidget ('scrolled');
    $sl->Advertise    ( listbox => $list );
    $sl->pack         ( -expand => 1, -fill => 'both' );
    $arrow->configure ( -image => $arrowimage, -text => '' ) if defined($arrowimage);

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
    $self->{_arrowimage}    = $arrowimage;
    $self->{_label_options} = \%label_options;
    $self->{_popped}        = 0;
    $self->{_state}         = $state;
    $arrow->configure ( -command => sub { $self->BtnDown } );
    $self->_set_state ($state);
    $self->_bind_listbox;
    $self->choices ($choices) if ref($choices) eq 'ARRAY';
    return $self;
}

sub _set_state ( $self, $state ) {
    $self->{_state} = $state;
    $self->{_entry}->configure ( -state => $state );
    $self->{_arrow}->configure ( -state => $state eq 'disabled' ? 'disabled' : 'normal' );
    return;
}

sub _bind_listbox ($self) {
    my $list = $self->{_listbox} // return;
    $list->bind (
        '<ButtonRelease-1>',
        [
            sub { my ( $widget, $x, $y ) = @_; $self->ListboxRelease ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $list->bind (
        '<Motion>',
        [
            sub { my ( $widget, $x, $y ) = @_; return $self->_listbox_motion ( $x, $y ) },
            Tk86::Ev->new ('x'),
            Tk86::Ev->new ('y')
        ]
    );
    $list->bind ( '<Return>', sub { $self->LbChoose } );
    $list->bind ( '<Escape>', sub { $self->LbClose } );
    $self->{_arrow}->bind ( '<space>', sub { $self->BtnDown } );
    return;
}

sub _listbox_motion ( $self, $x = undef, $y = undef ) {
    return unless ( $self->{_style} // 'unix' ) eq 'MSWin32';
    my $list = $self->{_listbox} or return;
    if ( !defined($y) ) {
        my $event = $list->XEvent or return;
        $y = $event->y;
    }
    my $index = $list->nearest ($y);
    return unless defined($index);
    $list->selectionClear ( 0, 'end' );
    $list->selectionSet   ($index);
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
        $self->_limit_height if $self->{_autolimit};
    }
    return [ $self->{_listbox}->get ( 0, 'end' ) ];
}

sub insert ( $self, @args ) {
    $self->{_listbox}->insert (@args);
    $self->_limit_height if $self->{_autolimit};
    return $self;
}

sub delete ( $self, @args ) {
    $self->{_listbox}->delete (@args);
    $self->_limit_height if $self->{_autolimit};
    return $self;
}

sub _limit_height ($self) {
    my $count = $self->{_listbox}->Size;
    my $rows  = $count > 10 ? 10 : $count;
    $rows = 1 if $rows < 1;
    $self->{_listbox}->configure ( -height => $rows );
    return;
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
    my $list  = $self->{_listbox};
    my $top   = $self->{_top};
    my $x     = $self->winfoRootx;
    my $y     = $self->winfoRooty + $self->Height + 2;
    my $style = $self->{_style} // 'unix';
    if ( $style eq 'MSWin32' ) {
        my $inner = eval { $self->{_entry}->Subwidget ('entry') } // $self->{_entry};
        $x = $inner->winfoRootx;
        $y = $self->{_arrow}->winfoRooty + $self->{_arrow}->Height;
    }
    $self->_limit_height if $self->{_autolimit};
    my $width        = $self->{_listwidth}  // $self->Width;
    my $height       = $self->{_listheight} // $list->ReqHeight + 4;
    my $screenWidth  = Tk86::invoke ( 'winfo', 'screenwidth',  $self->{_path} );
    my $screenHeight = Tk86::invoke ( 'winfo', 'screenheight', $self->{_path} );

    if ( $self->{_autolistwidth} ) {
        my $required = $list->ReqWidth + 8;
        $width = $required if $required > $width;
    }
    $width = $screenWidth - 4            if $width > $screenWidth;
    $x     = $screenWidth - $width       if $x + $width > $screenWidth;
    $y     = $self->winfoRooty - $height if $y + $height > $screenHeight;
    my $current = $self->{_entry}->get;
    if ( defined($current) && length($current) ) {
        my @values = $list->get ( 0, 'end' );
        for my $index ( 0 .. $#values ) {
            next unless $values[$index] eq $current;
            $list->selectionClear ( 0, 'end' );
            $list->selectionSet   ($index);
            $list->see            ($index);
            last;
        }
    }
    $top->geometry ( sprintf( '%dx%d+%d+%d', $width, $height, $x, $y ) );
    $top->deiconify;
    $top->lift;
    $self->{_grab_save} = $self->grabSave;
    eval { $self->grabGlobal };
    $self->{_popped} = 1;
    return;
}

sub Popdown ($self) {
    return unless $self->{_popped};
    eval { $self->grabRelease };
    if ( my $restore = delete $self->{_grab_save} ) {
        $restore-> ();
    }
    $self->{_top}->withdraw;
    $self->{_popped} = 0;
    return;
}

sub LbClose ($self) {
    $self->{_listbox}->selectionClear ( 0, 'end' );
    $self->Popdown;
    return;
}

sub ListboxRelease ( $self, $x, $y ) {
    my $list = $self->{_listbox};
    return $self->LbClose
        if !defined($x)
        || !defined($y)
        || $x < 0
        || $y < 0
        || $x > $list->Width
        || $y > $list->Height;
    my $index = $list->nearest ($y);
    return $self->LbChoose ($index);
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
    $index = $list->Index ($index) if $index =~ /\A\d+\z/ && $index > $list->Size - 1;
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
        my %args    = @args;
        my $choices = delete $args{-choices};
        my $options = delete $args{-options};
        $choices = $options if !defined($choices) && defined($options);
        my $has_listcmd    = exists $args{-listcmd};
        my $listcmd        = delete $args{-listcmd};
        my $has_browsecmd  = exists $args{-browsecmd} || exists $args{-command};
        my $browsecmd      = delete $args{-browsecmd} // delete $args{-command};
        my $has_browse2cmd = exists $args{-browse2cmd};
        my $browse2cmd     = delete $args{-browse2cmd};
        my $state          = delete $args{-state};
        my $variable       = delete $args{-variable};
        my $arrowimage     = delete $args{-arrowimage};
        my $style          = delete $args{-style};
        my $listwidth      = delete $args{-listwidth};
        my $listheight     = delete $args{-listheight};
        my $autolimit      = delete $args{-autolimitheight};
        my $autowidth      = delete $args{-autolistwidth};
        my %label_changes;
        my %label_map = (
            -labelFont       => '-font',
            -labelForeground => '-foreground',
            -labelBackground => '-background',
        );

        for my $key ( keys %label_map ) {
            $label_changes{ $label_map{$key} } = delete $args{$key}
                if exists $args{$key};
        }
        if (%label_changes) {
            $self->{_label_options}{$_} = $label_changes{$_}
                for keys %label_changes;
            if ( my $label_widget = $self->{_entry}->Subwidget ('label') ) {
                $label_widget->configure (%label_changes);
            }
        }
        $self->choices ($choices) if defined($choices);
        $self->{_listcmd}    = $listcmd    if $has_listcmd;
        $self->{_browsecmd}  = $browsecmd  if $has_browsecmd;
        $self->{_browse2cmd} = $browse2cmd if $has_browse2cmd;
        $self->{_state}      = $state      if defined($state);
        $self->_set_state ($state) if defined($state);
        $self->{_style}         = $style      if defined($style);
        $self->{_listwidth}     = $listwidth  if defined($listwidth);
        $self->{_listheight}    = $listheight if defined($listheight);
        $self->{_autolimit}     = $autolimit  if defined($autolimit);
        $self->{_autolistwidth} = $autowidth  if defined($autowidth);

        if ( defined($arrowimage) ) {
            $self->{_arrowimage} = $arrowimage;
            $self->{_arrow}->configure ( -image => $arrowimage, -text => '' );
        }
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
    return $self->{_arrowimage}    if $option eq '-arrowimage';

    if ( $option eq '-labelFont' ) {
        return $self->{_label_options}{-font};
    }
    if ( $option eq '-labelForeground' ) {
        return $self->{_label_options}{-foreground};
    }
    if ( $option eq '-labelBackground' ) {
        return $self->{_label_options}{-background};
    }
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

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -font -listwidth -listheight -listcmd -autolistwidth -autolimitheight -browsecmd -browse2cmd -choices -state -arrowimage -variable -colorstate -command -options -label -labelPack -labelFont -labelForeground -labelBackground )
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
