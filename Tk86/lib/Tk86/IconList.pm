package Tk86::IconList;
use v5.44;
use Carp ();
use parent 'Tk86::Frame';
use Tk86            ();
use Tk86::Canvas    ();
use Tk86::Ev        ();
use Tk86::Scrollbar ();

my @CUSTOM_OPTIONS = qw( -browsecmd -command -font -foreground -fg -multiple -selectmode
    -selectbackground -itemwidth -itemheight -autocenter -anchor );

my %DEFAULT = (
    -browsecmd        => undef,
    -command          => undef,
    -font             => undef,
    -foreground       => undef,
    -multiple         => 0,
    -selectmode       => 'browse',
    -selectbackground => '#a0a0ff',
    -itemwidth        => undef,
    -itemheight       => undef,
    -autocenter       => 0,
    -anchor           => 'w',
);

sub new ( $class, $parent, %args ) {
    my %custom;
    for my $option (@CUSTOM_OPTIONS) {
        $custom{$option} = delete $args{$option} if exists $args{$option};
    }
    $custom{-foreground} = delete $custom{-fg} if exists $custom{-fg};
    my $self = $class->_create ( $parent, 'frame', 'iconList', %args );
    $self->{_exposed_options} = { %DEFAULT, %custom };

    my $canvas = Tk86::Canvas->new (
        $self,
        -bd     => 2,
        -relief => 'sunken',
        -width  => 400,
        -height => 120,
    );
    my $sbar = Tk86::Scrollbar->new (
        $self,
        -orient             => 'horizontal',
        -highlightthickness => 0,
    );
    $canvas->pack      ( -expand => 1,        -fill => 'both' );
    $sbar->pack        ( -side   => 'bottom', -fill => 'x' );
    $canvas->configure ( -xscrollcommand => [ 'set',   $sbar ] );
    $sbar->configure   ( -command        => [ 'xview', $canvas ] );
    $self->Advertise   ( canvas => $canvas );
    $self->Advertise   ( sbar   => $sbar );

    $self->{_items}            = [];
    $self->{_selection}        = [];
    $self->{_anchor}           = undef;
    $self->{_items_per_column} = 1;
    $self->{_max_iw}           = 1;
    $self->{_max_ih}           = 1;
    $self->{_max_tw}           = 1;
    $self->{_max_th}           = 1;
    $self->{_accel}            = '';
    $self->_bind_events             ($canvas);
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub cget ( $self, $option ) {
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        return $self->{_exposed_options}{-foreground};
    }
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

sub configure ( $self, @args ) {
    if ( !@args || @args == 1 || @args % 2 ) {
        return $self->SUPER::configure (@args);
    }
    my %argmap = @args;
    my @colors = grep { exists $argmap{$_} } qw(-background -bg -foreground -fg);
    my $result = $self->SUPER::configure (@args);
    $self->_propagate_color_options (@colors) if @colors;
    return wantarray ? () : [];
}

sub _bind_events ( $self, $canvas ) {
    my $xy = sub ($code) {
        return [ $code, Tk86::Ev->new ('x'), Tk86::Ev->new ('y') ];
    };
    my $noop = sub { return };
    $canvas->bind ( '<Configure>', sub { $self->Arrange } );
    $canvas->bind ( '<Button-1>',
        $xy-> ( sub { my ( $widget, @args ) = @_; $self->Btn1 (@args) } ) );
    $canvas->bind ( '<B1-Motion>',
        $xy-> ( sub { my ( $widget, @args ) = @_; $self->Motion1 (@args) } ) );
    $canvas->bind ( '<Control-B1-Motion>', $noop );
    $canvas->bind ( '<Shift-B1-Motion>',   $noop );
    $canvas->bind ( '<ButtonRelease-1>',   sub { $self->BtnRelease } );
    $canvas->bind ( '<Control-Button-1>',
        $xy-> ( sub { my ( $widget, @args ) = @_; $self->CtrlBtn1 (@args) } ) );
    $canvas->bind ( '<Shift-Button-1>',
        $xy-> ( sub { my ( $widget, @args ) = @_; $self->ShiftBtn1 (@args) } ) );
    $canvas->bind ( '<Double-ButtonRelease-1>',         sub { $self->Double1 } );
    $canvas->bind ( '<Control-Double-ButtonRelease-1>', $noop );
    $canvas->bind ( '<Shift-Double-ButtonRelease-1>',   $noop );
    $canvas->bind ( '<B1-Leave>',
        $xy-> ( sub { my ( $widget, @args ) = @_; $self->Leave1 (@args) } ) );
    $canvas->bind ( '<B1-Enter>', sub { $self->CancelRepeat } );
    $canvas->bind ( '<Up>',       sub { $self->UpDown (-1) } );
    $canvas->bind ( '<Down>',     sub { $self->UpDown (1) } );
    $canvas->bind ( '<Left>',     sub { $self->LeftRight (-1) } );
    $canvas->bind ( '<Right>',    sub { $self->LeftRight (1) } );
    $canvas->bind ( '<Return>',   sub { $self->ReturnKey } );
    $canvas->bind ( '<KeyPress>',
        [ sub { my ( $widget, $char ) = @_; $self->KeyPress ($char) }, Tk86::Ev->new ('A') ] );
    $canvas->bind     ( '<Control-KeyPress>', $noop );
    $canvas->bind     ( '<Alt-KeyPress>',     $noop );
    $canvas->bind     ( '<Meta-KeyPress>',    $noop );
    $canvas->bind     ( '<2>',                '%W scan mark %x %y' );
    $canvas->bind     ( '<B2-Motion>',        '%W scan dragto %x %y' );
    $canvas->bind     ( '<Home>',             '%W xview moveto 0' );
    $canvas->bind     ( '<End>',              '%W xview moveto 1' );
    $canvas->bindtags ( [ $canvas->PathName, $canvas->toplevel->PathName, 'all' ] );
    return;
}

sub _option ( $self, $name, $default = undef ) {
    my $value = eval { $self->cget ($name) };
    return $@ || !defined($value) ? $default : $value;
}

sub _callback ( $self, $name, $value, $index = undef ) {
    my $callback = $self->_option ($name);
    return undef unless defined $callback;
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, $value, $index );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $value, $index );
    }
    if ( ref($callback) && $callback->can ('Call') ) {
        return $callback->Call ( $self, $value, $index );
    }
    return undef;
}

sub Add ( $self, $image, @items ) {
    my $canvas = $self->Subwidget ('canvas');
    my $font   = $self->_option ('-font');
    my $fg     = $self->_option ('-foreground');
    for my $text (@items) {
        my $index = scalar @{ $self->{_items} };
        my $image_id;
        if ( defined($image) ) {
            $image_id = $canvas->createImage (
                0, 0,
                -image  => $image,
                -anchor => 'nw',
                -tags   => [ 'icon', 'item' . $index ],
            );
        }
        my $text_id = $canvas->createText (
            0, 0,
            -text   => $text,
            -anchor => 'nw',
            ( defined($fg)   ? ( -fill => $fg )   : () ),
            ( defined($font) ? ( -font => $font ) : () ),
            -tags => [ 'iconText', 'item' . $index ],
        );
        my $rect_id = $canvas->createRectangle (
            0, 0, 1, 1,
            -outline => undef,
            -fill    => undef,
            -tags    => [ 'iconRect', 'item' . $index ],
        );
        my @image_box = $image_id ? Tk86::splitList ( $canvas->bbox ($image_id) ) : ();
        my @text_box  = Tk86::splitList ( $canvas->bbox ($text_id) );
        my $iw        = @image_box ? $image_box[2] - $image_box[0] : 0;
        my $ih        = @image_box ? $image_box[3] - $image_box[1] : 0;
        my $tw        = @text_box  ? $text_box[2] - $text_box[0]   : 0;
        my $th        = @text_box  ? $text_box[3] - $text_box[1]   : 0;
        push @{ $self->{_items} },
            {
            text     => $text,
            image    => $image,
            image_id => $image_id,
            text_id  => $text_id,
            rect_id  => $rect_id,
            iw       => $iw,
            ih       => $ih,
            tw       => $tw,
            th       => $th,
            };
        $self->{_max_iw} = $iw if $iw > $self->{_max_iw};
        $self->{_max_ih} = $ih if $ih > $self->{_max_ih};
        $self->{_max_tw} = $tw if $tw > $self->{_max_tw};
        $self->{_max_th} = $th if $th > $self->{_max_th};
    }
    $self->Arrange;
    return '';
}

sub insert ( $self, @args ) { return $self->Add (@args) }
sub add    ( $self, @args ) { return $self->Add (@args) }

sub Get ( $self, $index ) {
    return unless defined($index);
    $index = $self->Index ($index);
    return $self->{_items}[$index]{text};
}

sub Size ($self) {
    return scalar @{ $self->{_items} };
}

sub Index ( $self, $index ) {
    return unless defined($index) && length($index);
    if ( $index =~ /\A-?\d+\z/ ) {
        $index = 0               if $index < 0;
        $index = $self->Size - 1 if $index >= $self->Size;
        return $index;
    }
    if ( $index =~ /\A\@(-?\d+),(-?\d+)\z/ ) {
        my ( $x, $y ) = ( $1, $2 );
        my $canvas = $self->Subwidget ('canvas');
        for my $position ( 0 .. $#{ $self->{_items} } ) {
            my $item = $self->{_items}[$position];
            my @box  = Tk86::splitList ( $canvas->bbox ( $item->{rect_id} ) );
            next unless @box == 4;
            return $position
                if $x >= $box[0] && $x <= $box[2] && $y >= $box[1] && $y <= $box[3];
        }
        return '';
    }
    return $self->{_anchor} // $self->{_selection}[0] if $index eq 'active';
    return $self->{_anchor} // $self->{_selection}[0] if $index eq 'anchor';
    return $self->Size if $index eq 'end';
    Carp::croak ("unrecognized IconList index: $index");
}

sub _range ( $self, $first, $last ) {
    $first = $self->Index ($first);
    $last  = $self->Index ($last);
    $last  = $self->Size - 1 if $last >= $self->Size;
    return unless $first >= 0 && $last >= 0;
    ( $first, $last ) = ( $last, $first ) if $first > $last;
    return ( $first, $last );
}

sub _notify ($self) {
    my $index = @{ $self->{_selection} } ? $self->{_selection}[-1] : undef;
    my $value = defined($index)          ? $self->Get ($index)     : undef;
    $self->_callback     ( '-browsecmd', $value, $index );
    $self->eventGenerate ('<<ListboxSelect>>') if $self->Exists;
    return;
}

sub browsecmd ( $self, @args ) {
    if (@args) {
        $self->configure ( -browsecmd => $args[0] );
    }
    return $self->cget ('-browsecmd');
}

sub AutoScan ( $self, $x = undef, $y = undef ) {
    if ( defined($x) && defined($y) ) {
        $self->{_last_pointer} = [ $x, $y ];
    }
    elsif ( $self->{_last_pointer} ) {
        ( $x, $y ) = @{ $self->{_last_pointer} };
    }
    return $self unless defined($x) && defined($y);
    $self->_autoscan ( $x, $y );
    return $self;
}

sub Leave1 ( $self, $x, $y ) {
    $self->{_last_pointer} = [ $x, $y ];
    return $self->AutoScan;
}

sub Double1 ( $self, @args ) {
    return $self->Invoke if @{ $self->{_selection} };
    return;
}

sub ReturnKey ($self) {
    return $self->Invoke;
}

sub FocusIn ($self) {
    $self->DrawSelection if @{ $self->{_items} };
    return $self;
}

sub FocusOut ($self) {
    $self->Selection ( 'clear', 0, 'end' );
    return $self;
}

sub Reset ($self) {
    $self->{_accel} = '';
    return $self;
}

sub Selection ( $self, $operation, @args ) {
    if ( $operation eq 'set' ) {
        my ( $first, $last ) = @args;
        $last = $first if @args < 2;
        my ( $low, $high ) = $self->_range ( $first, $last );
        return unless defined($low);
        for my $index ( $low .. $high ) {
            push @{ $self->{_selection} }, $index;
        }
        my %seen = map { $_ => 1 } @{ $self->{_selection} };
        $self->{_selection} = [ sort { $a <=> $b } keys %seen ];
    }
    elsif ( $operation eq 'clear' ) {
        if (@args) {
            my ( $low, $high ) = $self->_range ( @args[ 0, @args > 1 ? 1 : 0 ] );
            if ( defined($low) ) {
                $self->{_selection} = [ grep { $_ < $low || $_ > $high } @{ $self->{_selection} } ];
            }
        }
        else {
            $self->{_selection} = [];
        }
    }
    elsif ( $operation eq 'includes' ) {
        return 0 unless @args;
        my $index = $self->Index ( $args[0] );
        return scalar grep { $_ == $index } @{ $self->{_selection} };
    }
    elsif ( $operation eq 'anchor' ) {
        if (@args) {
            $self->{_anchor} = $self->Index ( $args[0] );
        }
        return $self->{_anchor};
    }
    else {
        Carp::croak ("unrecognized IconList selection operation: $operation");
    }
    $self->DrawSelection;
    $self->_notify;
    return;
}

sub Curselection ($self) {
    return @{ $self->{_selection} };
}

sub DrawSelection ($self) {
    my $canvas = $self->Subwidget ('canvas');
    $canvas->delete ('selection');
    my $background = $self->_option ( '-selectbackground', '#a0a0ff' );
    for my $index ( @{ $self->{_selection} } ) {
        my $item = $self->{_items}[$index] or next;
        my @box  = Tk86::splitList ( $canvas->bbox ( $item->{rect_id} ) );
        next unless @box == 4;
        $canvas->createRectangle (
            @box,
            -fill    => $background,
            -outline => $background,
            -tags    => 'selection',
        );
    }
    $canvas->lower ('selection');
    return;
}

sub Delete ( $self, $first, $last = undef ) {
    my ( $low, $high ) = $self->_range ( $first, defined($last) ? $last : $first );
    return unless defined($low);
    my $canvas = $self->Subwidget ('canvas');
    for my $index ( reverse $low .. $high ) {
        my $item = splice @{ $self->{_items} }, $index, 1;
        next unless $item;
        $canvas->delete ( $item->{text_id} );
        $canvas->delete ( $item->{image_id} ) if $item->{image_id};
        $canvas->delete ( $item->{rect_id} );
    }
    $self->{_selection} = [];
    $self->{_anchor}    = undef;
    $self->Arrange;
    return;
}

sub DeleteAll ($self) {
    my $canvas = $self->Subwidget ('canvas');
    $canvas->delete ('all');
    $self->{_items}            = [];
    $self->{_selection}        = [];
    $self->{_anchor}           = undef;
    $self->{_items_per_column} = 1;
    $self->{_max_iw}           = 1;
    $self->{_max_ih}           = 1;
    $self->{_max_tw}           = 1;
    $self->{_max_th}           = 1;
    return;
}

sub See ( $self, $index ) {
    my $position = $self->Index ($index);
    $position = $self->Size - 1 if $position >= $self->Size;
    return if $position < 0;
    my $item   = $self->{_items}[$position] or return;
    my $canvas = $self->Subwidget ('canvas');
    my @box    = Tk86::splitList ( $canvas->bbox ( $item->{rect_id} ) );
    return unless @box == 4;
    my @region = Tk86::splitList ( $canvas->cget ('-scrollregion') );
    return unless @region == 4;
    my $pad = $canvas->cget ('-bd') + $canvas->cget ('-highlightthickness');
    $pad = 2 if $pad < 2;
    my $width  = $canvas->Width - $pad * 2;
    my $scroll = $region[2] - $region[0] + 1;
    return unless $scroll > 0 && $width > 0;
    my ( $visible, $end ) = Tk86::splitList ( $canvas->xview );
    my $display = int( $visible * $scroll );
    my $left    = $box[0] - $pad * 2;
    my $right   = $box[2] - $pad;
    $display = $right - $width if $right - $display >= $width;
    $display = $left           if $left - $display < 0;
    $canvas->xview ( 'moveto', $display / $scroll );
    return;
}

sub Arrange ($self) {
    my $canvas = $self->Subwidget ('canvas');
    my $pad    = $canvas->cget ('-bd') + $canvas->cget ('-highlightthickness');
    $pad = 2 if $pad < 2;
    my $height = $canvas->Height - $pad * 2;
    $height = 1 if $height < 1;
    my $natural_dx = $self->{_max_iw} + $self->{_max_tw} + 8;
    $natural_dx = 8 if $natural_dx < 8;
    my $natural_dy =
        $self->{_max_th} > $self->{_max_ih} ? $self->{_max_th} : $self->{_max_ih};
    $natural_dy += 2;
    $natural_dy = 2 if $natural_dy < 2;
    my $item_width  = $self->_option ( '-itemwidth',  0 );
    my $item_height = $self->_option ( '-itemheight', 0 );
    my $dx =
        ( defined($item_width) && $item_width =~ /\A\d+\z/ && $item_width > 0 )
        ? $item_width
        : $natural_dx;
    my $dy =
        ( defined($item_height) && $item_height =~ /\A\d+\z/ && $item_height > 0 )
        ? $item_height
        : $natural_dy;
    my $shift            = $self->{_max_iw} + 4;
    my $items_per_column = int( $height / $dy );
    $items_per_column = 1 if $items_per_column < 1;
    my $columns =
        int( ( scalar( @{ $self->{_items} } ) + $items_per_column - 1 ) / $items_per_column );
    $columns = 1 if $columns < 1;
    my $content_width = $columns * $dx;
    my $start_x       = $pad;

    if ( $self->_option ( '-autocenter', 0 ) ) {
        my $canvas_width = $canvas->Width;
        $canvas_width = $canvas->ReqWidth if $canvas_width <= 1;
        my $visible = $canvas_width - 2 * $pad;
        $start_x += int( ( $visible - $content_width ) / 2 )
            if $visible > $content_width;
    }
    my $x    = $start_x;
    my $y    = $pad;
    my $used = 0;

    my $anchor  = $self->_option ( '-anchor', 'w' );
    my $west    = $anchor =~ /e/        ? 0 : $anchor =~ /center|c/ ? 0 : 1;
    my $east    = $anchor =~ /e/        ? 1 : 0;
    my $hcenter = $anchor =~ /center|c/ ? 1 : 0;
    my $north   = $anchor =~ /n/ && $anchor !~ /center|c/ ? 1 : 0;
    my $south   = $anchor =~ /s/ && $anchor !~ /center|c/ ? 1 : 0;

    for my $index ( 0 .. $#{ $self->{_items} } ) {
        my $item      = $self->{_items}[$index];
        my $content_w = $self->{_max_iw} + 4 + $item->{tw};
        my $content_h = $item->{ih} > $item->{th} ? $item->{ih} : $item->{th};
        my $off_x =
              $east    ? $dx - $content_w
            : $hcenter ? int( ( $dx - $content_w ) / 2 )
            :            0;
        my $off_y =
              $north ? 0
            : $south ? $dy - $content_h
            :          int( ( $dy - $content_h ) / 2 );
        my $image_y = $y + $off_y + ( $content_h - $item->{ih} ) / 2;
        my $text_y  = $y + $off_y + ( $content_h - $item->{th} ) / 2;
        my $image_x = $x + $off_x;
        my $text_x  = $x + $off_x + $shift;
        $canvas->coords ( $item->{image_id}, $image_x, $image_y )
            if $item->{image_id};
        $canvas->coords ( $item->{text_id}, $text_x, $text_y );
        $canvas->coords ( $item->{rect_id}, $x, $y, $x + $dx, $y + $dy );
        $used = 1;
        $y += $dy;

        if ( $y + $dy > $height ) {
            $y = $pad;
            $x += $dx;
            $used = 0;
        }
    }
    my $scroll_width = $start_x + $content_width;
    $scroll_width = $dx if $scroll_width < $dx;
    $canvas->configure ( -scrollregion => [ $pad, $pad, $scroll_width, $height ] );
    $self->{_items_per_column} = int( $height / $dy );
    $self->{_items_per_column} = 1 if $self->{_items_per_column} < 1;
    $self->DrawSelection;
    return;
}

sub Invoke ( $self, $index = undef ) {
    if ( !defined($index) ) {
        $index = @{ $self->{_selection} } ? $self->{_selection}[-1] : undef;
    }
    return unless defined($index);
    my $value = $self->Get ($index);
    return $self->_callback ( '-command', $value, $index );
}

sub _point_index ( $self, $x, $y ) {
    return '' unless defined($x) && defined($y);
    my $canvas = $self->Subwidget ('canvas');
    my $cx     = int( $canvas->canvasx ($x) );
    my $cy     = int( $canvas->canvasy ($y) );
    return $self->Index ("\@$cx,$cy");
}

sub Btn1 ( $self, $x, $y ) {
    my $index = $self->_point_index ( $x, $y );
    return if !defined($index) || $index eq '';
    $self->{_dragging} = 1;
    $self->Selection ('clear');
    $self->Selection ( 'set', $index );
    $self->{_anchor} = $index;
    $self->_update_drag_selection ( $x, $y );
    return;
}

sub Motion1 ( $self, $x, $y ) {
    $self->{_dragging} = 1;
    $self->_update_drag_selection ( $x, $y );
    $self->_autoscan              ( $x, $y );
    return;
}

sub _update_drag_selection ( $self, $x, $y ) {
    my $index = $self->_point_index ( $x, $y );
    return if !defined($index) || $index eq '';
    $self->Selection ('clear');
    if ( $self->_multiple && defined( $self->{_anchor} ) ) {
        $self->Selection ( 'set', $self->{_anchor}, $index );
    }
    else {
        $self->Selection ( 'set', $index );
        $self->{_anchor} = $index;
    }
    return;
}

sub _autoscan ( $self, $x, $y ) {
    if ( my $after = delete $self->{_drag_after} ) {
        Tk86::afterCancel ($after);
    }
    return unless $self->{_dragging};
    my $canvas = $self->Subwidget ('canvas');
    my $width  = $canvas->Width  || 1;
    my $height = $canvas->Height || 1;
    return if $x >= 0 && $x < $width && $y >= 0 && $y < $height;
    $self->{_drag_point} = [ $x, $y ];
    $self->{_drag_after} = Tk86::after (
        50,
        sub {
            delete $self->{_drag_after};
            return unless $self->{_dragging};
            my $point = $self->{_drag_point} or return;
            my $cx    = $canvas->canvasx (0);
            my $cy    = $canvas->canvasy (0);
            my ( $last_x, $last_y ) = @{$point};
            if ( $last_x < 0 ) {
                $canvas->xview ( 'scroll', -1, 'units' );
            }
            elsif ( $last_x >= $width ) {
                $canvas->xview ( 'scroll', 1, 'units' );
            }
            if ( $last_y < 0 ) {
                $canvas->yview ( 'scroll', -1, 'units' );
            }
            elsif ( $last_y >= $height ) {
                $canvas->yview ( 'scroll', 1, 'units' );
            }
            $self->_update_drag_selection ( $last_x, $last_y );
            $self->_autoscan              ( $last_x, $last_y );
            return;
        }
    );
    return;
}

sub CancelRepeat ($self) {
    if ( my $after = delete $self->{_drag_after} ) {
        Tk86::afterCancel ($after);
    }
    return $self;
}

sub BtnRelease ($self) {
    $self->{_dragging} = 0;
    delete $self->{_drag_point};
    if ( my $after = delete $self->{_drag_after} ) {
        Tk86::afterCancel ($after);
    }
    return;
}

sub CtrlBtn1 ( $self, $x, $y ) {
    return unless $self->_multiple;
    my $index = $self->_point_index ( $x, $y );
    return if !defined($index) || $index eq '';
    if ( $self->Selection ( 'includes', $index ) ) {
        $self->Selection ( 'clear', $index );
    }
    else {
        $self->Selection ( 'set', $index );
        $self->{_anchor} = $index;
    }
    return;
}

sub ShiftBtn1 ( $self, $x, $y ) {
    return unless $self->_multiple;
    my $index = $self->_point_index ( $x, $y );
    return if !defined($index) || $index eq '';
    my $anchor = $self->{_anchor} // $index;
    $self->Selection ('clear');
    $self->Selection ( 'set', $anchor, $index );
    return;
}

sub _multiple ($self) {
    my $multiple = $self->_option ( '-multiple',   0 );
    my $mode     = $self->_option ( '-selectmode', 'browse' );
    return 1 if $multiple;
    return 1 if defined($mode) && $mode =~ /\A(?:multiple|extended)\z/;
    return 0;
}

sub UpDown ( $self, $amount ) {
    my $anchor = $self->{_anchor} // ( @{ $self->{_selection} } ? $self->{_selection}[-1] : 0 );
    my $index  = $anchor + $amount;
    $index = 0               if $index < 0;
    $index = $self->Size - 1 if $index >= $self->Size;
    $self->Selection ('clear');
    $self->Selection ( 'set', $index );
    $self->{_anchor} = $index;
    $self->See ($index);
    return;
}

sub LeftRight ( $self, $amount ) {
    my $anchor = $self->{_anchor} // ( @{ $self->{_selection} } ? $self->{_selection}[-1] : 0 );
    my $index  = $anchor + $amount * $self->{_items_per_column};
    $index = 0               if $index < 0;
    $index = $self->Size - 1 if $index >= $self->Size;
    $self->Selection ('clear');
    $self->Selection ( 'set', $index );
    $self->{_anchor} = $index;
    $self->See ($index);
    return;
}

sub KeyPress ( $self, $char ) {
    return unless defined($char) && length($char);
    $self->{_accel} .= $char;
    $self->Goto ( $self->{_accel} );
    return;
}

sub Goto ( $self, $text ) {
    return unless defined($text) && length($text);
    my $needle = lc($text);
    my $length = length($needle);
    for my $index ( 0 .. $#{ $self->{_items} } ) {
        my $candidate = lc( $self->{_items}[$index]{text} // '' );
        next unless substr( $candidate, 0, $length ) eq $needle;
        $self->Selection ('clear');
        $self->Selection ( 'set', $index );
        $self->{_anchor} = $index;
        $self->See ($index);
        return 1;
    }
    return 0;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, @CUSTOM_OPTIONS );

1;
