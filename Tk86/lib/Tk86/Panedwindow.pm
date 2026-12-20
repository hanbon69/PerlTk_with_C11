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
    return $self;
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
    return $self;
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
    return $self;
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
        return $self;
    }
    if ( exists $self->{_panecursor} ) {
        my $cursor = delete $self->{_panecursor};
        $self->configure ( -cursor => $cursor );
    }
    return $self;
}

sub Cursor ($self) {
    $self->_require_alive;
    if ( exists $self->{_panecursor} ) {
        my $pointer = eval { $self->containing ( $self->pointerx, $self->pointery ) } // '';
        if ( defined($pointer) && $pointer eq $self->PathName ) {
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
    return $self;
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
    return $self;
}

sub add    { my $self = shift; return $self->_dispatch ( 'add',    @_ ); }
sub forget { my $self = shift; return $self->_dispatch ( 'forget', @_ ); }

sub identify {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'identify', @_ ) );
}
sub panes       { my $self = shift; return $self->_dispatch ( 'panes', @_ ); }
sub proxy       { my $self = shift; return $self->_dispatch ( 'proxy', @_ ); }
sub sash        { my $self = shift; return $self->_dispatch ( 'sash',  @_ ); }
sub proxyCoord  { my $self = shift; return $self->proxy ( 'coord',  @_ ); }
sub proxyForget { my $self = shift; return $self->proxy ( 'forget', @_ ); }
sub proxyPlace  { my $self = shift; return $self->proxy ( 'place',  @_ ); }
sub sashCoord   { my $self = shift; return $self->sash ( 'coord', @_ ); }
sub sashMark    { my $self = shift; return $self->sash ( 'mark',  @_ ); }
sub sashPlace   { my $self = shift; return $self->sash ( 'place', @_ ); }

1;
