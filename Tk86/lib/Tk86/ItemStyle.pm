package Tk86::ItemStyle;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use Tk86         ();
use Tk86::Font   ();

my %ALIAS = (
    '-bg' => '-background',
    '-fg' => '-foreground',
);

my %TYPE_SPECS = (
    text => [
        [ '-anchor',             'anchor',             'Anchor',             'w' ],
        [ '-bg',                 'background',         'Background',         '#d9d9d9' ],
        [ '-fg',                 'foreground',         'Foreground',         'Black' ],
        [ '-font',               'font',               'Font',               'Helvetica -12 bold' ],
        [ '-justify',            'justify',            'Justyfy',            'left' ],
        [ '-padx',               'padX',               'Pad',                2 ],
        [ '-pady',               'padY',               'Pad',                2 ],
        [ '-wraplength',         'wrapLength',         'WrapLength',         0 ],
        [ '-background',         'background',         'Background',         '#d9d9d9' ],
        [ '-foreground',         'foreground',         'Foreground',         'Black' ],
        [ '-activebackground',   'activeBackground',   'ActiveBackground',   '#ececec' ],
        [ '-activeforeground',   'activeForeground',   'ActiveForeground',   'Black' ],
        [ '-selectbackground',   'selectBackground',   'SelectBackground',   '#c3c3c3' ],
        [ '-selectforeground',   'selectForeground',   'SelectForeground',   'Black' ],
        [ '-disabledbackground', 'disabledBackground', 'DisabledBackground', '#a3a3a3' ],
        [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', 'Black' ],
    ],
    image => [
        [ '-anchor',             'anchor',             'Anchor',             'w' ],
        [ '-bg',                 'background',         'Background',         '#d9d9d9' ],
        [ '-fg',                 'foreground',         'Foreground',         'Black' ],
        [ '-padx',               'padX',               'Pad',                0 ],
        [ '-pady',               'padY',               'Pad',                0 ],
        [ '-background',         'background',         'Background',         '#d9d9d9' ],
        [ '-foreground',         'foreground',         'Foreground',         'Black' ],
        [ '-activebackground',   'activeBackground',   'ActiveBackground',   '#ececec' ],
        [ '-activeforeground',   'activeForeground',   'ActiveForeground',   'Black' ],
        [ '-selectbackground',   'selectBackground',   'SelectBackground',   '#c3c3c3' ],
        [ '-selectforeground',   'selectForeground',   'SelectForeground',   'Black' ],
        [ '-disabledbackground', 'disabledBackground', 'DisabledBackground', '#a3a3a3' ],
        [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', 'Black' ],
    ],
    imagetext => [
        [ '-anchor',             'anchor',             'Anchor',             'w' ],
        [ '-bg',                 'background',         'Background',         '#d9d9d9' ],
        [ '-fg',                 'foreground',         'Foreground',         'Black' ],
        [ '-font',               'font',               'Font',               'Helvetica -12 bold' ],
        [ '-gap',                'gap',                'Gap',                4 ],
        [ '-justify',            'justify',            'Justyfy',            'left' ],
        [ '-padx',               'padX',               'Pad',                2 ],
        [ '-pady',               'padY',               'Pad',                2 ],
        [ '-textanchor',         'textAnchor',         'TextAnchor',         'e' ],
        [ '-wraplength',         'wrapLength',         'WrapLength',         0 ],
        [ '-background',         'background',         'Background',         '#d9d9d9' ],
        [ '-foreground',         'foreground',         'Foreground',         'Black' ],
        [ '-activebackground',   'activeBackground',   'ActiveBackground',   '#ececec' ],
        [ '-activeforeground',   'activeForeground',   'ActiveForeground',   'Black' ],
        [ '-selectbackground',   'selectBackground',   'SelectBackground',   '#c3c3c3' ],
        [ '-selectforeground',   'selectForeground',   'SelectForeground',   'Black' ],
        [ '-disabledbackground', 'disabledBackground', 'DisabledBackground', '#a3a3a3' ],
        [ '-disabledforeground', 'disabledForeground', 'DisabledForeground', 'Black' ],
    ],
    window => [
        [ '-anchor', 'anchor', 'Anchor', 'w' ],
        [ '-padx',   'padX',   'Pad',    0 ],
        [ '-pady',   'padY',   'Pad',    0 ],
    ],
);

sub ClassInit {
    my ( $package, $mw ) = @_;
    return $package;
}

sub Install {
    my ( $class, $mw ) = @_;
    return;
}

sub new ( $class, $widget, $type = undef, %args ) {
    Carp::croak ('ItemStyle requires a widget') unless blessed ($widget);
    Carp::croak ('ItemStyle type is required')  unless defined($type) && length($type);
    my $specs = $TYPE_SPECS{$type}
        or Carp::croak (qq{unknown display type "$type"});
    my $refwindow = delete $args{-refwindow};
    $refwindow = $widget unless defined($refwindow);
    my $stylename = delete $args{-stylename};

    my %options;
    my %known;
    for my $spec ( @{$specs} ) {
        my ( $option, $db, $class, $default ) = @{$spec};
        next if exists $ALIAS{$option};
        $options{$option} = $default;
        $known{$option}   = 1;
    }
    for my $name ( keys %args ) {
        my $canonical = $ALIAS{$name} // $name;
        Carp::croak (qq{Bad option `$name'}) unless $known{$canonical};
        $options{$canonical} = $args{$name};
    }
    return bless {
        widget    => $widget,
        type      => $type,
        options   => \%options,
        refwindow => $refwindow,
        stylename => $stylename,
        deleted   => 0,
    }, $class;
}

sub _require_alive ($self) {
    Carp::croak ('ItemStyle has been deleted') if $self->{deleted};
    return;
}

sub _specs ($self) {
    return $TYPE_SPECS{ $self->{type} };
}

sub _canonical_option ( $self, $option ) {
    return $ALIAS{$option} // $option;
}

sub _find_spec ( $self, $option, $canonical_only = 0 ) {
    my $canonical = $self->_canonical_option ($option);
    for my $spec ( @{ $self->_specs } ) {
        next         if $canonical_only && exists $ALIAS{ $spec->[0] };
        return $spec if $spec->[0] eq $canonical;
    }
    return;
}

sub _option_value ( $self, $option ) {
    my $value = $self->{options}{$option};
    if ( $option eq '-font' && defined($value) && !ref($value) ) {
        return Tk86::Font->new_named ( $self->{widget}, "$value" );
    }
    return $value;
}

sub _row ( $self, $spec ) {
    my ( $option, $db, $class, $default ) = @{$spec};
    my $canonical = $self->_canonical_option ($option);
    return [ $option, $db, $class, $default, $self->_option_value ($canonical) ];
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( !@args ) {
        my @rows = map { $self->_row ($_) } @{ $self->_specs };
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 && !ref( $args[0] ) ) {
        my $spec = $self->_find_spec ( $args[0], 1 )
            or Carp::croak (qq{unknown option "$args[0]"});
        return Tk86::list_result ( $self->_row ($spec) );
    }
    Carp::croak ('odd number of arguments to ItemStyle configure') if @args % 2;
    my %args = @args;
    my %updates;
    for my $name ( keys %args ) {
        my $canonical = $self->_canonical_option ($name);
        Carp::croak (qq{Bad option `$name'}) unless $self->_find_spec ($canonical);
        $updates{$canonical} = $args{$name};
    }
    $self->{options}{$_} = $updates{$_} for keys %updates;
    return $self;
}

sub cget ( $self, $option ) {
    $self->_require_alive;
    my $canonical = $self->_canonical_option ($option);
    $self->_find_spec ($canonical)
        or Carp::croak (qq{unknown option "$option"});
    return $self->_option_value ($canonical);
}

sub type ($self) {
    return $self->{type};
}

sub widget ($self) {
    return $self->{widget};
}

sub delete ($self) {
    $self->{options} = {};
    $self->{deleted} = 1;
    return;
}

1;
