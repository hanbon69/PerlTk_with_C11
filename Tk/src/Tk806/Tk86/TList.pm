package Tk::Tk86::TList;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Listbox   ();
use Tk::Tk86::Scrollbar ();

sub new ( $class, $parent, %args ) {
    my $selectmode = delete $args{-selectmode} // 'browse';
    my $browsecmd  = delete $args{-browsecmd};
    my $command    = delete $args{-command};
    my $self       = $class->_create ( $parent, 'frame', 'tlist', %args );
    my $list       = Tk::Tk86::Listbox->new   ( $self, -selectmode => $selectmode );
    my $sbar       = Tk::Tk86::Scrollbar->new ( $self, -orient     => 'vertical' );
    $list->pack      ( -side => 'left',  -expand => 1, -fill => 'both' );
    $sbar->pack      ( -side => 'right', -fill   => 'y' );
    $list->configure ( -yscrollcommand => [ 'set',   $sbar ] );
    $sbar->configure ( -command        => [ 'yview', $list ] );
    $self->Advertise ( listbox => $list );
    $self->Advertise ( sbar    => $sbar );
    $self->{_list}      = $list;
    $self->{_entries}   = [];
    $self->{_browsecmd} = $browsecmd;
    $self->{_command}   = $command;
    return $self;
}

sub insert ( $self, $index, @items ) {
    if ( $index eq 'end' ) {
        push @{ $self->{_entries} }, @items;
        $self->{_list}->insert ( 'end', @items );
    }
    else {
        the_index ($index);
        my $at = $index =~ /\A\d+\z/ ? $index : scalar @{ $self->{_entries} };
        splice @{ $self->{_entries} }, $at, 0, @items;
        $self->{_list}->delete ( 0, 'end' );
        $self->{_list}->insert ( 'end', @{ $self->{_entries} } ) if @{ $self->{_entries} };
    }
    return;
}

sub the_index {
    my $index = shift;
    return $index if defined($index) && $index =~ /\A-?\d+\z/;
    return 0;
}

sub delete ( $self, $operation, @args ) {
    if ( $operation eq 'all' ) {
        $self->{_entries} = [];
        $self->{_list}->delete ( 0, 'end' );
    }
    elsif ( $operation eq 'entry' ) {
        my $index = $args[0];
        $index = $self->{_list}->Index ($index) // return;
        splice @{ $self->{_entries} }, $index, 1;
        $self->{_list}->delete ($index);
    }
    else {
        my $index = $operation;
        splice @{ $self->{_entries} }, $index, 1;
        $self->{_list}->delete ($index);
    }
    return;
}

sub entrycget ( $self, $index, $option ) {
    $index = $self->{_list}->Index ($index);
    return $self->{_entries}[$index] if $option eq '-text';
    return;
}

sub entryconfigure ( $self, $index, %args ) {
    $index = $self->{_list}->Index ($index);
    if ( exists $args{-text} ) {
        $self->{_entries}[$index] = $args{-text};
        $self->{_list}->delete ($index);
        $self->{_list}->insert ( $index, $args{-text} );
    }
    return $self;
}

sub anchor ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_list}->selectionClear ( 0, 'end' );
    }
    elsif ( $operation eq 'set' ) {
        $self->{_list}->selectionSet ( $args[0] );
    }
    return;
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_list}->selectionClear ( $args[0] // 0, $args[1] // 'end' );
    }
    elsif ( $operation eq 'set' ) {
        $self->{_list}->selectionSet (@args);
    }
    elsif ( $operation eq 'get' ) {
        return $self->{_list}->curselection;
    }
    elsif ( $operation eq 'includes' ) {
        return $self->{_list}->selectionIncludes ( $args[0] );
    }
    return;
}

sub info ( $self, $what, @args ) {
    if ( $what eq 'selection' ) {
        return $self->{_list}->curselection;
    }
    if ( $what eq 'anchor' || $what eq 'dragsite' || $what eq 'dropsite' ) {
        my @selection = $self->{_list}->curselection;
        return $selection[0];
    }
    return;
}

sub nearest ( $self, $y ) {
    return $self->{_list}->Nearest ($y);
}

sub see ( $self, $index ) {
    $self->{_list}->See ($index);
    return;
}

sub xview ( $self, @args ) {
    return $self->{_list}->XView (@args);
}

sub yview ( $self, @args ) {
    return $self->{_list}->YView (@args);
}

sub size ($self) {
    return scalar @{ $self->{_entries} };
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -selectmode -selectbackground -selectforeground -font -foreground -height -width -itemtype -separator )
);

1;
