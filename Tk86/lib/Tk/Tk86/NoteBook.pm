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
        ( defined($underline) ? ( -underline => $underline ) : () ),
        -state => $state eq 'disabled' ? 'disabled' : 'normal',
    );
    my $ipadx = $self->cget ('-ipadx') // 1;
    my $ipady = $self->cget ('-ipady') // 1;
    $tab->pack ( -side => 'left', -padx => 1 + $ipadx, -pady => 1 + $ipady );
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
    $self->_bind_keys unless $self->{_keys_bound};
    return $page;
}

sub _callback ( $self, $callback, $page ) {
    return unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        $callback-> ( $self, $page );
    }
    elsif ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        $target->$method ( @extra, $page );
    }
    elsif ( ref($callback) && $callback->can ('Call') ) {
        $callback->Call ( $self, $page );
    }
    return;
}

sub _bind_keys ($self) {
    $self->{_keys_bound} = 1;
    my @widgets = ( $self, $self->{_tabs}, map { $_->{tab} } values %{ $self->{_meta} } );
    for my $widget (@widgets) {
        $widget->bind ( '<Control-Tab>',          sub { $self->Next } );
        $widget->bind ( '<Control-ISO_Left_Tab>', sub { $self->Prev } );
        $widget->bind ( '<Control-Next>',         sub { $self->Next } );
        $widget->bind ( '<Control-Prior>',        sub { $self->Prev } );
        $widget->bind ( '<Left>',                 sub { $self->Prev } );
        $widget->bind ( '<Right>',                sub { $self->Next } );
        $widget->bind ( '<Return>',               sub { $self->raise ( $self->{_active} // '' ) } );
        $widget->bind ( '<space>',                sub { $self->raise ( $self->{_active} // '' ) } );
    }
    return;
}

sub Next ($self) {
    return $self->_step (1);
}

sub Prev ($self) {
    return $self->_step (-1);
}

sub _step ( $self, $direction ) {
    my @pages = @{ $self->{_order} };
    return unless @pages;
    my $active = $self->{_active};
    my $index  = defined($active) ? ( grep { $pages[$_] eq $active } 0 .. $#pages )[0] : -1;
    $index = 0 if !defined $index;
    for ( 1 .. @pages ) {
        $index = ( $index + $direction ) % @pages;
        my $name = $pages[$index];
        next if $self->{_meta}{$name}{state} eq 'disabled';
        return $self->raise ($name);
    }
    return;
}

sub pages ($self) {
    return @{ $self->{_order} };
}

sub page_widget ( $self, $name = undef ) {
    return $self->{_pages}{$name} if defined($name);
    return values %{ $self->{_pages} };
}

sub raise ( $self, $name ) {
    return unless defined($name) && exists $self->{_pages}{$name};
    my $meta = $self->{_meta}{$name};
    return if $meta->{state} eq 'disabled';
    my $page = $self->{_pages}{$name};
    $_->packForget for values %{ $self->{_pages} };
    $page->pack ( -expand => 1, -fill => 'both' );
    $self->{_active} = $name;
    if ( defined( $meta->{createcmd} ) ) {
        my $create = delete $meta->{createcmd};
        $self->_callback ( $create, $page );
    }
    $self->_callback ( $meta->{raisecmd}, $page );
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
    if ( exists $args{-underline} ) {
        $meta->{underline} = $args{-underline};
        $meta->{tab}->configure ( -underline => $args{-underline} );
    }
    if ( exists $args{-state} ) {
        $meta->{state} = $args{-state};
        $meta->{tab}->configure ( -state => $args{-state} eq 'disabled' ? 'disabled' : 'normal' );
    }
    $meta->{createcmd} = $args{-createcmd} if exists $args{-createcmd};
    $meta->{raisecmd}  = $args{-raisecmd}  if exists $args{-raisecmd};
    return;
}

sub delete ( $self, $name, $destroy = 0 ) {
    my $page = delete $self->{_pages}{$name} or return;
    my $meta = delete $self->{_meta}{$name};
    $meta->{tab}->destroy if $meta->{tab};
    $page->destroy        if $destroy || $page->Exists;
    @{ $self->{_order} } = grep { $_ ne $name } @{ $self->{_order} };
    if ( defined( $self->{_active} ) && $self->{_active} eq $name ) {
        $self->{_active} = undef;
        for my $candidate ( @{ $self->{_order} } ) {
            next if $self->{_meta}{$candidate}{state} eq 'disabled';
            $self->raise ($candidate);
            last;
        }
    }
    return;
}

sub FindPage ( $self, $char ) {
    return unless defined($char) && length($char);
    for my $name ( @{ $self->{_order} } ) {
        my $meta = $self->{_meta}{$name};
        next if $meta->{state} eq 'disabled';
        my $label = $meta->{label} // '';
        my $index = $meta->{underline};
        my $target =
            defined($index) && length($label) > $index
            ? substr( $label, $index, 1 )
            : substr( $label, 0,      1 );
        return $name if defined($target) && lc($target) eq lc($char);
    }
    return;
}

sub FindMenu ( $self, $char ) {
    my $name = $self->FindPage ($char);
    return unless defined($name);
    $self->raise ($name);
    return $self;
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -ipadx -ipady -takefocus -dynamicgeometry ) );

1;
