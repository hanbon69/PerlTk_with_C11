package Tk86::Message;
use v5.44;
use parent 'Tk86::CoreWidget';

my %META = (
    '-anchor'              => [ 'anchor',              'Anchor',      'center' ],
    '-aspect'              => [ 'aspect',              'Aspect',      150 ],
    '-background'          => [ 'background',          'Background',  '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth', 2 ],
    '-cursor'              => [ 'cursor',              'Cursor',      '' ],
    '-font'                => [ 'font',                'Font',        'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',  'Black' ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  0 ],
    '-justify'             => [ 'justify',             'Justify',             'left' ],
    '-padx'                => [ 'padX',                'Pad',                 -1 ],
    '-pady'                => [ 'padY',                'Pad',                 -1 ],
    '-relief'              => [ 'relief',              'Relief',              'flat' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           0 ],
    '-text'                => [ 'text',                'Text',                '' ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-width'               => [ 'width',               'Width',               0 ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-cursor -textvariable) };
}

sub _core_defaults {
    return (
        -borderwidth    => 2,
        -foreground     => 'Black',
        -highlightcolor => 'Black',
        -font           => 'Helvetica -12 bold',
    );
}

1;
