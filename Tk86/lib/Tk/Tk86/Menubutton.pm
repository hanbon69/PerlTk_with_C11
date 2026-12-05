package Tk::Tk86::Menubutton;
use v5.44;
use utf8;
use parent 'Tk::Tk86::Widget';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $items   = delete $args{-menuitems};
    my $tearoff = delete $args{-tearoff};
    my $menu    = $args{-menu};
    delete $args{-menu}
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk::Tk86::Menu');
    my $self = $class->_create ( $parent, 'menubutton', 'menubutton', %args );
    $self->{_menu} = $menu
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk::Tk86::Menu');
    $self->configure ( -menu => $menu )
        if defined($menu) && blessed ($menu) && $menu->isa ('Tk::Tk86::Menu');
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

1;
