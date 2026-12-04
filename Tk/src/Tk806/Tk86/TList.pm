package Tk::Tk86::TList;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Frame';
use Tk::Tk86            ();
use Tk::Tk86::Listbox   ();
use Tk::Tk86::Scrollbar ();

my %DEFAULT = (
    -selectmode       => 'browse',
    -selectbackground => undef,
    -selectforeground => undef,
    -font             => undef,
    -foreground       => undef,
    -height           => undef,
    -width            => undef,
    -itemtype         => 'text',
    -separator        => '.',
    -browsecmd        => undef,
    -command          => undef,
);

sub _options_from_args ($args) {
    my %options = %DEFAULT;
    for my $name ( keys %DEFAULT ) {
        $options{$name} = delete $args->{$name} if exists $args->{$name};
    }
    return \%options;
}

sub new ( $class, $parent, %args ) {
    my $options      = _options_from_args ( \%args );
    my $self         = $class->_create ( $parent, 'frame', 'tlist', %args );
    my %list_options = ( -selectmode => $options->{-selectmode} );
    for my $name (qw(-selectbackground -selectforeground -font -foreground -height -width)) {
        $list_options{$name} = $options->{$name} if defined $options->{$name};
    }
    my $list = Tk::Tk86::Listbox->new   ( $self, %list_options );
    my $sbar = Tk::Tk86::Scrollbar->new ( $self, -orient => 'vertical' );
    $list->pack      ( -side => 'left',  -expand => 1, -fill => 'both' );
    $sbar->pack      ( -side => 'right', -fill   => 'y' );
    $list->configure ( -yscrollcommand => [ 'set',   $sbar ] );
    $sbar->configure ( -command        => [ 'yview', $list ] );
    $self->Advertise ( listbox => $list );
    $self->Advertise ( sbar    => $sbar );
    $self->{_list}      = $list;
    $self->{_entries}   = [];
    $self->{_options}   = $options;
    $self->{_anchor}    = undef;
    $self->{_browsecmd} = $options->{-browsecmd};
    $self->{_command}   = $options->{-command};
    $list->bind ( '<<ListboxSelect>>', sub { return $self->_browse_selection } );
    return $self;
}

sub _option ( $self, $name ) {
    return $self->{_options}{$name};
}

sub _call_callback ( $self, $callback, @args ) {
    return unless defined($callback);
    return $callback-> ( $self, @args ) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, @args );
    }
    return $callback->Call ( $self, @args ) if $callback->can ('Call');
    return;
}

sub _browse_selection ($self) {
    my @selected = $self->{_list}->curselection;
    return unless @selected;
    my $index = $selected[0];
    $self->_call_callback ( $self->{_browsecmd}, $index, $self->{_entries}[$index] );
    return;
}

sub insert ( $self, $index, @items ) {
    if ( $index eq 'end' ) {
        push @{ $self->{_entries} }, @items;
        $self->{_list}->insert ( 'end', @items );
    }
    else {
        the_index ($index);
        my $at = $index =~ /\A\d+\z/ ? $index : scalar @{ $self->{_entries} };
        splice @{ $self->{_entries} }, $at, 0, @items;
        $self->{_list}->delete ( 0, 'end' );
        $self->{_list}->insert ( 'end', @{ $self->{_entries} } ) if @{ $self->{_entries} };
    }
    return;
}

sub the_index {
    my $index = shift;
    return $index if defined($index) && $index =~ /\A-?\d+\z/;
    return 0;
}

sub delete ( $self, $operation, @args ) {
    if ( $operation eq 'all' ) {
        $self->{_entries} = [];
        $self->{_list}->delete ( 0, 'end' );
    }
    elsif ( $operation eq 'entry' ) {
        my $index = $args[0];
        $index = $self->{_list}->Index ($index) // return;
        splice @{ $self->{_entries} }, $index, 1;
        $self->{_list}->delete ($index);
    }
    else {
        my $index = $operation;
        splice @{ $self->{_entries} }, $index, 1;
        $self->{_list}->delete ($index);
    }
    return;
}

sub entrycget ( $self, $index, $option ) {
    $index = $self->{_list}->Index ($index);
    return $self->{_entries}[$index] if $option eq '-text';
    return $self->{_list}->itemcget ( $index, $option );
}

sub entryconfigure ( $self, $index, %args ) {
    $index = $self->{_list}->Index ($index);
    if ( exists $args{-text} ) {
        $self->{_entries}[$index] = delete $args{-text};
        $self->{_list}->delete ($index);
        $self->{_list}->insert ( $index, $self->{_entries}[$index] );
    }
    if (%args) {
        $self->{_list}->itemconfigure ( $index, %args );
    }
    return $self;
}

sub anchor ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_list}->selectionClear ( 0, 'end' );
    }
    elsif ( $operation eq 'set' ) {
        $self->{_list}->selectionSet ( $args[0] );
        $self->{_list}->activate     ( $args[0] );
    }
    return $self->{_list}->index ('anchor');
}

sub selection ( $self, $operation, @args ) {
    if ( $operation eq 'clear' ) {
        $self->{_list}->selectionClear ( $args[0] // 0, $args[1] // 'end' );
    }
    elsif ( $operation eq 'set' ) {
        $self->{_anchor} = $args[0] if @args;
        $self->{_list}->selectionSet (@args);
    }
    elsif ( $operation eq 'get' ) {
        return $self->{_list}->curselection;
    }
    elsif ( $operation eq 'includes' ) {
        return $self->{_list}->selectionIncludes ( $args[0] );
    }
    return;
}

sub info ( $self, $what, @args ) {
    if ( $what eq 'selection' ) {
        return $self->{_list}->curselection;
    }
    if ( $what eq 'anchor' || $what eq 'dragsite' || $what eq 'dropsite' ) {
        return $self->{_anchor} if defined $self->{_anchor};
        my @selected = $self->{_list}->curselection;
        return $selected[0] // 0;
    }
    return;
}

sub nearest ( $self, $y ) {
    return $self->{_list}->Nearest ($y);
}

sub see ( $self, $index ) {
    $self->{_list}->See ($index);
    return;
}

sub xview ( $self, @args ) {
    return $self->{_list}->XView (@args);
}

sub yview ( $self, @args ) {
    return $self->{_list}->YView (@args);
}

sub size ($self) {
    return scalar @{ $self->{_entries} };
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        my $native = Tk::Tk86::Widget::configure ($self);
        my @rows   = ref($native) eq 'ARRAY' ? @{$native} : ();
        my %have   = map { $_->[0] => 1 } @rows;
        for my $option ( sort keys %{ $self->{_options} } ) {
            next if $have{$option};
            push @rows, $self->_custom_option_row ($option);
        }
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return $self->_custom_option_row ($option)
            if exists $self->{_options}{$option};
        return Tk::Tk86::Widget::configure ( $self, $option );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %custom;
    for my $name ( keys %args ) {
        $custom{$name} = delete $args{$name} if exists $self->{_options}{$name};
    }
    $self->{_options}{$_} = $custom{$_} for keys %custom;
    $self->{_browsecmd}   = $custom{-browsecmd} if exists $custom{-browsecmd};
    $self->{_command}     = $custom{-command}   if exists $custom{-command};
    my %list_options;
    for my $name (
        qw(-selectmode -selectbackground -selectforeground -font -foreground -height -width))
    {
        $list_options{$name} = $custom{$name} if exists $custom{$name};
    }
    $self->{_list}->configure (%list_options) if %list_options;
    Tk::Tk86::Widget::configure ( $self, %args ) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    if ( exists $self->{_options}{$option} ) {
        return $self->{_options}{$option} if defined $self->{_options}{$option};
        my $value = eval { $self->{_list}->cget ($option) };
        return $value unless $@;
        return $self->{_options}{$option};
    }
    return Tk::Tk86::Widget::cget ( $self, $option );
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -browsecmd -command -selectmode -selectbackground -selectforeground -font -foreground -height -width -itemtype -separator )
);

1;
