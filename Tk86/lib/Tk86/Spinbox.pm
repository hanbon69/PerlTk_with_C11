package Tk86::Spinbox;
use v5.44;
use parent 'Tk86::Entry';
use Tk86 ();

my %META = (
    '-activebackground'    => [ 'activeBackground',    'Background',          '#ececec' ],
    '-background'          => [ 'background',          'Background',          '#d9d9d9' ],
    '-borderwidth'         => [ 'borderWidth',         'BorderWidth',         2 ],
    '-buttonbackground'    => [ 'Button.background',   'Background',          '#d9d9d9' ],
    '-buttoncursor'        => [ 'Button.cursor',       'Cursor',              '' ],
    '-buttondownrelief'    => [ 'Button.relief',       'Relief',              'raised' ],
    '-buttonuprelief'      => [ 'Button.relief',       'Relief',              'raised' ],
    '-command'             => [ 'command',             'Command',             '' ],
    '-cursor'              => [ 'cursor',              'Cursor',              'xterm' ],
    '-disabledbackground'  => [ 'disabledBackground',  'DisabledBackground',  '#d9d9d9' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground',  '#a3a3a3' ],
    '-exportselection'     => [ 'exportSelection',     'ExportSelection',     1 ],
    '-font'                => [ 'font',                'Font',                'Helvetica -12' ],
    '-foreground'          => [ 'foreground',          'Foreground',          'Black' ],
    '-format'              => [ 'format',              'Format',              '' ],
    '-from'                => [ 'from',                'From',                0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-increment'           => [ 'increment',           'Increment',           1 ],
    '-insertbackground'    => [ 'insertBackground',    'Foreground',          'Black' ],
    '-insertborderwidth'   => [ 'insertBorderWidth',   'BorderWidth',         0 ],
    '-insertofftime'       => [ 'insertOffTime',       'OffTime',             300 ],
    '-insertontime'        => [ 'insertOnTime',        'OnTime',              600 ],
    '-insertwidth'         => [ 'insertWidth',         'InsertWidth',         2 ],
    '-invalidcommand'      => [ 'invalidCommand',      'InvalidCommand',      '' ],
    '-justify'             => [ 'justify',             'Justify',             'left' ],
    '-relief'              => [ 'relief',              'Relief',              'sunken' ],
    '-readonlybackground'  => [ 'readonlyBackground',  'ReadonlyBackground',  '#d9d9d9' ],
    '-repeatdelay'         => [ 'repeatDelay',         'RepeatDelay',         400 ],
    '-repeatinterval'      => [ 'repeatInterval',      'RepeatInterval',      100 ],
    '-selectbackground'    => [ 'selectBackground',    'Foreground',          '#c3c3c3' ],
    '-selectborderwidth'   => [ 'selectBorderWidth',   'BorderWidth',         1 ],
    '-selectforeground'    => [ 'selectForeground',    'Background',          'Black' ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-to'                  => [ 'to',                  'To',                  0 ],
    '-validate'            => [ 'validate',            'Validate',            'none' ],
    '-validatecommand'     => [ 'validateCommand',     'ValidateCommand',     undef ],
    '-values'              => [ 'values',              'Values',              '' ],
    '-width'               => [ 'width',               'Width',               20 ],
    '-wrap'                => [ 'wrap',                'Wrap',                0 ],
    '-xscrollcommand'      => [ 'xScrollCommand',      'ScrollCommand',       '' ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 }
            qw(-buttoncursor -command -format -invalidcommand -takefocus -textvariable -validatecommand -values -xscrollcommand)
    };
}

sub _core_defaults {
    return (
        -background        => '#d9d9d9',
        -borderwidth       => 2,
        -foreground        => 'Black',
        -font              => 'Helvetica -12',
        -highlightcolor    => 'Black',
        -insertbackground  => 'Black',
        -selectborderwidth => 1,
        -selectforeground  => 'Black',
    );
}

sub _normalize_option_value ( $self, $option, $value ) {
    if (   $option =~ /\A-(?:from|to|increment)\z/
        && defined($value)
        && !ref($value)
        && $value =~ /\A([+-]?\d+)\.0+\z/ )
    {
        return 0 + $1;
    }
    return $value;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    Tk86::Entry::ClassInit ( $class, $mw );
    $mw->bindClass ( $class, '<4>', '%W invoke buttonup' );
    $mw->bindClass ( $class, '<5>', '%W invoke buttondown' );
    return $class;
}

sub Invoke ( $self, $element ) {
    $self->_require_alive;
    unless ( $self->{_outside} ) {
        $self->invoke ($element);
        $self->{_repeated}++;
    }
    my $delay = eval { $self->cget ('-repeatinterval') } // 0;
    if ( $delay > 0 ) {
        $self->{_repeat_after}->cancel if $self->{_repeat_after};
        $self->{_repeat_after} =
            $self->repeat ( $delay, sub { $self->Invoke ($element) if $self->Exists } );
    }
    return;
}

sub Button1 ( $self, $x, $y = undef ) {
    $self->_require_alive;
    my $element = eval { $self->identify ( $x, $y ) } // 'entry';
    $element = 'entry' unless defined($element) && length($element);
    $self->{_element} = $element;
    if ( $element eq 'entry' ) {
        return $self->SUPER::Button1 ( $x, $y );
    }
    if ( ( eval { $self->cget ('-state') } // 'normal' ) ne 'disabled' ) {
        eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', $element ); };
        $self->{_repeated} = 0;
        $self->{_outside}  = 0;
        $self->{_relief}   = eval { $self->cget ("-${element}relief") };
        $self->{_repeat_after}->cancel if $self->{_repeat_after};
        delete $self->{_repeat_after};
        my $delay = eval { $self->cget ('-repeatdelay') } // 0;
        $self->{_repeat_after} =
            $self->repeat ( $delay, sub { $self->Invoke ($element) if $self->Exists } )
            if $delay > 0;
    }
    return;
}

sub Motion ( $self, $x, $y = undef ) {
    $self->_require_alive;
    my $element = eval { $self->identify ( $x, $y ) };
    $self->{_element} = $element || 'entry' unless $self->{_element};
    if ( $self->{_element} eq 'entry' ) {
        return $self->SUPER::Motion ( $x, $y );
    }
    if ( !defined($element) || $element ne $self->{_element} ) {
        unless ( $self->{_outside} ) {
            $self->{_outside} = 1;
            eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', 'none' ); };
        }
    }
    elsif ( $self->{_outside} ) {
        eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', $element ); };
        $self->{_outside} = 0;
    }
    return;
}

sub Button1Release ( $self, $x = undef, $y = undef ) {
    $self->_require_alive;
    $self->SUPER::Button1Release;
    my $element = $self->{_element};
    if ( defined($element) && $element ne 'entry' ) {
        my $repeated = $self->{_repeated};
        if ( defined($repeated) && !$repeated ) {
            $self->invoke ($element);
        }
        my $relief = delete $self->{_relief};
        $self->configure ( "-${element}relief", $relief ) if defined($relief);
    }
    $self->{_repeat_after}->cancel if $self->{_repeat_after};
    delete $self->{_repeat_after};
    eval { Tk86::invoke ( $self->{_path}, 'selection', 'element', 'none' ) };
    return;
}

sub identify {
    my $self = shift;
    return Tk86::list_result ( scalar $self->_dispatch ( 'identify', @_ ) );
}
sub invoke { my $self = shift; return $self->_dispatch_void ( 'invoke', @_ ); }
sub set    { my $self = shift; return $self->_dispatch ( 'set', @_ ); }

sub selectionElement {
    my $self = shift;
    return $self->_dispatch_void ( 'selection', 'element', @_ );
}

1;
