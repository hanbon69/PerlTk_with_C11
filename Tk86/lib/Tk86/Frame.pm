package Tk86::Frame;
use v5.44;
use Carp;
use parent 'Tk86::Widget';
use Tk86     ();
use Tk86::Ev ();

my @LABEL_DELEGATE_NAMES = qw(
    Activebackground Activeforeground Anchor Background Bitmap Borderwidth Compound
    Cursor Disabledforeground Font Foreground Height Highlightbackground
    Highlightcolor Highlightthickness Image Justify Padx Pady Relief State
    Takefocus Underline Width Wraplength
);
my %LABEL_DELEGATE = map { ( "-label$_" => '-' . lcfirst($_) ) } @LABEL_DELEGATE_NAMES;

my %NATIVE_META = (
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         0 ],
    '-class'               => [ 'class',               'Class',               'Frame' ],
    '-colormap'            => [ 'colormap',            'Colormap',            '' ],
    '-container'           => [ 'container',           'Container',           0 ],
    '-cursor'              => [ 'cursor',              'Cursor',              '' ],
    '-fg'                  => [ 'foreground',          'Foreground',          'Black' ],
    '-foreground'          => [ 'foreground',          'Foreground',          'Black' ],
    '-height'              => [ 'height',              'Height',              0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  0 ],
    '-label'               => [ undef,                 undef,                 undef ],
    '-labelPack'           => [ undef,                 undef,                 undef ],
    '-labelVariable'       => [ undef,                 undef,                 undef ],
    '-padx'                => [ 'padX',                'Pad',                 0 ],
    '-pady'                => [ 'padY',                'Pad',                 0 ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           0 ],
    '-visual'              => [ 'visual',              'Visual',              '' ],
    '-width'               => [ 'width',               'Width',               0 ],
);

sub _frame_base_meta { return \%NATIVE_META }

sub _frame_tk84_meta {
    my ($self) = @_;
    return \%NATIVE_META if ref($self) eq 'Tk86::Frame';
    return undef;
}

sub _custom_option_row ( $self, $option ) {
    my $meta = $self->_frame_tk84_meta;
    if (   $meta
        && exists $meta->{$option}
        && $option !~ /\A-(?:bd|bg)\z/ )
    {
        my ( $db, $class, $default ) = @{ $meta->{$option} };
        my $value = eval { $self->cget ($option) };
        $value = $self->{_exposed_options}{$option} if $@;
        return [ $option, $db, $class, $default, $value ];
    }
    return $self->SUPER::_custom_option_row ($option);
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my $meta = $self->_frame_tk84_meta;
    if ($meta) {
        for my $row (@rows) {
            next unless ref($row) eq 'ARRAY' && defined( $row->[0] );
            my $option = $row->[0];
            if ( $option eq '-bd' ) {
                my $value = eval { $self->cget ('-borderwidth') };
                $row = [ '-bd', 'borderWidth', 'BorderWidth', $meta->{'-borderwidth'}[2], $value ];
            }
            elsif ( $option eq '-bg' ) {
                my $value = eval { $self->cget ('-background') };
                $row = [ '-bg', 'background', 'Background', $meta->{'-background'}[2], $value ];
            }
            elsif ( exists $meta->{$option} ) {
                my ( $db, $class, $default ) = @{ $meta->{$option} };
                my $value = eval { $self->cget ($option) };
                $value = $self->{_exposed_options}{$option} if $@;
                $row   = [ $option, $db, $class, $default, $value ];
            }
        }
    }
    return $self->SUPER::_merge_custom_option_rows (@rows);
}

sub _frame_native_foreground { return 0 }

sub _frame_new ( $class, $parent, $command, $path_name, %args ) {
    my $label          = delete $args{-label};
    my $label_variable = delete $args{-labelVariable};
    my $label_pack     = delete $args{-labelPack};
    my %label_delegates;
    for my $option ( keys %LABEL_DELEGATE ) {
        $label_delegates{$option} = delete $args{$option} if exists $args{$option};
    }
    my $native_foreground = $class->can ('_frame_native_foreground')
        && $class->_frame_native_foreground;
    my $foreground;
    my $has_foreground = 0;
    if ($native_foreground) {
        if ( exists $args{-fg} ) {
            my $fg = delete $args{-fg};
            $args{-foreground} = $fg unless exists $args{-foreground};
        }
    }
    else {
        if ( exists $args{-foreground} ) {
            $foreground     = delete $args{-foreground};
            $has_foreground = 1;
        }
        if ( exists $args{-fg} ) {
            $foreground     = delete $args{-fg};
            $has_foreground = 1;
        }
    }
    my $self = $class->_create ( $parent, $command, $path_name, %args );
    if ( !$native_foreground ) {
        $self->_exposed_option_set ( -foreground => $foreground )
            if $has_foreground;
        $self->{_exposed_options}{-foreground} //= '#000000';
    }
    $self->labelVariable ($label_variable) if defined($label_variable);
    if (%label_delegates) {
        my $label_widget = $self->_label_widget;
        for my $option ( keys %label_delegates ) {
            $label_widget->configure ( $LABEL_DELEGATE{$option} => $label_delegates{$option} );
        }
    }
    if ( defined($label_pack) ) {
        $self->labelPack ($label_pack);
    }
    elsif ( defined($label) || defined($label_variable) || %label_delegates ) {
        $self->labelPack ( [ -side => 'top' ] );
    }
    $self->label ($label) if defined($label);
    return $self;
}

sub new ( $class, $parent, %args ) {
    if ( $class eq 'Tk86::Frame' ) {
        $args{-foreground} = 'Black'
            unless exists $args{-foreground} || exists $args{-fg};
        $args{-highlightcolor} = 'Black' unless exists $args{-highlightcolor};
    }
    return $class->_frame_new ( $parent, 'frame', 'frame', %args );
}

sub ConfigDelegate ( $cw, $name, @skip ) {
    require Tk86::Configure;
    my $sw = $cw->Subwidget ($name);
    return unless $sw;
    my %skip = map { $_ => 1 } @skip;
    my @specs;
    my $direct = $cw->isa ('Tk86::Derived') ? 0 : 1;
    $cw->{_frame_config_delegate} //= {} if $direct;
    for my $row ( $sw->configure ) {
        my @info = @{$row};
        next if @info == 2;
        my $source_option = $info[0];
        next unless defined $source_option;
        next if $skip{$source_option};
        my $option = $source_option;
        $option =~ s/^-(.*)/-$name\u$1/;
        if ($direct) {
            $cw->{_frame_config_delegate}{$option} = {
                widget  => $sw,
                option  => $source_option,
                db      => $info[1],
                class   => $info[2],
                default => $info[3],
            };
            next;
        }
        $info[0] = Tk86::Configure->new ( $sw, $source_option );
        pop @info;
        push @specs, $option => \@info;
    }
    $cw->ConfigSpecs (@specs) if !$direct && @specs;
    return;
}

sub CreateOptions {
    return ( shift->SUPER::CreateOptions, '-colormap', '-visual', '-container' );
}

sub autoLabel { 1 }

sub FindMenu ( $self, $char = undef ) {
    return $self->_find_menu_child ($char);
}

sub freeze_on_map ($self) {
    $self->_require_alive;
    unless ( Tk86::invoke ( 'bind', 'Freeze', '<Map>' ) ) {
        $self->bindClass (
            'Freeze', '<Map>',
            [
                sub {
                    my ( $command, $path ) = @_;
                    my $widget = $self->MainWindow->_find_widget ($path);
                    eval { $widget->packPropagate (0) } if $widget;
                    return;
                },
                Tk86::Ev->new ('W'),
            ]
        );
    }
    $self->AddBindTag ('Freeze');
    return $self;
}

sub queuePack ($self) {
    $self->_require_alive;
    unless ( $self->{pack_pending} ) {
        $self->{pack_pending} = 1;
        $self->afterIdle (
            sub {
                delete $self->{pack_pending};
                $self->_layout_scrollbars if $self->Exists;
                return;
            }
        );
    }
    return $self;
}

sub packscrollbars ($self) {
    $self->_require_alive;
    $self->_layout_scrollbars;
    return $self;
}

sub sbset ( $self, $scrollbar, $reference, @args ) {
    $self->_require_alive;
    return $self unless blessed ($scrollbar);
    $scrollbar->set (@args);
    if ( @args == 2 && ref($reference) eq 'SCALAR' ) {
        my $needed = $scrollbar->Needed;
        if ( !defined( ${$reference} ) || $needed != ${$reference} ) {
            ${$reference} = $needed;
            $self->queuePack;
        }
    }
    return $self;
}

sub Default ( $self, $name, $widget ) {
    confess 'No name' unless defined($name);
    croak 'No widget' unless defined($widget);
    $self->{_default_widget} = $widget;
    $self->Delegates ( DEFAULT => $widget );
    $widget->pack    ( -expand => 1, -fill => 'both' ) unless $widget->manager;
    $self->Advertise ( $name, $widget );
    return $self;
}

sub _frame_default_widget ($self) {
    my $widget = $self->{_default_widget};
    return $widget if ref($widget) && eval { $widget->Exists };
    return;
}

sub _frame_default_option_widget ( $self, $option ) {
    return unless defined($option) && length($option);
    return if $option =~ /\A-(?:label(?:Pack|Variable)?|scrollbars|background|bg|foreground|fg)\z/i;
    my $widget = $self->_frame_default_widget or return;
    my $row    = eval { $widget->configure ($option) };
    return unless ref($row) eq 'ARRAY' && @{$row};
    return unless defined $row->[0]    && lc( $row->[0] ) eq lc($option);
    return $widget;
}

sub _frame_config_delegate_row ( $self, $option ) {
    my $delegate = $self->{_frame_config_delegate}{$option} or return;
    my $value    = eval { $delegate->{widget}->cget ( $delegate->{option} ) };
    return [ $option, $delegate->{db}, $delegate->{class}, $delegate->{default}, $value, ];
}

sub bind ( $self, @args ) {
    if ( my $widget = $self->{_default_widget} ) {
        return $widget->bind (@args);
    }
    return $self->SUPER::bind (@args);
}

sub focus ($self) {
    if ( my $widget = $self->{_default_widget} ) {
        return $widget->focus;
    }
    return $self->SUPER::focus;
}

sub menu ( $self, @args ) {
    if ( my $widget = $self->{_default_widget} ) {
        return $widget->menu (@args);
    }
    return $self->SUPER::menu (@args);
}

sub selection ( $self, @args ) {
    if ( my $widget = $self->{_default_widget} ) {
        return $widget->selection (@args) if $widget->can ('selection');
        return $widget->_dispatch ( 'selection', @args );
    }
    return $self->_dispatch ( 'selection', @args );
}

sub Menubar ( $self, @args ) {
    $self->_require_alive;
    my $menu = $self->{_menubar};
    if ( !defined($menu) ) {
        $menu = $self->Menu ( -type => 'menubar', @args );
        $self->{_menubar} = $menu;
    }
    elsif (@args) {
        $menu->configure (@args) if $menu->can ('configure');
    }
    $self->Advertise ( 'menubar' => $menu );
    return $menu;
}

sub _label_widget ($self) {
    my $label = $self->Subwidget ('label');
    return $label if $label;
    require Tk86::Label;
    my %args = ( -text => '' );
    $args{-textvariable} = $self->{_label_variable} if $self->{_label_variable};
    $label = Tk86::Label->new ( $self, %args );
    $self->Advertise ( 'label' => $label );
    return $label;
}

sub labelVariable ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_label_variable} = $value;
        $self->_label_widget->configure ( -textvariable => $value );
    }
    return $self->{_label_variable};
}

sub label ( $self, $value = undef ) {
    if ( defined($value) ) {
        my $label = $self->_label_widget;
        if ( $self->{_label_variable} ) {
            ${ $self->{_label_variable} } = $value;
            $label->configure ( -textvariable => $self->{_label_variable} );
        }
        else {
            $label->configure ( -text => $value );
        }
        $self->{_label_text} = $value;
    }
    return $self->{_label_variable}
        ? ${ $self->{_label_variable} }
        : $self->{_label_text};
}

sub labelPack ( $self, $value = undef ) {
    my $label = $self->_label_widget;
    if ( defined($value) ) {
        if ( ref($value) eq 'ARRAY' && @{$value} ) {
            my %pack = @{$value};
            $pack{-side} //= 'top';
            $pack{-fill} //= ( $pack{-side} =~ /top|bottom/ ? 'x' : 'y' );
            $label->pack (%pack);
        }
        elsif ( ref($value) eq 'ARRAY' ) {
            $label->packForget if $label->Exists;
        }
    }
    my @info = eval { $label->packInfo };
    return wantarray ? @info : \@info;
}

sub AddScrollbars ( $self, $widget ) {
    croak ('AddScrollbars requires a widget') unless blessed ($widget);
    my %options = map { $_->[0] => $_ } $widget->configure;
    my $has_x   = exists $options{'-xscrollcommand'};
    my $has_y   = exists $options{'-yscrollcommand'};
    return 0 unless $has_x || $has_y;

    require Tk86::Scrollbar;
    my $scrollbar = 'Tk86::Scrollbar';
    my $xsb =
          $has_x
        ? $scrollbar->new ( $self, -orient => 'horizontal', -command => [ 'xview', $widget ] )
        : undef;
    my $ysb =
          $has_y
        ? $scrollbar->new ( $self, -orient => 'vertical', -command => [ 'yview', $widget ] )
        : undef;

    my $corner = Tk86::Frame->new ( $self, -bd => 0, -highlightthickness => 0 );
    $self->{_corner}             = $corner;
    $self->{_scrollbars_widget}  = $widget;
    $self->{_xscrollbar}         = $xsb;
    $self->{_yscrollbar}         = $ysb;
    $self->{_scrollbars}         = ( $xsb ? 's' : '' ) . ( $ysb ? 'w' : '' );
    $self->{_scrollbars_default} = $self->{_scrollbars};
    $self->{_needed}             = { x => 1, y => 1 };
    $self->{_in_layout}          = 0;

    $self->Advertise ( 'scrolled'   => $widget );
    $self->Advertise ( 'xscrollbar' => $xsb ) if $xsb;
    $self->Advertise ( 'yscrollbar' => $ysb ) if $ysb;
    $self->Advertise ( 'corner'     => $corner );
    $self->_layout_scrollbars;
    my $specs = $self->ConfigSpecs;
    return $specs;
}

sub _scrollbar_set ( $self, $axis, @args ) {
    my $scrollbar = $axis eq 'x' ? $self->{_xscrollbar} : $self->{_yscrollbar};
    Tk86::invoke ( $scrollbar->PathName, 'set', @args );
    my ( $first, $last ) = @args;
    my $needed = 1;
    if ( defined($first) && defined($last) && $first <= 0 && $last >= 1 ) {
        $needed = 0;
    }
    $self->{_needed}{$axis} = $needed;
    $self->_apply_scrollbar_visibility unless $self->{_in_layout};
    $self->_place_corner               unless $self->{_in_layout};
    return;
}

sub _pack_scrollbar ( $self, $axis ) {
    my $option = $self->{_scrollbars} // '';
    if ( $axis eq 'x' ) {
        $self->{_xscrollbar}->pack (
            -side => ( $option =~ /n/ ? 'top' : 'bottom' ),
            -fill => 'x'
        );
    }
    else {
        $self->{_yscrollbar}->pack (
            -side => ( $option =~ /w/ ? 'left' : 'right' ),
            -fill => 'y'
        );
    }
    return;
}

sub _apply_scrollbar_visibility ($self) {
    return if $self->{_in_layout};
    my $option     = $self->{_scrollbars} // '';
    my $horizontal = $option =~ /[ns]/;
    my $vertical   = $option =~ /[ew]/;
    my $autohide   = $option =~ /o/;
    for my $spec ( [ 'x', $horizontal, $self->{_xscrollbar} ],
        [ 'y', $vertical, $self->{_yscrollbar} ] )
    {
        my ( $axis, $enabled, $scrollbar ) = @{$spec};
        next unless $enabled && $scrollbar;
        my $wanted  = !$autohide || $self->{_needed}{$axis};
        my $managed = $scrollbar->manager;
        if ($wanted) {
            $self->_pack_scrollbar ($axis) if ( $managed // '' ) ne 'pack';
        }
        elsif ( ( $managed // '' ) eq 'pack' ) {
            $self->_forget_scrollbar ($scrollbar);
        }
    }
    return;
}

sub _forget_scrollbar ( $self, $scrollbar ) {
    Tk86::invoke ( 'pack', 'forget', $scrollbar->PathName );
    return;
}

sub _place_corner ($self) {
    my $corner = $self->{_corner} // return;
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    if (   !$xsb
        || !$ysb
        || ( $xsb->manager // '' ) ne 'pack'
        || ( $ysb->manager // '' ) ne 'pack' )
    {
        Tk86::invoke ( 'place', 'forget', $corner->PathName )
            if ( $corner->manager // '' ) eq 'place';
        return;
    }
    my $option = $self->{_scrollbars} // '';
    my $width  = $ysb->ReqWidth  || $ysb->Width  || 1;
    my $height = $xsb->ReqHeight || $xsb->Height || 1;
    my %place  = (
        -in     => $self,
        -width  => $width,
        -height => $height,
    );
    if ( $option =~ /n/ ) {
        $place{-rely} = 0;
        $place{-y}    = 0;
    }
    else {
        $place{-rely} = 1;
        $place{-y}    = -$height;
    }
    if ( $option =~ /w/ ) {
        $place{-relx} = 0;
        $place{-x} = 0;
    }
    else {
        $place{-relx} = 1;
        $place{-x} = -$width;
    }
    $corner->place (%place);
    $corner->lift;
    return;
}

sub _layout_scrollbars ($self) {
    my $widget = $self->{_scrollbars_widget} or return;
    my $xsb    = $self->{_xscrollbar};
    my $ysb    = $self->{_yscrollbar};
    my $option = $self->{_scrollbars} // '';
    return unless $xsb || $ysb;

    $self->{_in_layout} = 1;
    $widget->packForget if ( $widget->manager // '' ) eq 'pack';
    $ysb->packForget    if $ysb;
    $xsb->packForget    if $xsb;

    my $autohide = $option =~ /o/;
    if ( $ysb && $option =~ /[ew]/ ) {
        $self->_pack_scrollbar ('y');
        $widget->configure (
            -yscrollcommand => $autohide
            ? sub { $self->_scrollbar_set ( 'y', @_ ) }
            : [ 'set', $ysb ]
        );
    }
    elsif ($ysb) {
        $widget->configure ( -yscrollcommand => '' );
    }
    if ( $xsb && $option =~ /[ns]/ ) {
        $self->_pack_scrollbar ('x');
        $widget->configure (
            -xscrollcommand => $autohide
            ? sub { $self->_scrollbar_set ( 'x', @_ ) }
            : [ 'set', $xsb ]
        );
    }
    elsif ($xsb) {
        $widget->configure ( -xscrollcommand => '' );
    }
    $widget->pack ( -side => 'top', -fill => 'both', -expand => 1 );
    $self->{_in_layout} = 0;
    $self->{_needed}    = { x => 1, y => 1 };
    $self->_apply_scrollbar_visibility;
    $self->_place_corner;
    return;
}

sub scrollbars ( $self, $option = undef ) {
    if ( defined($option) ) {
        croak ('invalid Tk86 scrollbar placement') unless $option =~ /\A[nsweo]*\z/;
        $self->{_scrollbars} = $option;
        $self->_layout_scrollbars;
    }
    return $self->{_scrollbars};
}

sub _label_option_normalize ($option) {
    return '-labelVariable' if defined($option) && lc($option) eq '-labelvariable';
    return '-labelPack'     if defined($option) && lc($option) eq '-labelpack';
    return '-label'         if defined($option) && lc($option) eq '-label';
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = $self->SUPER::configure (@args);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ($native);
        if ( my $delegated = $self->{_frame_config_delegate} ) {
            for my $option ( sort keys %{$delegated} ) {
                my $row = $self->_frame_config_delegate_row ($option);
                push @rows, $row if $row;
            }
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        if ( my $row = $self->_frame_config_delegate_row ( $args[0] ) ) {
            return Tk86::list_result ($row);
        }
        if ( my $default = $self->_frame_default_option_widget ( $args[0] ) ) {
            my $row = eval { $default->configure ( $args[0] ) };
            return $row if ref($row) eq 'ARRAY';
        }
        my $label_option = _label_option_normalize ( $args[0] );
        if ( defined($label_option) ) {
            my $value =
                  $label_option eq '-label'         ? $self->label
                : $label_option eq '-labelVariable' ? $self->labelVariable
                :                                     $self->labelPack;
            return [
                $label_option,
                $label_option =~ s/\A-//r,
                ucfirst( $label_option =~ s/\A-//r ),
                undef, $value
            ];
        }
    }
    if ( @args > 1 && @args % 2 == 0 && !$self->_frame_native_foreground ) {
        my %args           = @args;
        my $has_foreground = 0;
        my $foreground;
        if ( exists $args{-foreground} ) {
            $foreground     = delete $args{-foreground};
            $has_foreground = 1;
        }
        if ( exists $args{-fg} ) {
            $foreground     = delete $args{-fg};
            $has_foreground = 1;
        }
        if ($has_foreground) {
            $self->_exposed_option_set ( -foreground => $foreground );
            @args = %args;
            return $self unless @args;
        }
    }
    if ( @args > 1 && @args % 2 == 0 ) {
        my %args = @args;
        my %label;
        my %label_delegates;
        for my $option ( keys %args ) {
            my $label_option = _label_option_normalize ($option);
            if ( defined($label_option) ) {
                $label{$label_option} = delete $args{$option};
            }
            elsif ( exists $LABEL_DELEGATE{$option} ) {
                $label_delegates{$option} = delete $args{$option};
            }
        }
        if (%label) {
            $self->labelVariable ( $label{-labelVariable} ) if exists $label{-labelVariable};
            $self->labelPack     ( $label{-labelPack} )     if exists $label{-labelPack};
            $self->label         ( $label{-label} )         if exists $label{-label};
            @args = %args;
        }
        if (%label_delegates) {
            my $had_label    = defined $self->Subwidget ('label');
            my $label_widget = $self->_label_widget;
            for my $option ( keys %label_delegates ) {
                $label_widget->configure ( $LABEL_DELEGATE{$option} => $label_delegates{$option} );
            }
            $self->labelPack ( [ -side => 'top' ] ) unless $had_label;
            @args = %args;
        }
        return $self unless @args;
        @args = %args;
    }
    if ( @args == 1 && $args[0] eq '-scrollbars' ) {
        return [ '-scrollbars', 'scrollbars', 'Scrollbars', $self->scrollbars, $self->scrollbars ];
    }
    if ( @args > 1 ) {
        my %args       = @args;
        my $scrollbars = delete $args{-scrollbars};
        if ( !%args && defined($scrollbars) ) {
            $self->scrollbars ($scrollbars);
            return $self;
        }
        my $result = $self->SUPER::configure (%args);
        $self->scrollbars ($scrollbars) if defined($scrollbars);
        return $result;
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    return $self->scrollbars if $option eq '-scrollbars';
    if ( my $delegate = $self->{_frame_config_delegate}{$option} ) {
        return $delegate->{widget}->cget ( $delegate->{option} );
    }
    if ( my $default = $self->_frame_default_option_widget ($option) ) {
        return $default->cget ($option);
    }
    if ( my $target = $LABEL_DELEGATE{$option} ) {
        my $label = $self->Subwidget ('label');
        return $label ? $label->cget ($target) : undef;
    }
    if ( ( $option eq '-foreground' || $option eq '-fg' )
        && !$self->_frame_native_foreground )
    {
        return $self->{_exposed_options}{-foreground} // '#000000';
    }
    my $label_option = _label_option_normalize ($option);
    return $self->label         if defined($label_option) && $label_option eq '-label';
    return $self->labelVariable if defined($label_option) && $label_option eq '-labelVariable';
    return $self->labelPack     if defined($label_option) && $label_option eq '-labelPack';
    my $value = $self->SUPER::cget ($option);
    my $meta  = $self->_frame_tk84_meta;
    if (   $meta
        && exists $meta->{$option}
        && defined($value)
        && !ref($value)
        && $value eq ''
        && $option =~ /\A-(?:cursor|colormap|visual|text|labelwidget)\z/ )
    {
        return undef;
    }
    return $value;
}

sub _custom_option_meta ( $self, $option ) {
    if ( $option eq '-scrollbars' ) {
        return ( 'scrollbars', 'Scrollbars', $self->{_scrollbars_default} // $self->{_scrollbars} );
    }
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        my $default = $self->_frame_tk84_meta ? 'Black' : '#000000';
        return ( 'foreground', 'Foreground', $default );
    }
    if ( my $target = $LABEL_DELEGATE{$option} ) {
        if ( my $label = $self->Subwidget ('label') ) {
            my @row = eval { $label->configure ($target) };
            return @row[ 1 .. 3 ] if @row >= 5;
        }
        my $name = $target =~ s/\A-//r;
        return ( $name, ucfirst($name), undef );
    }
    return;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -scrollbars -label -labelVariable -labelPack -foreground -fg ),
    keys %LABEL_DELEGATE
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
            if ( my $row = $self->_frame_config_delegate_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
            if ( my $default = $self->_frame_default_option_widget ( $args[0] ) ) {
                my $row = eval { $default->configure ( $args[0] ) };
                return Tk86::list_result ($row) if ref($row) eq 'ARRAY';
            }
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            if ( my $delegate = $self->{_frame_config_delegate}{$option} ) {
                $delegate->{widget}->configure ( $delegate->{option} => $value );
                next;
            }
            if ( my $default = $self->_frame_default_option_widget ($option) ) {
                $default->configure ( $option => $value );
                next;
            }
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
