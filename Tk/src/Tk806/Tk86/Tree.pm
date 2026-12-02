package Tk::Tk86::Tree;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::HList';

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{Images}     = [];
    $self->{_tree_mode} = {};
    return $self;
}

sub add_pathimage ( $self, $path, $imgopen, $imgclose ) {
    push @{ $self->{Images} }, [ $path, $imgopen // 'minusarm', $imgclose // 'plusarm' ];
    return;
}

sub autosetmode ($self) {
    $self->setmode;
    return;
}

sub getmode ( $self, $ent ) {
    return 'none' unless defined($ent);
    return $self->{_tree_mode}{$ent} // 'none';
}

sub _indicator_image ( $self, $ent, $image = undef ) {
    my $data = $self->privateData;
    if ( defined($image) ) {
        $self->indicatorCreate ( $ent, -text => $image, -itemtype => 'text' )
            unless $self->indicatorExists ($ent);
        $self->indicatorConfigure ( $ent, -text => $image );
        $data->{$ent} = $image;
    }
    else {
        $self->indicatorDelete ($ent) if $self->indicatorExists ($ent);
        delete $data->{$ent};
    }
    return $data->{$ent};
}

sub _set_indicator ( $self, $ent, $mode ) {
    if ( $mode eq 'open' ) {
        $self->_indicator_image ( $ent, '-' );
    }
    elsif ( $mode eq 'close' ) {
        $self->_indicator_image ( $ent, '+' );
    }
    else {
        $self->_indicator_image ( $ent, undef );
    }
    return;
}

sub setmode ( $self, $ent = undef, $mode = undef ) {
    if ( !defined($ent) ) {
        for my $entry ( @{ $self->{_entries} } ) {
            next unless $self->infoChildren ( $entry->{name} );
            my $current = $self->getmode ( $entry->{name} );
            $current = 'close' if $current eq 'none';
            $self->setmode ( $entry->{name}, $current );
        }
        return;
    }
    $mode //= 'close';
    $self->{_tree_mode}{$ent} = $mode;
    if ( $mode eq 'open' ) {
        my @children = $self->infoChildren ($ent);
        $self->show ( 'entry', @children ) if @children;
    }
    elsif ( $mode eq 'close' ) {
        my @children = $self->infoChildren ($ent);
        $self->hide ( 'entry', @children ) if @children;
    }
    $self->_set_indicator ( $ent, $mode );
    return;
}

sub open ( $self, $ent ) {
    return unless $self->getmode ($ent) eq 'close';
    $self->Activate ( $ent, 'close' );
    return;
}

sub close ( $self, $ent ) {
    return unless $self->getmode ($ent) eq 'open';
    $self->Activate ( $ent, 'open' );
    return;
}

sub Activate ( $self, $ent, $mode ) {
    if ( $mode eq 'open' ) {
        $self->CloseCmd ($ent);
    }
    elsif ( $mode eq 'close' ) {
        $self->OpenCmd ($ent);
    }
    return;
}

sub Command ( $self, $ent ) {
    my $mode = $self->getmode ($ent);
    $self->Activate ( $ent, $mode ) if $self->indicatorExists ($ent);
    return;
}

sub OpenCmd ( $self, $ent ) {
    my @children = $self->infoChildren ($ent);
    $self->add_to_tree ( $_, $_ ) for grep { !$self->infoExists ($_) } @children;
    $self->show        ( 'entry', @children ) if @children;
    $self->{_tree_mode}{$ent} = 'open';
    $self->_set_indicator ( $ent, 'open' );
    return;
}

sub CloseCmd ( $self, $ent ) {
    for my $child ( $self->infoChildren ($ent) ) {
        $self->hide     ( 'entry', $child );
        $self->CloseCmd ($child) if $self->getmode ($child) eq 'open';
    }
    $self->{_tree_mode}{$ent} = 'close';
    $self->_set_indicator ( $ent, 'close' );
    return;
}

sub add_to_tree ( $self, $path, $text, $parent = undef ) {
    return $path if $self->infoExists ($path);
    return $self->add ( $path, -text => $text );
}

sub child_entries ( $self, $path = '', $depth = 1 ) {
    my @children = $self->infoChildren ($path);
    return @children if $depth <= 1;
    my @all;
    for my $child (@children) {
        push @all, $child;
        push @all, $self->child_entries ( $child, $depth - 1 );
    }
    return @all;
}

sub _open        { shift->_set_indicator ( shift, 'open' ) }
sub _close       { shift->_set_indicator ( shift, 'close' ) }
sub IndicatorCmd { return }

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -ignoreinvoke -opencmd -indicatorcmd -closecmd -indicator -indent -itemtype -width -foreground )
);

1;
