package Tk86::LabEntry;
use v5.44;
use Carp;
use parent 'Tk86::Frame';
use Tk86        ();
use Tk86::Entry ();
use Tk86::Label ();

our $AUTOLOAD;

my @LABEL_DELEGATE_NAMES = qw(
    Activebackground Activeforeground Anchor Background Bitmap Borderwidth Compound
    Cursor Disabledforeground Font Foreground Height Highlightbackground
    Highlightcolor Highlightthickness Image Justify Padx Pady Relief State
    Takefocus Underline Width Wraplength
);
my %LABEL_DELEGATE = map { ( "-label$_" => '-' . lcfirst($_) ) } @LABEL_DELEGATE_NAMES;
my %LABEL_METHOD_META =
    map { $_ => [ undef, undef, undef ] } qw( -label -labelPack -labelVariable );

sub new ( $class, $parent, %args ) {
    my $label         = delete $args{-label};
    my $labelVariable = delete $args{-labelVariable};
    my $labelPack     = delete $args{-labelPack};
    my $scrollbars    = delete $args{-scrollbars};
    my %label_options;
    for my $option ( keys %LABEL_DELEGATE ) {
        $label_options{$option} = delete $args{$option} if exists $args{$option};
    }
    my $initial_bg =
          exists( $args{-background} ) ? $args{-background}
        : exists( $args{-bg} )         ? $args{-bg}
        :                                undef;
    my $initial_fg =
          exists( $args{-foreground} ) ? $args{-foreground}
        : exists( $args{-fg} )         ? $args{-fg}
        :                                undef;
    my $self = $class->_create ( $parent, 'frame', 'labentry' );
    if ( defined($initial_bg) ) {
        Tk86::Widget::configure ( $self, -background => $initial_bg );
    }
    if ( !exists $args{-background} && !exists $args{-bg} ) {
        $args{-background} = eval { Tk86::Widget::cget ( $self, '-background' ) };
    }

    if (   defined($label)
        || defined($labelVariable)
        || defined($labelPack)
        || %label_options )
    {
        my %labelArgs = ( -text => defined($label) ? $label : '' );
        $labelArgs{-textvariable} = $labelVariable if defined($labelVariable);
        for my $option ( keys %label_options ) {
            $labelArgs{ $LABEL_DELEGATE{$option} } = $label_options{$option};
        }
        my $labelWidget = Tk86::Label->new ( $self, %labelArgs );
        if ( ref($labelPack) eq 'ARRAY' ) {
            $labelWidget->pack ( @{$labelPack} );
        }
        else {
            $labelWidget->pack ( -side => 'top', -anchor => 'w' );
        }
        $self->{_label} = $labelWidget;
        $self->Advertise ( label => $labelWidget );
    }

    my $entry = Tk86::Entry->new ( $self, %args );
    $entry->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $self->{_entry} = $entry;
    $self->Advertise ( entry => $entry );
    if (   defined($initial_fg)
        && defined( $self->{_label} )
        && !exists $label_options{-labelForeground} )
    {
        $self->{_label}->configure ( -foreground => $initial_fg );
    }
    $self->AddScrollbars ($entry) if defined($scrollbars);
    return $self;
}

sub _label_option ($option) {
    return 1 if defined($option) && exists $LABEL_DELEGATE{$option};
    return defined($option) && $option =~ /\A-label(?:Variable|Pack)?\z/;
}

sub _ensure_label ($self) {
    return $self->{_label} if $self->{_label};
    my $labelWidget = Tk86::Label->new ( $self, -text => '' );
    $labelWidget->pack ( -side => 'top', -anchor => 'w' );
    $self->{_label} = $labelWidget;
    $self->Advertise ( label => $labelWidget );
    return $labelWidget;
}

sub _configure_label ( $self, %args ) {
    for my $option ( keys %args ) {
        my $value = $args{$option};
        if ( $option eq '-label' ) {
            my $label = $self->_ensure_label;
            $label->configure ( -text => $value );
            $self->{_label} = $label;
        }
        elsif ( $option eq '-labelVariable' ) {
            my $label = $self->_ensure_label;
            $label->configure ( -textvariable => $value );
            $self->{_label} = $label;
        }
        elsif ( $option eq '-labelPack' ) {
            my $label = $self->{_label};
            if ( !defined($label) ) {
                croak ('-labelPack requires a label');
            }
            $label->pack ( ref($value) eq 'ARRAY' ? @{$value} : $value );
        }
        elsif ( exists $LABEL_DELEGATE{$option} ) {
            my $label = $self->_ensure_label;
            $label->configure ( $LABEL_DELEGATE{$option} => $value );
            $self->{_label} = $label;
        }
    }
    return;
}

sub configure ( $self, @args ) {
    if ( !@args ) {
        return $self->{_entry}->configure;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        return $self->{_entry}->configure ($option)
            unless _label_option ($option) || $option eq '-scrollbars';
        if ( my $target = $LABEL_DELEGATE{$option} ) {
            if ( my $label = $self->{_label} ) {
                my @row = $label->configure ($target);
                $row[0] = $option if @row;
                return \@row;
            }
            return [ $option, $option =~ s/\A-//r, 'Label', undef, undef ];
        }
        return [
            $option, $option =~ s/^-//r,
            'Label',
            $self->cget ($option),
            $self->cget ($option)
        ];
    }
    croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    my %entry;
    my %label;
    for my $option ( keys %args ) {
        if ( _label_option ($option) ) {
            $label{$option} = delete $args{$option};
        }
        elsif ( $option eq '-scrollbars' ) {
            $self->scrollbars ( delete $args{$option} );
        }
        else {
            $entry{$option} = delete $args{$option};
        }
    }
    my @colors = grep { exists $entry{$_} } qw(-background -bg -foreground -fg);
    if (%entry) {
        $self->{_entry}->configure (%entry);
        if ( exists $entry{-background} || exists $entry{-bg} ) {
            my $bg = $self->{_entry}->cget ('-background');
            Tk86::Widget::configure ( $self, -background => $bg ) if defined($bg);
        }
    }
    $self->_configure_label         (%label)  if %label;
    $self->_propagate_color_options (@colors) if @colors;
    return $self;
}

sub cget ( $self, $option ) {
    if ( my $target = $LABEL_DELEGATE{$option} ) {
        return defined( $self->{_label} ) ? $self->{_label}->cget ($target) : undef;
    }
    if ( $option eq '-label' ) {
        return defined( $self->{_label} ) ? $self->{_label}->cget ('-text') : undef;
    }
    if ( $option eq '-labelVariable' ) {
        return undef unless defined( $self->{_label} );
        my $value = $self->{_label}->cget ('-textvariable');
        return ( ref($value) || ( defined($value) && length($value) ) ) ? $value : undef;
    }
    if ( $option eq '-labelPack' ) {
        return undef unless defined( $self->{_label} );
        my @info = eval { $self->{_label}->packInfo };
        return \@info;
    }
    return $self->SUPER::cget ($option) if $option eq '-scrollbars';
    return $self->{_entry}->cget ($option);
}

sub label ( $self, $value = undef ) {
    $self->configure ( -label => $value ) if defined($value);
    return $self->cget ('-label');
}

sub entry ($self) {
    return $self->{_entry};
}

sub AUTOLOAD ( $self, @args ) {
    my $method = $AUTOLOAD;
    $method =~ s/.*:://;
    return $self->{_entry}->$method (@args);
}

sub DESTROY ($self) { return }

sub _custom_option_meta ( $self, $option ) {
    if ( $option eq '-foreground' || $option eq '-fg' ) {
        return ( 'foreground', 'Foreground', 'Black' );
    }
    if ( my $meta = $LABEL_METHOD_META{$option} ) {
        return @{$meta};
    }
    if ( my $target = $LABEL_DELEGATE{$option} ) {
        if ( my $label = $self->{_label} ) {
            my @row = eval { $label->configure ($target) };
            return @row[ 1 .. 3 ] if @row >= 5;
        }
        my $name = $target =~ s/\A-//r;
        return ( $name, ucfirst($name), undef );
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $LABEL_METHOD_META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    return [ $option, undef, undef, undef, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %LABEL_METHOD_META;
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

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -label -labelPack -labelVariable -scrollbars ),
    keys %LABEL_DELEGATE
);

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
