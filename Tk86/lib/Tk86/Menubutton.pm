package Tk86::Menubutton;
use v5.44;
use utf8;
use parent 'Tk86::Widget';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $items   = delete $args{-menuitems};
    my $tearoff = delete $args{-tearoff};
    my $menu    = $args{-menu};
    delete $args{-menu}
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk86::Menu');
    my $self = $class->_create ( $parent, 'menubutton', 'menubutton', %args );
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
    $self->menu->activate (0);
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

sub separator      ($self)          { return $self->menu->separator }
sub command        ( $self, %args ) { return $self->menu->command (%args) }
sub cascade        ( $self, %args ) { return $self->menu->cascade (%args) }
sub checkbutton    ( $self, %args ) { return $self->menu->checkbutton (%args) }
sub radiobutton    ( $self, %args ) { return $self->menu->radiobutton (%args) }
sub entryconfigure ( $self, @args ) { return $self->menu->entryconfigure (@args) }
sub entrycget      ( $self, @args ) { return $self->menu->entrycget (@args) }

1;
