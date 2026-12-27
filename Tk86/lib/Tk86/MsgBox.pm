package Tk86::MsgBox;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk86::Toplevel';
use Tk86         ();
use Tk86::Frame  ();
use Tk86::Label  ();
use Tk86::Button ();
use Tk86::Ev     ();

my %META = (
    '-message'    => [ 'message',    'Message',    '' ],
    '-detail'     => [ 'detail',     'Detail',     '' ],
    '-title'      => [ 'title',      'Title',      ' ' ],
    '-default'    => [ 'default',    'Default',    '' ],
    '-icon'       => [ 'icon',       'Icon',       'info' ],
    '-type'       => [ 'type',       'Type',       'ok' ],
    '-separator'  => [ 'separator',  'Separator',  1 ],
    '-justify'    => [ 'justify',    'Justify',    'left' ],
    '-wraplength' => [ 'wraplength', 'Wraplength', '3i' ],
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
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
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

my %TYPES = (
    abortretryignore => [ [ abort => 'Abort' ], [ retry => 'Retry' ], [ ignore => 'Ignore' ] ],
    ok               => [ [ ok    => 'OK' ] ],
    okcancel         => [ [ ok => 'OK' ], [ cancel => 'Cancel' ] ],
    retrycancel      => [ [ retry => 'Retry' ], [ cancel => 'Cancel' ] ],
    yesno            => [ [ yes => 'Yes' ], [ no => 'No' ] ],
    yesnocancel      => [ [ yes => 'Yes' ], [ no => 'No' ], [ cancel => 'Cancel' ] ],
);

sub _image_icon ($icon) {
    return 1 if blessed ($icon) && $icon->isa ('Tk86::Image');
    return 0 if ref($icon);
    my @names = eval { Tk86::splitList ( Tk86::invoke ( 'image', 'names' ) ) };
    return scalar grep { $_ eq $icon } @names;
}

sub _check_icon ($icon) {
    return if ( !ref($icon) && $icon =~ /\A(?:info|warning|error|question)\z/ );
    return if _image_icon ($icon);
    Carp::croak ("bad -icon value \"$icon\"");
}

sub _button_names ($type) {
    return map { $_->[0] } @{ $TYPES{$type} };
}

sub _check_default ( $type, $default ) {
    return 1 if grep { $_ eq $default } _button_names ($type);
    Carp::croak ("bad -default value \"$default\"");
}

sub new ( $class, $parent, %args ) {
    my $icon       = delete $args{-icon} // 'info';
    my $type       = lc( delete $args{-type} // 'ok' );
    my $message    = delete $args{-message} // '';
    my $detail     = delete $args{-detail}  // '';
    my $title      = delete $args{-title}   // ' ';
    my $default    = delete $args{-default};
    my $separator  = delete $args{-separator}  // 1;
    my $justify    = delete $args{-justify}    // 'left';
    my $wraplength = delete $args{-wraplength} // '3i';
    _check_icon ($icon);
    Carp::croak ("bad -type value \"$type\"") unless exists $TYPES{$type};
    my $self = $class->SUPER::new ( $parent, -title => $title, %args );
    $self->{_icon}       = $icon;
    $self->{_type}       = $type;
    $self->{_message}    = $message;
    $self->{_detail}     = $detail;
    $self->{_title}      = $title;
    $self->{_default}    = $default // $TYPES{$type}[0][0];
    $self->{_separator}  = $separator ? 1 : 0;
    $self->{_justify}    = $justify;
    $self->{_wraplength} = $wraplength;
    _check_default ( $type, $self->{_default} ) if defined($default);
    $self->withdraw;
    return $self;
}

sub _tk_messageBox {
    my (%args) = @_;
    my $parent = delete $args{-parent};
    my $md     = $parent->MsgBox (%args);
    my $an     = $md->Show;
    $md->destroy if $md && $md->Exists;
    return $an;
}

sub _invoke_named_button ( $self, $name ) {
    my $button = $self->{_buttons}{$name};
    return $button->invoke if $button;
    $self->{_selected} = $name;
    return;
}

sub _invoke_default_button ($self) {
    my $focus = eval { $self->focusCurrent };
    if ( blessed ($focus) && $focus->isa ('Tk86::Button') ) {
        for my $button ( values %{ $self->{_buttons} // {} } ) {
            return $button->invoke if $button == $focus;
        }
    }
    return $self->_invoke_named_button ( $self->{_default} );
}

sub _build ($self) {
    $_->destroy for $self->children;
    $self->{_buttons} = {};
    my $top = Tk86::Frame->new ( $self, -relief => 'raised', -bd => 1 );
    my $bot = Tk86::Frame->new ( $self, -relief => 'raised', -bd => 1 );
    $top->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $bot->pack ( -side => 'bottom', -fill => 'x' );
    if ( $self->{_separator} ) {
        my $sep = Tk86::Frame->new ( $self, -height => 1, -bd => 1, -relief => 'sunken' );
        $sep->pack       ( -side => 'bottom', -fill => 'x' );
        $self->Advertise ( separator => $sep );
    }

    my %icon_options =
        _image_icon ( $self->{_icon} )
        ? ( -image => $self->{_icon} )
        : ( -bitmap => $self->{_icon} );
    my $icon = Tk86::Label->new ( $top, %icon_options, -width => 8 );
    $icon->pack      ( -side => 'left', -padx => 6, -pady => 6 );
    $self->Advertise ( icon => $icon );
    my $message = Tk86::Label->new (
        $top,
        -text       => $self->{_message},
        -anchor     => 'nw',
        -justify    => $self->{_justify},
        -wraplength => $self->{_wraplength},
    );
    $message->pack   ( -side => 'left', -expand => 1, -fill => 'both', -padx => 6, -pady => 6 );
    $self->Advertise ( message => $message );

    if ( $self->{_detail} ne '' ) {
        my $detail = Tk86::Label->new (
            $top,
            -text       => $self->{_detail},
            -anchor     => 'nw',
            -justify    => $self->{_justify},
            -wraplength => $self->{_wraplength},
        );
        $detail->pack    ( -side => 'bottom', -fill => 'x', -padx => 6 );
        $self->Advertise ( detail => $detail );
    }

    $self->{_cancel} = $self->{_type} eq 'ok' ? 'ok' : 'cancel';
    for my $spec ( @{ $TYPES{ $self->{_type} } } ) {
        my ( $name, $label ) = @{$spec};
        my $button = Tk86::Button->new (
            $bot,
            -text      => $label,
            -underline => 0,
            -default   => $name eq $self->{_default} ? 'active' : 'normal',
        );
        $button->configure ( -command => sub { $self->{_selected} = $name } );
        $button->bind      ( '<Return>', sub { return $button->invoke } );
        $button->bind      ( '<Escape>',
            sub { return $self->_invoke_named_button ( $self->{_cancel} ) } );
        $button->pack    ( -side => 'left', -expand => 1, -fill => 'x', -padx => 4, -pady => 4 );
        $self->Advertise ( $name => $button );
        $self->{_buttons}{$name} = $button;
    }
    $self->protocol ( 'WM_DELETE_WINDOW',
        sub { return $self->_invoke_named_button ( $self->{_cancel} ) } );
    $self->bind ( '<Escape>', sub { return $self->_invoke_named_button ( $self->{_cancel} ) } );
    $self->bind ( '<Return>', sub { return $self->_invoke_default_button } );
    $self->bind (
        '<Alt-Key>',
        [
            sub { my ( $widget, $char ) = @_; $self->AltKeyInDialog ($char); return },
            Tk86::Ev->new ('A')
        ]
    );
    $self->bind (
        '<Destroy>',
        sub {
            $self->{_selected} //= $self->{_cancel} if $self->{_cancel};
            return;
        }
    );
    return;
}

sub Show ($self) {
    $self->_build;
    $self->{_selected} = undef;
    my $old_focus = $self->focusSave;
    my $old_grab  = $self->grabSave;
    if ( $self->Parent && eval { $self->Parent->winfo ('viewable') } ) {
        eval { $self->transient ( $self->Parent->toplevel->PathName ) };
    }
    if ( $self->can ('Popup') ) {
        $self->Popup;
    }
    else {
        $self->deiconify;
        $self->update;
    }
    if ( $self->Exists ) {
        my $default = $self->Subwidget ( $self->{_default} );
        $default->focus if $default;
        $self->safeGrab;
        $self->lift;

        while ( !defined( $self->{_selected} ) && $self->Exists ) {
            Tk86::doOneEvent (Tk86::ALL_EVENTS);
        }
        $self->withdraw if $self->Exists;
        $self->safeGrabRelease;
    }
    my $result = defined( $self->{_selected} ) ? $self->{_selected} : $self->{_cancel};
    eval { $old_focus-> () } if ref($old_focus) eq 'CODE';
    eval { $old_grab-> () }  if ref($old_grab) eq 'CODE';
    return $result;
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args      = @args;
        my $has_title = exists $args{-title};
        $self->{_message} = $args{-message} if exists $args{-message};
        $self->{_detail}  = $args{-detail}  if exists $args{-detail};
        $self->{_title}   = $args{-title}   if $has_title;
        if ( exists $args{-icon} ) {
            _check_icon ( $args{-icon} );
            $self->{_icon} = $args{-icon};
        }
        if ( exists $args{-type} ) {
            my $type = lc( $args{-type} // '' );
            Carp::croak ("bad -type value \"$args{-type}\"") unless exists $TYPES{$type};
            $self->{_type}    = $type;
            $self->{_default} = $TYPES{ $self->{_type} }[0][0]
                unless grep { $_ eq $self->{_default} } _button_names ( $self->{_type} );
        }
        if ( exists $args{-default} ) {
            _check_default ( $self->{_type}, $args{-default} );
            $self->{_default} = $args{-default};
        }
        $self->{_separator}  = $args{-separator} ? 1 : 0 if exists $args{-separator};
        $self->{_justify}    = $args{-justify}           if exists $args{-justify};
        $self->{_wraplength} = $args{-wraplength}        if exists $args{-wraplength};
        delete @args{
            qw(-message -detail -title -default -icon -type
                -separator -justify -wraplength)
        };
        $self->SUPER::configure (%args)             if %args;
        $self->title            ( $self->{_title} ) if $has_title;
        return $self;
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    return $self->{_message}    if $option eq '-message';
    return $self->{_detail}     if $option eq '-detail';
    return $self->{_title}      if $option eq '-title';
    return $self->{_default}    if $option eq '-default';
    return $self->{_icon}       if $option eq '-icon';
    return $self->{_type}       if $option eq '-type';
    return $self->{_separator}  if $option eq '-separator';
    return $self->{_justify}    if $option eq '-justify';
    return $self->{_wraplength} if $option eq '-wraplength';
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -message -detail -title -default -icon -type -separator -justify -wraplength ) );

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
        my $value = eval { $self->$tk86_original_cget ($option) };
        return $value unless $@;
        return undef if $@ =~ /unknown option/i;
        die $@;
    };
}

1;
