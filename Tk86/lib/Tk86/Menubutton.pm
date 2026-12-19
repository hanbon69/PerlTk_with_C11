package Tk86::Menubutton;
use v5.44;
use utf8;
use parent 'Tk86::Widget';
use Tk86     ();
use Tk86::Ev ();

our $IN_MENUBUTTON;

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    $mw->bindClass ( $class, '<Return>', 'tk::MbPost %W; tk::MenuFirstEntry [%W cget -menu]' );
    return $class;
}

sub new ( $class, $parent, %args ) {
    my $items   = delete $args{-menuitems};
    my $tearoff = delete $args{-tearoff};
    my $menu    = $args{-menu};
    delete $args{-menu}
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');
    my $self = $class->_create ( $parent, 'menubutton', 'menubutton', %args );
    $class->ClassInit ( $self->MainWindow );
    $self->{_menu} = $menu
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');
    $self->configure ( -menu => $menu )
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');

    if ( defined($tearoff) ) {
        $self->menu ( -tearoff => $tearoff );
    }
    elsif ( defined($items) ) {
        $self->menu;
    }
    $self->AddItems ( @{$items} ) if defined($items);
    $self->bind     ( '<Enter>', sub { return $self->Enter } );
    $self->bind     ( '<Leave>', sub { return $self->Leave } );
    $self->bind (
        '<ButtonPress-1>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return $self->ButtonDown ( $x, $y );
            },
            Tk86::Ev->new ('X'),
            Tk86::Ev->new ('Y')
        ]
    );
    $self->bind ( '<ButtonRelease-1>', sub { return $self->ButtonUp } );
    $self->bind (
        '<Motion>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return $self->Motion ( 'up', $x, $y );
            },
            Tk86::Ev->new ('X'),
            Tk86::Ev->new ('Y')
        ]
    );
    $self->bind (
        '<B1-Motion>',
        [
            sub {
                my ( $widget, $x, $y ) = @_;
                return $self->Motion ( 'down', $x, $y );
            },
            Tk86::Ev->new ('X'),
            Tk86::Ev->new ('Y')
        ]
    );
    return $self;
}

sub menu ( $self, %args ) {
    $self->_require_alive;
    my $menu = $self->{_menu};
    if ( !$menu ) {
        $menu = $self->Menu (%args);
        $self->{_menu} = $menu;
        $self->configure ( -menu => $menu );
    }
    elsif (%args) {
        $menu->configure (%args);
    }
    return $menu;
}

sub AddItems ( $self, @items ) {
    my $menu = $self->menu;
    for my $item (@items) {
        if ( !ref($item) ) {
            $menu->separator;
            next;
        }
        my ( $type, $label, %args ) = @{$item};
        $args{-label} = $label if defined($label) && !exists $args{-label};
        $menu->$type (%args);
    }
    return $self;
}

sub Post ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    return if ( $self->cget ('-state') // 'normal' ) eq 'disabled';
    my $menu = $self->menu;
    my $last = $menu->index ('last');
    return if defined($last) && $last eq 'none';
    $x //= $self->rootx;
    $y //= $self->rooty + $self->Height;
    $menu->post     ( $x, $y );
    $menu->activate ('none');
    return $self;
}

sub Unpost ($self) {
    $self->_require_alive;
    $self->menu->unpost;
    return $self;
}

sub PostFirst ($self) {
    $self->_require_alive;
    $self->Post;
    my $menu = $self->menu;
    $menu->FirstEntry if $menu;
    return $self;
}

sub Enter ($self) {
    $self->_require_alive;
    $self->configure ( -state => 'active' )
        unless ( $self->cget ('-state') // 'normal' ) eq 'disabled';
    return $self;
}

sub Leave ($self) {
    $self->_require_alive;
    $self->configure ( -state => 'normal' )
        if ( $self->cget ('-state') // 'normal' ) eq 'active';
    return $self;
}

sub ButtonDown ( $self, @args ) {
    $self->Post (@args);
    return $self;
}

sub ButtonUp ($self) {
    $self->Unpost;
    return $self;
}

sub Motion ( $self, $updown = 'up', $x = undef, $y = undef ) {
    return $self unless defined($x) && defined($y);
    my $path = eval { Tk86::invoke ( 'winfo', 'containing', $x, $y ) };
    return $self unless defined($path) && length($path);
    my $new = $self->MainWindow->_find_widget ($path);
    return $self unless $new && $new->isa ('Tk86::Menubutton');
    if ( $IN_MENUBUTTON && $IN_MENUBUTTON != $new ) {
        $IN_MENUBUTTON->Leave if $IN_MENUBUTTON->Exists;
    }
    $IN_MENUBUTTON = $new;
    if ( ( $updown // 'up' ) eq 'down' ) {
        $new->Post ( $x, $y ) unless $new->cget ('-indicatoron');
    }
    else {
        $new->Enter;
    }
    return $self;
}

sub FindMenu ( $self, $char = undef ) {
    $self->_require_alive;
    my $underline = $self->cget ('-underline');
    return unless defined($underline) && $underline >= 0;
    return if ( $self->cget ('-state') // 'normal' ) eq 'disabled';
    my $text = $self->cget ('-text');
    my $key  = defined($text) ? substr( lc($text), $underline, 1 ) : '';
    return unless !defined($char) || $char eq '' || lc($char) eq $key;
    return $self;
}

sub _release_global ($self) {
    undef $IN_MENUBUTTON if $IN_MENUBUTTON && $IN_MENUBUTTON == $self;
    return;
}

sub destroy ($self) {
    $self->_release_global;
    return $self->SUPER::destroy;
}

sub DESTROY ($self) {
    $self->_release_global;
    return;
}

sub separator   ($self)          { return $self->menu->separator }
sub command     ( $self, %args ) { return $self->menu->command (%args) }
sub cascade     ( $self, %args ) { return $self->menu->cascade (%args) }
sub checkbutton ( $self, %args ) { return $self->menu->checkbutton (%args) }
sub radiobutton ( $self, %args ) { return $self->menu->radiobutton (%args) }

sub entryconfigure ( $self, @args ) {
    return $self->menu->entryconfigure (@args);
}
sub entrycget ( $self, @args ) { return $self->menu->entrycget (@args) }

1;
