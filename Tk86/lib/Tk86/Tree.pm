package Tk86::Tree;
use v5.44;
use Carp         ();
use Scalar::Util qw(blessed);
use parent 'Tk86::HList';

my %META = (
    '-ignoreinvoke' => [ 'ignoreInvoke', 'IgnoreInvoke', 0 ],
    '-opencmd'      => [ 'openCmd',      'OpenCmd',      'OpenCmd' ],
    '-indicatorcmd' => [ 'indicatorCmd', 'IndicatorCmd', 'IndicatorCmd' ],
    '-closecmd'     => [ 'closeCmd',     'CloseCmd',     'CloseCmd' ],
    '-indicator'    => [ 'indicator',    'Indicator',    1 ],
    '-indent'       => [ 'indent',       'Indent',       20 ],
    '-width'        => [ 'width',        'Width',        20 ],
    '-height'       => [ 'height',       'Height',       10 ],
    '-itemtype'     => [ 'itemtype',     'Itemtype',     'imagetext' ],
    '-foreground'   => [ undef,          undef,          undef ],
    '-separator'    => [ 'separator',    'Separator',    '.' ],
    '-browsecmd'    => [ 'browseCmd',    'BrowseCmd',    '' ],
    '-command'      => [ 'command',      'Command',      '' ],
    '-openwait'     => [ 'openwait',     'Openwait',     0 ],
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

sub _is_default_callback ( $self, $callback, $method ) {
    return defined($callback) && !ref($callback) && $callback eq $method;
}

sub new ( $class, $parent, %args ) {
    my %tree_options;
    for my $name (qw(-openwait)) {
        $tree_options{$name} = delete $args{$name} if exists $args{$name};
    }
    $args{-width}     = 20          unless exists $args{-width};
    $args{-height}    = 10          unless exists $args{-height};
    $args{-indicator} = 1           unless exists $args{-indicator};
    $args{-indent}    = 20          unless exists $args{-indent};
    $args{-itemtype}  = 'imagetext' unless exists $args{-itemtype};
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{Images}                 = [];
    $self->{_tree_mode}             = {};
    $self->{_pending_open}          = {};
    $self->{_pending_open_after}    = {};
    $self->{_options}{-openwait}    = $tree_options{-openwait}    // 0;
    $self->{_options}{-loadingtext} = $tree_options{-loadingtext} // '...';
    $self->{_options}{-opencmd}      //= 'OpenCmd';
    $self->{_options}{-closecmd}     //= 'CloseCmd';
    $self->{_options}{-indicatorcmd} //= 'IndicatorCmd';
    my $canvas = $self->Subwidget ('canvas');
    $canvas->bind ( '<Up>',     sub { $self->UpDown (-1) } );
    $canvas->bind ( '<Down>',   sub { $self->UpDown (1) } );
    $canvas->bind ( '<Left>',   sub { $self->LeftRight (-1) } );
    $canvas->bind ( '<Right>',  sub { $self->LeftRight (1) } );
    $canvas->bind ( '<Return>', sub { $self->ReturnKey } );
    $canvas->bind ( '<space>',  sub { $self->ReturnKey } );
    return $self;
}

sub _get_childinfos ( $self, $maxdepth, $level, $path ) {
    my @children = $self->infoChildren ($path);
    my @tmp;
    if ( $level < $maxdepth ) {
        for my $child (@children) {
            push @tmp, $self->_get_childinfos ( $maxdepth, $level + 1, $child );
        }
    }
    push @children, @tmp;
    return @children;
}

sub _selected_name ($self) {
    my @selection = $self->info ('selection');
    return $selection[0] if @selection;
    my $anchor = $self->{_anchor};
    return $anchor->{name} if $anchor;
    return;
}

sub _select_name ( $self, $name ) {
    return unless defined($name) && $self->infoExists ($name);
    $self->selection ('clear');
    $self->selection ( 'set', $name );
    $self->anchor    ( 'set', $name );
    $self->see       ($name);
    return;
}

sub UpDown ( $self, $amount ) {
    my @visible = $self->_visible_entries;
    return unless @visible;
    my $current = $self->_selected_name;
    my $index   = 0;
    for my $position ( 0 .. $#visible ) {
        if ( defined($current) && $visible[$position]{name} eq $current ) {
            $index = $position;
            last;
        }
    }
    $index += $amount;
    $index = 0         if $index < 0;
    $index = $#visible if $index > $#visible;
    $self->_select_name ( $visible[$index]{name} );
    return $visible[$index]{name};
}

sub LeftRight ( $self, $amount ) {
    my $current = $self->_selected_name or return;
    if ( $amount < 0 ) {
        if ( $self->infoChildren ($current) && $self->getmode ($current) eq 'close' ) {
            $self->Activate ( $current, 'close' );
            return $current;
        }
        my $parent = $self->info ( 'parent', $current );
        if ( defined($parent) && length($parent) ) {
            $self->_select_name ($parent);
            return $parent;
        }
        return $current;
    }
    my @children = $self->infoChildren ($current);
    if (@children) {
        if ( $self->getmode ($current) eq 'open' ) {
            $self->Activate ( $current, 'open' );
            return $current;
        }
        my $first = $children[0];
        $self->_select_name ($first);
        return $first;
    }
    return $current;
}

sub ReturnKey ($self) {
    return if $self->_option ('-ignoreinvoke');
    my $name = $self->_selected_name or return;
    $self->_call_callback ( $self->_option ('-command'), $name );
    return $name;
}

sub add_pathimage ( $self, $path, $imgopen, $imgclose ) {
    $imgopen  //= 'minusarm';
    $imgclose //= 'plusarm';
    my $separator = $self->{_options}{-separator} // '.';
    my $pattern   = $path;
    $pattern =~ s/([\.?()|])/\\$1/g;
    $pattern =~ s/\$/\\\$/g;
    $pattern =~ s/\\\$$/\$/;
    $pattern =~ s/\*/[^\Q$separator\E]+/g;
    push @{ $self->{Images} }, [ qr/$pattern/, $imgopen, $imgclose ];
    return scalar @{ $self->{Images} };
}

sub _image_available ( $self, $image ) {
    return 0 unless defined($image);
    return 1 if blessed ($image) && $image->isa ('Tk86::Image');
    return 0 if ref($image);
    my @names = eval { Tk86::splitList ( Tk86::invoke ( 'image', 'names' ) ) };
    return scalar grep { $_ eq $image } @names;
}

sub _path_images ( $self, $ent ) {
    return unless defined($ent);
    for my $spec ( @{ $self->{Images} } ) {
        my ( $pattern, $open, $close ) = @{$spec};
        next unless $ent =~ $pattern;
        return ( $open, $close );
    }
    return;
}

sub autosetmode ($self) {
    $self->setmode;
    return;
}

sub _image_key ($image) {
    return undef unless defined($image);
    return $image->Name if blessed ($image) && $image->can ('Name');
    return "$image" unless ref($image);
    return undef;
}

sub getmode ( $self, $ent ) {
    return 'none'
        unless defined($ent)
        && $self->infoExists ($ent)
        && $self->indicatorExists ($ent);
    my $mode = $self->{_tree_mode}{$ent};
    return $mode if defined($mode) && ( $mode eq 'open' || $mode eq 'close' );
    my $data = $self->privateData->{$ent};
    return 'open'
        if defined($data)
        && !ref($data)
        && ( $data eq '+' || $data eq 'plus' || $data eq 'plusarm' );
    return 'close' if defined($data) && !ref($data) && ( $data eq '-' || $data eq 'minus' );
    my $entry     = $self->_entry ($ent) or return 'close';
    my $indicator = $entry->{indicator} || {};

    if ( defined( $indicator->{-text} ) ) {
        return 'open'
            if $indicator->{-text} eq '+'
            || $indicator->{-text} eq 'plus'
            || $indicator->{-text} eq 'plusarm';
        return 'close';
    }
    if ( defined( $indicator->{-image} ) ) {
        my $image = _image_key ( $indicator->{-image} );
        my ( undef, $second ) = $self->_path_images ($ent);
        my $open_key = _image_key ($second);
        return 'open'
            if defined($image)
            && ( $image eq 'plus'
            || $image eq 'plusarm'
            || ( defined($open_key) && $image eq $open_key ) );
    }
    return 'close';
}

sub _indicator_image ( $self, $ent, $image = undef ) {
    my $data = $self->privateData;
    if ( defined($image) ) {
        $self->indicatorCreate ( $ent, -text => $image )
            unless $self->indicatorExists ($ent);
        $self->indicatorConfigure ( $ent, -image => undef, -text => $image );
        $data->{$ent} = $image;
    }
    else {
        $self->indicatorDelete ($ent) if $self->indicatorExists ($ent);
        delete $data->{$ent};
    }
    return $data->{$ent};
}

sub _set_indicator ( $self, $ent, $mode ) {
    my ( $first, $second ) = $self->_path_images ($ent);
    if ( defined($mode) && ( $mode eq 'open' || $mode eq 'close' ) ) {
        my $image = $mode eq 'open' ? $second : $first;
        if ( defined($image) && $self->_image_available ($image) ) {
            $self->indicatorCreate ( $ent, -itemtype => 'image' )
                unless $self->indicatorExists ($ent);
            $self->indicatorConfigure ( $ent, -text => undef, -image => $image );
            $self->privateData->{$ent} = $image;
        }
        else {
            $self->_indicator_image ( $ent, $mode eq 'open' ? '+' : '-' );
        }
        $self->{_tree_mode}{$ent} = $mode;
    }
    else {
        $self->_indicator_image ( $ent, undef );
        delete $self->{_tree_mode}{$ent};
    }
    return;
}

sub setmode ( $self, $ent = undef, $mode = undef ) {
    if ( !defined($mode) ) {
        $mode = 'none';
        my @args     = defined($ent) ? ($ent) : ();
        my @children = $self->infoChildren (@args);
        if (@children) {
            $mode = 'close';
            for my $child (@children) {
                $mode = 'open' if $self->infoHidden ($child);
                $self->setmode ($child);
            }
        }
    }
    if ( defined($ent) ) {
        if ( $mode eq 'open' ) {
            $self->_open ($ent);
        }
        elsif ( $mode eq 'close' ) {
            $self->_close ($ent);
        }
        elsif ( $mode eq 'none' ) {
            $self->_set_indicator ( $ent, undef );
        }
    }
    return;
}

sub open ( $self, $ent ) {
    my $mode = $self->getmode ($ent);
    $self->Activate ( $ent, $mode ) if $mode eq 'open';
    return;
}

sub close ( $self, $ent ) {
    my $mode = $self->getmode ($ent);
    $self->Activate ( $ent, $mode ) if $mode eq 'close';
    return;
}

sub is_loading ( $self, $ent ) {
    return $self->{_pending_open}{$ent} ? 1 : 0;
}

sub _cancel_pending_open ( $self, $ent ) {
    if ( my $after = delete $self->{_pending_open_after}{$ent} ) {
        Tk86::afterCancel ($after);
    }
    delete $self->{_pending_open}{$ent};
    return;
}

sub _invoke_callback ( $self, $callback, $default_method, $ent ) {
    if ( $self->_is_default_callback ( $callback, $default_method ) ) {
        $self->$default_method ($ent);
    }
    else {
        $self->_call_callback ( $callback, $ent );
    }
    return;
}

sub _finish_open ( $self, $ent ) {
    delete $self->{_pending_open_after}{$ent};
    delete $self->{_pending_open}{$ent};
    return unless $self->Exists;
    return unless $self->getmode ($ent) eq 'open';
    my $opencmd = $self->_option ('-opencmd');
    $self->_invoke_callback ( $opencmd, 'OpenCmd', $ent );
    $self->_close           ($ent);
    return;
}

sub Activate ( $self, $ent, $mode ) {
    if ( $mode eq 'open' ) {
        $self->_cancel_pending_open ($ent);
        my $wait    = $self->_option ('-openwait') // 0;
        my $opencmd = $self->_option ('-opencmd');
        if (   $wait > 0
            && defined($opencmd)
            && !$self->_is_default_callback ( $opencmd, 'OpenCmd' ) )
        {
            return if $self->{_pending_open}{$ent};
            $self->{_pending_open}{$ent} = 1;
            $self->{_pending_open_after}{$ent} =
                Tk86::after ( $wait, sub { $self->_finish_open ($ent); return }, );
            return;
        }
        $self->_invoke_callback ( $opencmd, 'OpenCmd', $ent );
        $self->_close           ($ent);
    }
    elsif ( $mode eq 'close' ) {
        $self->_cancel_pending_open ($ent);
        my $closecmd = $self->_option ('-closecmd');
        $self->_invoke_callback ( $closecmd, 'CloseCmd', $ent );
        $self->_open            ($ent);
    }
    return;
}

sub Command ( $self, $ent ) {
    return if $self->_option ('-ignoreinvoke');
    my $mode = $self->getmode ($ent);
    $self->Activate ( $ent, $mode ) if $self->indicatorExists ($ent);
    return;
}

sub OpenCmd ( $self, $ent ) {
    $self->_cancel_pending_open ($ent);
    my @children = $self->infoChildren ($ent);
    $self->suspendDraw;
    my $ok = eval {
        $self->show ( 'entry', @children ) if @children;
        1;
    };
    my $error = $@;
    $self->resumeDraw;
    Carp::croak ($error) unless $ok;
    return;
}

sub CloseCmd ( $self, $ent ) {
    $self->_cancel_pending_open ($ent);
    my @children = $self->infoChildren ($ent);
    $self->suspendDraw;
    my $ok = eval {
        for my $child (@children) {
            $self->_cancel_pending_open ($child);
            $self->hide                 ( 'entry', $child );
        }
        1;
    };
    my $error = $@;
    $self->resumeDraw;
    Carp::croak ($error) unless $ok;
    return;
}

sub add_to_tree ( $self, $path, $text, $parent = undef ) {
    return $path if $self->infoExists ($path);
    return $self->add ( $path, -text => $text );
}

sub child_entries ( $self, $path = '', $depth = 1 ) {
    my @children = $self->infoChildren ($path);
    return @children if $depth <= 1;
    my @all;
    for my $child (@children) {
        push @all, $child;
        push @all, $self->child_entries ( $child, $depth - 1 );
    }
    return @all;
}

sub destroy ($self) {
    $self->_cancel_pending_open ($_) for keys %{ $self->{_pending_open} // {} };
    return $self->SUPER::destroy;
}

sub _open  { shift->_set_indicator ( shift, 'open' ) }
sub _close { shift->_set_indicator ( shift, 'close' ) }

sub IndicatorCmd ( $self, $ent, $event = undef ) {
    return unless defined($ent) && $self->infoExists ($ent);
    my $mode = $self->getmode ($ent);
    if ( defined($event) && $event eq '<Activate>' ) {
        $self->Activate       ( $ent, $mode ) if $self->indicatorExists ($ent);
        $self->_call_callback ( $self->_option ('-browsecmd'), $ent );
    }
    elsif ( defined($event) && ( $event eq '<Arm>' || $event eq '<Disarm>' ) ) {
        if ( $mode eq 'open' ) {
            $self->_open ($ent);
        }
        else {
            $self->_close ($ent);
        }
    }
    return;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -ignoreinvoke -opencmd -indicatorcmd -closecmd -indicator -indent -itemtype -width -foreground -openwait )
);

1;
