package Tk86::FloatEntry;
use v5.44;
use Carp ();
use parent 'Tk86::Entry';
use Tk86 ();

my %META = (
    '-value'              => [ 'value',              'Value',              undef ],
    '-command'            => [ 'command',            'Command',            undef ],
    '-highlightthickness' => [ 'highlightThickness', 'HighlightThickness', 0 ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub new ( $class, $parent, %args ) {
    $args{-highlightthickness} //= 0;
    my $command = delete $args{-command};
    my $value   = delete $args{-value};
    my $self    = $class->_create ( $parent, 'entry', 'floatEntry', %args );
    $self->{_float_command} = $command;
    $self->value ($value) if defined($value);
    $self->bind  ( '<Return>',  sub { $self->invoke; $self->unpost } );
    $self->bind  ( '<Escape>',  sub { $self->unpost } );
    $self->bind  ( '<FocusIn>', sub { $self->FocusIn } );
    return $self;
}

sub value ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->delete    ( 0, 'end' );
        $self->insert    ( 0, $value );
        $self->selection ( 'from', 0 );
        $self->selection ( 'to',   'end' );
        return;
    }
    return $self->get;
}

sub _invoke_callback ( $self, $value ) {
    my $callback = $self->{_float_command};
    return unless defined($callback);
    if ( ref($callback) eq 'CODE' ) {
        return $callback-> ( $self, $value );
    }
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $self, $value );
    }
    if ( ref($callback) && $callback->can ('Call') ) {
        return $callback->Call ( $self, $value );
    }
    if ( !ref($callback) && length($callback) ) {
        return Tk86::invoke ( $callback, $value );
    }
    return;
}

sub invoke ($self) {
    return $self->_invoke_callback ( $self->get );
}

sub post ( $self, $x, $y, $width = undef, $height = undef ) {
    $width  //= $self->ReqWidth;
    $height //= $self->ReqHeight;
    $self->place (
        -x          => $x,
        -y          => $y,
        -width      => $width,
        -height     => $height,
        -bordermode => 'ignore',
    );
    $self->{_posted} = 1;
    $self->lift;
    $self->focus;
    $self->selection ( 'from', 0 );
    $self->selection ( 'to',   'end' );
    $self->icursor   ('end');
    eval { $self->grabSet } if $self->IsMapped;
    return;
}

sub unpost ($self) {
    return unless $self->{_posted} || ( $self->manager // '' ) eq 'place';
    eval { $self->grabRelease };
    Tk86::invoke ( 'place', 'forget', $self->PathName );
    $self->{_posted} = 0;
    return;
}

sub FocusIn ($self) {
    $self->focus;
    $self->selection ( 'from', 0 );
    $self->selection ( 'to',   'end' );
    $self->icursor   ('end');
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = Tk86::Widget::configure ($self);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        my %have   = map { $_->[0] => 1 } @rows;
        push @rows, $self->_custom_option_row ('-value')
            unless $have{-value};
        push @rows, $self->_custom_option_row ('-command')
            unless $have{-command};
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        return Tk86::list_result ( $self->_custom_option_row ( $args[0] ) )
            if $args[0] eq '-value' || $args[0] eq '-command';
        return Tk86::Widget::configure ( $self, $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    $self->value ( delete $args{-value} )            if exists $args{-value};
    $self->{_float_command} = delete $args{-command} if exists $args{-command};
    Tk86::Widget::configure ( $self, %args )         if %args;
    return [];
}

sub cget ( $self, $option ) {
    return $self->get              if $option eq '-value';
    return $self->{_float_command} if $option eq '-command';
    return Tk86::Widget::cget ( $self, $option );
}

sub manager ($self) {
    my $manager = Tk86::Widget::manager ($self);
    return defined($manager) && length($manager) ? $manager : undef;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, qw( -value -command -highlightthickness ) );

1;
