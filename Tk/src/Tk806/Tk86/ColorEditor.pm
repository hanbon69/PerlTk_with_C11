package Tk::Tk86::ColorEditor;
use v5.44;
use parent 'Tk::Tk86::Toplevel';
use Tk::Tk86              ();
use Tk::Tk86::Button      ();
use Tk::Tk86::ColorSelect ();
use Tk::Tk86::Frame       ();

sub new ( $class, $parent, %args ) {
    my $color     = delete $args{-color};
    my $highlight = delete $args{-highlight} // 'background';
    my $widgets   = delete $args{-widgets};
    my $command   = delete $args{-command};
    my $space     = delete $args{-color_space};
    my $title     = delete $args{-title} // 'Color Editor';
    my $self      = $class->SUPER::new ( $parent, -title => $title, %args );
    $self->{_color}       = $color;
    $self->{_highlight}   = $highlight;
    $self->{_widgets}     = $widgets // [];
    $self->{_command}     = $command;
    $self->{_title}       = $title;
    $self->{_color_space} = $space;
    my $select = Tk::Tk86::ColorSelect->new (
        $self,
        -color => $color,
        defined($space) ? ( -color_space => $space ) : ()
    );
    $select->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $buttons = Tk::Tk86::Frame->new ($self);
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $apply = Tk::Tk86::Button->new ( $buttons, -text => 'Apply' );
    my $close = Tk::Tk86::Button->new ( $buttons, -text => 'Close' );
    $apply->pack      ( -side => 'left',  -padx => 4, -pady => 4 );
    $close->pack      ( -side => 'right', -padx => 4, -pady => 4 );
    $apply->configure ( -command => sub { $self->Apply } );
    $close->configure ( -command => sub { $self->Close } );
    $self->Advertise  ( colorselect => $select );
    $self->Advertise  ( apply       => $apply );
    $self->Advertise  ( close       => $close );
    $self->{_defaults} = [];

    for my $widget ( @{ $self->{_widgets} } ) {
        next unless $widget && $widget->can ('cget');
        my $option = '-' . lc($highlight);
        my $value  = eval { $widget->cget ($option) };
        push @{ $self->{_defaults} }, [ $widget, $option, $value ] if defined($value);
    }
    $self->bind ( '<Return>', sub { $self->Apply } );
    $self->bind ( '<Escape>', sub { $self->Close } );
    $self->withdraw;
    return $self;
}

sub color ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_color} = $value;
        $self->Subwidget ('colorselect')->color ($value);
    }
    return $self->Subwidget ('colorselect')->color;
}

sub highlight ( $self, $value = undef ) {
    $self->{_highlight} = $value if defined($value);
    return $self->{_highlight};
}

sub title ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_title} = $value;
        $self->SUPER::title ($value);
    }
    return $self->{_title};
}

sub widgets ( $self, $value = undef ) {
    $self->{_widgets} = $value if defined($value);
    return $self->{_widgets};
}

sub delete_widgets ( $self, $remove ) {
    my %drop = map { $_ => 1 } @{$remove};
    $self->{_widgets} = [ grep { !$drop{$_} } @{ $self->{_widgets} } ];
    return;
}

sub Apply ($self) {
    my $type  = $self->{_highlight};
    my $color = $self->color;
    $self->set_colors ( $type, $color );
    if ( ref( $self->{_command} ) eq 'CODE' ) {
        $self->{_command}-> ( $self, $type, $color );
    }
    return $color;
}

sub ApplyDefault ($self) {
    for my $entry ( @{ $self->{_defaults} } ) {
        my ( $widget, $option, $value ) = @{$entry};
        next unless $widget && $widget->Exists;
        eval { $widget->configure ( $option => $value ) };
    }
    return;
}

sub color_space ( $self, $value = undef ) {
    $self->Subwidget ('colorselect')->color_space ($value) if defined($value);
    return $self->Subwidget ('colorselect')->color_space;
}

sub set_colors ( $self, $type, $color ) {
    for my $widget ( @{ $self->{_widgets} } ) {
        next unless $widget && $widget->Exists;
        my $option = '-' . lc($type);
        if ( defined($color) ) {
            eval { $widget->configure ( $option => $color ) };
        }
        else {
            my $default = eval { $widget->cget ($option) };
            eval { $widget->configure ( $option => $default ) } if defined($default);
        }
    }
    return;
}

sub Show ($self) {
    $self->deiconify;
    $self->lift;
    return $self->color;
}

sub Close ($self) {
    $self->withdraw;
    return;
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args = @args;
        $self->color     ( $args{-color} )     if exists $args{-color};
        $self->highlight ( $args{-highlight} ) if exists $args{-highlight};
        $self->widgets   ( $args{-widgets} )   if exists $args{-widgets};
        $self->{_command} = $args{-command} if exists $args{-command};
        $self->title       ( $args{-title} )       if exists $args{-title};
        $self->color_space ( $args{-color_space} ) if exists $args{-color_space};
        delete @args{qw(-color -highlight -widgets -command -title -color_space)};
        return $self->SUPER::configure (%args) if %args;
        return $self;
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    return $self->color       if $option eq '-color';
    return $self->highlight   if $option eq '-highlight';
    return $self->widgets     if $option eq '-widgets';
    return $self->{_command}  if $option eq '-command';
    return $self->{_title}    if $option eq '-title';
    return $self->color_space if $option eq '-color_space';
    return $self->SUPER::cget ($option);
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -color -highlight -widgets -command -title -color_space ) );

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
