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
    $self->_validate_style ( $args{-style} ) if exists $args{-style};
    $entry->{text} = $args{-text}            if exists $args{-text};
    $self->_draw;
    return $self;
}

sub _validate_style ( $self, $style ) {
    return unless defined($style);
    return if ref($style)  && eval { $style->isa ('Tk::Tk86::ItemStyle') };
    return if !ref($style) && $style =~ /\A(?:text|window|image)\z/;
    Carp::croak (qq{Display style "$style" not found});
}

sub headerCreate ( $self, $index, %args ) {
    $self->_validate_style ( $args{-style} ) if exists $args{-style};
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

sub _parent_name ($name) {
    return '' unless defined($name) && $name =~ /\./;
    $name =~ s/\.[^.]*\z//;
    return $name;
}

sub _children_names ( $self, $name ) {
    $name //= '';
    my @children;
    for my $entry ( @{ $self->{_entries} } ) {
        next unless _parent_name ( $entry->{name} ) eq $name;
        push @children, $entry->{name};
    }
    return @children;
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
    if ( $what eq 'exists' ) {
        return $self->_entry ( $args[0] ) ? 1 : 0;
    }
    if ( $what eq 'selection' ) {
        return map { $_->{name} } @{ $self->{_selection} };
    }
    if ( $what eq 'children' ) {
        return $self->_children_names ( $args[0] );
    }
    if ( $what eq 'parent' ) {
        my $entry = $self->_entry ( $args[0] ) or return;
        return _parent_name ( $entry->{name} );
    }
    return;
}

sub infoChildren ( $self, $name = undef ) {
    return $self->info ( 'children', $name );
}

sub infoExists ( $self, $name ) {
    return $self->info ( 'exists', $name );
}

sub infoHidden ( $self, $name ) {
    return $self->info ( 'hidden', $name );
}

sub indicatorCreate ( $self, $name, %args ) {
    my $entry = $self->_entry ($name) or return;
    $entry->{indicator} = {%args};
    $self->_draw;
    return $name;
}

sub indicatorConfigure ( $self, $name, %args ) {
    my $entry = $self->_entry ($name) or return;
    $entry->{indicator} //= {};
    @{ $entry->{indicator} }{ keys %args } = values %args;
    $self->_draw;
    return $self;
}

sub indicatorDelete ( $self, $name ) {
    my $entry = $self->_entry ($name) or return;
    delete $entry->{indicator};
    $self->_draw;
    return;
}

sub indicatorExists ( $self, $name ) {
    my $entry = $self->_entry ($name) or return 0;
    return $entry->{indicator} ? 1 : 0;
}

sub privateData ($self) {
    $self->{_private_data} //= {};
    return $self->{_private_data};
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

sub _ancestor_hidden ( $self, $name ) {
    my $parent = _parent_name ($name);
    while ( defined($parent) && length($parent) ) {
        my $entry = $self->_entry ($parent) or last;
        return 1 if $entry->{hidden};
        $parent = _parent_name ($parent);
    }
    return 0;
}

sub _draw ($self) {
    my $canvas = $self->Subwidget ('canvas');
    $canvas->delete ('all');
    my $y = 0;
    for my $entry ( @{ $self->{_entries} } ) {
        next if $entry->{hidden} || $self->_ancestor_hidden ( $entry->{name} );
        my $depth = ( $entry->{name} =~ tr/././ );
        my $x     = 4 + $depth * 16;
        if ( $entry->{indicator} ) {
            my $glyph = $entry->{indicator}{-text} // '+';
            $canvas->createText ( $x, $y + 2, -text => $glyph, -anchor => 'nw' );
            $x += 14;
        }
        my $item = $canvas->createText ( $x, $y + 2, -text => $entry->{text}, -anchor => 'nw' );
        $entry->{item} = $item;
        $y += 20;
    }
    $canvas->configure ( -scrollregion => [ 0, 0, 300, $y ] );
    return;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -columns -header -itemtype -separator -selectmode -selectbackground -selectforeground -deselect -draws -indicator -indent -width -height )
);

1;
