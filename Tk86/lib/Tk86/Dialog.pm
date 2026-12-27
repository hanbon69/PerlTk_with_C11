package Tk86::Dialog;
use v5.44;
use utf8;
use Carp ();
use parent 'Tk86::DialogBox';
use Tk86 ();

my $DEFAULT_FONT = '-*-Times-Medium-R-Normal--*-180-*-*-*-*-*-*';

my %MESSAGE_OPTIONS = map { $_ => 1 } qw(
    -activebackground -activeforeground -anchor -compound -cursor
    -disabledforeground -font -height -highlightbackground -highlightcolor
    -highlightthickness -justify -padx -pady -relief -state -takefocus
    -text -textvariable -underline -width -wraplength
);

my %ICON_OPTIONS = map { $_ => 1 } qw( -bitmap -image );

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Foreground',          '#ececec' ],
    '-activeforeground'    => [ 'activeForeground',    'Background',          'Black' ],
    '-anchor'              => [ 'anchor',              'Anchor',              'center' ],
    '-background'          => [ 'background',          'Background',          undef ],
    '-bitmap'              => [ undef,                 undef,                 undef ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         2 ],
    '-command'             => [ undef,                 undef,                 undef ],
    '-compound'            => [ 'compound',            'Compound',            'none' ],
    '-cursor'              => [ 'cursor',              'Cursor',              '' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground',  '#a3a3a3' ],
    '-focus'               => [ undef,                 undef,                 undef ],
    '-font'                => [ 'font',                'Font',                $DEFAULT_FONT ],
    '-foreground'          => [ 'foreground',          'Foreground',          'black' ],
    '-height'              => [ 'height',              'Height',              0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  0 ],
    '-image'               => [ undef,                 undef,                 undef ],
    '-justify'             => [ 'justify',             'Justify',             'center' ],
    '-overanchor'          => [ undef,                 undef,                 undef ],
    '-padx'                => [ 'padX',                'Pad',                 1 ],
    '-pady'                => [ 'padY',                'Pad',                 1 ],
    '-popanchor'           => [ undef,                 undef,                 undef ],
    '-popover'             => [ undef,                 undef,                 undef ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-showcommand'         => [ undef,                 undef,                 undef ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           0 ],
    '-text'                => [ 'text',                'Text',                '' ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-title'               => [ undef,                 undef,                 'Dialog' ],
    '-underline'           => [ 'underline',           'Underline',           -1 ],
    '-width'               => [ 'width',               'Width',                0 ],
    '-wraplength'          => [ 'wrapLength',          'WrapLength',           0 ],
);

sub _custom_option_meta ( $self, $option ) {
    if ( my $meta = $META{$option} ) {
        return @{$meta};
    }
    return $self->SUPER::_custom_option_meta ($option);
}

sub _custom_option_row ( $self, $option ) {
    return $self->_custom_option_row ('-borderwidth') if $option eq '-bd';
    return $self->_custom_option_row ('-background')  if $option eq '-bg';
    if ( $option eq '-fg' ) {
        return [ '-fg', 'foreground', 'Foreground', 'black', $self->cget ('-foreground') ];
    }
    return $self->SUPER::_custom_option_row ($option)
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
        if ( ref($row) eq 'ARRAY' && defined( $row->[0] ) ) {
            my $option = $row->[0];
            if ( $option eq '-bd' ) {
                next if $placed{'-bd'}++;
                my $value = eval { $self->cget ('-borderwidth') };
                push @out, [ '-bd', 'borderWidth', 'BorderWidth', 2, $value ];
                next;
            }
            if ( $option eq '-bg' ) {
                next if $placed{'-bg'}++;
                my $value = eval { $self->cget ('-background') };
                push @out, [ '-bg', 'background', 'Background', undef, $value ];
                next;
            }
            if ( $option eq '-fg' ) {
                next if $placed{'-fg'}++;
                my $value = eval { $self->cget ('-foreground') };
                push @out, [ '-fg', 'foreground', 'Foreground', 'black', $value ];
                next;
            }
            if ( $meta{$option} ) {
                next if $placed{$option}++;
                push @out, $self->_custom_option_row ($option);
                next;
            }
        }
        $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
        push @out, $row;
    }
    return $self->SUPER::_merge_custom_option_rows (@out);
}

sub new ( $class, $parent, %args ) {
    if ( exists $args{-bd} && !exists $args{-borderwidth} ) {
        $args{-borderwidth} = delete $args{-bd};
    }
    else {
        delete $args{-bd};
    }
    if ( exists $args{-bg} && !exists $args{-background} ) {
        $args{-background} = delete $args{-bg};
    }
    else {
        delete $args{-bg};
    }
    if ( exists $args{-fg} && !exists $args{-foreground} ) {
        $args{-foreground} = delete $args{-fg};
    }
    else {
        delete $args{-fg};
    }
    my %message_args;
    my %icon_args;
    for my $option ( keys %MESSAGE_OPTIONS ) {
        $message_args{$option} = delete $args{$option} if exists $args{$option};
    }
    for my $option ( keys %ICON_OPTIONS ) {
        $icon_args{$option} = delete $args{$option} if exists $args{$option};
    }
    $args{-borderwidth} = 2 unless exists $args{-borderwidth};
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_dialog_background} //= '#d9d9d9';
    $self->iconname ('Dialog');

    my $top  = $self->Subwidget ('top');
    my $icon = $top->Label;
    $icon->configure ( -bitmap => $icon_args{-bitmap} ) if exists $icon_args{-bitmap};
    $icon->configure ( -image  => $icon_args{-image} )  if exists $icon_args{-image};
    $icon->pack      ( -side => 'left', -padx => '3m', -pady => '3m' );

    my $text       = delete $message_args{-text} // '';
    my $font       = delete $message_args{-font};
    my $justify    = delete $message_args{-justify}    // 'left';
    my $wraplength = delete $message_args{-wraplength} // '3i';
    my $anchor     = delete $message_args{-anchor};
    $font = $DEFAULT_FONT unless defined($font) && length("$font");

    my %message_options = (
        -wraplength       => $wraplength,
        -justify          => $justify,
        -text             => $text,
        -font             => $font,
        -activeforeground => 'Black',
        -highlightcolor   => 'Black',
    );
    $message_options{-anchor} = $anchor if defined($anchor);
    $message_options{$_} = $message_args{$_} for keys %message_args;
    my $message = $top->Label (%message_options);
    $message->pack (
        -side   => 'right',
        -expand => 1,
        -fill   => 'both',
        -padx   => '3m',
        -pady   => '3m'
    );
    $self->Advertise ( 'message' => $message );
    $self->Advertise ( 'bitmap'  => $icon );
    $self->_apply_dialog_colors;
    return $self;
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure ( $args[0] ) if @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    if ( exists $args{-bd} && !exists $args{-borderwidth} ) {
        $args{-borderwidth} = delete $args{-bd};
    }
    else {
        delete $args{-bd};
    }
    if ( exists $args{-bg} && !exists $args{-background} ) {
        $args{-background} = delete $args{-bg};
    }
    else {
        delete $args{-bg};
    }
    if ( exists $args{-fg} && !exists $args{-foreground} ) {
        $args{-foreground} = delete $args{-fg};
    }
    else {
        delete $args{-fg};
    }
    my $message = $self->Subwidget ('message');
    my $icon    = $self->Subwidget ('bitmap');
    for my $option ( keys %MESSAGE_OPTIONS ) {
        if ( exists $args{$option} ) {
            my $value = delete $args{$option};
            $message->configure ( $option => $value );
        }
    }
    for my $option ( keys %ICON_OPTIONS ) {
        if ( exists $args{$option} ) {
            my $value = delete $args{$option};
            $icon->configure ( $option => $value );
        }
    }
    for my $option ( keys %args ) {
        next if $self->_custom_option_registered ($option);
        my $known = eval { Tk86::invoke ( $self->{_path}, 'configure', $option ); 1 };
        Carp::croak (qq{unknown option "$option"}) unless $known;
    }
    return wantarray ? () : [] if !%args;
    return $self->SUPER::configure (%args);
}

sub cget ( $self, $option ) {
    $option = '-foreground'  if $option eq '-fg';
    $option = '-background'  if $option eq '-bg';
    $option = '-borderwidth' if $option eq '-bd';
    if ( $MESSAGE_OPTIONS{$option} ) {
        my $value = $self->Subwidget ('message')->cget ($option);
        return undef
            if ( $option eq '-cursor' || $option eq '-textvariable' )
            && defined($value)
            && $value eq '';
        return $value;
    }
    if ( $ICON_OPTIONS{$option} ) {
        my $value = $self->Subwidget ('bitmap')->cget ($option);
        return undef if defined($value) && $value eq '';
        return $value;
    }
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -anchor -bitmap -font -image -justify -text -wraplength ),
    keys %META );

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
        return $self->$tk86_original_configure (@args);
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
