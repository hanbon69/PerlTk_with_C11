package Tk86::Canvas;
use v5.44;
use Carp ();
use parent 'Tk86::CoreWidget';
use Tk86 ();

my %META = (
    '-activegroup'         => [ 'activeGroup',         'ActiveGroup',         0 ],
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         0 ],
    '-closeenough'         => [ 'closeEnough',         'CloseEnough',         1 ],
    '-confine'             => [ 'confine',             'Confine',             1 ],
    '-cursor'              => [ 'cursor',              'Cursor',              '' ],
    '-disabledtile'        => [ 'disabledtile',        'Tile',                undef ],
    '-height'              => [ 'height',              'Height',              '7c' ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-insertbackground'    => [ 'insertBackground',    'Foreground',          'Black' ],
    '-insertborderwidth'   => [ 'insertBorderWidth',   'BorderWidth',         0 ],
    '-insertofftime'       => [ 'insertOffTime',       'OffTime',             300 ],
    '-insertontime'        => [ 'insertOnTime',        'OnTime',              600 ],
    '-insertwidth'         => [ 'insertWidth',         'InsertWidth',         2 ],
    '-offset'              => [ 'offset',              'Offset',              '0 0' ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-scrollregion'        => [ 'scrollRegion',        'ScrollRegion',        '' ],
    '-selectbackground'    => [ 'selectBackground',    'Foreground',          '#c3c3c3' ],
    '-selectborderwidth'   => [ 'selectBorderWidth',   'BorderWidth',         1 ],
    '-selectforeground'    => [ 'selectForeground',    'Background',          'Black' ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-tile'                => [ 'tile',                'Tile',                undef ],
    '-width'               => [ 'width',               'Width',               '10c' ],
    '-xscrollcommand'      => [ 'xScrollCommand',      'ScrollCommand',       '' ],
    '-xscrollincrement'    => [ 'xScrollIncrement',    'ScrollIncrement',     0 ],
    '-yscrollcommand'      => [ 'yScrollCommand',      'ScrollCommand',       '' ],
    '-yscrollincrement'    => [ 'yScrollIncrement',    'ScrollIncrement',     0 ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-cursor -scrollregion -xscrollcommand -yscrollcommand) };
}

sub _core_defaults {
    return (
        -highlightcolor   => 'Black',
        -insertbackground => 'Black',
        -selectforeground => 'Black',
    );
}

sub _option_aliases {
    return {
        '-bd' => '-borderwidth',
        '-bg' => '-background',
    };
}

sub _normalize_option_value ( $self, $option, $value ) {
    if ( $option eq '-offset' && defined($value) && !ref($value) ) {
        my @parts = $value =~ /,/ ? split /,/, $value : Tk86::splitList ($value);
        return \@parts if @parts >= 2;
    }
    if (   $option eq '-closeenough'
        && defined($value)
        && !ref($value)
        && $value =~ /\A([+-]?\d+)\.0+\z/ )
    {
        return 0 + $1;
    }
    return $value;
}

my %ALIASES = (
    AddTag          => ['addtag'],
    canvasx         => ['canvasx'],
    canvasy         => ['canvasy'],
    create          => ['create'],
    createArc       => [ 'create', 'arc' ],
    createBitmap    => [ 'create', 'bitmap' ],
    createImage     => [ 'create', 'image' ],
    createLine      => [ 'create', 'line' ],
    createOval      => [ 'create', 'oval' ],
    createPolygon   => [ 'create', 'polygon' ],
    createRectangle => [ 'create', 'rectangle' ],
    createText      => [ 'create', 'text' ],
    createWindow    => [ 'create', 'window' ],
    Delete          => ['delete'],
    DTag            => ['dtag'],
    Find            => ['find'],
    GetTags         => ['gettags'],
    IMove           => ['imove'],
    index           => ['index'],
    itemCget        => ['itemcget'],
    itemConfigure   => ['itemconfigure'],
    itemcget        => ['itemcget'],
    itemconfigure   => ['itemconfigure'],
    lower           => ['lower'],
    moveTo          => ['moveto'],
    raise           => ['raise'],
    rChars          => ['rchars'],
    scan            => ['scan'],
    scanDrag        => [ 'scan',   'dragto' ],
    scanDragto      => [ 'scan',   'dragto' ],
    scanMark        => [ 'scan',   'mark' ],
    selectClear     => [ 'select', 'clear' ],
    selectFrom      => [ 'select', 'from' ],
    selectItem      => [ 'select', 'item' ],
    selectTo        => [ 'select', 'to' ],
    tagBind         => ['tagbind'],
);

my %COMPAT_DEFAULTS = (
    grid => {
        '-color'           => 'black',
        '-width'           => 1,
        '-dash'            => '',
        '-dashoffset'      => 0,
        '-stipple'         => '',
        '-disabledcolor'   => '',
        '-disableddash'    => '',
        '-disabledstipple' => '',
        '-disabledwidth'   => 0,
        '-lines'           => 0,
        '-offset'          => '0,0',
        '-state'           => 'normal',
        '-tags'            => '',
        '-updatecommand'   => '',
    },
    group => {
        '-members'       => '',
        '-state'         => 'normal',
        '-tags'          => '',
        '-updatecommand' => '',
    },
);

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    $mw->XYscrollBind ($class);
    return $class;
}

sub CanvasBind {
    my $self = shift;
    return $self->SUPER::bind (@_);
}

sub CanvasFocus ($self) {
    $self->SUPER::focus;
    return $self;
}

sub focus ( $self, @args ) {
    return $self->focusItem (@args);
}

sub AddTag        { my $self = shift; return $self->addtag (@_); }
sub Delete        { my $self = shift; return $self->delete (@_); }
sub DTag          { my $self = shift; return $self->dtag (@_); }
sub Find          { my $self = shift; return $self->find (@_); }
sub GetTags       { my $self = shift; return $self->gettags (@_); }
sub itemCget      { my $self = shift; return $self->itemcget (@_); }
sub itemConfigure { my $self = shift; return $self->itemconfigure (@_); }

sub lower ( $self, @args ) {
    my $entry = $self->_compat_entry ( $args[0] );
    return $self->_dispatch_void ( 'lower', @args ) unless $entry;
    my @ids = ( $entry->{anchor} );
    push @ids, @{ $entry->{parts} }
        if $entry->{type} eq 'grid' && $entry->{parts};
    push @ids, @{ $entry->{members} }
        if $entry->{type} eq 'group' && $entry->{members};
    $self->_dispatch ( 'lower', $_, @{ [ @args[ 1 .. $#args ] ] } ) for @ids;
    return;
}

sub raise ( $self, @args ) {
    my $entry = $self->_compat_entry ( $args[0] );
    return $self->_dispatch_void ( 'raise', @args ) unless $entry;
    my @ids = ( $entry->{anchor} );
    push @ids, @{ $entry->{parts} }
        if $entry->{type} eq 'grid' && $entry->{parts};
    push @ids, @{ $entry->{members} }
        if $entry->{type} eq 'group' && $entry->{members};
    $self->_dispatch ( 'raise', $_, @{ [ @args[ 1 .. $#args ] ] } ) for @ids;
    return;
}

sub get_corners ($self) {
    my @xview  = Tk86::splitList ( $self->xview );
    my @yview  = Tk86::splitList ( $self->yview );
    my $region = $self->cget ('-scrollregion');
    my @region =
        ref($region) eq 'ARRAY'
        ? @{$region}
        : Tk86::splitList ( defined($region) ? $region : '' );
    @region = ( 0, 0, 0, 0 ) unless @region >= 4;
    my ( $x0, $x1 ) = @xview[ 0, 1 ];
    my ( $y0, $y1 ) = @yview[ 0, 1 ];
    $x0 //= 0;
    $x1 //= 0;
    $y0 //= 0;
    $y1 //= 0;
    return (
        $x0 * ( $region[2] - $region[0] ) + $region[0],
        $y0 * ( $region[3] - $region[1] ) + $region[1],
        $x1 * ( $region[2] - $region[0] ) + $region[0],
        $y1 * ( $region[3] - $region[1] ) + $region[1],
    );
}

sub BalloonInfo ( $self, $balloon, $x = undef, $y = undef, @options ) {
    my @tags = (
        Tk86::splitList ( $self->find ( 'withtag', 'current' ) ),
        Tk86::splitList ( $self->gettags ('current') )
    );
    my $client = $tags[0];
    for my $option (@options) {
        my $info = eval { $balloon->GetOption ( $option, $self ) };
        next if $@;
        if ( $option =~ /\A-(?:statusmsg|balloonmsg)\z/
            && ref($info) eq 'HASH' )
        {
            $balloon->Subclient ($client);
            for my $tag (@tags) {
                return $info->{$tag} if defined($tag) && exists $info->{$tag};
            }
            return '';
        }
        return $info if defined($info);
    }
    return;
}

sub addtag ( $self, @args ) {
    my ( $tag, $search, @rest ) = @args;
    if ( defined( $rest[0] ) ) {
        my $entry = $self->_compat_entry ( $rest[0] );
        if ($entry) {
            $self->_dispatch_void ( 'addtag', $tag, $search, $entry->{anchor} );
            return;
        }
    }
    return $self->_dispatch_void ( 'addtag', @args );
}

sub bbox ( $self, @args ) {
    my $entry = $self->_compat_entry ( $args[0] );
    if ( !$entry ) {
        my $result = scalar $self->_dispatch ( 'bbox', @args );
        return Tk86::list_result ($result);
    }
    if ( $entry->{type} eq 'grid' ) {
        my @region = $self->_compat_grid_region;
        return Tk86::list_result ( \@region );
    }
    my @box;
    my $seen = {};
    for my $member ( @{ $entry->{members} // [] } ) {
        my $sub = $self->_compat_entry ($member);
        next if $sub && $seen->{ $sub->{anchor} }++;
        my @part =
              $sub
            ? $self->_compat_member_bbox ($sub)
            : $self->_compat_item_bbox ($member);
        next unless @part == 4;
        if ( !@box ) {
            @box = @part;
        }
        else {
            $box[0] = $part[0] if $part[0] < $box[0];
            $box[1] = $part[1] if $part[1] < $box[1];
            $box[2] = $part[2] if $part[2] > $box[2];
            $box[3] = $part[3] if $part[3] > $box[3];
        }
    }
    @box = ( $entry->{coords}[0], $entry->{coords}[1], $entry->{coords}[0], $entry->{coords}[1] )
        unless @box;
    return Tk86::list_result ( \@box );
}

sub coords ( $self, @args ) {
    my $entry = $self->_compat_entry ( $args[0] );
    if ( !$entry ) {
        if ( @args == 1 ) {
            my $result = scalar $self->_dispatch ( 'coords', @args );
            return Tk86::list_result ($result);
        }
        if ( @args > 1 ) {
            return $self->_dispatch_void ( 'coords', @args );
        }
        return $self->_dispatch ( 'coords', @args );
    }

    my @value = @args[ 1 .. $#args ];
    if ( !@value ) {
        my @coords = @{ $entry->{coords} };
        return Tk86::list_result ( \@coords );
    }
    @value = @{ $value[0] } if @value == 1 && ref( $value[0] ) eq 'ARRAY';
    if ( @value == 1 && !ref( $value[0] ) ) {
        @value = Tk86::splitList ( $value[0] );
    }
    if ( $entry->{type} eq 'group' ) {
        Carp::croak ("wrong # coordinates: expected 2") unless @value == 2;
        my $dx = $value[0] - $entry->{coords}[0];
        my $dy = $value[1] - $entry->{coords}[1];
        $self->_compat_move_entry ( $entry, $dx, $dy, {} ) if $dx || $dy;
        return;
    }
    Carp::croak ("wrong # coordinates: expected 4") unless @value == 4;
    $entry->{coords} = [@value];
    $self->_compat_grid_redraw ($entry);
    return;
}

sub createGrid ( $self, @args ) {
    return $self->_compat_create ( 'grid', 4, [ 0, 0, 20, 20 ], \@args );
}

sub createGroup ( $self, @args ) {
    return $self->_compat_create ( 'group', 2, [ 0, 0 ], \@args );
}

sub AutoScrollRegion ( $self, $value = undef ) {
    $self->{_autoscrollregion} = $value ? 1 : 0 if defined($value);
    $self->updateScrollRegion                   if $self->{_autoscrollregion};
    return $self->{_autoscrollregion} // 0;
}

sub updateScrollRegion ( $self, $padding = 0 ) {
    my @box = Tk86::splitList ( $self->_dispatch ( 'bbox', 'all' ) );
    return $self unless @box == 4;
    my $pad = defined($padding) ? $padding : 0;
    $self->SUPER::configure (
        -scrollregion => [ $box[0] - $pad, $box[1] - $pad, $box[2] + $pad, $box[3] + $pad ] );
    return $self;
}

sub _maybe_update_scrollregion ($self) {
    $self->updateScrollRegion if $self->{_autoscrollregion};
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        return $self->SUPER::configure;
    }
    if ( @args == 1 && $args[0] eq '-autoscrollregion' ) {
        return Tk86::list_result (
            [
                '-autoscrollregion', 'autoScrollRegion',
                'AutoScrollRegion',  undef,
                $self->{_autoscrollregion} // 0
            ]
        );
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $option = $args[0];
        if ( $option eq '-activegroup' ) {
            return Tk86::list_result (
                [ '-activegroup', 'activeGroup', 'ActiveGroup', 0, $self->cget ($option) ] );
        }
        if ( $option eq '-tile' || $option eq '-disabledtile' ) {
            my $name = $option =~ s/\A-//r;
            return Tk86::list_result ( [ $option, $name, 'Tile', undef, $self->cget ($option) ] );
        }
        return $self->SUPER::configure ($option);
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args     = @args;
    my $has_auto = exists $args{-autoscrollregion};
    my $auto     = $has_auto ? delete $args{-autoscrollregion} : undef;
    $self->SUPER::configure (%args) if %args;
    $self->AutoScrollRegion ($auto) if $has_auto;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_autoscrollregion} // 0 if $option eq '-autoscrollregion';
    if ( $option eq '-activegroup' ) {
        return $self->{_exposed_options}{-activegroup} // 0;
    }
    if ( $option eq '-tile' || $option eq '-disabledtile' ) {
        return $self->{_exposed_options}{$option};
    }
    return $self->SUPER::cget ($option);
}

sub dchars ( $self, @args ) {
    return $self->_dispatch_void ( 'dchars', @args );
}

sub delete ( $self, @args ) {
    my @plain;
    my $all;
    for my $id (@args) {
        if ( defined($id) && !ref($id) && $id eq 'all' ) {
            $all = 1;
            next;
        }
        my $entry = $self->_compat_entry ($id);
        if ($entry) {
            $self->_compat_delete_entry ($entry);
            next;
        }
        push @plain, $id;
    }
    $self->_dispatch ( 'delete', @plain ) if @plain;
    if ($all) {
        $self->_dispatch ( 'delete', 'all' );
        $self->{_compat} = { items => {}, parts => {} };
    }
    return;
}

sub dtag ( $self, @args ) {
    my ( $tag, $search, @rest ) = @args;
    if ( defined( $rest[0] ) ) {
        my $entry = $self->_compat_entry ( $rest[0] );
        if ($entry) {
            $self->_dispatch_void ( 'dtag', $tag, $search, $entry->{anchor} );
            return;
        }
    }
    return $self->_dispatch_void ( 'dtag', @args );
}

sub find ( $self, @args ) {
    my @found = Tk86::splitList ( $self->_dispatch ( 'find', @args ) );
    my $parts = $self->{_compat}{parts} // {};
    my ( @mapped, %seen );
    for my $id (@found) {
        my $mapped = $parts->{$id} // $id;
        next if $seen{$mapped}++;
        push @mapped, $mapped;
    }
    return Tk86::list_result ( \@mapped );
}

sub focusItem ( $self, @args ) {
    return $self->_dispatch_void ( 'focus', @args ) if @args;
    return Tk86::list_result ( scalar $self->_dispatch ('focus') );
}

sub gettags ( $self, @args ) {
    my $entry = $self->_compat_entry ( $args[0] );
    my $result =
        $entry
        ? scalar $self->_dispatch ( 'gettags', $entry->{anchor} )
        : scalar $self->_dispatch ( 'gettags', @args );
    return Tk86::list_result ($result);
}

sub icursor ( $self, @args ) {
    return $self->_dispatch_void ( 'icursor', @args );
}

sub insert ( $self, @args ) {
    return $self->_dispatch_void ( 'insert', @args );
}

sub itemBind ( $self, @args ) {
    return $self->tagBind (@args);
}

sub _normalize_itemcget_value ( $self, $option, $value ) {
    $option = $self->_compat_option ($option) if defined $option;
    if ( defined($option) && $option eq '-tags' ) {
        my @parts = Tk86::splitList ( defined($value) ? $value : '' );
        return wantarray ? @parts : \@parts;
    }
    if ( defined($option) && $option eq '-members' ) {
        my @parts =
            ref($value) eq 'ARRAY'
            ? @{$value}
            : Tk86::splitList ( defined($value) ? $value : '' );
        return wantarray ? @parts : \@parts;
    }
    if ( defined($option) && $option eq '-dash' ) {
        my @parts = Tk86::splitList ( defined($value) ? $value : '' );
        return Tk86::list_result ( \@parts );
    }
    if ( defined($option) && ( $option eq '-offset' || $option eq '-outlineoffset' ) ) {
        my @parts = grep { length($_) } split /[\s,]+/, ( defined($value) ? $value : '' );
        return Tk86::list_result ( \@parts );
    }
    if ( defined($option) && $option eq '-state' ) {
        return defined($value) ? $value : '';
    }
    return Tk86::list_result ($value);
}

sub itemcget ( $self, $id, $option ) {
    my $entry             = $self->_compat_entry ($id);
    my $normalized_option = defined($option) ? $self->_compat_option ($option) : $option;
    unless ($entry) {
        my $value = scalar $self->_dispatch ( 'itemcget', $id, $normalized_option );
        return $self->_normalize_itemcget_value ( $normalized_option, $value );
    }
    $option = $normalized_option;
    $option = '-color' if $entry->{type} eq 'grid' && $option eq '-fill';
    if ( exists $entry->{options}{$option} ) {
        return $self->_normalize_itemcget_value ( $option, $entry->{options}{$option} );
    }
    my $value = scalar $self->_dispatch ( 'itemcget', $entry->{anchor}, $option );
    return $self->_normalize_itemcget_value ( $option, $value );
}

sub _item_option_row ( $self, $entry, $option ) {
    my $name  = $option =~ s/\A-//r;
    my $value = $entry->{options}{$option};
    if ( $entry->{type} eq 'group' && $option eq '-members' ) {
        $value = [ @{ $entry->{members} // [] } ];
    }
    elsif ( $option eq '-tags' ) {
        my @tags =
            ref($value) eq 'ARRAY'
            ? @{$value}
            : Tk86::splitList ( defined($value) ? $value : '' );
        $value = \@tags;
    }
    return [ $option, $name, ucfirst($name), undef, $value ];
}

sub _normalize_itemconfigure_row ( $self, $row ) {
    return $row unless ref($row) eq 'ARRAY' && @{$row} >= 5;
    for my $index ( 1 .. 3 ) {
        $row->[$index] = undef
            if defined( $row->[$index] ) && !ref( $row->[$index] ) && $row->[$index] eq '';
    }
    my $option = $row->[0];
    my $raw    = $row->[4];
    if ( defined($option) && $option eq '-tags' ) {
        my @parts = Tk86::splitList ( defined($raw) ? $raw : '' );
        $row->[4] = \@parts;
    }
    elsif ( defined($option) && ( $option eq '-offset' || $option eq '-outlineoffset' ) ) {
        my @parts = grep { length($_) } split /[\s,]+/, ( defined($raw) ? $raw : '' );
        $row->[4] = \@parts;
    }
    elsif ( defined($option) && $option eq '-dash' ) {
        my @parts = Tk86::splitList ( defined($raw) ? $raw : '' );
        $row->[4] = @parts ? \@parts : undef;
    }
    elsif ( defined($option) && $option eq '-state' ) {
        $row->[4] = '' unless defined $row->[4];
    }
    elsif ( defined( $row->[4] ) && !ref( $row->[4] ) && $row->[4] eq '' ) {
        $row->[4] = undef;
    }
    return $row;
}

sub itemconfigure ( $self, $id, @args ) {
    my $entry = $self->_compat_entry ($id);
    if ( !$entry ) {
        if ( !@args ) {
            my $raw  = scalar $self->_dispatch ( 'itemconfigure', $id );
            my @rows = map { $self->_normalize_itemconfigure_row ( [ Tk86::splitList ($_) ] ) }
                Tk86::splitList ($raw);
            return Tk86::list_result ( \@rows );
        }
        if ( @args == 1 ) {
            my $raw = scalar $self->_dispatch ( 'itemconfigure', $id, $args[0] );
            my $row = $self->_normalize_itemconfigure_row ( [ Tk86::splitList ($raw) ] );
            return Tk86::list_result ($row);
        }
        return $self->_dispatch_void ( 'itemconfigure', $id, @args );
    }

    if ( !@args ) {
        my @rows = map { $self->_item_option_row ( $entry, $_ ) }
            sort keys %{ $entry->{options} };
        return Tk86::list_result ( \@rows );
    }
    if ( @args == 1 ) {
        my $option = $self->_compat_option ( $args[0] );
        $option = '-color' if $entry->{type} eq 'grid' && $option eq '-fill';
        return Tk86::list_result ( $self->_item_option_row ( $entry, $option ) )
            if exists $entry->{options}{$option}
            || ( $entry->{type} eq 'group' && $option eq '-members' );
        return $self->_dispatch ( 'itemconfigure', $entry->{anchor}, $option );
    }
    $self->_compat_configure ( $entry, @args );
    return;
}

sub move ( $self, @args ) {
    my ( $id, $dx, $dy ) = @args;
    my $entry = $self->_compat_entry ($id);
    return $self->_dispatch_void ( 'move', @args ) unless $entry;
    $self->_compat_move_entry ( $entry, $dx, $dy, {} );
    $self->_maybe_update_scrollregion;
    return;
}

sub postscript ( $self, @args ) {
    return $self->_dispatch ( 'postscript', @args );
}

sub scale ( $self, @args ) {
    my ( $id, $ox, $oy, $sx, $sy ) = @args;
    my $entry = $self->_compat_entry ($id);
    return $self->_dispatch_void ( 'scale', @args ) unless $entry;
    $self->_compat_scale_entry ( $entry, $ox, $oy, $sx, $sy, {} );
    $self->_maybe_update_scrollregion;
    return;
}

sub scan ( $self, @args ) {
    $self->_dispatch_void ( 'scan', @args );
    $self->_compat_redraw_grids;
    return;
}

sub scanMark ( $self, @args ) {
    $self->_dispatch ( 'scanMark', @args );
    $self->_compat_redraw_grids;
    return;
}

sub scanDrag ( $self, @args ) {
    $self->_dispatch ( 'scanDrag', @args );
    $self->_compat_redraw_grids;
    return;
}

sub scanDragto ( $self, @args ) {
    return $self->scanDrag (@args);
}

sub scanDragTo ( $self, @args ) {
    return $self->scanDrag (@args);
}

sub select ( $self, @args ) {
    if ( @args == 1 && defined( $args[0] ) && $args[0] eq 'item' ) {
        return Tk86::list_result ( scalar $self->_dispatch ( 'select', @args ) );
    }
    return $self->_dispatch_void ( 'select', @args );
}

sub type ( $self, @args ) {
    my $entry = $self->_compat_entry ( $args[0] );
    return $entry->{type} if $entry;
    return Tk86::list_result ( scalar $self->_dispatch ( 'type', @args ) );
}

sub tagBind ( $self, $tag, @args ) {
    $self->_require_alive;
    my $key = $tag;
    if ( !@args ) {
        return Tk86::splitList ( $self->_dispatch ( 'bind', $tag ) );
    }
    if ( @args == 1 ) {
        my $stored_key = "$key\0$args[0]";
        my $entry      = $self->{_tag_bind_callbacks}{$stored_key};
        my $current    = eval { $self->_dispatch ( 'bind', $tag, $args[0] ) };
        $current = '' unless defined $current;
        if ( ref($entry) eq 'ARRAY' ) {
            return $entry->[1]
                if defined( $entry->[0] ) && $current eq $entry->[0];
            delete $self->{_tag_bind_callbacks}{$stored_key};
            $self->_delete_callback ( Tk86::Widget::_callback_cleanup ($entry) );
        }
        return undef if !defined($current) || ( !ref($current) && $current eq '' );
        return $current;
    }
    my $sequence   = $args[0];
    my $callback   = $args[1];
    my $stored_key = "$key\0$sequence";
    my $old        = $self->{_tag_bind_callbacks}{$stored_key};
    my $old_delete = Tk86::Widget::_callback_cleanup ($old);
    if ( ref($old) eq 'ARRAY' ) {
        my $current = eval { $self->_dispatch ( 'bind', $tag, $sequence ) };
        $current = '' unless defined $current;
        if ( !defined( $old->[0] ) || $current ne $old->[0] ) {
            delete $self->{_tag_bind_callbacks}{$stored_key};
            $self->_delete_callback ($old_delete);
            undef $old_delete;
        }
    }
    my @cleanup;
    my $command = $self->_bind_command ( $callback, \@cleanup );
    my $ok      = eval { $self->_dispatch ( 'bind', $tag, $sequence, $command ); 1 };

    if ( !$ok ) {
        my $error = $@;
        $self->_delete_callback ($_) for @cleanup;
        Carp::croak ($error);
    }
    $self->_delete_callback ($old_delete);
    if ( ref($callback) eq 'CODE' || ref($callback) eq 'ARRAY' ) {
        $self->{_tag_bind_callbacks}{$stored_key} =
            [ $command, $callback, $cleanup[0] ];
    }
    else {
        delete $self->{_tag_bind_callbacks}{$stored_key};
    }
    return;
}

sub xview ( $self, @args ) {
    if (@args) {
        $self->_dispatch_void ( 'xview', @args );
        $self->_compat_redraw_grids;
        return;
    }
    my $result = scalar $self->_dispatch ('xview');
    $self->_compat_redraw_grids;
    return Tk86::list_result ($result);
}

sub xviewMoveto ( $self, @args ) {
    return $self->xview ( 'moveto', @args );
}

sub xviewScroll ( $self, @args ) {
    return $self->xview ( 'scroll', @args );
}

sub yview ( $self, @args ) {
    if (@args) {
        $self->_dispatch_void ( 'yview', @args );
        $self->_compat_redraw_grids;
        return;
    }
    my $result = scalar $self->_dispatch ('yview');
    $self->_compat_redraw_grids;
    return Tk86::list_result ($result);
}

sub yviewMoveto ( $self, @args ) {
    return $self->yview ( 'moveto', @args );
}

sub yviewScroll ( $self, @args ) {
    return $self->yview ( 'scroll', @args );
}

sub _compat_state ($self) {
    $self->{_compat} //= { items => {}, parts => {} };
    return $self->{_compat};
}

sub _compat_entry ( $self, $id ) {
    return undef unless defined($id) && !ref($id);
    my $state = $self->{_compat} or return undef;
    return $state->{items}{$id} if exists $state->{items}{$id};
    my $parent = $state->{parts}{$id};
    return defined($parent) ? $state->{items}{$parent} : undef;
}

sub _compat_option ( $self, $option ) {
    return $option if defined($option) && $option =~ /\A-/;
    return "-$option";
}

sub _compat_coords_from_args ( $self, $count, $default, $args ) {
    my @rest = @{$args};
    if (@rest) {
        if ( ref( $rest[0] ) eq 'ARRAY' ) {
            my @value = @{ $rest[0] };
            if ( @value == $count ) {
                shift @rest;
                return ( \@value, \@rest );
            }
        }
        elsif ( !ref( $rest[0] ) && $rest[0] !~ /\A-[A-Za-z]/ ) {
            my @value = Tk86::splitList ( $rest[0] );
            if ( @value == $count ) {
                shift @rest;
                return ( \@value, \@rest );
            }
        }
    }
    if ( @rest >= $count
        && !( defined( $rest[1] ) && !ref( $rest[1] ) && $rest[1] =~ /\A-[A-Za-z]/ ) )
    {
        my @value = splice( @rest, 0, $count );
        return ( \@value, \@rest );
    }
    return ( [ @{$default} ], \@rest );
}

sub _compat_create ( $self, $type, $count, $default, $args ) {
    $self->_require_alive;
    my ( $coords, $options ) = $self->_compat_coords_from_args ( $count, $default, $args );
    my $anchor = Tk86::invoke (
        $self->{_path}, 'create', 'rectangle', $coords->[0], $coords->[1], $coords->[0],
        $coords->[1],   '-fill',  '',          '-outline',   ''
    );
    my $entry = {
        type      => $type,
        anchor    => $anchor,
        coords    => [ @{$coords} ],
        options   => { %{ $COMPAT_DEFAULTS{$type} } },
        parts     => [],
        members   => [],
        redrawing => 0,
    };
    my $state = $self->_compat_state;
    $state->{items}{$anchor} = $entry;
    $self->_compat_configure   ( $entry, @{$options} ) if @{$options};
    $self->_compat_grid_redraw ($entry)                if $type eq 'grid';
    $self->_compat_bind_configure unless $self->{_compat_configure_bound};
    $self->_maybe_update_scrollregion;
    return $anchor;
}

sub _compat_bind_configure ($self) {
    return if $self->{_compat_configure_bound};
    $self->{_compat_configure_bound} = 1;
    my $existing = Tk86::invoke ( 'bind', $self->{_path}, '<Configure>' );
    $self->bind ( '<Configure>', sub { $self->_compat_redraw_grids } )
        unless length( $existing // '' );
    return;
}

sub _compat_configure ( $self, $entry, @args ) {
    if ( @args == 1 && ref( $args[0] ) eq 'HASH' ) {
        @args = map { ( $_, $args[0]{$_} ) } keys %{ $args[0] };
    }
    Carp::croak ('odd number of arguments to itemconfigure') if @args % 2;
    my %args    = @args;
    my $changed = 0;
    for my $raw ( keys %args ) {
        my $option = $self->_compat_option ($raw);
        $option = '-color' if $entry->{type} eq 'grid' && $option eq '-fill';
        my $value = $args{$raw};
        if ( $entry->{type} eq 'group' && $option eq '-members' ) {
            my @members =
                ref($value) eq 'ARRAY'
                ? @{$value}
                : Tk86::splitList ( defined($value) ? $value : '' );
            $entry->{members} =
                [ grep { defined($_) && !ref($_) && length($_) } @members ];
            $entry->{options}{-members} = Tk86::list ( @{ $entry->{members} } );
            $changed = 1;
            next;
        }
        if ( $option eq '-tags' ) {
            my $tags =
                ref($value) eq 'ARRAY'
                ? Tk86::list ( @{$value} )
                : ( defined($value) ? $value : '' );
            $entry->{options}{-tags} = $tags;
            Tk86::invoke ( $self->{_path}, 'itemconfigure', $entry->{anchor}, '-tags', $tags );
            next;
        }
        $entry->{options}{$option} = $value;
        $changed = 1;
    }
    $self->_compat_grid_redraw ($entry) if $changed && $entry->{type} eq 'grid';
    $self->_maybe_update_scrollregion;
    return $self;
}

sub _compat_delete_entry ( $self, $entry ) {
    my $state  = $self->{_compat};
    my @delete = ( $entry->{anchor} );
    if ( $entry->{type} eq 'grid' ) {
        push @delete, @{ $entry->{parts} // [] };
    }
    Tk86::invoke ( $self->{_path}, 'delete', @delete ) if @delete;
    delete $state->{parts}{$_} for @{ $entry->{parts} // [] };
    delete $state->{items}{ $entry->{anchor} };
    $self->_maybe_update_scrollregion;
    return;
}

sub _compat_move_entry ( $self, $entry, $dx, $dy, $seen ) {
    return if $seen->{ $entry->{anchor} }++;
    return unless $self->_compat_alive ($entry);
    if ( $entry->{type} eq 'grid' ) {
        $entry->{coords}[0] += $dx;
        $entry->{coords}[1] += $dy;
        $entry->{coords}[2] += $dx;
        $entry->{coords}[3] += $dy;
        $self->_compat_grid_redraw ($entry);
        return;
    }
    $entry->{coords}[0] += $dx;
    $entry->{coords}[1] += $dy;
    for my $member ( @{ $entry->{members} // [] } ) {
        my $sub = $self->_compat_entry ($member);
        if ($sub) {
            $self->_compat_move_entry ( $sub, $dx, $dy, $seen );
        }
        else {
            eval { $self->_dispatch ( 'move', $member, $dx, $dy ) };
        }
    }
    return;
}

sub _compat_scale_entry ( $self, $entry, $ox, $oy, $sx, $sy, $seen ) {
    return if $seen->{ $entry->{anchor} }++;
    return unless $self->_compat_alive ($entry);
    if ( $entry->{type} eq 'grid' ) {
        $entry->{coords}[0] = $ox + ( $entry->{coords}[0] - $ox ) * $sx;
        $entry->{coords}[1] = $oy + ( $entry->{coords}[1] - $oy ) * $sy;
        $entry->{coords}[2] = $ox + ( $entry->{coords}[2] - $ox ) * $sx;
        $entry->{coords}[3] = $oy + ( $entry->{coords}[3] - $oy ) * $sy;
        $self->_compat_grid_redraw ($entry);
        return;
    }
    $entry->{coords}[0] = $ox + ( $entry->{coords}[0] - $ox ) * $sx;
    $entry->{coords}[1] = $oy + ( $entry->{coords}[1] - $oy ) * $sy;
    for my $member ( @{ $entry->{members} // [] } ) {
        my $sub = $self->_compat_entry ($member);
        if ($sub) {
            $self->_compat_scale_entry ( $sub, $ox, $oy, $sx, $sy, $seen );
        }
        else {
            eval { $self->_dispatch ( 'scale', $member, $ox, $oy, $sx, $sy ) };
        }
    }
    return;
}

sub _compat_alive ( $self, $entry ) {
    return 0 if $self->{_destroyed};
    my $result = eval { $self->_dispatch ( 'type', $entry->{anchor} ) };
    return defined($result) && length($result);
}

sub _compat_item_bbox ( $self, $id ) {
    my @box = Tk86::splitList ( eval { $self->_dispatch ( 'bbox', $id ) } // '' );
    return @box == 4 ? @box : ();
}

sub _compat_member_bbox ( $self, $entry ) {
    return Tk86::splitList ( $self->bbox ( $entry->{anchor} ) );
}

sub _compat_parse_offset ( $self, $value ) {
    my @parts = ref($value) eq 'ARRAY' ? @{$value} : split /[,\s]+/,
        ( defined($value) ? $value : '' );
    return ( ( $parts[0] // 0 ) + 0, ( $parts[1] // 0 ) + 0 );
}

sub _compat_grid_region ($self) {
    my $path   = $self->{_path};
    my $width  = eval { $self->Width }  || 0;
    my $height = eval { $self->Height } || 0;
    $width  = eval { $self->ReqWidth }  if $width <= 1;
    $height = eval { $self->ReqHeight } if $height <= 1;
    $width  ||= 1;
    $height ||= 1;
    my $x0 = eval { Tk86::invoke ( $path, 'canvasx', 0 ) } // 0;
    my $y0 = eval { Tk86::invoke ( $path, 'canvasy', 0 ) } // 0;
    my $x1 =
        eval { Tk86::invoke ( $path, 'canvasx', $width ) } // ( $x0 + $width );
    my $y1 =
        eval { Tk86::invoke ( $path, 'canvasy', $height ) } // ( $y0 + $height );
    return ( $x0, $y0, $x1, $y1 );
}

sub _compat_first_grid ( $start, $origin, $step ) {
    return $origin if $step == 0;
    my $index = int( ( $start - $origin ) / $step );
    $index++ if $origin + $index * $step < $start - 1e-9;
    return $origin + $index * $step;
}

sub _compat_grid_redraw ( $self, $entry ) {
    return unless $entry && $entry->{type} eq 'grid';
    return if $entry->{redrawing};
    $entry->{redrawing} = 1;
    my $state = $self->{_compat};
    my @old   = @{ $entry->{parts} // [] };
    if (@old) {
        eval { Tk86::invoke ( $self->{_path}, 'delete', @old ) };
        delete $state->{parts}{$_} for @old;
        $entry->{parts} = [];
    }
    if ( lc( $entry->{options}{-state} // 'normal' ) eq 'hidden' ) {
        $entry->{redrawing} = 0;
        return;
    }

    my ( $left, $top, $right, $bottom ) = $self->_compat_grid_region;
    if ( $right <= $left || $bottom <= $top ) {
        $entry->{redrawing} = 0;
        return;
    }
    my ( $origin_x, $origin_y, $step_x, $step_y ) = @{ $entry->{coords} };
    if ( !( $step_x > 0 ) || !( $step_y > 0 ) ) {
        $entry->{redrawing} = 0;
        return;
    }
    my ( $offset_x, $offset_y ) =
        $self->_compat_parse_offset ( $entry->{options}{-offset} );
    $origin_x += $offset_x;
    $origin_y += $offset_y;

    my $disabled = lc( $entry->{options}{-state} // 'normal' ) eq 'disabled';
    my $color    = $entry->{options}{-color}   // 'black';
    my $dash     = $entry->{options}{-dash}    // '';
    my $width    = $entry->{options}{-width}   // 1;
    my $stipple  = $entry->{options}{-stipple} // '';
    if ($disabled) {
        $color = $entry->{options}{-disabledcolor}
            if length( $entry->{options}{-disabledcolor} // '' );
        $dash = $entry->{options}{-disableddash}
            if length( $entry->{options}{-disableddash} // '' );
        $stipple = $entry->{options}{-disabledstipple}
            if length( $entry->{options}{-disabledstipple} // '' );
        $width = $entry->{options}{-disabledwidth}
            if ( $entry->{options}{-disabledwidth} // 0 ) > 0;
    }
    $width = 1 unless defined($width) && $width > 0;

    my @style;
    push @style, '-fill',    $color if length($color);
    push @style, '-width',   $width;
    push @style, '-dash',    $dash    if length($dash);
    push @style, '-stipple', $stipple if length($stipple);
    push @style, '-dashoffset', $entry->{options}{-dashoffset}
        if defined( $entry->{options}{-dashoffset} )
        && $entry->{options}{-dashoffset};

    my @parts;
    my $limit = 2000;
    if ( $entry->{options}{-lines} ) {
        for (
            my $x = _compat_first_grid ( $left, $origin_x, $step_x ) ;
            $x <= $right + 1e-9 && @parts < $limit ;
            $x += $step_x
            )
        {
            my $id = eval {
                Tk86::invoke ( $self->{_path}, 'create', 'line', $x, $top, $x, $bottom, @style );
            };
            push @parts, $id if defined($id) && length($id);
        }
        for (
            my $y = _compat_first_grid ( $top, $origin_y, $step_y ) ;
            $y <= $bottom + 1e-9 && @parts < $limit ;
            $y += $step_y
            )
        {
            my $id = eval {
                Tk86::invoke ( $self->{_path}, 'create', 'line', $left, $y, $right, $y, @style );
            };
            push @parts, $id if defined($id) && length($id);
        }
    }
    else {
        my $half = $width / 2;
        for (
            my $x = _compat_first_grid ( $left, $origin_x, $step_x ) ;
            $x <= $right + 1e-9 && @parts < $limit ;
            $x += $step_x
            )
        {
            for (
                my $y = _compat_first_grid ( $top, $origin_y, $step_y ) ;
                $y <= $bottom + 1e-9 && @parts < $limit ;
                $y += $step_y
                )
            {
                my $id = eval {
                    Tk86::invoke (
                        $self->{_path}, 'create',   'rectangle', $x - $half,
                        $y - $half,     $x + $half, $y + $half,  '-fill',
                        $color,         '-outline', ''
                    );
                };
                push @parts, $id if defined($id) && length($id);
            }
        }
    }
    $entry->{parts}     = \@parts;
    $state->{parts}{$_} = $entry->{anchor} for @parts;
    $entry->{redrawing} = 0;
    return;
}

sub _compat_redraw_grids ($self) {
    return if $self->{_destroyed};
    my $items = $self->{_compat}{items} or return;
    for my $entry ( values %{$items} ) {
        $self->_compat_grid_redraw ($entry) if $entry->{type} eq 'grid';
    }
    return;
}

sub CreatePostscriptEncoding {
    my $encoding =
        ref( $_[0] ) && eval { $_[0]->isa ('Tk86::Canvas') } ? $_[1] : $_[0];
    my %ascii = (
        32  => 'space',
        33  => 'exclam',
        34  => 'quotedbl',
        35  => 'numbersign',
        36  => 'dollar',
        37  => 'percent',
        38  => 'ampersand',
        39  => 'quotesingle',
        40  => 'parenleft',
        41  => 'parenright',
        42  => 'asterisk',
        43  => 'plus',
        44  => 'comma',
        45  => 'hyphen',
        46  => 'period',
        47  => 'slash',
        48  => 'zero',
        49  => 'one',
        50  => 'two',
        51  => 'three',
        52  => 'four',
        53  => 'five',
        54  => 'six',
        55  => 'seven',
        56  => 'eight',
        57  => 'nine',
        58  => 'colon',
        59  => 'semicolon',
        60  => 'less',
        61  => 'equal',
        62  => 'greater',
        63  => 'question',
        64  => 'at',
        65  => 'A',
        66  => 'B',
        67  => 'C',
        68  => 'D',
        69  => 'E',
        70  => 'F',
        71  => 'G',
        72  => 'H',
        73  => 'I',
        74  => 'J',
        75  => 'K',
        76  => 'L',
        77  => 'M',
        78  => 'N',
        79  => 'O',
        80  => 'P',
        81  => 'Q',
        82  => 'R',
        83  => 'S',
        84  => 'T',
        85  => 'U',
        86  => 'V',
        87  => 'W',
        88  => 'X',
        89  => 'Y',
        90  => 'Z',
        91  => 'bracketleft',
        92  => 'backslash',
        93  => 'bracketright',
        94  => 'asciicircum',
        95  => 'underscore',
        96  => 'grave',
        97  => 'a',
        98  => 'b',
        99  => 'c',
        100 => 'd',
        101 => 'e',
        102 => 'f',
        103 => 'g',
        104 => 'h',
        105 => 'i',
        106 => 'j',
        107 => 'k',
        108 => 'l',
        109 => 'm',
        110 => 'n',
        111 => 'o',
        112 => 'p',
        113 => 'q',
        114 => 'r',
        115 => 's',
        116 => 't',
        117 => 'u',
        118 => 'v',
        119 => 'w',
        120 => 'x',
        121 => 'y',
        122 => 'z',
        123 => 'braceleft',
        124 => 'bar',
        125 => 'braceright',
        126 => 'asciitilde',
    );
    my $result = "/CurrentEncoding [\n";
    for my $i ( 0 .. 255 ) {
        my $glyph = 'space';
        my $char;
        my $ok = eval {
            if ( ref($encoding) && $encoding->can ('decode') ) {
                $char = $encoding->decode ( chr($i), 1 );
            }
            else {
                $char = chr($i);
            }
            1;
        };
        if ( $ok && defined($char) && length($char) ) {
            my $code = ord($char);
            $glyph = $ascii{$code} if exists $ascii{$code};
        }
        $result .= "/$glyph";
        $result .= "\n" if $i % 8 == 7;
    }
    $result .= "] def\n";
    return $result;
}

sub _clear_callbacks ($self) {
    for my $entry ( values %{ $self->{_tag_bind_callbacks} // {} } ) {
        $self->_delete_callback ( Tk86::Widget::_callback_cleanup ($entry) );
    }
    $self->{_tag_bind_callbacks} = {};
    $self->{_compat}             = { items => {}, parts => {} };
    return $self->SUPER::_clear_callbacks;
}

sub _dispatch ( $self, $method, @args ) {
    if ( my $command = $ALIASES{$method} ) {
        $self->_require_alive;
        return Tk86::invoke_list ( $self->{_path}, @{$command},
            map { Tk86::Widget::_tcl_value ($_) } @args );
    }
    return $self->SUPER::_dispatch ( $method, @args );
}

Tk86::Widget::_install_aliases ( __PACKAGE__, \%ALIASES );

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, qw( -activegroup -tile -disabledtile ) );

1;
