package Tk86::Panedwindow;
use v5.44;
use parent 'Tk86::CoreWidget';
use Tk86 ();

my %META = (
    '-background'   => [ 'background',   'Background',   '#d9d9d9' ],
    '-borderwidth'  => [ 'borderWidth',  'BorderWidth',  2 ],
    '-cursor'       => [ 'cursor',       'Cursor',       '' ],
    '-handlepad'    => [ 'handlePad',    'HandlePad',    8 ],
    '-handlesize'   => [ 'handleSize',   'HandleSize',   8 ],
    '-height'       => [ 'height',       'Height',       '' ],
    '-opaqueresize' => [ 'opaqueResize', 'OpaqueResize', 0 ],
    '-orient'       => [ 'orient',       'Orient',       'horizontal' ],
    '-relief'       => [ 'relief',       'Relief',       'flat' ],
    '-sashcursor'   => [ 'sashCursor',   'Cursor',       '' ],
    '-sashpad'      => [ 'sashPad',      'SashPad',      2 ],
    '-sashrelief'   => [ 'sashRelief',   'Relief',       'raised' ],
    '-sashwidth'    => [ 'sashWidth',    'Width',        2 ],
    '-showhandle'   => [ 'showHandle',   'ShowHandle',   1 ],
    '-width'        => [ 'width',        'Width',        '' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-cursor -height -sashcursor -width) };
}

sub _core_defaults {
    return (
        -borderwidth  => 2,
        -opaqueresize => 0,
        -sashpad      => 2,
        -sashrelief   => 'raised',
        -sashwidth    => 2,
        -showhandle   => 1,
    );
}

sub _option_aliases {
    return {
        '-bd' => '-borderwidth',
        '-bg' => '-background',
    };
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    my @bindings = (
        [ '<Button-1>',        'MarkSash',    [ Tk86::Ev->new ('x'), Tk86::Ev->new ('y'), 1 ] ],
        [ '<Button-2>',        'MarkSash',    [ Tk86::Ev->new ('x'), Tk86::Ev->new ('y'), 0 ] ],
        [ '<B1-Motion>',       'DragSash',    [ Tk86::Ev->new ('x'), Tk86::Ev->new ('y'), 1 ] ],
        [ '<B2-Motion>',       'DragSash',    [ Tk86::Ev->new ('x'), Tk86::Ev->new ('y'), 0 ] ],
        [ '<ButtonRelease-1>', 'ReleaseSash', [1] ],
        [ '<ButtonRelease-2>', 'ReleaseSash', [0] ],
        [ '<Motion>',          'Motion',      [ Tk86::Ev->new ('x'), Tk86::Ev->new ('y') ] ],
        [ '<Leave>',           'Leave',       [] ],
    );
    for my $spec (@bindings) {
        my ( $sequence, $method, $args ) = @{$spec};
        $mw->bindClass ( $class, $sequence, [ $method, @{$args} ] );
    }
    return $class;
}

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub MarkSash ( $self, $x, $y, $proxy = 1 ) {
    $self->_require_alive;
    my @what = Tk86::splitList ( $self->identify ( $x, $y ) );
    if ( @what >= 2 && defined( $what[1] ) && length( $what[1] ) ) {
        my ( $index, $which ) = @what[ 0, 1 ];
        $self->sash ( 'mark', $index, $x, $y ) unless $proxy;
        $self->{_sash} = $index;
        my @coord = Tk86::splitList ( $self->sash ( 'coord', $index ) );
        if ( @coord >= 2 ) {
            $self->{_dx} = $coord[0] - $x;
            $self->{_dy} = $coord[1] - $y;
        }
        else {
            $self->{_dx} = 0;
            $self->{_dy} = 0;
        }
    }
    return;
}

sub DragSash ( $self, $x, $y, $proxy = 1 ) {
    $self->_require_alive;
    if ( exists $self->{_sash} ) {
        my $target_x = $x + ( $self->{_dx} // 0 );
        my $target_y = $y + ( $self->{_dy} // 0 );
        if ($proxy) {
            $self->proxy ( 'place', $target_x, $target_y );
        }
        else {
            $self->sash ( 'place', $self->{_sash}, $target_x, $target_y );
        }
    }
    return;
}

sub ReleaseSash ( $self, $proxy = 1 ) {
    $self->_require_alive;
    if ( exists $self->{_sash} ) {
        if ($proxy) {
            my @coord = Tk86::splitList ( eval { $self->proxy ('coord') } // '' );
            $self->sash ( 'place', $self->{_sash}, $coord[0], $coord[1] )
                if @coord >= 2;
            eval { $self->proxy ('forget') };
        }
        delete @{$self}{qw(_sash _dx _dy)};
    }
    return;
}

sub Motion ( $self, $x, $y ) {
    $self->_require_alive;
    my @id = Tk86::splitList ( $self->identify ( $x, $y ) );
    if ( @id >= 2 && defined( $id[1] ) && length( $id[1] ) ) {
        unless ( exists $self->{_panecursor} ) {
            $self->{_panecursor} = eval { $self->cget ('-cursor') } // '';
            my $sashcursor = eval { $self->cget ('-sashcursor') } // '';
            my $cursor;
            if ( defined($sashcursor) && length($sashcursor) ) {
                $cursor = $sashcursor;
            }
            else {
                my $orient = eval { $self->cget ('-orient') } // 'vertical';
                $cursor = $orient eq 'horizontal' ? 'sb_h_double_arrow' : 'sb_v_double_arrow';
            }
            $self->configure ( -cursor => $cursor );
            if ( defined $self->{_pwAfterId} ) {
                eval { $self->afterCancel ( $self->{_pwAfterId} ) };
            }
            $self->{_pwAfterId} = $self->after ( 150, sub { $self->Cursor if $self->Exists } );
        }
        return;
    }
    if ( exists $self->{_panecursor} ) {
        my $cursor = delete $self->{_panecursor};
        $self->configure ( -cursor => $cursor );
    }
    return;
}

sub Cursor ($self) {
    $self->_require_alive;
    if ( exists $self->{_panecursor} ) {
        my $pointer = eval { $self->Containing ( $self->pointerx, $self->pointery ) };
        if ( defined($pointer) && $self->IS ($pointer) ) {
            if ( defined $self->{_pwAfterId} ) {
                eval { $self->afterCancel ( $self->{_pwAfterId} ) };
            }
            $self->{_pwAfterId} = $self->after ( 150, sub { $self->Cursor if $self->Exists } );
        }
        else {
            my $cursor = delete $self->{_panecursor};
            $self->configure ( -cursor => $cursor );
            if ( defined $self->{_pwAfterId} ) {
                eval { $self->afterCancel ( $self->{_pwAfterId} ) };
                delete $self->{_pwAfterId};
            }
        }
    }
    return;
}

sub Leave ($self) {
    $self->_require_alive;
    if ( exists $self->{_panecursor} ) {
        my $cursor = delete $self->{_panecursor};
        $self->configure ( -cursor => $cursor );
    }
    if ( defined $self->{_pwAfterId} ) {
        eval { $self->afterCancel ( $self->{_pwAfterId} ) };
        delete $self->{_pwAfterId};
    }
    return;
}

sub add {
    my $self = shift;
    $self->_dispatch_void ( 'add', @_ );
    return;
}

sub forget {
    my $self = shift;
    $self->_dispatch_void ( 'forget', @_ );
    return;
}

sub identify {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'identify', @_ ) );
}

sub panes {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'panes', @_ ) );
}

sub proxy {
    my ( $self, @args ) = @_;
    my $sub = $args[0];
    if ( defined($sub) && length($sub) ) {
        return $self->_dispatch ( 'proxy', @args ) if index( 'coord', $sub ) == 0;
        if ( @args > 1 || index( 'place', $sub ) == 0 || index( 'forget', $sub ) == 0 ) {
            $self->_dispatch_void ( 'proxy', @args );
            return;
        }
    }
    return $self->_dispatch ( 'proxy', @args );
}

sub sash {
    my ( $self, @args ) = @_;
    my $sub = $args[0];
    if ( defined($sub) && length($sub) ) {
        return $self->_dispatch ( 'sash', @args ) if index( 'coord', $sub ) == 0;
        if (   @args > 1
            || index( 'mark',   $sub ) == 0
            || index( 'place',  $sub ) == 0
            || index( 'dragto', $sub ) == 0 )
        {
            $self->_dispatch_void ( 'sash', @args );
            return;
        }
    }
    return $self->_dispatch ( 'sash', @args );
}
sub proxyCoord  { my $self = shift; return $self->proxy ( 'coord',  @_ ); }
sub proxyForget { my $self = shift; return $self->proxy ( 'forget', @_ ); }
sub proxyPlace  { my $self = shift; return $self->proxy ( 'place',  @_ ); }
sub sashCoord   { my $self = shift; return $self->sash ( 'coord', @_ ); }
sub sashMark    { my $self = shift; return $self->sash ( 'mark',  @_ ); }
sub sashPlace   { my $self = shift; return $self->sash ( 'place', @_ ); }

1;
