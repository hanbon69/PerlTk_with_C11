package Tk86::Label;
use v5.44;
use parent 'Tk86::CoreWidget';

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Foreground',         '#ececec' ],
    '-activeforeground'    => [ 'activeForeground',    'Background',         'Black' ],
    '-anchor'              => [ 'anchor',              'Anchor',             'center' ],
    '-background'          => [ 'background',          'Background',         '#d9d9d9' ],
    '-bitmap'              => [ 'bitmap',              'Bitmap',             '' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',        2 ],
    '-compound'            => [ 'compound',            'Compound',           'none' ],
    '-cursor'              => [ 'cursor',              'Cursor',             '' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground', '#a3a3a3' ],
    '-font'                => [ 'font',                'Font',               'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',         'Black' ],
    '-height'              => [ 'height',              'Height',             0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  0 ],
    '-image'               => [ 'image',               'Image',               undef ],
    '-justify'             => [ 'justify',             'Justify',             'center' ],
    '-padx'                => [ 'padX',                'Pad',                 1 ],
    '-pady'                => [ 'padY',                'Pad',                 1 ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           0 ],
    '-text'                => [ 'text',                'Text',                '' ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-underline'           => [ 'underline',           'Underline',           -1 ],
    '-width'               => [ 'width',               'Width',                0 ],
    '-wraplength'          => [ 'wrapLength',          'WrapLength',           0 ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-bitmap -cursor -image -textvariable) };
}

sub _core_defaults {
    return (
        -borderwidth      => 2,
        -activeforeground => 'Black',
        -foreground       => 'Black',
        -highlightcolor   => 'Black',
        -font             => 'Helvetica -12 bold',
    );
}

1;
