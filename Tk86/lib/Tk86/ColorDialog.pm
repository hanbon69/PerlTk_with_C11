package Tk86::ColorDialog;
use v5.44;
use utf8;
use Carp;
use Time::HiRes qw(sleep);
use parent 'Tk86::Toplevel';
use Tk86 ();

my %META = (
    '-color'        => [ 'background',  'Background', '#d9d9d9' ],
    '-initialcolor' => [ 'background',  'Background', '#d9d9d9' ],
    '-color_space'  => [ 'color_space', 'ColorSpace', 'hsb' ],
    '-title'        => [ undef,         undef,        'ColorDialog' ],
);

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $meta{ $row->[0] } )
        {
            next if $placed{ $row->[0] }++;
            push @out, $self->_custom_option_row ( $row->[0] );
        }
        else {
            $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
            push @out, $row;
        }
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub new ( $class, $parent, %args ) {
    my $color = delete $args{-color} // delete $args{-initialcolor};
    my $space = delete $args{-color_space};
    my $title = delete $args{-title};
    my $foreground;
    my $has_foreground = 0;
    if ( exists $args{-foreground} ) {
        $foreground     = delete $args{-foreground};
        $has_foreground = 1;
    }
    if ( exists $args{-fg} ) {
        $foreground     = delete $args{-fg};
        $has_foreground = 1;
    }
    my %popup;
    for my $option (qw(-popover -popanchor -overanchor)) {
        $popup{$option} = delete $args{$option} if exists $args{$option};
    }
    my $self = $class->_create ( $parent, 'toplevel', 'colordialog', %args );
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    if ($has_foreground) {
        $self->_exposed_option_set ( -foreground => $foreground );
    }
    $self->{_exposed_options}{-foreground} //= '#000000';
    $self->title     ( defined($title) ? $title : 'ColorDialog' );
    $self->transient ( $parent->PathName );
    $self->{_done}   = 0;
    $self->{_result} = undef;
    my $select = $self->ColorSelect (
        -color => $color,
        defined($space) ? ( -color_space => $space ) : ()
    );
    $select->pack ( -side => 'top', -fill => 'both', -expand => 1 );
    my $buttons = $self->Frame;
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $accept = $self->Button (
        -text    => 'Accept',
        -command => sub { return $self->Accept }
    );
    my $cancel = $self->Button (
        -text    => 'Cancel',
        -command => sub { return $self->Cancel }
    );
    $accept->pack ( -side => 'left', -expand => 1, -padx => 3, -pady => 3 );
    $cancel->pack ( -side => 'left', -expand => 1, -padx => 3, -pady => 3 );
    $self->{_select} = $select;
    $self->{_accept} = $accept;
    $self->{_cancel} = $cancel;
    $self->protocol ( 'WM_DELETE_WINDOW', sub { return $self->Cancel } );
    $self->withdraw;
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub color ( $self, $value = undef ) {
    $self->{_select}->color ($value) if defined($value);
    return $self->{_select}->color;
}

sub color_space ( $self, $value = undef ) {
    $self->{_select}->color_space ($value) if defined($value);
    return $self->{_select}->color_space;
}

sub Accept ($self) {
    $self->{_result} = $self->{_select}->cget ('-color');
    $self->{_done}   = 1;
    return 1;
}

sub Cancel ($self) {
    $self->{_result} = 'cancel';
    $self->{_done}   = 1;
    return 1;
}

sub Show ( $self, @args ) {
    $self->configure (@args) if @args;
    $self->_require_alive;
    $self->{_done} = 0;
    $self->deiconify;
    $self->safeGrab;
    $self->{_accept}->focus;
    my $flags = Tk86::WINDOW_EVENTS | Tk86::FILE_EVENTS | Tk86::TIMER_EVENTS | Tk86::IDLE_EVENTS |
        Tk86::DONT_WAIT;
    while ( !$self->{_done} ) {
        my $events = Tk86::doOneEvent ($flags);
        sleep(0.005) unless $events;
    }
    $self->safeGrabRelease;
    $self->withdraw if $self->Exists;
    return $self->{_result};
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure (@args) if !@args || @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args   = @args;
    my @colors = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    if ( exists $args{-color} || exists $args{-initialcolor} ) {
        my $color = exists $args{-color} ? delete $args{-color} : delete $args{-initialcolor};
        $self->{_select}->configure ( -color => $color );
    }
    $self->{_select}->configure ( -color_space => delete $args{-color_space} )
        if exists $args{-color_space};
    my $result = $self->SUPER::configure (%args);
    $self->_propagate_color_options (@colors) if @colors;
    return wantarray ? () : [];
}

sub cget ( $self, $option ) {
    return $self->{_select}->cget ($option)
        if $option eq '-color' || $option eq '-initialcolor' || $option eq '-color_space';
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, qw( -color -color_space -initialcolor ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return Tk86::list_result ($row);
            }
        }
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return wantarray ? () : [];
    };
}

# Tk86 option cget wrapper
{
    my $tk86_original_cget = \&cget;
    no warnings 'redefine';
    *cget = sub {
        my ( $self, $option ) = @_;
        if ( $self->_custom_option_registered ($option) ) {
            my $value = eval { $self->$tk86_original_cget ($option) };
            return $value unless $@;
            return $self->{_exposed_options}{$option};
        }
        return $self->$tk86_original_cget ($option);
    };
}

1;
