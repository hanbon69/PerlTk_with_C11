package Tk86::Dialog;
use v5.44;
use utf8;
use Carp ();
use parent 'Tk86::DialogBox';
use Tk86 ();

sub new ( $class, $parent, %args ) {
    my $text       = delete $args{-text} // '';
    my $bitmap     = delete $args{-bitmap};
    my $image      = delete $args{-image};
    my $font       = delete $args{-font};
    my $justify    = delete $args{-justify}    // 'left';
    my $wraplength = delete $args{-wraplength} // '3i';
    my $anchor     = delete $args{-anchor};
    my $self       = $class->SUPER::new ( $parent, %args );
    $self->iconname ('Dialog');
    my $top  = $self->Subwidget ('top');
    my $icon = $top->Label;
    $icon->configure ( -bitmap => $bitmap ) if defined($bitmap);
    $icon->configure ( -image  => $image )  if defined($image);
    $icon->pack      ( -side => 'left', -padx => '3m', -pady => '3m' );
    my %message_options = (
        -wraplength => $wraplength,
        -justify    => $justify,
        -text       => $text,
    );
    $message_options{-anchor} = $anchor if defined($anchor);
    my $message = $top->Label (%message_options);
    $message->configure ( -font => $font ) if defined($font);
    $message->pack (
        -side   => 'right',
        -expand => 1,
        -fill   => 'both',
        -padx   => '3m',
        -pady   => '3m'
    );
    $self->Advertise ( 'message' => $message );
    $self->Advertise ( 'bitmap'  => $icon );
    return $self;
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure ( $args[0] ) if @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args    = @args;
    my $message = $self->Subwidget ('message');
    my $icon    = $self->Subwidget ('bitmap');
    $message->configure ( -text       => $args{-text} )       if exists $args{-text};
    $message->configure ( -font       => $args{-font} )       if exists $args{-font};
    $message->configure ( -justify    => $args{-justify} )    if exists $args{-justify};
    $message->configure ( -wraplength => $args{-wraplength} ) if exists $args{-wraplength};
    $message->configure ( -anchor     => $args{-anchor} )     if exists $args{-anchor};
    $icon->configure    ( -bitmap     => $args{-bitmap} )     if exists $args{-bitmap};
    $icon->configure    ( -image      => $args{-image} )      if exists $args{-image};
    delete @args{qw(-text -font -justify -wraplength -anchor -bitmap -image)};
    return $self->SUPER::configure (%args);
}

sub cget ( $self, $option ) {
    return $self->Subwidget   ('message')->cget ('-text')       if $option eq '-text';
    return $self->Subwidget   ('message')->cget ('-font')       if $option eq '-font';
    return $self->Subwidget   ('message')->cget ('-justify')    if $option eq '-justify';
    return $self->Subwidget   ('message')->cget ('-wraplength') if $option eq '-wraplength';
    return $self->Subwidget   ('message')->cget ('-anchor')     if $option eq '-anchor';
    return $self->Subwidget   ('bitmap')->cget ('-bitmap')      if $option eq '-bitmap';
    return $self->Subwidget   ('bitmap')->cget ('-image')       if $option eq '-image';
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -anchor -bitmap -font -image -justify -text -wraplength ) );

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
