package Tk86::Optionmenu;
use v5.44;
use utf8;
use Carp;
use parent 'Tk86::Menubutton';
use Tk86 ();

my %META = (
    '-command'            => [ undef,                undef,                undef ],
    '-options'            => [ undef,                undef,                undef ],
    '-variable'           => [ undef,                undef,                undef ],
    '-textvariable'       => [ 'textVariable',       'Variable',           '' ],
    '-font'               => [ undef,                undef,                undef ],
    '-foreground'         => [ undef,                undef,                undef ],
    '-takefocus'          => [ 'takefocus',          'Takefocus',          1 ],
    '-highlightthickness' => [ 'highlightThickness', 'HighlightThickness', 1 ],
    '-relief'             => [ 'relief',             'Relief',             'raised' ],
    '-borderwidth'        => [ 'borderWidth',        'BorderWidth',        2 ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    if ( $option eq '-bd' ) {
        my $value = eval { $self->cget ('-borderwidth') };
        return [ '-borderwidth', 'borderWidth', 'BorderWidth', 2, $value ];
    }
    return Tk86::Widget::_custom_option_row ( $self, $option )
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
        if (   ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $row->[0] eq '-bd' )
        {
            next if $placed{'-bd'}++;
            my $value = eval { $self->cget ('-borderwidth') };
            push @out, [ '-bd', 'borderWidth', 'BorderWidth', 2, $value ];
        }
        elsif (ref($row) eq 'ARRAY'
            && defined( $row->[0] )
            && $meta{ $row->[0] } )
        {
            next if $placed{ $row->[0] }++;
            push @out, $self->_custom_option_row ( $row->[0] );
        }
        else {
            $placed{ $row->[0] }++ if ref($row) eq 'ARRAY' && defined( $row->[0] );
            push @out, $row;
        }
    }
    for my $option ( $self->_custom_option_names ) {
        next if $placed{$option}++;
        push @out, $self->_custom_option_row ($option);
    }
    return @out;
}

sub new ( $class, $parent, %args ) {
    my $options      = delete $args{-options};
    my $command      = delete $args{-command};
    my $variable     = delete $args{-variable};
    my $textvariable = delete $args{-textvariable};
    my $has_font     = exists $args{-font};
    $args{-relief}             = 'raised' unless exists $args{-relief};
    $args{-highlightthickness} = 1        unless exists $args{-highlightthickness};
    $args{-takefocus}          = 1        unless exists $args{-takefocus};
    $args{-borderwidth}        = 2
        unless exists $args{-borderwidth} || exists $args{-bd};
    $args{-bd} = 2 unless exists $args{-borderwidth} || exists $args{-bd};
    my $self = $class->_create (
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
        $textRef  = $variable;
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
    $self->configure                ( -textvariable => $textRef );
    $self->options                  ($options) if defined($options);
    $self->_propagate_color_options ( '-background', '-foreground' );
    $self->_propagate_font_to_menu if $has_font;
    $self->bind ( '<Return>', sub { return $self->PostFirst } );
    return $self;
}

sub _propagate_font_to_menu ($self) {
    my $menu = $self->{_menu};
    return $self unless $menu && eval { $menu->Exists };
    my $font = Tk86::invoke ( $self->{_path}, 'cget', '-font' );
    return $self unless defined($font);
    $menu->configure ( -font => $font );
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
    if ( grep { ref($_) eq 'ARRAY' } @options ) {
        my $text_ref  = $self->{_option_text_ref};
        my $value_ref = $self->{_option_value_ref};
        if (   defined($text_ref)
            && defined($value_ref)
            && $text_ref == $value_ref )
        {
            my $new = ${$text_ref};
            $self->configure ( -textvariable => \$new );
        }
    }
    my $menu = $self->menu;
    my $text = ${ $self->{_option_text_ref} };
    my %values;
    my $first;
    for my $option (@options) {
        my ( $label, $value ) =
            ref($option) eq 'ARRAY' ? @{$option} : ( $option, $option );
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
    my @labels =
        map { ref($_) eq 'ARRAY' ? $_->[0] : $_ } @{ $self->{_options} };
    my $width = $self->cget ('-width');
    for my $label (@labels) {
        $width = length($label)
            if !defined($width) || $width eq '' || length($label) > $width;
    }
    $self->configure ( -width => $width ) if defined($width) && $width ne '';
    return wantarray ? () : [];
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
    return $self->{_option_text_ref}  if $option eq '-textvariable';
    return $self->{_option_value_ref} if $option eq '-variable';
    return $self->SUPER::cget ($option);
}

sub _option_row ( $self, $option ) {
    my %value = (
        '-command'      => $self->{_option_command},
        '-options'      => $self->options,
        '-textvariable' => $self->{_option_text_ref},
        '-variable'     => $self->{_option_value_ref},
    );
    return unless exists $value{$option};
    my ( $db, $class, $default ) =
        exists $META{$option} ? @{ $META{$option} } : ( undef, undef, undef );
    return [ $option, $db, $class, $default, $value{$option} ];
}

sub configure ( $self, @args ) {
    $self->_require_alive;
    if ( !@args ) {
        my $rows = $self->SUPER::configure;
        my @rows = ref($rows) eq 'ARRAY' ? @{$rows} : ();
        my %custom =
            map { $_ => 1 } qw(-command -options -textvariable -variable);
        @rows = grep { !$custom{ $_->[0] // '' } } @rows;
        push @rows, $self->_option_row ($_) for qw(
            -command -options -textvariable -variable
        );
        return wantarray ? @rows : \@rows;
    }
    if ( @args == 1 ) {
        my $option = $args[0];
        my $row    = $self->_option_row ($option);
        return Tk86::list_result ($row) if $row;
        return $self->SUPER::configure ($option);
    }
    croak ('odd number of arguments to configure') if @args % 2;
    my %args     = @args;
    my $has_font = exists $args{-font};
    my @colors   = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    for my $name (qw(-textvariable -variable)) {
        next unless exists $args{$name};
        next if ref( $args{$name} );
        require Tk86::Variable;
        my $variable = Tk86::Variable->Lookup ( $args{$name} );
        $args{$name} = $variable->Ref if $variable;
    }
    $self->{_option_command}  = $args{-command} if exists $args{-command};
    $self->{_option_text_ref} = $args{-textvariable}
        if exists $args{-textvariable};
    $self->{_option_value_ref} = $args{-variable} if exists $args{-variable};
    delete $args{-command};
    delete $args{-variable};
    my $options = delete $args{-options};
    $self->SUPER::configure         (%args)    if %args;
    $self->options                  ($options) if defined($options);
    $self->_propagate_color_options (@colors)  if @colors;
    $self->_propagate_font_to_menu if $has_font;
    return wantarray ? () : [];
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register (
    __PACKAGE__,
    qw( -command -options -textvariable -variable -foreground
        -takefocus -highlightthickness -relief -borderwidth )
);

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
        if ( @args % 2 ) {
            return $self->$tk86_original_configure (@args);
        }
        for ( my $index = 0 ; $index < @args ; $index += 2 ) {
            my ( $option, $value ) = @args[ $index, $index + 1 ];
            if ( $self->_custom_option_registered ($option) && !defined($value) ) {
                $self->_exposed_option_set ( $option, $value );
                next;
            }
            my $ok = eval { $self->$tk86_original_configure ( $option => $value ); 1 };
            if ( !$ok ) {
                my $error = $@;
                if ( $error =~ /(?:unknown|bad|invalid) option/i ) {
                    $self->_exposed_option_set ( $option, $value );
                }
                else {
                    die $error;
                }
            }
        }
        return wantarray ? () : [];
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
        my $value = eval { $self->$tk86_original_cget ($option) };
        return $value unless $@;
        return undef if $@ =~ /unknown option/i;
        die $@;
    };
}

1;
