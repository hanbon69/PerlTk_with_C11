package Tk::Tk86::IconList;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Canvas    ();
use Tk::Tk86::Scrollbar ();

sub new ( $class, $parent, %args ) {
    my $font       = delete $args{-font};
    my $foreground = delete $args{-foreground};
    my $selectbg   = delete $args{-selectbackground} // '#a0a0ff';
    my $command    = delete $args{-command};
    my $browsecmd  = delete $args{-browsecmd};
    my $multiple   = delete $args{-multiple} // 0;
    my $self       = $class->_create ( $parent, 'frame', 'iconList', %args );
    my $canvas     = Tk::Tk86::Canvas->new (
        $self,
        -bd     => 2,
        -relief => 'sunken',
        -width  => 400,
        -height => 120,
    );
    my $sbar = Tk::Tk86::Scrollbar->new (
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
    $self->{_items}      = [];
    $self->{_selection}  = [];
    $self->{_command}    = $command;
    $self->{_browsecmd}  = $browsecmd;
    $self->{_multiple}   = $multiple;
    $self->{_selectbg}   = $selectbg;
    $self->{_font}       = $font;
    $self->{_foreground} = $foreground;
    return $self;
}

sub Add ( $self, $image, @items ) {
    for my $text (@items) {
        my $index  = scalar @{ $self->{_items} };
        my $canvas = $self->Subwidget ('canvas');
        my $textId = $canvas->createText (
            0, 0,
            -text   => $text,
            -anchor => 'nw',
            defined( $self->{_foreground} ) ? ( -fill => $self->{_foreground} ) : (),
            -tags => [ 'iconText', $index ],
        );
        my $rectId = $canvas->createRectangle (
            0, 0, 1, 1,
            -outline => undef,
            -fill    => undef,
            -tags    => [ 'iconRect', $index ],
        );
        push @{ $self->{_items} },
            {
            text   => $text,
            image  => $image,
            textId => $textId,
            rectId => $rectId,
            };
    }
    $self->Arrange;
    return;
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
    if ( $index =~ /^-?\d+$/ ) {
        $index = 0               if $index < 0;
        $index = $self->Size - 1 if $index >= $self->Size;
        return $index;
    }
    return $self->{_selection}[0] if $index eq 'active';
    return $self->{_selection}[0] if $index eq 'anchor';
    return $self->Size            if $index eq 'end';
    Carp::croak ("unrecognized IconList index: $index");
}

sub Selection ( $self, $operation, @args ) {
    if ( $operation eq 'set' ) {
        my ( $first, $last ) = @args;
        $last  = $first if @args < 2;
        $first = $self->Index ($first);
        $last  = $self->Index ($last);
        ( $first, $last ) = ( $last, $first ) if $first > $last;
        if ( !$self->{_multiple} ) {
            $self->{_selection} = [$first];
        }
        else {
            push @{ $self->{_selection} }, $first .. $last;
            $self->{_selection} = [ sort { $a <=> $b } @{ $self->{_selection} } ];
        }
    }
    elsif ( $operation eq 'clear' ) {
        $self->{_selection} = [];
    }
    elsif ( $operation eq 'includes' ) {
        my $index = $self->Index ( $args[0] );
        return scalar grep { $_ == $index } @{ $self->{_selection} };
    }
    elsif ( $operation eq 'anchor' ) {
        if (@args) {
            $self->{_selection}[0] = $self->Index ( $args[0] );
        }
        return $self->{_selection}[0];
    }
    $self->DrawSelection;
    return;
}

sub Curselection ($self) {
    return @{ $self->{_selection} };
}

sub DrawSelection ($self) {
    my $canvas = $self->Subwidget ('canvas');
    $canvas->delete ('selection');
    for my $index ( @{ $self->{_selection} } ) {
        my $item = $self->{_items}[$index] or next;
        my @box  = $canvas->bbox ( $item->{rectId} );
        next unless @box;
        $canvas->createRectangle (
            @box,
            -fill    => $self->{_selectbg},
            -outline => $self->{_selectbg},
            -tags    => 'selection',
        );
    }
    $canvas->lower ('selection');
    return;
}

sub Delete ( $self, $first, $last = undef ) {
    $first = $self->Index ($first);
    $last  = defined($last) ? $self->Index ($last) : $first;
    ( $first, $last ) = ( $last, $first ) if $first > $last;
    my $canvas = $self->Subwidget ('canvas');
    for my $index ( reverse $first .. $last ) {
        my $item = splice @{ $self->{_items} }, $index, 1;
        $canvas->delete ( $item->{textId}, $item->{rectId} ) if $item;
    }
    $self->{_selection} = [];
    $self->Arrange;
    return;
}

sub DeleteAll ($self) {
    my $canvas = $self->Subwidget ('canvas');
    $canvas->delete ('all');
    $self->{_items}     = [];
    $self->{_selection} = [];
    return;
}

sub See ( $self, $index ) {
    my $item = $self->{_items}[ $self->Index ($index) ] or return;
    $self->Subwidget ('canvas')->xview ( 'moveto', 0 );
    return;
}

sub Arrange ($self) {
    my $canvas = $self->Subwidget ('canvas');
    my $width  = 110;
    my $height = 70;
    my $cols   = 3;
    for my $index ( 0 .. $#{ $self->{_items} } ) {
        my $item = $self->{_items}[$index];
        my $x    = ( $index % $cols ) * $width + 4;
        my $y    = int( $index / $cols ) * $height + 4;
        $canvas->coords ( $item->{textId}, $x, $y );
        my @box = $canvas->bbox ( $item->{textId} );
        $canvas->coords ( $item->{rectId}, @box ) if @box;
    }
    my $rows = int( ( $self->Size + $cols - 1 ) / $cols );
    $canvas->configure ( -scrollregion => [ 0, 0, $cols * $width, $rows * $height ] );
    return;
}

sub Invoke ( $self, $index ) {
    my $value = $self->Get ($index);
    $self->_callback ($value) if $self->{_command};
    return $value;
}

sub _callback ( $self, $value ) {
    my $callback = $self->{_command};
    if ( ref($callback) eq 'CODE' ) {
        $callback-> ( $self, $value );
    }
    return;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -font -foreground -fg -multiple -selectmode -selectbackground ) );

1;
