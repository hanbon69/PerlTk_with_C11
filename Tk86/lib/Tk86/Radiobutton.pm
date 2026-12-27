package Tk86::Radiobutton;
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
    '-value'               => [ 'value',               'Value',               '' ],
    '-variable'            => [ 'variable',            'Variable',            'selectedButton' ],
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
    if ( !exists $args{-variable} ) {
        my $value = 0;
        $args{-variable} = \$value;
    }
    return $class->SUPER::new ( $parent, %args );
}

sub invoke ($self) {
    my $result = $self->_invoke_parts ('invoke');
    return ( defined($result) && $result eq '' ) ? undef : $result;
}

sub Invoke ($self) { return $self->invoke }

1;
