package Tk86::ErrorDialog;
use v5.44;
use utf8;
use Carp;
use Scalar::Util qw(refaddr);
use parent 'Tk86::Toplevel';
use Tk86 ();

my %ERROR_DIALOGS;
my %OPTIONS = (
    -buttons => [ 'OK', 'Skip Messages', 'Stack trace' ],
    -bitmap  => 'error',
);

sub import ( $class, @args ) {
    while (@args) {
        my $key = shift @args;
        my $val = shift @args;
        next unless defined $key;
        $OPTIONS{$key} = $val;
    }
    return;
}

my %META = (
    '-cleanupcode'     => [ 'cleanupcode',     'Cleanupcode',     undef ],
    '-appendtraceback' => [ 'appendtraceback', 'Appendtraceback', 1 ],
    '-title'           => [ 'title',           'Title',           'Stack Trace for Error' ],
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
    my $cleanup = delete $args{-cleanupcode};
    my $append  = delete $args{-appendtraceback};
    my $title   = delete $args{-title};
    my $foreground;
    my $has_foreground = 0;
    if ( exists $args{-foreground} ) {
        $foreground     = delete $args{-foreground};
        $has_foreground = 1;
    }
    if ( exists $args{-fg} ) {
        $foreground     = delete $args{-fg};
        $has_foreground = 1;
    }
    my %popup;
    for my $option (qw(-popover -popanchor -overanchor)) {
        $popup{$option} = delete $args{$option} if exists $args{$option};
    }
    $append = 1 unless defined($append);
    my $self = $class->_create ( $parent, 'toplevel', 'errordialog', %args );
    $self->{_exposed_options}{$_} = $popup{$_} for keys %popup;
    if ($has_foreground) {
        $self->_exposed_option_set ( -foreground => $foreground );
    }
    $self->{_exposed_options}{-foreground} //= '#000000';
    $self->title    ( defined($title) ? $title : 'Stack Trace for Error' );
    $self->iconname ('Stack Trace');
    $self->minsize  ( 1, 1 );
    $self->{_cleanupcode}     = $cleanup;
    $self->{_appendtraceback} = $append;

    my $text = $self->ROText (
        -relief  => 'sunken',
        -bd      => 2,
        -setgrid => 'true',
        -width   => 60,
        -height  => 20,
    );
    my $scroll = $self->Scrollbar (
        -relief  => 'sunken',
        -command => [ 'yview', $text ],
    );
    $text->configure ( -yscrollcommand => [ 'set', $scroll ] );
    my $close = $self->Button (
        -text    => 'OK',
        -command => sub { return $self->withdraw }
    );
    $close->pack     ( -side => 'bottom', -padx   => '3m', -pady => '2m' );
    $scroll->pack    ( -side => 'right',  -fill   => 'y' );
    $text->pack      ( -side => 'left',   -expand => 1, -fill => 'both' );
    $self->Advertise ( 'text' => $text );

    my $buttons = $OPTIONS{-buttons};
    $buttons = [ ref($buttons) eq 'ARRAY' ? @{$buttons} : ('OK') ];
    my $dialog = $parent->Dialog (
        -title   => 'Error in ' . $parent->MainWindow->name,
        -text    => '',
        -bitmap  => $OPTIONS{-bitmap},
        -buttons => $buttons,
    );
    $self->{_error_dialog} = $dialog;
    $self->Advertise ( 'error_dialog' => $dialog );
    $self->protocol  ( 'WM_DELETE_WINDOW', sub { return $self->withdraw } );
    $self->withdraw;
    my $root = $parent;
    $root                             = $root->{_parent} while $root && $root->{_parent};
    $self->{_error_root}              = $root;
    $ERROR_DIALOGS{ refaddr ($root) } = $self;
    $self->_propagate_color_options ( '-background', '-foreground' );
    return $self;
}

sub Advertise ( $self, $name, $widget = undef ) {
    if ( defined($widget) ) {
        $self->{_advertised}{$name} = $widget;
    }
    return $self->{_advertised}{$name};
}

sub Subwidget ( $self, $name ) {
    return $self->{_advertised}{$name};
}

sub _invoke_cleanup ($self) {
    my $callback = $self->{_cleanupcode};
    return unless defined($callback);
    return $callback-> ($self) if ref($callback) eq 'CODE';
    if ( ref($callback) eq 'ARRAY' ) {
        my ( $target, $method, @extra ) = @{$callback};
        return $target->$method ( @extra, $self );
    }
    return $callback->Call ($self) if $callback->can ('Call');
    croak ('invalid Tk86 ErrorDialog cleanup callback');
}

sub ShowError ( $self, $error, @messages ) {
    $self->_require_alive;
    my $grab = eval { $self->grabCurrent };
    eval { $grab->Unbusy }
        if defined($grab) && ref($grab) && $grab->can ('Unbusy');
    my $main = $self->MainWindow;
    if ( $main && eval { $main->Exists } ) {
        my $state = eval { Tk86::invoke ( 'wm', 'state', $main->PathName ) };
        eval { $main->deiconify }
            if defined($state) && $state ne 'normal';
    }
    my $dialog = $self->Subwidget ('error_dialog');
    $dialog->configure ( -text => "Error:  $error" );
    Tk86::invoke ('bell');
    my $answer = $dialog->Show;
    my $text   = $self->Subwidget ('text');
    $text->Delete  ( '1.0', 'end' ) unless $self->{_appendtraceback};
    $text->Insert  ( 'end', "\n--- Begin Traceback ---\n$error\n" );
    $text->Insert  ( 'end', "$_\n" ) for @messages;
    $text->markSet ( 'ltb', 'end' );
    $text->yview   ('ltb');
    $self->deiconify if defined($answer) && $answer =~ /trace/i;
    $self->_invoke_cleanup;
    return $answer;
}

sub configure ( $self, @args ) {
    return $self->SUPER::configure (@args) if !@args || @args == 1;
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args   = @args;
    my @colors = grep { exists $args{$_} } qw(-background -bg -foreground -fg);
    $self->{_cleanupcode}     = $args{-cleanupcode}     if exists $args{-cleanupcode};
    $self->{_appendtraceback} = $args{-appendtraceback} if exists $args{-appendtraceback};
    delete @args{qw(-cleanupcode -appendtraceback)};
    my $result = $self->SUPER::configure (%args);
    $self->_propagate_color_options (@colors) if @colors;
    return $result;
}

sub cget ( $self, $option ) {
    return $self->{_cleanupcode}     if $option eq '-cleanupcode';
    return $self->{_appendtraceback} if $option eq '-appendtraceback';
    return $self->SUPER::cget ($option);
}

sub destroy ($self) {
    return if $self->{_destroyed};
    my $dialog = delete $self->{_error_dialog};
    $dialog->destroy                                          if $dialog && !$dialog->{_destroyed};
    delete $ERROR_DIALOGS{ refaddr ( $self->{_error_root} ) } if $self->{_error_root};
    return $self->SUPER::destroy;
}

sub Tk86::Error ( $widget, $error, @messages ) {
    my $root = $widget;
    $root = $root->{_parent} while $root && $root->{_parent};
    croak ('Tk86 error reporter requires a widget') unless $root;
    my $dialog = $ERROR_DIALOGS{ refaddr ($root) };
    $dialog = $root->ErrorDialog unless $dialog && !$dialog->{_destroyed};
    return $dialog->ShowError ( $error, @messages );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__, qw( -appendtraceback -cleanupcode ) );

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
