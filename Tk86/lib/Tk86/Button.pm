package Tk86::Button;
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
    '-default'             => [ 'default',             'Default',            'disabled' ],
    '-disabledforeground'  => [ 'disabledForeground',  'DisabledForeground', '#a3a3a3' ],
    '-font'                => [ 'font',                'Font',               'Helvetica -12 bold' ],
    '-foreground'          => [ 'foreground',          'Foreground',         'Black' ],
    '-height'              => [ 'height',              'Height',             0 ],
    '-highlightbackground' => [ 'highlightBackground', 'HighlightBackground', '#d9d9d9' ],
    '-highlightcolor'      => [ 'highlightColor',      'HighlightColor',      'Black' ],
    '-highlightthickness'  => [ 'highlightThickness',  'HighlightThickness',  1 ],
    '-image'               => [ 'image',               'Image',               undef ],
    '-justify'             => [ 'justify',             'Justify',             'center' ],
    '-overrelief'          => [ 'overRelief',          'OverRelief',          '' ],
    '-padx'                => [ 'padX',                'Pad',                 '3m' ],
    '-pady'                => [ 'padY',                'Pad',                 '1m' ],
    '-relief'              => [ 'relief',              'Relief',              'raised' ],
    '-repeatdelay'         => [ 'repeatDelay',         'RepeatDelay',         0 ],
    '-repeatinterval'      => [ 'repeatInterval',      'RepeatInterval',      0 ],
    '-state'               => [ 'state',               'State',               'normal' ],
    '-takefocus'           => [ 'takeFocus',           'TakeFocus',           undef ],
    '-text'                => [ 'text',                'Text',                '' ],
    '-textvariable'        => [ 'textVariable',        'Variable',            '' ],
    '-underline'           => [ 'underline',           'Underline',           -1 ],
    '-width'               => [ 'width',               'Width',                0 ],
    '-wraplength'          => [ 'wrapLength',          'WrapLength',           0 ],
);

sub _option_meta { return \%META }

sub _empty_options {
    return { map { $_ => 1 } qw(-bitmap -command -cursor -image -takefocus -textvariable) };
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

sub new ( $class, $parent, %args ) {
    my $self = $class->SUPER::new ( $parent, %args );
    $class->ClassInit ( $self->MainWindow );
    return $self;
}

sub ClassInit ( $class, $mw = undef ) {
    return $class unless defined($mw);
    $mw->bindClass ( $class, '<Return>', '%W invoke' );
    return $class;
}

sub invoke ($self) {
    my $result = $self->_invoke_parts ('invoke');
    return ( defined($result) && $result eq '' ) ? undef : $result;
}

sub Invoke ($self) { return $self->invoke }

sub Enter ($self) {
    $self->_require_alive;
    $self->{_button_inside} = 1;
    if ( $self->cget ('-state') ne 'disabled' ) {
        $self->configure ( -state => 'active' );
        $self->{__relief__} = $self->cget ('-relief') unless exists $self->{__relief__};
        if ( $self->{_button_down} ) {
            $self->configure ( -relief => 'sunken' );
            $self->{__prelief__} = 'sunken';
        }
        else {
            my $over = eval { $self->cget ('-overrelief') } // '';
            if ( defined($over) && length($over) ) {
                $self->configure ( -relief => $over );
                $self->{__prelief__} = $over;
            }
        }
    }
    return $self;
}

sub Leave ($self) {
    $self->_require_alive;
    $self->{_button_inside} = 0;
    $self->configure ( -state => 'normal' )
        if $self->cget ('-state') ne 'disabled';
    if ( exists $self->{__relief__} ) {
        if ( exists $self->{__prelief__}
            && $self->{__prelief__} eq $self->cget ('-relief') )
        {
            $self->configure ( -relief => $self->{__relief__} );
        }
        delete @{$self}{qw(__relief__ __prelief__)};
    }
    return $self;
}

sub _cancel_button_repeat ($self) {
    if ( defined $self->{_repeat_after} ) {
        eval { $self->afterCancel ( $self->{_repeat_after} ) };
        delete $self->{_repeat_after};
    }
    return $self;
}

sub butDown ($self) {
    $self->_require_alive;
    $self->{__relief__} = $self->cget ('-relief') unless exists $self->{__relief__};
    if ( $self->cget ('-state') ne 'disabled' ) {
        $self->{_button_down}   = 1;
        $self->{_button_inside} = 1;
        $self->configure ( -relief => 'sunken', -state => 'active' );
        $self->{__prelief__} = 'sunken';
        $self->_cancel_button_repeat;
        $self->{_repeated} = 0;
        my $delay = eval { $self->cget ('-repeatdelay') } // 0;
        if ( $delay > 0 ) {
            $self->{_repeat_after} =
                $self->after ( $delay, sub { $self->AutoInvoke if $self->Exists } );
        }
    }
    return $self;
}

sub butUp ($self) {
    $self->_require_alive;
    $self->_cancel_button_repeat;
    if ( $self->{_button_down} ) {
        delete $self->{_button_down};
        if ( exists $self->{__relief__} ) {
            if ( exists $self->{__prelief__}
                && $self->{__prelief__} eq $self->cget ('-relief') )
            {
                $self->configure ( -relief => $self->{__relief__} );
            }
            delete @{$self}{qw(__relief__ __prelief__)};
        }
        if ( $self->{_button_inside} && $self->cget ('-state') ne 'disabled' ) {
            $self->configure ( -state => 'normal' );
            $self->invoke unless $self->{_repeated};
        }
        delete $self->{_repeated};
    }
    return $self;
}

sub AutoInvoke ($self) {
    $self->_require_alive;
    $self->_cancel_button_repeat;
    my $delay = eval { $self->cget ('-repeatinterval') } // 0;
    if (   $self->{_button_down}
        && $self->{_button_inside}
        && $self->cget ('-state') ne 'disabled' )
    {
        $self->{_repeated}++;
        $self->invoke;
    }
    if ( $delay > 0 && $self->{_button_down} ) {
        $self->{_repeat_after} =
            $self->after ( $delay, sub { $self->AutoInvoke if $self->Exists } );
    }
    return $self;
}

sub AmpWidgetPostHook ($self) {
    $self->bind ( '<<AltUnderlined>>', sub { $self->Invoke } );
    return $self;
}

sub deselect { my $self = shift; $self->_dispatch ( 'deselect', @_ ); return undef; }
sub flash    { my $self = shift; $self->_dispatch ( 'flash',    @_ ); return undef; }
sub select   { my $self = shift; $self->_dispatch ( 'select',   @_ ); return undef; }
sub toggle   { my $self = shift; $self->_dispatch ( 'toggle',   @_ ); return undef; }

1;
