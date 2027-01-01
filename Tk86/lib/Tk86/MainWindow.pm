package Tk86::MainWindow;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Widget';
use Scalar::Util qw(weaken);
use Tk86         ();
use Tk86::Wm     ();

my @WINDOWS;
our $DISPATCH_MW;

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
    '-title'               => [ undef,                 undef,                 undef ],
    '-use'                 => [ 'use',                 'Use',                 '' ],
    '-visual'              => [ 'visual',              'Visual',              '' ],
    '-width'               => [ 'width',               'Width',               0 ],
);

my %OPTION_ALIAS = (
    '-bd' => '-borderwidth',
    '-bg' => '-background',
    '-fg' => '-foreground',
);

my @ROW_ORDER = qw(
    -background -bd -bg -borderwidth -class -colormap -container -cursor
    -fg -foreground -height -highlightbackground -highlightcolor
    -highlightthickness -menu -overanchor -padx -pady -popanchor -popover
    -relief -screen -takefocus -title -use -visual -width
);

sub _ensure_mainwindow_dispatch ($mw) {
    my $existing = eval { Tk86::invoke ( 'info', 'commands', '::tk86MainWindowAction' ) };
    return if defined($existing) && length($existing);
    my $command = Tk86::callback (
        sub {
            my ( $command_name, $action, $path, @args ) = @_;
            my $root = $DISPATCH_MW;
            $root = $mw unless defined($root) && eval { $root->Exists };
            my $widget = $root ? $root->_find_widget ($path) : undef;
            my $target = $widget || $root;
            if ( $action eq 'FocusNext' ) {
                my $next = $widget    ? eval { $widget->getNextFocus } : undef;
                my $path = ref($next) ? $next->PathName                : $next;
                Tk86::invoke ( 'tk::TabToWindow', $path )
                    if defined($path) && length($path);
            }
            elsif ( $action eq 'FocusPrev' ) {
                my $prev = $widget    ? eval { $widget->getPrevFocus } : undef;
                my $path = ref($prev) ? $prev->PathName                : $prev;
                Tk86::invoke ( 'tk::TabToWindow', $path )
                    if defined($path) && length($path);
            }
            elsif ( $action eq 'TraverseToMenu' ) {
                $target->TraverseToMenu ( $args[0] )
                    if $target && defined( $args[0] ) && length( $args[0] );
            }
            elsif ( $action eq 'FirstMenu' ) {
                $target->FirstMenu if $target;
            }
            return '';
        }
    );
    Tk86::invoke ( 'rename', $command, '::tk86MainWindowAction' );
    return;
}

sub new ( $class, %args ) {
    Tk86::new ();
    if ( defined &Tk86::CmdLine::CreateArgs ) {
        my $cmd_args = eval { Tk86::CmdLine->CreateArgs };
        if ( ref($cmd_args) eq 'HASH' ) {
            for my $key ( keys %{$cmd_args} ) {
                $args{$key} = $cmd_args->{$key} unless exists $args{$key};
            }
        }
    }
    Tk86::resetAfterCallbacks ();
    Tk86::resetFileEvents     ();
    require Tk86::Tk;
    my $script_name;
    if ( defined($0) && length($0) && $0 ne '-' && $0 !~ /\A-/ ) {
        my $name = $0;
        $name =~ s{.*[/\\]}{};
        $name =~ s/\.[^.]*\z//;
        if ( length($name) ) {
            $script_name = $name;
            Tk86::Tk->appname ($name);
        }
    }
    my $default_class = defined($script_name) ? ucfirst($script_name) : '';
    if ( !length($default_class) ) {
        my $app = Tk86::Tk->appname;
        $default_class = defined($app) && length($app) ? ucfirst($app) : 'Tk';
    }
    my $class_name = delete $args{-class};
    my $virtual_class =
        defined($class_name) && length($class_name) ? ucfirst($class_name) : $default_class;
    my $name_arg = delete $args{-name};
    my $screen   = delete $args{-screen};
    my %creation;
    for my $option (qw(-colormap -container -use -visual)) {
        $creation{$option} = delete $args{$option} if exists $args{$option};
    }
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
    $args{-highlightcolor} = 'Black'
        unless exists $args{-highlightcolor} || exists $args{-highlightColor};
    my $self = bless {
        _path         => '.',
        _command      => [],
        _destroyed    => 0,
        _child_counts => {},
        _children     => {},
        _images       => {},
        _tk86_class   => $virtual_class,
    }, $class;
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    $self->{_exposed_options}{-foreground} = $foreground if $has_foreground;
    $self->{_exposed_options}{-foreground} //= 'Black';
    $self->{_exposed_options}{$_} = $creation{$_} for keys %creation;
    my $actual_screen = defined($screen) ? $screen : $ENV{DISPLAY};

    if ( !defined($actual_screen) || !length($actual_screen) ) {
        $actual_screen = eval { Tk86::invoke ( 'winfo', 'screen', '.' ) } // '';
        $actual_screen =~ s/\.\d+\z//;
    }
    $self->{_tk86_screen} = $actual_screen;
    if ( defined($name_arg) && length($name_arg) ) {
        Tk86::Tk->appname ($name_arg);
    }
    $self->SUPER::configure (%args) if %args;
    $self->title            ( defined($title) ? $title : $virtual_class );
    $self->geometry         ($geometry) if defined $geometry;
    $self->bindtags         ( [ ref($self), '.', 'all' ] );
    $DISPATCH_MW = $self;
    weaken ($DISPATCH_MW);
    $self->InitBindings;
    $self->apply_command_line;
    push @WINDOWS, $self;
    weaken ( $WINDOWS[-1] );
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

sub class ($self) {
    return $self->{_tk86_class} // 'Tk';
}

sub winfo ( $self, $subcommand, @args ) {
    return $self->class if defined($subcommand) && $subcommand eq 'class';
    return $self->SUPER::winfo ( $subcommand, @args );
}

sub _winfo_value ( $self, $subcommand, @args ) {
    return $self->class if defined($subcommand) && $subcommand eq 'class';
    return $self->SUPER::_winfo_value ( $subcommand, @args );
}

sub cget ( $self, $option ) {
    my $canonical = $OPTION_ALIAS{$option} // $option;
    return $self->title if $canonical eq '-title';
    if ( $canonical eq '-foreground' ) {
        return $self->{_exposed_options}{-foreground} // 'Black';
    }
    return $self->class if $canonical eq '-class';
    if ( $canonical eq '-screen' ) {
        return $self->{_tk86_screen} if defined $self->{_tk86_screen};
    }
    if ( $canonical =~ /\A-(?:colormap|container|use|visual)\z/
        && exists $self->{_exposed_options}{$canonical} )
    {
        my $value = $self->{_exposed_options}{$canonical};
        return undef
            if defined($value)
            && !ref($value)
            && $value eq ''
            && $canonical ne '-container';
        return $value;
    }
    my $value = $self->SUPER::cget ($canonical);
    if (   defined($value)
        && !ref($value)
        && $value eq ''
        && $canonical =~ /\A-(?:colormap|cursor|menu|use|visual)\z/ )
    {
        return undef;
    }
    return $value;
}

sub _custom_option_meta ( $self, $option ) {
    my $canonical = $OPTION_ALIAS{$option} // $option;
    if ( my $meta = $NATIVE_META{$canonical} ) {
        my ( $db, $class, $default ) = @{$meta};
        $default = $self->class if $canonical eq '-title';
        return ( $db, $class, $default );
    }
    return ( undef, undef, undef )
        if $canonical eq '-popover'
        || $canonical eq '-popanchor'
        || $canonical eq '-overanchor';
    return;
}

sub _mainwindow_row ( $self, $option ) {
    my $canonical = $OPTION_ALIAS{$option} // $option;
    my ( $db, $class, $default ) = @{ $NATIVE_META{$canonical} };
    $default = $self->class if $canonical eq '-title';
    my $value = eval { $self->cget ($canonical) };
    $value = $self->{_exposed_options}{$canonical} if $@;
    return [ $option, $db, $class, $default, $value ];
}

sub _custom_option_row ( $self, $option ) {
    return unless defined($option);
    my $canonical = $OPTION_ALIAS{$option} // $option;
    if ( exists $NATIVE_META{$canonical} ) {
        if ( $option eq '-bd' || $option eq '-bg' ) {
            return $self->_mainwindow_row ($canonical);
        }
        return $self->_mainwindow_row ($option);
    }
    return $self->SUPER::_custom_option_row ($option);
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my @out  = map { $self->_mainwindow_row ($_) } @ROW_ORDER;
    my %seen = map { $_->[0] => 1 } @out;
    for my $row (@rows) {
        next unless ref($row) eq 'ARRAY' && defined $row->[0];
        push @out, $row unless $seen{ $row->[0] }++;
    }
    return @out;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -title -foreground -fg -popover -popanchor -overanchor ) );

sub name ($self) {
    require Tk86::Tk;
    return Tk86::Tk->appname;
}

sub Existing {
    my @live;
    for my $window (@WINDOWS) {
        next unless defined($window) && $window->Exists;
        push @live, $window;
    }
    @WINDOWS = ();
    for my $window (@live) {
        push @WINDOWS, $window;
        weaken ( $WINDOWS[-1] );
    }
    return @live;
}

sub Menubar ( $self, @args ) {
    return $self->_menubar (@args);
}

sub FindMenu ( $self, $char = undef ) {
    return $self->_find_menu_child ($char);
}

sub command ( $self, @args ) {
    if (@args) {
        $self->{_command} = $args[0];
        return;
    }
    return $self->{_command};
}

sub CmdLine ($self) {
    return $self->command;
}

sub apply_command_line ($self) {
    if ( defined &Tk86::CmdLine::apply_current ) {
        return Tk86::CmdLine::apply_current ($self);
    }
    unless ( ref( $self->{_command} ) eq 'ARRAY' && @{ $self->{_command} } ) {
        $self->{_command} = [ $0, @ARGV ];
    }
    return;
}

sub InitBindings ($self) {
    _ensure_mainwindow_dispatch ($self);
    $self->bindAll  ( '<Tab>', '::tk86MainWindowAction FocusNext %W' );
    $self->eventAdd ( '<<LeftTab>>', '<Shift-Tab>' );
    eval { $self->eventAdd ( '<<LeftTab>>', '<ISO_Left_Tab>' ) };
    eval { $self->eventAdd ( '<<LeftTab>>', '<hpBackTab>' ) };
    $self->bindAll ( '<<LeftTab>>', '::tk86MainWindowAction FocusPrev %W' );
    my $system = $self->windowingsystem;
    if ( $system eq 'x11' ) {
        $self->eventAdd ( '<<Cut>>',
            '<Control-Key-x>', '<Lock-Control-Key-X>', '<Key-F20>', '<Meta-Key-w>' );
        $self->eventAdd (
            '<<Copy>>', '<Control-Key-c>', '<Lock-Control-Key-C>', '<Key-F16>',
            '<Control-Key-w>'
        );
        $self->eventAdd (
            '<<Paste>>', '<Control-Key-v>', '<Lock-Control-Key-V>', '<Key-F18>',
            '<Control-Key-y>'
        );
        $self->eventAdd ( '<<PasteSelection>>', '<ButtonRelease-2>' );
        $self->eventAdd (
            '<<Undo>>',   '<Control-Key-z>',
            '<Key-Undo>', '<Key-F14>',
            '<Control-Key-underscore>'
        );
        $self->eventAdd ( '<<Redo>>',
            '<Control-Key-y>', '<Shift-Key-Undo>', '<Key-F12>', '<Shift-Key-F14>' );
    }
    elsif ( $system eq 'win32' ) {
        $self->eventAdd ( '<<Cut>>',   '<Control-Key-x>', '<Shift-Key-Delete>' );
        $self->eventAdd ( '<<Copy>>',  '<Control-Key-c>', '<Control-Key-Insert>' );
        $self->eventAdd ( '<<Paste>>', '<Control-Key-v>', '<Shift-Key-Insert>' );
        $self->eventAdd ( '<<Undo>>',  '<Control-Key-z>' );
        $self->eventAdd ( '<<Redo>>',  '<Control-Key-y>' );
    }
    elsif ( $system eq 'aqua' ) {
        $self->eventAdd ( '<<Cut>>',            '<Command-Key-x>', '<Key-F2>' );
        $self->eventAdd ( '<<Copy>>',           '<Command-Key-c>', '<Key-F3>' );
        $self->eventAdd ( '<<Paste>>',          '<Command-Key-v>', '<Key-F4>' );
        $self->eventAdd ( '<<PasteSelection>>', '<ButtonRelease-2>' );
        $self->eventAdd ( '<<Clear>>',          '<Clear>' );
        $self->eventAdd ( '<<Undo>>',           '<Command-Key-z>' );
        $self->eventAdd ( '<<Redo>>',           '<Command-Key-y>' );
    }
    elsif ( $system eq 'classic' ) {
        $self->eventAdd ( '<<Cut>>',            '<Control-Key-x>', '<Key-F2>' );
        $self->eventAdd ( '<<Copy>>',           '<Control-Key-c>', '<Key-F3>' );
        $self->eventAdd ( '<<Paste>>',          '<Control-Key-v>', '<Key-F4>' );
        $self->eventAdd ( '<<PasteSelection>>', '<ButtonRelease-2>' );
        $self->eventAdd ( '<<Clear>>',          '<Clear>' );
        $self->eventAdd ( '<<Undo>>',           '<Control-Key-z>', '<Key-F1>' );
        $self->eventAdd ( '<<Redo>>',           '<Control-Key-Z>' );
    }
    $self->bindAll ( '<Alt-KeyPress>', '::tk86MainWindowAction TraverseToMenu %W %K' );
    $self->bindAll ( '<F10>',          '::tk86MainWindowAction FirstMenu %W' );
    return;
}

sub WMSaveYourself ($self) {
    my $cmd  = $self->command;
    my @args = ref($cmd) eq 'ARRAY' ? @{$cmd} : ( defined($cmd) ? $cmd : () );
    @args = ($0) unless @args;
    my $i = 1;
    while ( $i < @args ) {
        if ( $args[$i] eq '-iconic' ) {
            splice @args, $i, 1;
        }
        elsif ( $args[$i] =~ /^-(geometry|iconposition)$/ ) {
            splice @args, $i, 2;
        }
        else {
            $i++;
        }
    }
    my @ip   = Tk86::splitList ( Tk86::invoke ( 'wm', 'iconposition', '.' ) );
    my $icon = eval { Tk86::invoke ( 'wm', 'iconwindow', '.' ) };
    if ( defined($icon) && length "$icon" ) {
        my $icon_geometry = eval { Tk86::invoke ( 'wm', 'geometry', $icon ) };
        @ip = $icon_geometry =~ /\d+x\d+([+-]\d+)([+-]\d+)/
            if defined($icon_geometry);
    }
    splice @args, 1, 0, '-iconposition' => join( ',', @ip ) if @ip == 2;
    my $state = eval { Tk86::invoke ( 'wm', 'state', '.' ) };
    splice @args, 1, 0, '-iconic' if defined($state) && $state eq 'iconic';
    my $geometry = eval { Tk86::invoke ( 'wm', 'geometry', '.' ) };
    splice @args, 1, 0, '-geometry' => $geometry if defined($geometry);
    $self->command ( [@args] );
    return;
}

sub title ( $self, @args ) {
    croak ("cannot set a title on a destroyed window") if $self->{_destroyed};
    return $self->wm ( 'title', @args );
}

sub geometry ( $self, @args ) {
    croak ("cannot set geometry on a destroyed window") if $self->{_destroyed};
    return $self->wm ( 'geometry', @args );
}

sub wmAttributes ( $self, @args ) {
    croak ("cannot call wm attributes on a destroyed window") if $self->{_destroyed};
    return $self->wm ( 'attributes', @args );
}

sub wmManage ($self) {
    croak ("cannot manage a destroyed window") if $self->{_destroyed};
    return $self->wm ('manage');
}

sub wmForget ($self) {
    croak ("cannot forget a destroyed window") if $self->{_destroyed};
    return $self->wm ('forget');
}

sub wmStackorder ( $self, @args ) {
    croak ("cannot query stack order on a destroyed window") if $self->{_destroyed};
    return $self->wm ( 'stackorder', @args );
}

sub wmIconphoto ( $self, @args ) {
    croak ("cannot set iconphoto on a destroyed window") if $self->{_destroyed};
    return $self->wm ( 'iconphoto', @args );
}

sub tk ( $self, @args ) {
    $self->_require_alive;
    return Tk86::invoke ( 'tk', map { Tk86::Widget::_tcl_value ($_) } @args );
}

sub scaling ( $self, $factor = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->scaling ($factor);
}

sub appname ( $self, $name = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->appname ($name);
}

sub windowingsystem ($self) {
    require Tk86::Tk;
    return Tk86::Tk->windowingsystem;
}

sub inactive ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->inactive (@args);
}

sub useinputmethods ( $self, $value = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->useinputmethods ($value);
}

sub caret ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->caret ( $self->PathName, @args );
}

sub setPalette ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->setPalette (@args);
}

sub messageBox ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->messageBox (%args);
}

sub getOpenFile ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->getOpenFile (%args);
}

sub getSaveFile ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->getSaveFile (%args);
}

sub chooseDirectory ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->chooseDirectory (%args);
}

sub chooseColor ( $self, %args ) {
    require Tk86::Tk;
    $args{-parent} //= $self->PathName;
    return Tk86::Tk->chooseColor (%args);
}

sub dialog ( $self, @args ) {
    require Tk86::Tk;
    return Tk86::Tk->dialog ( $self->PathName, @args );
}

sub update ($self) {
    croak        ("cannot update a destroyed window") if $self->{_destroyed};
    Tk86::invoke ('update');
    return;
}

sub updateIdletasks ($self) {
    croak        ("cannot update a destroyed window") if $self->{_destroyed};
    Tk86::invoke ( 'update', 'idletasks' );
    return;
}

sub mainLoop ($self) {
    croak          ("cannot run the event loop for a destroyed window") if $self->{_destroyed};
    Tk86::mainLoop ();
    return $self;
}

sub destroy ($self) {
    return if $self->{_destroyed} || $self->{_destroying};
    $self->{_destroying} = 1;
    my $ok = eval { Tk86::invoke ( 'destroy', '.' ); 1 };
    if ( !$ok ) {
        my $error = $@;
        $self->{_destroying} = 0;
        croak ($error);
    }
    $self->_run_on_destroy_tree;
    $self->_clear_callbacks;
    $self->_clear_variables;
    Tk86::destroy ();
    $self->{_destroying} = 0;
    $self->_mark_destroyed;
    $_->{_destroyed} = 1 for values %{ $self->{_images} };
    %{ $self->{_children} } = ();
    %{ $self->{_images} }   = ();
    return;
}

Tk86::Wm::install_methods (__PACKAGE__);

1;
