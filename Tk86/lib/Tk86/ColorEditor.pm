package Tk86::ColorEditor;
use v5.44;
use parent 'Tk86::Toplevel';
use Tk86              ();
use Tk86::Button      ();
use Tk86::ColorSelect ();
use Tk86::Frame       ();
use Tk86::Label       ();
use Tk86::Menubutton  ();

my %META = (
    '-color'          => [ 'background',    'Background',    '#d9d9d9' ],
    '-initialcolor'   => [ 'background',    'Background',    '#d9d9d9' ],
    '-color_space'    => [ 'color_space',   'ColorSpace',    'hsb' ],
    '-highlight'      => [ 'highlight',     'Highlight',     'background' ],
    '-widgets'        => [ 'widgets',       'Widgets',       undef ],
    '-command'        => [ 'command',       'Command',       undef ],
    '-title'          => [ 'title',         'Title',         'Color Editor' ],
    '-display_status' => [ 'displayStatus', 'DisplayStatus', 0 ],
    '-cursor'         => [ 'cursor',        'Cursor',        'left_ptr' ],
);

sub _custom_option_meta ( $self, $option ) {
    my $meta = $META{$option} or return;
    return @{$meta};
}

sub _custom_option_row ( $self, $option ) {
    return Tk86::Widget::_custom_option_row ( $self, $option )
        unless exists $META{$option};
    my $value = eval { $self->cget ($option) };
    $value = $self->{_exposed_options}{$option} if $@;
    my ( $db, $class, $default ) = @{ $META{$option} };
    my $name = $option =~ s/\A-//r;
    $db    //= $name;
    $class //= ucfirst($name);
    return [ $option, $db, $class, $default, $value ];
}

sub _merge_custom_option_rows ( $self, @rows ) {
    my %meta = map { $_ => 1 } keys %META;
    my @out;
    my %placed;
    for my $row (@rows) {
        if (   ref($row) eq 'ARRAY'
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
    my $color         = delete $args{-color};
    my $initial_color = delete $args{-initialcolor};
    $color = $initial_color if !defined($color) && defined($initial_color);
    my $highlight = delete $args{-highlight} // 'background';
    my $widgets   = delete $args{-widgets};
    my $command   = delete $args{-command};
    my $space     = delete $args{-color_space};
    my $status    = delete $args{-display_status} // 0;
    my $title     = delete $args{-title}          // 'Color Editor';
    my $cursor    = exists $args{-cursor} ? delete $args{-cursor} : 'left_ptr';
    my $self      = $class->SUPER::new ( $parent, -title => $title, -cursor => $cursor, %args );
    $self->{_color}          = $color;
    $self->{_highlight}      = $highlight;
    $self->{_widgets}        = $widgets // [];
    $self->{_command}        = $command;
    $self->{_title}          = $title;
    $self->{_color_space}    = $space;
    $self->{_display_status} = $status;
    $self->{_highlight_list} = [
        qw(foreground background activeForeground activeBackground
            highlightColor highlightBackground selectForeground selectBackground
            disabledForeground insertBackground selectColor troughColor)
    ];
    $self->_build_menu;
    my $select = Tk86::ColorSelect->new (
        $self,
        -color => $color,
        defined($space) ? ( -color_space => $space ) : ()
    );
    $select->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $status_label = Tk86::Label->new (
        $self,
        -anchor => 'w',
        -text   => '',
        -relief => 'sunken',
        -bd     => 1,
    );
    $status_label->pack ( -side => 'bottom', -fill => 'x' );
    $self->Advertise    ( status => $status_label );
    my $status_window = Tk86::Toplevel->new ( $self, -title => 'ColorEditor Status' );
    $status_window->withdraw;
    $status_window->geometry ('+0+0');
    my $status_window_label = Tk86::Label->new (
        $status_window,
        -width  => 50,
        -anchor => 'w',
    );
    $status_window_label->pack ( -side => 'top' );
    $self->{_status_window}       = $status_window;
    $self->{_status_window_label} = $status_window_label;
    $self->Advertise ( status_window       => $status_window );
    $self->Advertise ( status_window_label => $status_window_label );
    my $buttons = Tk86::Frame->new ($self);
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $apply = Tk86::Button->new ( $buttons, -text => 'Apply' );
    my $close = Tk86::Button->new ( $buttons, -text => 'Close' );
    $apply->pack      ( -side => 'left',  -padx => 4, -pady => 4 );
    $close->pack      ( -side => 'right', -padx => 4, -pady => 4 );
    $apply->configure ( -command => sub { $self->Apply } );
    $close->configure ( -command => sub { $self->Close } );
    $self->Advertise  ( colorselect => $select );
    $self->Advertise  ( apply       => $apply );
    $self->Advertise  ( close       => $close );

    if ( !defined $widgets ) {
        my @descendants = eval { $parent->Descendants };
        $self->{_widgets} = [@descendants];
    }
    $self->{_defaults} = [];

    for my $widget ( @{ $self->{_widgets} } ) {
        next unless $widget && $widget->can ('cget');
        my $option = '-' . lc($highlight);
        my $value  = eval { $widget->cget ($option) };
        push @{ $self->{_defaults} }, [ $widget, $option, $value ] if defined($value);
    }
    $self->bind ( '<Return>', sub { $self->Apply } );
    $self->bind ( '<Escape>', sub { $self->Close } );
    $self->_update_status;
    $self->withdraw;
    $self->set_title;
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub _build_menu ($self) {
    my $bar = Tk86::Frame->new ( $self, -relief => 'raised', -bd => 1 );
    $bar->pack       ( -side => 'top', -fill => 'x' );
    $self->Advertise ( menubar => $bar );

    my $file = Tk86::Menubutton->new ( $bar, -text => 'File', -underline => 0 );
    $file->pack ( -side => 'left' );
    $file->menu ( -tearoff => 0 )->command (
        -label     => 'Close',
        -underline => 0,
        -command   => sub { $self->Close },
    );
    $self->Advertise ( filemenu => $file );

    my $colors = Tk86::Menubutton->new ( $bar, -text => 'Colors', -underline => 0 );
    $colors->pack ( -side => 'left' );
    my $color_menu = $colors->menu ( -tearoff => 0 );
    for my $attribute ( @{ $self->{_highlight_list} } ) {
        $color_menu->command (
            -label   => $attribute,
            -command => sub {
                $self->highlight ($attribute);
                $self->_update_status;
            },
        );
    }
    $color_menu->separator;
    $color_menu->command (
        -label   => 'Apply Default Colors',
        -command => sub { $self->ApplyDefault; $self->_update_status },
    );
    $color_menu->separator;
    $color_menu->command (
        -label   => 'Set Palette',
        -command => sub {
            $self->setPalette ( $self->color );
            $self->_update_status;
        },
    );
    $self->Advertise ( colors    => $colors );
    $self->Advertise ( colormenu => $color_menu );

    my $help = Tk86::Menubutton->new ( $bar, -text => 'Help', -underline => 0 );
    $help->pack ( -side => 'right' );
    $help->menu ( -tearoff => 0 )->command (
        -label   => 'Usage',
        -command => sub { $self->_show_usage },
    );
    $self->Advertise ( help => $help );
    $self->bind      ( '<Control-Key-w>', sub { $self->Close } );
    $self->protocol  ( 'WM_DELETE_WINDOW', sub { $self->Close } );
    return;
}

sub _show_usage ($self) {
    require Tk86::Toplevel;
    require Tk86::Label;
    my $usage = Tk86::Toplevel->new ( $self, -title => 'ColorEditor Usage' );
    my $label = Tk86::Label->new (
        $usage,
        -text => "Select a color attribute, choose a color, then press Apply.\n"
            . "Use the Colors menu to apply defaults or set the palette.",
        -justify    => 'left',
        -wraplength => '5i',
    );
    $label->pack ( -padx => 8, -pady => 8 );
    $self->{_usage} = $usage;
    return $usage;
}

sub _update_status ($self) {
    my $label = $self->Subwidget ('status') or return;
    my $text  = ( $self->{_highlight} // '' ) . ': ' . ( $self->color // '' );
    $label->configure ( -text => $text );
    return $text;
}

sub highlight_list ($self) {
    return @{ $self->{_highlight_list} };
}

sub add_menu_item ( $self, $item ) {
    return unless defined($item) && length($item) && $item ne 'TEAR_SEP';
    push @{ $self->{_highlight_list} }, $item
        unless grep { $_ eq $item } @{ $self->{_highlight_list} };
    my $menu = $self->Subwidget ('colormenu');
    if ($menu) {
        $menu->insert (
            0, 'command',
            -label   => $item,
            -command => sub { $self->highlight ($item); $self->_update_status },
        );
    }
    return $item;
}

sub delete_menu_item ( $self, $item ) {
    return unless defined($item);
    my @kept = grep { $_ ne $item } @{ $self->{_highlight_list} };
    $self->{_highlight_list} = \@kept;
    my $menu = $self->Subwidget ('colormenu');
    if ($menu) {
        my $last = $menu->index ('end');
        for my $index ( 0 .. $last ) {
            my $label = eval { $menu->entrycget ( $index, '-label' ) };
            next unless defined($label) && $label eq $item;
            $menu->delete ($index);
            last;
        }
    }
    return;
}

sub setPalette ( $self, $color ) {
    $color = $self->color unless defined($color);
    $self->highlight ('background');
    $self->color     ($color);
    $self->Apply;
    eval {
        require Tk86::Tk;
        Tk86::Tk->setPalette ($color);
    };
    $self->_update_status;
    return $color;
}

sub palette ($self) {
    return $self->Subwidget ('colorselect')->palette;
}

sub add_color ( $self, @args ) {
    return $self->Subwidget ('colorselect')->add_color (@args);
}

sub delete_color ( $self, @args ) {
    return $self->Subwidget ('colorselect')->delete_color (@args);
}

sub set_palette ( $self, @args ) {
    $self->Subwidget ('colorselect')->set_palette (@args);
    return $self;
}

sub display_status ( $self, $value = undef ) {
    $self->{_display_status} = $value if defined($value);
    return $self->{_display_status};
}

sub color ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_color} = $value;
        $self->Subwidget ('colorselect')->color ($value);
    }
    return $self->Subwidget ('colorselect')->color;
}

sub set_title ($self) {
    my $title     = $self->{_title}     // 'Color Editor';
    my $highlight = $self->{_highlight} // '';
    my $suffix    = length($highlight) ? " - $highlight" : '';
    $self->SUPER::title ("$title$suffix");
    return '';
}

sub highlight ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_highlight} = $value;
        $self->set_title;
    }
    return $self->{_highlight};
}

sub title ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{_title} = $value;
        $self->set_title;
    }
    return $self->{_title};
}

sub widgets ( $self, $value = undef ) {
    $self->{_widgets} = $value if defined($value);
    return $self->{_widgets};
}

sub delete_widgets ( $self, $remove ) {
    my %drop = map { $_ => 1 } @{$remove};
    $self->{_widgets} = [ grep { !$drop{$_} } @{ $self->{_widgets} } ];
    return wantarray ? () : [];
}

sub Apply ($self) {
    my $type  = $self->{_highlight};
    my $color = $self->color;
    $self->set_colors ( $type, $color );
    if ( ref( $self->{_command} ) eq 'CODE' ) {
        $self->{_command}-> ( $self, $type, $color );
    }
    elsif ( ref( $self->{_command} ) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{ $self->{_command} };
        $target->$method ( @extra, $self, $type, $color );
    }
    $self->_update_status;
    return $color;
}

sub ApplyDefault ($self) {
    for my $entry ( @{ $self->{_defaults} } ) {
        my ( $widget, $option, $value ) = @{$entry};
        next unless $widget && $widget->Exists;
        eval { $widget->configure ( $option => $value ) };
    }
    return;
}

sub color_space ( $self, $value = undef ) {
    $self->Subwidget ('colorselect')->color_space ($value) if defined($value);
    return $self->Subwidget ('colorselect')->color_space;
}

sub set_colors ( $self, $type, $color ) {
    my $display = $self->{_display_status};
    if ($display) {
        $self->{_status_window}->title ("Configure $type");
        $self->{_status_window}->deiconify;
    }
    for my $widget ( @{ $self->{_widgets} } ) {
        next unless $widget && $widget->Exists;
        if ($display) {
            $self->{_status_window_label}->configure ( -text => 'WIDGET:  ' . $widget->PathName );
            $self->{_status_window}->update;
        }
        my $option = '-' . lc($type);
        if ( defined($color) ) {
            eval { $widget->configure ( $option => $color ) };
        }
        else {
            my $default = eval { $widget->cget ($option) };
            eval { $widget->configure ( $option => $default ) } if defined($default);
        }
    }
    $self->{_status_window}->withdraw if $display;
    return;
}

sub Show ($self) {
    $self->deiconify;
    $self->lift;
    return $self->color;
}

sub Close ($self) {
    $self->{_status_window}->withdraw if $self->{_status_window};
    $self->withdraw;
    return;
}

sub configure ( $self, @args ) {
    if ( @args > 1 ) {
        my %args   = @args;
        my @colors = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
        $self->color     ( $args{-color} )        if exists $args{-color};
        $self->color     ( $args{-initialcolor} ) if exists $args{-initialcolor};
        $self->highlight ( $args{-highlight} )    if exists $args{-highlight};
        $self->widgets   ( $args{-widgets} )      if exists $args{-widgets};
        $self->{_command} = $args{-command} if exists $args{-command};
        $self->title          ( $args{-title} )          if exists $args{-title};
        $self->color_space    ( $args{-color_space} )    if exists $args{-color_space};
        $self->display_status ( $args{-display_status} ) if exists $args{-display_status};
        delete @args{
            qw(-color -initialcolor -highlight -widgets -command -title -color_space -display_status)
        };
        my $result = %args ? $self->SUPER::configure (%args) : $self;
        $self->_propagate_color_options (@colors) if @colors;
        return wantarray ? () : [];
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    return $self->color          if $option eq '-color' || $option eq '-initialcolor';
    return $self->highlight      if $option eq '-highlight';
    return $self->widgets        if $option eq '-widgets';
    return $self->{_command}     if $option eq '-command';
    return $self->{_title}       if $option eq '-title';
    return $self->color_space    if $option eq '-color_space';
    return $self->display_status if $option eq '-display_status';
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -color -initialcolor -highlight -widgets -command -title -color_space -display_status ) );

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
