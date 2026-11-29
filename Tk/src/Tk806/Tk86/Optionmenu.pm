package Tk::Tk86::Optionmenu;
use v5.44;
use utf8;
use Carp;
use parent 'Tk::Tk86::Menubutton';
use Tk::Tk86 ();

sub new ( $class, $parent, %args ) {
    my $options      = delete $args{-options};
    my $command      = delete $args{-command};
    my $variable     = delete $args{-variable};
    my $textvariable = delete $args{-textvariable};
    my $self         = $class->_create (
        $parent, 'menubutton', 'optionmenu',
        -indicatoron => 1,
        %args
    );
    $self->menu ( -tearoff => 0 );

    my ( $textRef, $valueRef );
    if ( defined($variable) && defined($textvariable) ) {
        ( $textRef, $valueRef ) = ( $textvariable, $variable );
    }
    elsif ( defined($variable) ) {
        $textRef  = \$self->{_internal_text};
        $valueRef = $variable;
    }
    elsif ( defined($textvariable) ) {
        $textRef  = $textvariable;
        $valueRef = \$self->{_internal_value};
    }
    else {
        $textRef  = \$self->{_internal_text};
        $valueRef = \$self->{_internal_value};
    }
    $self->{_option_text_ref}  = $textRef;
    $self->{_option_value_ref} = $valueRef;
    $self->{_option_command}   = $command;
    $self->{_options}          = [];
    $self->configure ( -textvariable => $textRef );
    $self->options   ($options) if defined($options);
    return $self;
}

sub _invoke_option_callback ( $self, $value ) {
    my $callback = $self->{_option_command};
    return unless defined($callback);
    return $callback-> ($value) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $value );
    }
    return $callback->Call ($value) if $callback->can ('Call');
    croak ('invalid Tk86 optionmenu callback');
}

sub setOption ( $self, $label, $value = $label ) {
    $self->_require_alive;
    ${ $self->{_option_text_ref} }  = $label;
    ${ $self->{_option_value_ref} } = $value;
    $self->_invoke_option_callback ($value);
    return;
}

sub addOptions ( $self, @options ) {
    $self->_require_alive;
    my $menu = $self->menu;
    my $text = ${ $self->{_option_text_ref} };
    my %values;
    my $first;
    for my $option (@options) {
        my ( $label, $value ) = ref($option) eq 'ARRAY' ? @{$option} : ( $option, $option );
        $menu->Command (
            -label   => $label,
            -command => [ $self, 'setOption', $label, $value ]
        );
        $values{$label} = $value;
        $first = $label unless defined($first);
        push @{ $self->{_options} }, $option;
    }
    if ( !defined($text) || !exists $values{$text} ) {
        $self->setOption ( $first, $values{$first} ) if defined($first);
    }
    my @labels = map { ref($_) eq 'ARRAY' ? $_->[0] : $_ } @{ $self->{_options} };
    my $width  = $self->cget ('-width');
    for my $label (@labels) {
        $width = length($label) if !defined($width) || $width eq '' || length($label) > $width;
    }
    $self->configure ( -width => $width ) if defined($width) && $width ne '';
    return $self;
}

sub options ( $self, $options = undef ) {
    $self->_require_alive;
    if ( defined($options) ) {
        croak ('Tk86 optionmenu options must be an array reference')
            unless ref($options) eq 'ARRAY';
        $self->menu->delete ( 0, 'end' );
        $self->{_options} = [];
        $self->addOptions ( @{$options} );
    }
    return [ @{ $self->{_options} } ];
}

sub cget ( $self, $option ) {
    return $self->options             if $option eq '-options';
    return $self->{_option_command}   if $option eq '-command';
    return $self->{_option_value_ref} if $option eq '-variable';
    return $self->SUPER::cget ($option);
}

sub configure ( $self, %args ) {
    $self->_require_alive;
    $self->{_option_command}   = $args{-command}      if exists $args{-command};
    $self->{_option_text_ref}  = $args{-textvariable} if exists $args{-textvariable};
    $self->{_option_value_ref} = $args{-variable}     if exists $args{-variable};
    delete $args{-command};
    delete $args{-variable};
    my $options = delete $args{-options};
    $self->SUPER::configure (%args);
    $self->options          ($options) if defined($options);
    return $self;
}

1;
