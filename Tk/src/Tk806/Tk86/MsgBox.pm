package Tk::Tk86::MsgBox;
use v5.44;
use Carp ();
use parent 'Tk::Tk86::Toplevel';
use Tk::Tk86         ();
use Tk::Tk86::Frame  ();
use Tk::Tk86::Label  ();
use Tk::Tk86::Button ();

my %TYPES = (
    abortretryignore => [ [ abort => 'Abort' ], [ retry => 'Retry' ], [ ignore => 'Ignore' ] ],
    ok               => [ [ ok    => 'OK' ] ],
    okcancel         => [ [ ok => 'OK' ], [ cancel => 'Cancel' ] ],
    retrycancel      => [ [ retry => 'Retry' ], [ cancel => 'Cancel' ] ],
    yesno            => [ [ yes => 'Yes' ], [ no => 'No' ] ],
    yesnocancel      => [ [ yes => 'Yes' ], [ no => 'No' ], [ cancel => 'Cancel' ] ],
);

sub new ( $class, $parent, %args ) {
    my $icon    = delete $args{-icon}    // 'info';
    my $type    = delete $args{-type}    // 'ok';
    my $message = delete $args{-message} // '';
    my $detail  = delete $args{-detail}  // '';
    my $title   = delete $args{-title}   // ' ';
    my $default = delete $args{-default};
    Carp::croak ("bad -icon value \"$icon\"") unless $icon =~ /\A(?:info|warning|error|question)\z/;
    Carp::croak ("bad -type value \"$type\"") unless exists $TYPES{$type};
    my $self = $class->SUPER::new ( $parent, -title => $title, %args );
    $self->{_icon}    = $icon;
    $self->{_type}    = $type;
    $self->{_message} = $message;
    $self->{_detail}  = $detail;
    $self->{_title}   = $title;
    $self->{_default} = $default // $TYPES{$type}[0][0];
    $self->withdraw;
    return $self;
}

sub _build ($self) {
    $_->destroy for $self->children;
    my $top = Tk::Tk86::Frame->new ( $self, -relief => 'raised', -bd => 1 );
    my $bot = Tk::Tk86::Frame->new ( $self, -relief => 'raised', -bd => 1 );
    $top->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $bot->pack ( -side => 'bottom', -fill => 'x' );

    my $icon = Tk::Tk86::Label->new ( $top, -text => $self->{_icon}, -width => 8 );
    $icon->pack ( -side => 'left', -padx => 6, -pady => 6 );
    my $message = Tk::Tk86::Label->new (
        $top,
        -text       => $self->{_message},
        -anchor     => 'nw',
        -justify    => 'left',
        -wraplength => '3i',
    );
    $message->pack   ( -side => 'left', -expand => 1, -fill => 'both', -padx => 6, -pady => 6 );
    $self->Advertise ( message => $message );

    if ( $self->{_detail} ne '' ) {
        my $detail = Tk::Tk86::Label->new (
            $top,
            -text       => $self->{_detail},
            -anchor     => 'nw',
            -justify    => 'left',
            -wraplength => '3i',
        );
        $detail->pack    ( -side => 'bottom', -fill => 'x', -padx => 6 );
        $self->Advertise ( detail => $detail );
    }

    $self->{_cancel} = $self->{_type} eq 'ok' ? 'ok' : 'cancel';
    for my $spec ( @{ $TYPES{ $self->{_type} } } ) {
        my ( $name, $label ) = @{$spec};
        my $button = Tk::Tk86::Button->new ( $bot, -text => $label );
        $button->configure ( -command => sub { $self->{_selected} = $name } );
        $button->bind    ( '<Return>', sub { $self->{_selected} = $name } );
        $button->bind    ( '<Escape>', sub { $self->{_selected} = $self->{_cancel} } );
        $button->pack    ( -side => 'left', -expand => 1, -fill => 'x', -padx => 4, -pady => 4 );
        $self->Advertise ( $name => $button );
    }
    $self->protocol ( 'WM_DELETE_WINDOW', sub { $self->{_selected} = $self->{_cancel} } );
    $self->bind     ( '<Escape>', sub { $self->{_selected} = $self->{_cancel} } );
    $self->bind     ( '<Return>', sub { $self->{_selected} = $self->{_default} } );
    my $default = $self->Subwidget ( $self->{_default} );
    $default->focus if $default;
    return;
}

sub Show ($self) {
    $self->_build;
    $self->{_selected} = undef;
    $self->deiconify;
    $self->safeGrab;
    $self->lift;
    while ( !defined( $self->{_selected} ) && $self->Exists ) {
        Tk::Tk86::doOneEvent (Tk::Tk86::ALL_EVENTS);
    }
    $self->withdraw if $self->Exists;
    $self->safeGrabRelease;
    return $self->{_selected};
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args      = @args;
        my $has_title = exists $args{-title};
        $self->{_message} = $args{-message} if exists $args{-message};
        $self->{_detail}  = $args{-detail}  if exists $args{-detail};
        $self->{_title}   = $args{-title}   if $has_title;
        $self->{_default} = $args{-default} if exists $args{-default};
        $self->{_icon}    = $args{-icon}    if exists $args{-icon};
        $self->{_type}    = $args{-type}    if exists $args{-type};
        delete @args{qw(-message -detail -title -default -icon -type)};
        $self->SUPER::configure (%args)             if %args;
        $self->title            ( $self->{_title} ) if $has_title;
        return $self;
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    return $self->{_message} if $option eq '-message';
    return $self->{_detail}  if $option eq '-detail';
    return $self->{_title}   if $option eq '-title';
    return $self->{_default} if $option eq '-default';
    return $self->{_icon}    if $option eq '-icon';
    return $self->{_type}    if $option eq '-type';
    return $self->SUPER::cget ($option);
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -message -detail -title -default -icon -type ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk::Tk86::Widget::configure ($self)
                if !@rows || ref( $rows[0] ) ne 'ARRAY';
            my @merged = $self->_merge_custom_option_rows (@rows);
            return wantarray ? @merged : \@merged;
        }
        if ( @args == 1 ) {
            if ( my $row = $self->_custom_option_row ( $args[0] ) ) {
                return $row;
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
        return $self;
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
