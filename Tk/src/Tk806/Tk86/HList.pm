package Tk::Tk86::HList;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Canvas    ();
use Tk::Tk86::Ev        ();
use Tk::Tk86::Scrollbar ();

my %DEFAULT = (
    -separator        => '.',
    -indent           => 20,
    -indicator        => 1,
    -selectmode       => 'browse',
    -selectbackground => '#a0a0ff',
    -selectforeground => '',
    -header           => 0,
    -itemtype         => 'text',
    -width            => 300,
    -height           => 160,
    -columns          => 1,
    -browsecmd        => undef,
    -command          => undef,
    -deselect         => 1,
    -draws            => 1,
);

sub _options_from_args ($args) {
    my %options = %DEFAULT;
    for my $name ( keys %DEFAULT ) {
        $options{$name} = delete $args->{$name} if exists $args->{$name};
    }
    return \%options;
}

sub new ( $class, $parent, %args ) {
    my $options = _options_from_args ( \%args );
    my $self    = $class->_create ( $parent, 'frame', 'hlist', %args );
    my $canvas  = Tk::Tk86::Canvas->new (
        $self,
        -width  => $options->{-width},
        -height => $options->{-height}
    );
    my $sbar = Tk::Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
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
    $self->{_options}   = $options;
    $self->{_header}    = $options->{-header};
    $self->{_child_seq} = 0;
    $canvas->bind ( '<ButtonPress-1>',
        [ sub { return $self->_button1 ( $_[0] ) }, Tk::Tk86::Ev->new ('y') ] );
    $canvas->bind ( '<Double-Button-1>',
        [ sub { return $self->_double1 ( $_[0] ) }, Tk::Tk86::Ev->new ('y') ] );
    return $self;
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
}

sub _parent_name ( $self, $name ) {
    my $separator = $self->_option ('-separator');
    return '' unless defined($name) && length($separator) && index( $name, $separator ) >= 0;
    my $index = rindex( $name, $separator );
    return substr( $name, 0, $index );
}

sub _depth ( $self, $name ) {
    my $separator = $self->_option ('-separator');
    return 0 unless defined($name) && length($separator);
    my $count = () = $name =~ /\Q$separator\E/g;
    return $count;
}

sub _call_callback ( $self, $callback, @args ) {
    return unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, @args );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @args );
    }
    return $callback->Call ( $self, @args ) if $callback->can ('Call');
    return;
}

sub _visible_entries ($self) {
    return grep { !$_->{hidden} && !$self->_ancestor_hidden ( $_->{name} ) } @{ $self->{_entries} };
}

sub _row_at_y ( $self, $y ) {
    my $row     = int( $y / 20 );
    my @visible = $self->_visible_entries;
    return $visible[$row] if $row >= 0 && $row < @visible;
    return;
}

sub _select_entry ( $self, $entry ) {
    return unless $entry;
    my $mode = $self->_option ('-selectmode');
    if ( $mode ne 'multiple' && $mode ne 'extended' ) {
        $self->{_selection} = [];
    }
    push @{ $self->{_selection} }, $entry
        unless grep { $_ == $entry } @{ $self->{_selection} };
    $self->{_anchor} = $entry;
    return;
}

sub _button1 ( $self, $y ) {
    my $entry = $self->_row_at_y ($y) or return;
    $self->_select_entry ($entry);
    $self->_draw;
    $self->_call_callback ( $self->_option ('-browsecmd'), $entry->{name} );
    return;
}

sub _double1 ( $self, $y ) {
    my $entry = $self->_row_at_y ($y) or return;
    $self->_call_callback ( $self->_option ('-command'), $entry->{name} );
    return;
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
    my $separator = $self->_option ('-separator');
    my $name;
    do {
        $name =
            length($parent)
            ? $parent . $separator . 'item' . ++$self->{_child_seq}
            : 'item' . ++$self->{_child_seq};
    } while ( $self->_entry ($name) );
    $self->add  ( $name, -text => 'item' . $self->{_child_seq} );
    $self->hide ( 'entry', $name ) if length($parent);
    return $name;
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
    my $prefix = $entry->{name} . $self->_option ('-separator');
    my %remove = map { $_ => 1 } $entry->{name},
        grep { index( $_, $prefix ) == 0 } keys %{ $self->{_index} };
    $self->{_entries} = [ grep { !$remove{ $_->{name} } } @{ $self->{_entries} } ];
    delete $self->{_index}{$_} for keys %remove;
    $self->{_selection} = [ grep { !$remove{ $_->{name} } } @{ $self->{_selection} } ];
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
    $entry->{text} = delete $args{-text} if exists $args{-text};
    @{ $entry->{args} }{ keys %args } = values %args;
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

sub _children_names ( $self, $name ) {
    $name //= '';
    my @children;
    for my $entry ( @{ $self->{_entries} } ) {
        next unless $self->_parent_name ( $entry->{name} ) eq $name;
        push @children, $entry->{name};
    }
    return @children;
}

sub info ( $self, $what, @args ) {
    if ( $what eq 'bbox' ) {
        my $entry   = $self->_entry ( $args[0] ) or return;
        my @visible = $self->_visible_entries;
        my $index   = 0;
        for my $row (@visible) {
            last if $row == $entry;
            $index++;
        }
        my $indent = $self->_depth ( $entry->{name} ) * $self->_option ('-indent');
        return ( 4 + $indent, $index * 20, 200, $index * 20 + 18 );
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
        return $self->_parent_name ( $entry->{name} );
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
            $self->_select_entry ($entry);
        }
    }
    elsif ( $operation eq 'deselect' ) {
        my %remove = map { $_ => 1 } @args;
        $self->{_selection} = [ grep { !$remove{ $_->{name} } } @{ $self->{_selection} } ];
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
    my $parent = $self->_parent_name ($name);
    while ( defined($parent) && length($parent) ) {
        my $entry = $self->_entry ($parent) or last;
        return 1 if $entry->{hidden};
        $parent = $self->_parent_name ($parent);
    }
    return 0;
}

sub _draw ($self) {
    my $canvas   = $self->Subwidget ('canvas');
    my $indent   = $self->_option ('-indent');
    my $selectbg = $self->_option ('-selectbackground');
    my $selectfg = $self->_option ('-selectforeground');
    my %selected = map { $_->{name} => 1 } @{ $self->{_selection} };
    $canvas->delete ('all');
    my $y = 0;
    for my $entry ( $self->_visible_entries ) {
        my $depth = $self->_depth ( $entry->{name} );
        my $x     = 4 + $depth * $indent;
        if ( $selected{ $entry->{name} } ) {
            $canvas->createRectangle (
                0, $y, 300, $y + 19,
                -fill    => $selectbg,
                -outline => $selectbg
            );
        }
        if ( $self->_option ('-indicator') && $entry->{indicator} ) {
            if (
                defined( $entry->{indicator}{-image} ) && !ref( $entry->{indicator}{-image} )
                || ( blessed ( $entry->{indicator}{-image} )
                    && $entry->{indicator}{-image}->isa ('Tk::Tk86::Image') )
                )
            {
                $canvas->createImage (
                    $x, $y + 2,
                    -image  => $entry->{indicator}{-image},
                    -anchor => 'nw',
                );
                $x += 20;
            }
            else {
                my $glyph = $entry->{indicator}{-text} // '+';
                $canvas->createText ( $x, $y + 2, -text => $glyph, -anchor => 'nw' );
                $x += 14;
            }
        }
        my @options = ( -text => $entry->{text}, -anchor => 'nw' );
        push @options, ( -fill => $selectfg )
            if $selected{ $entry->{name} }
            && defined($selectfg)
            && length($selectfg);
        my $item = $canvas->createText ( $x, $y + 2, @options );
        $entry->{item}  = $item;
        $entry->{row_y} = $y;
        $y += 20;
    }
    $canvas->configure ( -scrollregion => [ 0, 0, $self->_option ('-width'), $y ] );
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = Tk::Tk86::Widget::configure ($self);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        my %have   = map { $_->[0] => 1 } @rows;
        for my $option ( sort keys %{ $self->{_options} } ) {
            next if $have{$option};
            push @rows, $self->_custom_option_row ($option);
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return $self->_custom_option_row ($option)
            if exists $self->{_options}{$option};
        return Tk::Tk86::Widget::configure ( $self, $option );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %custom;
    for my $name ( keys %args ) {
        $custom{$name} = delete $args{$name} if exists $self->{_options}{$name};
    }
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    if ( exists $custom{-width} ) {
        $self->Subwidget ('canvas')->configure ( -width => $custom{-width} );
    }
    if ( exists $custom{-height} ) {
        $self->Subwidget ('canvas')->configure ( -height => $custom{-height} );
    }
    $self->{_header} = $custom{-header}          if exists $custom{-header};
    $self->_draw                                 if %custom;
    Tk::Tk86::Widget::configure ( $self, %args ) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_options}{$option} if exists $self->{_options}{$option};
    return Tk::Tk86::Widget::cget ( $self, $option );
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -columns -header -itemtype -separator -selectmode -selectbackground -selectforeground -deselect -draws -indicator -indent -width -height )
);

1;
