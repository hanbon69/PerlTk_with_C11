package Tk86::InputO;
use v5.44;
use utf8;
use Carp ();
use parent 'Tk86::Widget';
use Tk86 ();

my @OPTION_ORDER = qw(-cursor -height -width);

my %OPTION_META = (
    '-cursor' => [ 'cursor', 'Cursor', '' ],
    '-height' => [ 'height', 'Height', 0 ],
    '-width'  => [ 'width',  'Width',  0 ],
);

my %DEFAULTS = (
    '-cursor' => '',
    '-height' => 0,
    '-width'  => 0,
);

sub _resolve_option ( $class, $option, $style = 'unknown' ) {
    my $shown = defined($option) ? $option : '';
    if ( $style eq 'bad' ) {
        Carp::croak (qq{Bad option `$shown'}) unless defined($option) && length($option);
    }
    else {
        Carp::croak (qq{unknown option "$shown"})
            unless defined($option) && length($option) && $option =~ /\A-/;
    }
    return $option if $OPTION_META{$option};
    my @matches = grep { index( $_, $option ) == 0 } @OPTION_ORDER;
    Carp::croak (qq{ambiguous option "$option"}) if @matches > 1;
    if (@matches) {
        return $matches[0];
    }
    Carp::croak ( $style eq 'bad' ? qq{Bad option `$shown'} : qq{unknown option "$shown"} );
}

sub new ( $class, $parent, @args ) {
    Carp::croak ('Odd number of args to Tk86::InputO->new(...)') if @args % 2;
    my %values = %DEFAULTS;
    for ( my $index = 0 ; $index < @args ; $index += 2 ) {
        my $option = _resolve_option ( $class, $args[$index], 'bad' );
        my $value  = $args[ $index + 1 ];
        if ( $option eq '-cursor' ) {
            $values{$option} = defined($value) ? $value : '';
        }
        else {
            my $pixels = eval { Tk86::invoke ( 'winfo', 'pixels', $parent->PathName, $value ) };
            $values{$option} = defined($pixels) ? int($pixels) : 0 + ( $value // 0 );
        }
    }
    my %native = (
        -class              => 'InputO',
        -borderwidth        => 0,
        -highlightthickness => 0,
        -takefocus          => 0,
        -relief             => 'flat',
    );
    $native{-width}  = $values{'-width'};
    $native{-height} = $values{'-height'};
    $native{-cursor} = $values{'-cursor'} if length( $values{'-cursor'} );
    my $self = $class->_create ( $parent, 'frame', 'inputo', %native );
    $self->{_inputo_options} = \%values;
    return $self;
}

sub _current ( $self, $option ) {
    my $value = $self->{_inputo_options}{$option};
    return '' if $option eq '-cursor' && !defined($value);
    return $value;
}

sub _row ( $self, $option ) {
    my ( $db, $class, $default ) = @{ $OPTION_META{$option} };
    my $current = $self->_current ($option);
    if ( $option eq '-cursor' && !length($current) ) {
        $current = undef;
    }
    return [ $option, $db, $class, $default, $current ];
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( !@args ) {
        my @rows = map { $self->_row ($_) } @OPTION_ORDER;
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = _resolve_option ( ref($self), $args[0] );
        return Tk86::list_result ( $self->_row ($option) );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my @updates;
    for ( my $index = 0 ; $index < @args ; $index += 2 ) {
        my $option = _resolve_option ( ref($self), $args[$index], 'bad' );
        my $value  = $args[ $index + 1 ];
        if ( $option eq '-cursor' ) {
            $value = defined($value) ? $value : '';
            if ( length($value) ) {
                Tk86::invoke ( $self->{_path}, 'configure', '-cursor', $value );
            }
            else {
                eval { Tk86::invoke ( $self->{_path}, 'configure', '-cursor', '' ) };
            }
        }
        else {
            my $pixels = eval { $self->pixels ($value) };
            $value = defined($pixels) ? int($pixels) : 0 + ( $value // 0 );
            Tk86::invoke ( $self->{_path}, 'configure', $option, $value );
        }
        $self->{_inputo_options}{$option} = $value;
    }
    return;
}

sub cget ( $self, $option ) {
    $self->_require_alive;
    my $name = _resolve_option ( ref($self), $option );
    return $self->_current ($name);
}

1;
