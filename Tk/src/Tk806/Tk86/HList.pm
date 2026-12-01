package Tk::Tk86::HList;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Canvas    ();
use Tk::Tk86::Scrollbar ();

sub new ( $class, $parent, %args ) {
    my $header = delete $args{-header};
    my $self   = $class->_create ( $parent, 'frame', 'hlist', %args );
    my $canvas = Tk::Tk86::Canvas->new    ( $self, -width  => 300, -height => 160 );
    my $sbar   = Tk::Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    $canvas->pack      ( -side => 'left',  -expand => 1, -fill => 'both' );
    $sbar->pack        ( -side => 'right', -fill   => 'y' );
    $canvas->configure ( -yscrollcommand => [ 'set',   $sbar ] );
    $sbar->configure   ( -command        => [ 'yview', $canvas ] );
    $self->Advertise   ( canvas => $canvas );
    $self->Advertise   ( sbar   => $sbar );
    $self->{_entries}   = [];
    $self->{_index}     = {};
    $self->{_selection} = [];
    $self->{_anchor}    = undef;
    $self->{_headers}   = {};
    $self->{_header}    = $header;
    return $self;
}

sub _entry ( $self, $name ) {
    return unless defined $name;
    return $self->{_index}{$name};
}

sub add ( $self, $name, %args ) {
    Carp::croak ('HList entry name is required') unless defined($name) && length($name);
    my $text  = delete $args{-text} // ( split /\./, $name )[-1];
    my $entry = {
        name   => $name,
        text   => $text,
        hidden => 0,
        args   => {%args},
    };
    push @{ $self->{_entries} }, $entry;
    $self->{_index}{$name} = $entry;
    $self->_draw;
    return $name;
}

sub addchild ( $self, $parent = '' ) {
    return;
}

sub delete ( $self, $operation, @args ) {
    if ( $operation eq 'all' ) {
        $self->{_entries}   = [];
        $self->{_index}     = {};
        $self->{_selection} = [];
        $self->_draw;
        return;
    }
    my $target = $operation eq 'entry' ? $args[0] : $operation;
    my $entry  = $self->_entry ($target) or return;
    $self->{_entries} = [ grep { $_ != $entry } @{ $self->{_entries} } ];
    delete $self->{_index}{$target};
    $self->{_selection} = [];
    $self->_draw;
    return;
}

sub entrycget ( $self, $name, $option ) {
    my $entry = $self->_entry ($name) or return;
    return $entry->{text} if $option eq '-text';
    return $entry->{args}{$option};
}

sub entryconfigure ( $self, $name, %args ) {
    my $entry = $self->_entry ($name) or return $self;
    $entry->{text} = $args{-text} if exists $args{-text};
    $self->_draw;
    return $self;
}

sub headerCreate ( $self, $index, %args ) {
    $self->{_headers}{$index} = {%args};
    $self->{_header} = 1;
    return $index;
}

sub headerSize ( $self, $index = 0 ) {
    Carp::croak ("Column \"$index\" does not exist") unless exists $self->{_headers}{$index};
    return ( 0, 0 );
}

sub header ( $self, $operation, @args ) {
    return $self->headerSize   (@args) if $operation eq 'size';
    return $self->headerCreate (@args) if $operation eq 'create';
    return;
}

sub infoBbox ( $self, $name ) {
    my @bbox = $self->info ( 'bbox', $name );
    return wantarray ? @bbox : \@bbox;
}

sub info ( $self, $what, @args ) {
    if ( $what eq 'bbox' ) {
        my $entry = $self->_entry ( $args[0] ) or return;
        my $index = _entry_index ( $self, $entry );
        return ( 4, $index * 20, 200, $index * 20 + 18 );
    }
    if ( $what eq 'item' ) {
        my $index = int( $args[1] / 20 );
        return unless $index >= 0 && $index < @{ $self->{_entries} };
        return $self->{_entries}[$index]{name};
    }
    if ( $what eq 'hidden' ) {
        my $entry = $self->_entry ( $args[0] ) or return 0;
        return $entry->{hidden};
    }
    if ( $what eq 'selection' ) {
        return map { $_->{name} } @{ $self->{_selection} };
    }
    if ( $what eq 'children' || $what eq 'parent' ) {
        return;
    }
    return;
}

sub infoSelection ($self) {
    return @{ $self->{_selection} };
}

sub _entry_index ( $self, $entry ) {
    for my $index ( 0 .. $#{ $self->{_entries} } ) {
        return $index if $self->{_entries}[$index] == $entry;
    }
    return 0;
}

sub nearest ( $self, $y ) {
    my $index = int( $y / 20 );
    return unless $index >= 0 && $index < @{ $self->{_entries} };
    return $self->{_entries}[$index]{name};
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_selection} = [];
    }
    elsif ( $operation eq 'set' ) {
        for my $name (@args) {
            my $entry = $self->_entry ($name) or next;
            push @{ $self->{_selection} }, $entry;
        }
        $self->{_selection} = [ _unique_entries ( @{ $self->{_selection} } ) ];
    }
    elsif ( $operation eq 'includes' ) {
        my $entry = $self->_entry ( $args[0] ) or return 0;
        return scalar grep { $_ == $entry } @{ $self->{_selection} };
    }
    elsif ( $operation eq 'get' ) {
        return map { $_->{name} } @{ $self->{_selection} };
    }
    $self->_draw;
    return;
}

sub _unique_entries {
    my %seen;
    return grep { !$seen{$_}++ } @_;
}

sub anchor ( $self, $operation, @args ) {
    if ( $operation eq 'set' ) {
        $self->{_anchor} = $self->_entry ( $args[0] ) if @args;
    }
    elsif ( $operation eq 'clear' ) {
        $self->{_anchor} = undef;
    }
    return $self->{_anchor} ? $self->{_anchor}{name} : undef;
}

sub hide ( $self, $operation, @names ) {
    for my $name (@names) {
        my $entry = $self->_entry ($name) or next;
        $entry->{hidden} = 1;
    }
    $self->_draw;
    return;
}

sub show ( $self, $operation, @names ) {
    for my $name (@names) {
        my $entry = $self->_entry ($name) or next;
        $entry->{hidden} = 0;
    }
    $self->_draw;
    return;
}

sub hideEntry ( $self, @names ) { return $self->hide ( 'entry', @names ) }

sub see ( $self, $name ) {
    my $entry = $self->_entry ($name) or return;
    my $index = _entry_index ( $self, $entry );
    $self->Subwidget ('canvas')->yview ( 'moveto', $index / ( @{ $self->{_entries} } || 1 ) );
    return;
}

sub _draw ($self) {
    my $canvas = $self->Subwidget ('canvas');
    $canvas->delete ('all');
    my $y = 0;
    for my $entry ( @{ $self->{_entries} } ) {
        next if $entry->{hidden};
        my $item = $canvas->createText ( 4, $y + 2, -text => $entry->{text}, -anchor => 'nw' );
        $entry->{item} = $item;
        $y += 20;
    }
    $canvas->configure ( -scrollregion => [ 0, 0, 300, $y ] );
    return;
}

1;
