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

sub LabEntryWidget { return 'LabEntry' }
sub ButtonWidget   { return 'Button' }
sub ListboxWidget  { return 'Listbox' }

my %META = (
    '-font'            => [ 'font',            'Font',            undef ],
    '-listwidth'       => [ 'listWidth',       'ListWidth',       undef ],
    '-listheight'      => [ 'listHeight',      'ListHeight',      undef ],
    '-listcmd'         => [ 'listCmd',         'ListCmd',         undef ],
    '-autolistwidth'   => [ 'autoListWidth',   'AutoListWidth',   undef ],
    '-autolimitheight' => [ 'autoLimitHeight', 'AutoLimitHeight', 0 ],
    '-browsecmd'       => [ 'browseCmd',       'BrowseCmd',       undef ],
    '-browse2cmd'      => [ 'browse2Cmd',      'Browse2Cmd',      undef ],
    '-command'         => [ 'browseCmd',       'BrowseCmd',       undef ],
    '-choices'         => [ 'choices',         'Choices',         undef ],
    '-options'         => [ 'choices',         'Choices',         undef ],
    '-state'           => [ 'state',           'State',           'normal' ],
    '-arrowimage'      => [ 'arrowImage',      'ArrowImage',      undef ],
    '-variable'        => [ 'textvariable',    'Variable',        undef ],
    '-colorstate'      => [ 'colorState',      'ColorState',      undef ],
    '-label'           => [ 'label',           'Label',           undef ],
    '-labelPack'       => [ 'labelPack',       'LabelPack',       undef ],
    '-buttontakefocus' => [ 'buttonTakefocus', 'ButtonTakefocus', 1 ],
    '-style'           => [ 'style',           'Style',           'unix' ],
    '-labelFont'       => [ 'labelFont',       'LabelFont',       undef ],
    '-labelForeground' => [ 'labelForeground', 'LabelForeground', undef ],
    '-labelBackground' => [ 'labelBackground', 'LabelBackground', undef ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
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
    my $choices       = delete $args{-choices} // delete $args{-options};
    my $listcmd       = delete $args{-listcmd};
    my $browsecmd     = delete $args{-browsecmd} // delete $args{-command};
    my $browse2cmd    = delete $args{-browse2cmd};
    my $state         = delete $args{-state} // 'normal';
    my $style         = delete $args{-style} // 'unix';
    my $listwidth     = delete $args{-listwidth};
    my $listheight    = delete $args{-listheight};
    my $autolistwidth = delete $args{-autolistwidth};
    my $autolimit =
        exists $args{-autolimitheight}
        ? delete $args{-autolimitheight}
        : 0;
    my $label      = delete $args{-label};
    my $labelPack  = delete $args{-labelPack};
    my $arrowimage = delete $args{-arrowimage};
    my $colorstate = exists $args{-colorstate} ? delete $args{-colorstate} : undef;
    my $buttontakefocus =
        exists $args{-buttontakefocus}
        ? delete $args{-buttontakefocus}
        : 1;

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

    my $self = $class->_create ( $parent, 'frame', 'browseEntry' );
    $self->{_base_background} = eval { $self->cget ('-background') } // '#d9d9d9';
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

    $self->{_entry}           = $entry;
    $self->{_arrow}           = $arrow;
    $self->{_top}             = $top;
    $self->{_scrolled}        = $sl;
    $self->{_listbox}         = $list;
    $self->{_listcmd}         = $listcmd;
    $self->{_browsecmd}       = $browsecmd;
    $self->{_browse2cmd}      = $browse2cmd;
    $self->{_listwidth}       = $listwidth;
    $self->{_listheight}      = $listheight;
    $self->{_autolistwidth}   = $autolistwidth;
    $self->{_autolimit}       = $autolimit;
    $self->{_style}           = $style;
    $self->{_arrowimage}      = $arrowimage;
    $self->{_colorstate}      = $colorstate;
    $self->{_buttontakefocus} = $buttontakefocus;
    $self->{_label_options}   = \%label_options;
    $self->{_popped}          = 0;
    $self->{_state}           = $state;
    $self->_propagate_color_options ( '-background', '-foreground' );

    if (   %label_options
        && defined( $self->{_entry} )
        && defined( $self->{_entry}->Subwidget ('label') ) )
    {
        $self->{_entry}->Subwidget ('label')->configure (%label_options);
    }
    $arrow->configure ( -command   => sub { $self->BtnDown } );
    $arrow->configure ( -takefocus => $buttontakefocus );
    $self->_set_state ($state);
    $self->SetBindings;
    $self->choices ($choices) if ref($choices) eq 'ARRAY';
    return $self;
}

sub _set_state ( $self, $state ) {
    $self->{_state} = $state;
    $self->{_entry}->configure ( -state => $state );
    $self->{_arrow}->configure ( -state => $state eq 'disabled' ? 'disabled' : 'normal' );
    if ( $self->{_colorstate} ) {
        my $inner = eval { $self->{_entry}->Subwidget ('entry') } // $self->{_entry};
        my $color =
            $state eq 'normal'
            ? 'gray95'
            : ( $self->{_base_background} // 'lightgray' );
        eval { $inner->configure ( -background => $color ); 1 };
    }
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
    $list->bind ( '<Return>', sub { $self->Return ($list) } );
    $list->bind ( '<Escape>', sub { $self->LbClose } );
    $self->{_arrow}->bind ( '<space>', sub { $self->space; return } );
    return;
}

sub SetBindings ($self) {
    $self->_require_alive;
    $self->bindtags ( [ $self->PathName, 'Tk86::BrowseEntry', $self->toplevel->PathName, 'all' ] );
    $self->_bind_listbox;
    $self->{_top}->bind   ( '<ButtonRelease-1>', sub { $self->ButtonHack; return } );
    $self->{_arrow}->bind ( '<space>',           sub { $self->space;      return } );
    $self->bind ( '<1>', sub { $self->BtnDown; return } );
    return $self;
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
        my $variable = eval { $self->{_entry}->cget ('-textvariable') };
        my $return_value;
        if ( ref($variable) eq 'SCALAR' ) {
            my $old     = $$variable;
            my %present = map { defined($_) ? ( $_ => 1 ) : () } @{$values};
            if ( defined($old) && !$present{$old} && @{$values} && defined( $values->[0] ) ) {
                $$variable = $values->[0];
            }
            $return_value = $$variable;
        }
        else {
            $return_value = @{$values} ? $values->[0] : undef;
        }
        $self->_limit_height   if $self->{_autolimit};
        $self->updateListWidth if $self->{_autolistwidth};
        return $return_value;
    }
    my @choices = $self->{_listbox}->get ( 0, 'end' );
    return Tk86::list_result ( \@choices );
}

sub insert ( $self, @args ) {
    $self->{_listbox}->insert (@args);
    $self->_limit_height if $self->{_autolimit};
    $self->updateListWidth ( @args[ 1 .. $#args ] )
        if $self->{_autolistwidth} && @args > 1;
    return;
}

sub delete ( $self, @args ) {
    $self->{_listbox}->delete (@args);
    $self->_limit_height   if $self->{_autolimit};
    $self->updateListWidth if $self->{_autolistwidth};
    return;
}

sub limitheight ( $self, $choices_number = undef ) {
    $choices_number = $self->{_listbox}->Size unless defined($choices_number);
    $choices_number = 10 if $choices_number > 10;
    if ( $choices_number > 0 ) {
        $self->{_listheight} = $choices_number;
        $self->{_listbox}->configure ( -height => $choices_number );
    }
    return [];
}

sub _limit_height ($self) {
    return $self->limitheight;
}

sub _max {
    my $max = shift;
    for my $val (@_) {
        $max = $val if $max < $val;
    }
    return $max;
}

sub shrinkwrap ( $self, $size = undef ) {
    unless ( defined($size) ) {
        $size = _max ( map { length($_) } $self->get ( 0, 'end' ) ) || 0;
    }
    $self->configure ( -width => $size );
    $self->{_listbox}->configure ( -width => $size );
    return;
}

sub updateListWidth ( $self, @items ) {
    @items = $self->get ( 0, 'end' ) unless @items;
    my $font      = eval { $self->cget ('-font') };
    my $max_width = 0;
    for my $item (@items) {
        my $width = length( defined($item) ? $item : '' ) * 8;
        if ( defined($font) && length($font) ) {
            $width = eval { $self->fontMeasure ( $font, $item ) } // $width;
        }
        $max_width = $width if $width > $max_width;
    }
    if ( $max_width > 20 ) {
        return $self->configure ( -listwidth => $max_width + 32 );
    }
    return '';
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
    eval { $self->{_entry}->focus };
    $self->{_grab_save} = $self->grabSave;
    eval { $self->grabGlobal };
    $self->{_popped}    = 1;
    $self->{_BE_popped} = 1;
    return;
}

sub Popdown ($self) {
    if ( $self->{_popped} ) {
        eval { $self->grabRelease };
        if ( my $restore = delete $self->{_grab_save} ) {
            $restore-> ();
        }
        $self->{_top}->withdraw;
        $self->{_popped}    = 0;
        $self->{_BE_popped} = 0;
    }
    return 0;
}

sub LbClose ($self) {
    $self->{_listbox}->selectionClear ( 0, 'end' );
    return $self->Popdown;
}

sub ListboxRelease ( $self, $x, $y ) {
    my $list = $self->{_listbox};
    $self->ButtonHack;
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
        $self->{_button_hack}   = 0;
        $self->{_BE_buttonHack} = 0;
        return 0;
    }
    $self->PopupChoices;
    $self->{_button_hack}   = 1;
    $self->{_BE_buttonHack} = 1;
    return 1;
}

sub ButtonHack ($self) {
    if ( $self->{_button_hack} ) {
        my $button = $self->{_arrow};
        if ( $button && $button->Exists && $button->{_button_down} ) {
            $button->butUp;
        }
    }
    return '';
}

sub space ($self) {
    $self->BtnDown;
    $self->{_savefocus} = $self->focusCurrent;
    my $slistbox = $self->Subwidget ('slistbox');
    eval { $slistbox->focus if $slistbox };
    return;
}

sub Return ( $self, $list = undef ) {
    $list //= $self->{_listbox};
    my @selected = eval { $list->curselection };
    return $self->LbChoose ( $selected[0] );
}

sub LbIndex ( $self, $flag = undef ) {
    my @selected = $self->{_listbox}->curselection;
    if (@selected) {
        return int( $selected[0] );
    }
    return undef if defined($flag) && $flag eq 'emptyOK';
    return 0;
}

sub LbCopySelection ($self) {
    my $index = $self->LbIndex;
    if ( defined $index ) {
        $self->{_cur_index} = $index;
        my ($value) = $self->{_listbox}->get ($index);
        my $entry = $self->{_entry};
        $entry->delete ( 0, 'end' );
        $entry->insert ( 0, $value );
        $self->Popdown if $self->{_popped};
    }
    return $self->Popdown;
}

sub _set_edit_state ( $self, $state ) {
    return $self->_set_state ($state);
}

sub LbChoose ( $self, @args ) {
    if ( @args >= 2 ) {
        my ( $x, $y ) = @args[ 0, 1 ];
        my $list = $self->{_listbox};
        if (   $x < 0
            || $y < 0
            || $x > $list->Width
            || $y > $list->Height )
        {
            return $self->LbClose;
        }
        $self->LbCopySelection;
        my $value = $self->{_entry}->get;
        $self->_callback ( $self->{_browsecmd}, $value );
        return $self->_callback ( $self->{_browse2cmd}, $self->LbIndex );
    }
    my $list  = $self->{_listbox};
    my $index = @args ? $args[0] : undef;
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
    if ( defined($state) ) {
        $self->_set_state ($state);
        return '';
    }
    return $self->{_state};
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args    = @args;
        my @colors  = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
        my $choices = delete $args{-choices};
        my $options = delete $args{-options};
        $choices = $options if !defined($choices) && defined($options);
        my $has_listcmd     = exists $args{-listcmd};
        my $listcmd         = delete $args{-listcmd};
        my $has_browsecmd   = exists $args{-browsecmd} || exists $args{-command};
        my $browsecmd       = delete $args{-browsecmd} // delete $args{-command};
        my $has_browse2cmd  = exists $args{-browse2cmd};
        my $browse2cmd      = delete $args{-browse2cmd};
        my $state           = delete $args{-state};
        my $variable        = delete $args{-variable};
        my $arrowimage      = delete $args{-arrowimage};
        my $style           = delete $args{-style};
        my $listwidth       = delete $args{-listwidth};
        my $listheight      = delete $args{-listheight};
        my $autolimit       = delete $args{-autolimitheight};
        my $autowidth       = delete $args{-autolistwidth};
        my $colorstate      = delete $args{-colorstate};
        my $buttontakefocus = delete $args{-buttontakefocus};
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
        $self->{_style}     = $style     if defined($style);
        $self->{_listwidth} = $listwidth if defined($listwidth);

        if ( defined($listheight) ) {
            $self->{_listheight} = $listheight;
            $self->{_listbox}->configure ( -height => $listheight );
        }
        $self->{_autolimit}     = $autolimit if defined($autolimit);
        $self->{_autolistwidth} = $autowidth if defined($autowidth);
        if ( defined($colorstate) ) {
            $self->{_colorstate} = $colorstate;
            $self->_set_state ( $self->{_state} );
        }
        if ( defined($buttontakefocus) ) {
            $self->{_buttontakefocus} = $buttontakefocus;
            $self->{_arrow}->configure ( -takefocus => $buttontakefocus );
        }

        if ( defined($arrowimage) ) {
            $self->{_arrowimage} = $arrowimage;
            $self->{_arrow}->configure ( -image => $arrowimage, -text => '' );
        }
        $self->{_entry}->configure ( -textvariable => $variable ) if defined($variable);
        $self->{_entry}->configure (%args)                        if %args;
        $self->_propagate_color_options (@colors) if @colors;
        return $self;
    }
    return $self->{_entry}->configure (@args);
}

sub cget ( $self, $option ) {
    return $self->choices            if $option eq '-choices' || $option eq '-options';
    return $self->{_state}           if $option eq '-state';
    return $self->{_listcmd}         if $option eq '-listcmd';
    return $self->{_browsecmd}       if $option eq '-browsecmd' || $option eq '-command';
    return $self->{_browse2cmd}      if $option eq '-browse2cmd';
    return $self->{_listwidth}       if $option eq '-listwidth';
    return $self->{_listheight}      if $option eq '-listheight';
    return $self->{_autolistwidth}   if $option eq '-autolistwidth';
    return $self->{_autolimit}       if $option eq '-autolimitheight';
    return $self->{_style}           if $option eq '-style';
    return $self->{_arrowimage}      if $option eq '-arrowimage';
    return $self->{_colorstate}      if $option eq '-colorstate';
    return $self->{_buttontakefocus} if $option eq '-buttontakefocus';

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
    qw( -font -listwidth -listheight -listcmd -autolistwidth -autolimitheight -browsecmd -browse2cmd -choices -state -arrowimage -variable -colorstate -buttontakefocus -command -options -label -labelPack -labelFont -labelForeground -labelBackground -style )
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
        return [];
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
        if ($@) {
            return undef if $@ =~ /unknown option/;
            die $@;
        }
        return $value;
    };
}

1;
