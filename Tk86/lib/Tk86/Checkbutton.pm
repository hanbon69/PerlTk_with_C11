package Tk86::Checkbutton;
use v5.44;
use parent 'Tk86::CoreWidget';
use Tk86 ();

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Foreground',         '#ececec' ],
    '-activeforeground'    => [ 'activeForeground',    'Background',         'Black' ],
    '-anchor'              => [ 'anchor',              'Anchor',             'center' ],
    '-background'          => [ 'background',          'Background',         '#d9d9d9' ],
    '-bitmap'              => [ 'bitmap',              'Bitmap',             '' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',        2 ],
    '-command'             => [ 'command',             'Command',            '' ],
    '-compound'            => [ 'compound',            'Compound',           'none' ],
    '-cursor'              => [ 'cursor',              'Cursor',             '' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground', '#a3a3a3' ],
    '-font'                => [ 'font',                'Font',               'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',         'Black' ],
    '-height'              => [ 'height',              'Height',             0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-image'               => [ 'image',               'Image',               undef ],
    '-indicatoron'         => [ 'indicatorOn',         'IndicatorOn',         1 ],
    '-justify'             => [ 'justify',             'Justify',             'center' ],
    '-offrelief'           => [ 'offRelief',           'OffRelief',           'raised' ],
    '-offvalue'            => [ 'offValue',            'Value',               0 ],
    '-onvalue'             => [ 'onValue',             'Value',               1 ],
    '-overrelief'          => [ 'overRelief',          'OverRelief',          '' ],
    '-padx'                => [ 'padX',                'Pad',                 1 ],
    '-pady'                => [ 'padY',                'Pad',                 1 ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-selectcolor'         => [ 'selectColor',         'Background',          '#b03060' ],
    '-selectimage'         => [ 'selectImage',         'SelectImage',         undef ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-text'                => [ 'text',                'Text',                '' ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-underline'           => [ 'underline',           'Underline',           -1 ],
    '-variable'            => [ 'variable',            'Variable',            '' ],
    '-width'               => [ 'width',               'Width',               0 ],
    '-wraplength'          => [ 'wrapLength',          'WrapLength',          0 ],
);

sub _option_meta {
    return \%META;
}

sub _empty_options {
    return { map { $_ => 1 }
            qw(-bitmap -command -cursor -image -selectimage -takefocus -textvariable) };
}

sub _core_defaults {
    return (
        -borderwidth      => 2,
        -activeforeground => 'Black',
        -foreground       => 'Black',
        -highlightcolor   => 'Black',
        -font             => 'Helvetica -12 bold',
        -selectcolor      => '#b03060',
    );
}

sub new ( $class, $parent, %args ) {
    my $default;
    if ( !exists $args{-variable} ) {
        my $value = 0;
        $default = \$value;
        $args{-variable} = $default;
    }
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_default_variable} = $default if $default;
    return $self;
}

sub _sync_value ($self) {
    my $variable = $self->cget ('-variable');
    if (   defined( $self->{_default_variable} )
        && ref($variable) eq 'SCALAR'
        && $variable == $self->{_default_variable} )
    {
        $self->{Value} = ${$variable};
        return;
    }
    if ( !ref($variable) && defined($variable) && length($variable) ) {
        my $value = eval { Tk86::invoke ( 'set', $variable ) };
        $self->{Value} = $value if defined($value);
    }
    return;
}

sub invoke ($self) {
    my $result = $self->_invoke_parts ('invoke');
    $self->_sync_value;
    return ( defined($result) && $result eq '' ) ? undef : $result;
}

sub Invoke ($self) { return $self->invoke }

sub select {
    my $self = shift;
    $self->_require_alive;
    $self->_invoke_parts ( 'select', @_ );
    $self->_sync_value;
    return undef;
}

sub deselect {
    my $self = shift;
    $self->_require_alive;
    $self->_invoke_parts ( 'deselect', @_ );
    $self->_sync_value;
    return undef;
}

sub toggle {
    my $self = shift;
    $self->_require_alive;
    $self->_invoke_parts ( 'toggle', @_ );
    $self->_sync_value;
    return undef;
}

1;
