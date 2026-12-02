package Tk::Tk86::NBFrame;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86         ();
use Tk::Tk86::Button ();
use Tk::Tk86::Frame  ();

sub new ( $class, $parent, %args ) {
    my %frame_args;
    for my $name ( keys %args ) {
        $frame_args{$name} = delete $args{$name}
            if $name =~ /\A-(?:background|borderwidth|relief|width|height)\z/;
    }
    my $self = $class->_create ( $parent, 'frame', 'nbFrame', %frame_args );
    my $tabs = Tk::Tk86::Frame->new ($self);
    my $body = Tk::Tk86::Frame->new ($self);
    $tabs->pack ( -side => 'top', -fill => 'x' );
    $body->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_tabs}    = $tabs;
    $self->{_body}    = $body;
    $self->{_pages}   = {};
    $self->{_order}   = [];
    $self->{_active}  = undef;
    $self->{_options} = \%args;
    return $self;
}

sub add ( $self, $name, %args ) {
    Carp::croak ("page $name already exists") if exists $self->{_pages}{$name};
    my $label = delete $args{-label} // $name;
    my $page  = Tk::Tk86::Frame->new ( $self->{_body}, -relief => 'raised' );
    my $tab   = Tk::Tk86::Button->new (
        $self->{_tabs},
        -text    => $label,
        -command => sub { $self->activate ($name) },
    );
    $tab->pack ( -side => 'left' );
    $self->{_pages}{$name} = {
        page  => $page,
        tab   => $tab,
        label => $label,
        args  => {%args},
    };
    push @{ $self->{_order} }, $name;
    $self->activate ($name) unless defined $self->{_active};
    return $page;
}

sub pages ($self) { return @{ $self->{_order} } }

sub activate ( $self, $name ) {
    my $entry = $self->{_pages}{$name} or return;
    $_->{page}->packForget for values %{ $self->{_pages} };
    $entry->{page}->pack ( -expand => 1, -fill => 'both' );
    $self->{_active} = $name;
    return $entry->{page};
}

sub delete ( $self, $name, $destroy = 0 ) {
    my $entry = delete $self->{_pages}{$name} or return;
    $entry->{tab}->destroy;
    $entry->{page}->destroy if $destroy;
    @{ $self->{_order} } = grep { $_ ne $name } @{ $self->{_order} };
    $self->{_active} = undef if ( $self->{_active} // '' ) eq $name;
    return;
}

sub pagecget ( $self, $name, $option ) {
    my $entry = $self->{_pages}{$name} or return;
    $option =~ s/\A-//;
    return $entry->{$option};
}

sub pageconfigure ( $self, $name, %args ) {
    my $entry = $self->{_pages}{$name} or return $self;
    if ( exists $args{-label} ) {
        $entry->{label} = $args{-label};
        $entry->{tab}->configure ( -text => $args{-label} );
    }
    @{ $entry->{args} }{ keys %args } = values %args;
    return $self;
}

sub move ( $self, $name, $before = undef ) {
    my @order = grep { $_ ne $name } @{ $self->{_order} };
    my $index = 0;
    if ( defined($before) ) {
        for my $i ( 0 .. $#order ) {
            if ( $order[$i] eq $before ) {
                $index = $i;
                last;
            }
        }
    }
    splice @order, $index, 0, $name;
    $self->{_order} = \@order;
    for my $page (@order) {
        $self->{_pages}{$page}{tab}->packForget;
    }
    $self->{_pages}{$_}{tab}->pack ( -side => 'left' ) for @order;
    return $self;
}

sub info ( $self, @args ) {
    if ( !@args ) {
        return map { ( $_ => $self->{_pages}{$_}{label} ) } @{ $self->{_order} };
    }
    my $name = shift @args;
    return unless exists $self->{_pages}{$name};
    return $self->pagecget ( $name, $args[0] ) if @args;
    return $self->{_pages}{$name}{page};
}

sub geometryinfo ($self) { return $self->{_tabs}->ReqHeight }

sub identify ( $self, $x, $y ) { return $self->{_active} }

sub focus ( $self, $name = undef ) {
    return $self->{_active} unless defined($name);
    $self->{_active} = $name if exists $self->{_pages}{$name};
    return $self->{_active};
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -font -gap -underline -dynamiclayout -takefocus ) );

1;
