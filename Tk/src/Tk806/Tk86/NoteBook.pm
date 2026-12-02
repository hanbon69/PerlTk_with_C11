package Tk::Tk86::NoteBook;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86         ();
use Tk::Tk86::Button ();
use Tk::Tk86::Frame  ();

sub new ( $class, $parent, %args ) {
    my $self = $class->_create ( $parent, 'frame', 'noteBook', %args );
    my $tabs = Tk::Tk86::Frame->new ($self);
    my $body = Tk::Tk86::Frame->new ($self);
    $tabs->pack ( -side => 'top', -fill => 'x' );
    $body->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_tabs}   = $tabs;
    $self->{_body}   = $body;
    $self->{_pages}  = {};
    $self->{_order}  = [];
    $self->{_active} = undef;
    $self->{_meta}   = {};
    return $self;
}

sub add ( $self, $name, %args ) {
    Carp::croak ("page $name already exists") if exists $self->{_pages}{$name};
    my $label     = delete $args{-label} // $name;
    my $underline = delete $args{-underline};
    my $state     = delete $args{-state} // 'normal';
    my $createcmd = delete $args{-createcmd};
    my $raisecmd  = delete $args{-raisecmd};
    my $page      = Tk::Tk86::Frame->new ( $self->{_body}, -relief => 'raised' );
    my $tab       = Tk::Tk86::Button->new (
        $self->{_tabs},
        -text    => $label,
        -command => sub { $self->raise ($name) },
    );
    $tab->pack ( -side => 'left', -padx => 1, -pady => 1 );
    $self->{_pages}{$name} = $page;
    $self->{_meta}{$name}  = {
        label     => $label,
        underline => $underline,
        state     => $state,
        tab       => $tab,
        createcmd => $createcmd,
        raisecmd  => $raisecmd,
    };
    push @{ $self->{_order} }, $name;
    $self->raise ($name) if !defined $self->{_active};
    return $page;
}

sub pages ($self) {
    return @{ $self->{_order} };
}

sub page_widget ( $self, $name = undef ) {
    return $self->{_pages}{$name} if defined($name);
    return values %{ $self->{_pages} };
}

sub raise ( $self, $name ) {
    return unless exists $self->{_pages}{$name};
    my $page = $self->{_pages}{$name};
    $_->packForget for values %{ $self->{_pages} };
    $page->pack ( -expand => 1, -fill => 'both' );
    $self->{_active} = $name;
    my $meta = $self->{_meta}{$name};
    $meta->{createcmd}-> ($page) if ref( $meta->{createcmd} ) eq 'CODE';
    $meta->{raisecmd}->  ($page) if ref( $meta->{raisecmd} ) eq 'CODE';
    return $page;
}

sub pagecget ( $self, $name, $option ) {
    my $meta = $self->{_meta}{$name} or return;
    my $key  = $option;
    $key =~ s/\A-//;
    return $meta->{$key};
}

sub pageconfigure ( $self, $name, %args ) {
    my $meta = $self->{_meta}{$name} or return;
    if ( exists $args{-label} ) {
        $meta->{label} = $args{-label};
        $meta->{tab}->configure ( -text => $args{-label} );
    }
    $meta->{underline} = $args{-underline} if exists $args{-underline};
    $meta->{state}     = $args{-state}     if exists $args{-state};
    return;
}

sub delete ( $self, $name, $destroy = 0 ) {
    my $page = delete $self->{_pages}{$name} or return;
    my $meta = delete $self->{_meta}{$name};
    $meta->{tab}->destroy if $meta->{tab};
    $page->destroy        if $destroy || $page->Exists;
    @{ $self->{_order} } = grep { $_ ne $name } @{ $self->{_order} };
    $self->{_active} = undef if $self->{_active} eq $name;
    return;
}

sub FindMenu ( $self, $char ) {
    for my $name ( @{ $self->{_order} } ) {
        my $meta  = $self->{_meta}{$name};
        my $label = $meta->{label} // '';
        my $index = $meta->{underline};
        my $target =
            defined($index) && length($label) > $index
            ? substr( $label, $index, 1 )
            : substr( $label, 0,      1 );
        return $self if defined($target) && lc($target) eq lc($char);
    }
    return;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -ipadx -ipady -takefocus -dynamicgeometry ) );

1;
