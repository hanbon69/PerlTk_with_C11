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
                my $next = $widget ? $widget->focusNext : undef;
                Tk86::invoke ( 'tk::TabToWindow', $next )
                    if defined($next) && length($next);
            }
            elsif ( $action eq 'FocusPrev' ) {
                my $prev = $widget ? $widget->focusPrev : undef;
                Tk86::invoke ( 'tk::TabToWindow', $prev )
                    if defined($prev) && length($prev);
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
    Tk86::new                 ();
    Tk86::resetAfterCallbacks ();
    Tk86::resetFileEvents     ();
    my $self = bless {
        _path         => '.',
        _command      => [],
        _destroyed    => 0,
        _child_counts => {},
        _children     => {},
        _images       => {},
    }, $class;
    if ( defined($0) && length($0) && $0 ne '-' && $0 !~ /\A-/ ) {
        my $name = $0;
        $name =~ s{.*[/\\]}{};
        $name =~ s/\.[^.]*\z//;
        if ( length($name) ) {
            require Tk86::Tk;
            Tk86::Tk->appname ($name);
        }
    }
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
    for my $option (qw(-popover -popanchor -overanchor)) {
        $self->{_exposed_options}{$option} = delete $args{$option}
            if exists $args{$option};
    }
    $self->{_exposed_options}{-foreground} = $foreground if $has_foreground;
    $self->{_exposed_options}{-foreground} //= '#000000';
    $self->title    ( $args{-title} )    if exists $args{-title};
    $self->geometry ( $args{-geometry} ) if exists $args{-geometry};
    $DISPATCH_MW = $self;
    weaken ($DISPATCH_MW);
    $self->InitBindings;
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

sub cget ( $self, $option ) {
    return $self->title if $option eq '-title';
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        return $self->{_exposed_options}{-foreground} // '#000000';
    }
    return $self->SUPER::cget ($option);
}

sub _custom_option_meta ( $self, $option ) {
    if ( $option eq '-title' ) {
        my $class = eval { Tk86::invoke ( 'winfo', 'class', '.' ) } // 'Tk';
        return ( undef, undef, $class );
    }
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        return ( 'foreground', 'Foreground', '#000000' );
    }
    return ( undef, undef, undef )
        if $option eq '-popover' || $option eq '-popanchor' || $option eq '-overanchor';
    return;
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

sub FindMenu ( $self, $char = undef ) {
    return $self->_find_menu_child ($char);
}

sub command ( $self, @args ) {
    $self->{_command} = $args[0] if @args;
    return $self->{_command};
}

sub CmdLine ($self) {
    return $self->command;
}

sub apply_command_line ($self) {
    unless ( ref( $self->{_command} ) eq 'ARRAY' && @{ $self->{_command} } ) {
        $self->{_command} = [ $0, @ARGV ];
    }
    return $self;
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
    return $self;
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
    return $self;
}

sub title ( $self, @args ) {
    croak ("cannot set a title on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'title', '.', @args );
}

sub geometry ( $self, @args ) {
    croak ("cannot set geometry on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'geometry', '.', @args );
}

sub wmAttributes ( $self, @args ) {
    croak ("cannot call wm attributes on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'attributes', '.', @args );
}

sub wmManage ($self) {
    croak ("cannot manage a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'manage', '.' );
}

sub wmForget ($self) {
    croak ("cannot forget a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'forget', '.' );
}

sub wmStackorder ( $self, @args ) {
    croak ("cannot query stack order on a destroyed window") if $self->{_destroyed};
    return Tk86::splitList ( Tk86::invoke ( 'wm', 'stackorder', '.', @args ) );
}

sub wmIconphoto ( $self, @args ) {
    croak ("cannot set iconphoto on a destroyed window") if $self->{_destroyed};
    return Tk86::invoke ( 'wm', 'iconphoto', '.', map { Tk86::Widget::_tcl_value ($_) } @args );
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

sub inactive ( $self, $milliseconds = undef ) {
    require Tk86::Tk;
    return Tk86::Tk->inactive ($milliseconds);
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
    return $self;
}

sub updateIdletasks ($self) {
    croak        ("cannot update a destroyed window") if $self->{_destroyed};
    Tk86::invoke ( 'update', 'idletasks' );
    return $self;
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
