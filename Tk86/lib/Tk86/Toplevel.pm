package Tk86::Toplevel;
use v5.44;
use utf8;
use parent 'Tk86::Widget';
use Carp ();
use Tk86 ();

my %WM_METHODS = map { $_ => $_ } qw(
    aspect client colormap command deiconify focusmodel frame geometry group
    iconbitmap iconify iconimage iconmask iconname iconphoto iconwindow maxsize
    minsize overrideredirect positionfrom resizable sizefrom stackorder state
    title transient withdraw wrapper
);

my %NATIVE_META = (
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         0 ],
    '-class'               => [ 'class',               'Class',               'Toplevel' ],
    '-colormap'            => [ 'colormap',            'Colormap',            '' ],
    '-container'           => [ 'container',           'Container',           0 ],
    '-cursor'              => [ 'cursor',              'Cursor',              '' ],
    '-fg'                  => [ 'foreground',          'Foreground',          'Black' ],
    '-foreground'          => [ 'foreground',          'Foreground',          'Black' ],
    '-height'              => [ 'height',              'Height',              0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  0 ],
    '-menu'                => [ 'menu',                'Menu',                '' ],
    '-overanchor'          => [ undef,                 undef,                 undef ],
    '-padx'                => [ 'padX',                'Pad',                 0 ],
    '-pady'                => [ 'padY',                'Pad',                 0 ],
    '-popanchor'           => [ undef,                 undef,                 undef ],
    '-popover'             => [ undef,                 undef,                 undef ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-screen'              => [ 'screen',              'Screen',              '' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           0 ],
    '-title'               => [ undef,                 undef,                 'Toplevel' ],
    '-use'                 => [ 'use',                 'Use',                 '' ],
    '-visual'              => [ 'visual',              'Visual',              '' ],
    '-width'               => [ 'width',               'Width',               0 ],
);

sub _toplevel_tk84_enabled ($class) {
    my $name = ref($class) || $class;
    return $name eq 'Tk86::Toplevel';
}

sub _toplevel_tk84_native_meta ($class) {
    return \%NATIVE_META;
}

sub _toplevel_tk84_meta {
    my ($self) = @_;
    return $self->_toplevel_tk84_enabled ? $self->_toplevel_tk84_native_meta : undef;
}

sub _custom_option_row ( $self, $option ) {
    my $meta = $self->_toplevel_tk84_meta;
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
    my $meta = $self->_toplevel_tk84_meta;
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

sub CreateOptions {
    return ( shift->SUPER::CreateOptions, '-colormap', '-visual', '-container', '-screen', '-use' );
}

sub _fg_call ( $self, $callback, $widget, $detail ) {
    return unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, $widget, $detail );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $self, $widget, $detail );
    }
    if ( ref($callback) && eval { $callback->can ('Call') } ) {
        return $callback->Call ( $self, $widget, $detail );
    }
    if ( !ref($callback) && length($callback) ) {
        return $self->$callback ( $widget, $detail );
    }
    return;
}

sub FG_Create ($self) {
    $self->_require_alive;
    return $self if exists $self->{_fg};
    $self->{_fg}       = 1;
    $self->{_FocusIn}  = {};
    $self->{_FocusOut} = {};
    $self->bind (
        '<FocusIn>',
        sub {
            my ($widget) = @_;
            my $event    = $widget->XEvent;
            my $detail   = defined($event) ? eval { $event->d } // '' : '';
            $self->FG_In ( $widget, $detail );
            return;
        }
    );
    $self->bind (
        '<FocusOut>',
        sub {
            my ($widget) = @_;
            my $event    = $widget->XEvent;
            my $detail   = defined($event) ? eval { $event->d } // '' : '';
            $self->FG_Out ( $widget, $detail );
            return;
        }
    );
    $self->bind (
        '<Destroy>',
        sub {
            my ($widget) = @_;
            $self->FG_Destroy ($widget);
            return;
        }
    );
    $self->OnDestroy ( sub { $self->FG_Destroy; return } );
    return $self;
}

sub FG_BindIn ( $self, $widget, $callback ) {
    Carp::croak ('focus group does not exist') unless exists $self->{_fg};
    $self->{_FocusIn}{$widget} = $callback;
    return $self;
}

sub FG_BindOut ( $self, $widget, $callback ) {
    Carp::croak ('focus group does not exist') unless exists $self->{_fg};
    $self->{_FocusOut}{$widget} = $callback;
    return $self;
}

sub FG_Destroy ( $self, $widget = undef ) {
    if ( defined($widget) && !ref($widget) ) {
        return $self unless $widget eq $self->PathName;
        $widget = $self;
    }
    if ( !defined($widget) || $self == $widget ) {
        delete @{$self}{qw(_fg _focus _FocusOut _FocusIn)};
    }
    else {
        delete $self->{_focus}
            if exists $self->{_focus}
            && ref( $self->{_focus} )
            && ref($widget)
            && $self->{_focus} == $widget;
        delete $self->{_FocusIn}{$widget};
        delete $self->{_FocusOut}{$widget};
    }
    return $self;
}

sub FG_In ( $self, $widget, $detail = undef ) {
    if (   exists $self->{_focus}
        && ref( $self->{_focus} )
        && ref($widget)
        && $self->{_focus} == $widget )
    {
        return $self;
    }
    $self->{_focus} = $widget;
    $self->_fg_call ( $self->{_FocusIn}{$widget}, $widget, $detail )
        if exists $self->{_FocusIn}{$widget};
    return $self;
}

sub FG_Out ( $self, $widget, $detail = undef ) {
    $detail //= '';
    return $self
        if $detail ne 'NotifyNonlinear' && $detail ne 'NotifyNonlinearVirtual';
    return $self unless exists $self->{_FocusOut}{$widget};
    $self->_fg_call ( $self->{_FocusOut}{$widget}, $widget, $detail );
    delete $self->{_focus};
    return $self;
}

sub Menubar ( $self, @args ) {
    return $self->_menubar (@args);
}

sub FindMenu ( $self, $char = undef ) {
    return $self->_find_menu_child ($char);
}

sub Icon ( $self, %args ) {
    $self->_require_alive;
    my $icon  = eval { $self->iconwindow };
    my $state = eval { $self->state } // 'normal';
    if ( defined($icon) && !ref($icon) && length "$icon" ) {
        my $resolved = $self->Widget ($icon);
        $icon = $resolved if defined($resolved);
    }
    if ( defined($state) && $state ne 'withdrawn' ) {
        $self->withdraw;
        $self->update;
    }
    unless ( defined($icon) && ref($icon) && $icon->isa ('Tk86::Toplevel') ) {
        require Tk86::Label;
        $icon = Tk86::Toplevel->new ( $self, -borderwidth => 0, -class => 'Icon' );
        $icon->withdraw;
        my $label = Tk86::Label->new ($icon);
        $label->pack ( -expand => 1, -fill => 'both' );
        $icon->{_icon_label} = $label;
        $self->iconwindow ($icon);
        $self->update;
    }
    my $label = $icon->{_icon_label} // ( ( $icon->children )[0] );
    $self->iconimage  ( $args{-image} ) if exists $args{-image};
    $label->configure (%args)           if %args && $label;
    $icon->idletasks;
    $icon->geometry ( $icon->ReqWidth . 'x' . $icon->ReqHeight );
    $icon->update;
    $self->deiconify if defined($state) && $state eq 'normal';
    $self->iconify   if defined($state) && $state eq 'iconic';
    return $icon;
}

sub menu ( $self, @args ) {
    $self->_require_alive;
    my $menu = eval { $self->cget ('-menu') };
    if ( !defined($menu) || !length "$menu" ) {
        $menu = $self->SUPER::menu;
        $self->configure ( -menu => $menu );
    }
    elsif ( !ref($menu) ) {
        my $resolved = $self->Widget ($menu);
        $menu = $resolved if defined($resolved);
    }
    $menu->configure (@args) if @args && ref($menu) && $menu->can ('configure');
    return $menu;
}

sub new ( $class, $parent, %args ) {
    my $title    = delete $args{-title};
    my $geometry = delete $args{-geometry};
    my $foreground;
    my $has_foreground = 0;
    if ( exists $args{-foreground} ) {
        $foreground     = delete $args{-foreground};
        $has_foreground = 1;
    }
    if ( exists $args{-fg} ) {
        $foreground     = delete $args{-fg};
        $has_foreground = 1;
    }
    my %popup;
    for my $option (qw(-popover -popanchor -overanchor)) {
        $popup{$option} = delete $args{$option} if exists $args{$option};
    }
    my $tk84 = $class->_toplevel_tk84_enabled;
    if ($tk84) {
        $args{-highlightcolor} = 'Black' unless exists $args{-highlightcolor};
    }
    my $self = $class->_create ( $parent, 'toplevel', 'toplevel', %args );
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    $self->_exposed_option_set ( -foreground => $foreground )
        if $has_foreground;
    $self->{_exposed_options}{-foreground} //= $tk84 ? 'Black' : '#000000';
    my $default_title = Tk86::invoke ( 'winfo', 'class', $self->{_path} );
    $self->title    ( defined($title) ? $title : $default_title );
    $self->geometry ($geometry) if defined($geometry);
    return $self;
}

sub configure ( $self, @args ) {
    if ( !@args || @args == 1 || @args % 2 ) {
        return $self->SUPER::configure (@args);
    }
    my %args           = @args;
    my $has_title      = exists $args{-title};
    my $title          = delete $args{-title} if $has_title;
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
    my $result = %args ? $self->SUPER::configure (%args) : $self;
    $self->_exposed_option_set ( -foreground => $foreground )
        if $has_foreground;
    $self->title ($title) if $has_title;
    return $result;
}

sub cget ( $self, $option ) {
    return $self->title if $option eq '-title';
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        return $self->{_exposed_options}{-foreground}
            // ( $self->_toplevel_tk84_enabled ? 'Black' : '#000000' );
    }
    my $value = $self->SUPER::cget ($option);
    if (   $self->_toplevel_tk84_enabled
        && defined($value)
        && !ref($value)
        && $value eq ''
        && $option =~ /\A-(?:colormap|cursor|menu|screen|use|visual)\z/ )
    {
        return undef;
    }
    return $value;
}

sub title ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'wm', 'title', $self->{_path}, @args );
}

sub geometry ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'wm', 'geometry', $self->{_path}, @args );
}

sub wmAttributes ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'wm', 'attributes', $self->{_path}, @args );
}

my %WM_LIST_QUERY = map { $_ => 1 } qw(stackorder iconposition client colormapwindows grid);

sub wm ( $self, @args ) {
    $self->_require_alive;
    my $subcommand = shift @args;
    my $result     = Tk86::invoke_list ( 'wm', $subcommand, $self->{_path},
        map { Tk86::Widget::_tcl_value ($_) } @args );
    if ( defined($subcommand) && $WM_LIST_QUERY{$subcommand} ) {
        return Tk86::list_result ($result);
    }
    return $result;
}

sub wmManage ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'wm', 'manage', $self->{_path} );
}

sub wmForget ($self) {
    $self->_require_alive;
    return Tk86::invoke ( 'wm', 'forget', $self->{_path} );
}

sub wmStackorder ( $self, @args ) {
    $self->_require_alive;
    return Tk86::splitList (
        Tk86::invoke (
            'wm', 'stackorder', $self->{_path}, map { Tk86::Widget::_tcl_value ($_) } @args
        )
    );
}

sub wmIconphoto ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'wm', 'iconphoto', $self->{_path},
        map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub safeGrab ($self) {
    return $self unless $self->Exists;
    $self->updateIdletasks;
    my $ok = eval { Tk86::invoke ( 'grab', $self->{_path} ); 1 };
    return $self if $ok;
    eval { Tk86::invoke ('update') };
    eval { Tk86::invoke ( 'grab', $self->{_path} ) };
    return $self;
}

sub safeGrabRelease ($self) {
    eval { Tk86::invoke ( 'grab', 'release', $self->{_path} ) } if $self->Exists;
    return $self;
}

sub protocol ( $self, $name, $callback = undef ) {
    $self->_require_alive;
    my $callbacks = $self->{_protocol_callbacks} //= {};
    if ( !defined($callback) ) {
        return $callbacks->{$name}[1] if $callbacks->{$name};
        return Tk86::invoke ( 'wm', 'protocol', $self->{_path}, $name );
    }
    my $command =
        ref($callback) eq 'CODE'
        ? Tk86::callback ($callback)
        : $callback;
    my $ok = eval {
        Tk86::invoke ( 'wm', 'protocol', $self->{_path}, $name, $command );
        1;
    };
    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($command) if ref($callback) eq 'CODE';
        croak ($error);
    }
    if ( my $old = delete $callbacks->{$name} ) {
        $self->_delete_callback ( $old->[0] );
    }
    if ( ref($callback) eq 'CODE' ) {
        $callbacks->{$name} = [ $command, $callback ];
    }
    return;
}

sub _clear_callbacks ($self) {
    my $callbacks = delete $self->{_protocol_callbacks} // {};
    $self->_delete_callback ( $_->[0] ) for values %{$callbacks};
    return $self->SUPER::_clear_callbacks;
}

sub _dispatch ( $self, $method, @args ) {
    if ( exists $WM_METHODS{$method} ) {
        $self->_require_alive;
        return Tk86::invoke ( 'wm', $WM_METHODS{$method}, $self->{_path},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

sub update ($self) {
    $self->_require_alive;
    Tk86::invoke ('update');
    return $self;
}

sub updateIdletasks ($self) {
    $self->_require_alive;
    Tk86::invoke ( 'update', 'idletasks' );
    return $self;
}

Tk86::Wm::install_methods (__PACKAGE__);

1;

sub _custom_option_meta ( $self, $option ) {
    if ( $option eq '-title' ) {
        my $class = eval { Tk86::invoke ( 'winfo', 'class', $self->{_path} ) } // 'Toplevel';
        return ( undef, undef, $class );
    }
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        my $default = $self->_toplevel_tk84_enabled ? 'Black' : '#000000';
        return ( 'foreground', 'Foreground', $default );
    }
    if ( $option eq '-popover' || $option eq '-popanchor' || $option eq '-overanchor' ) {
        return ( undef, undef, undef );
    }
    return;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -popover -popanchor -overanchor -title -foreground -fg ) );
