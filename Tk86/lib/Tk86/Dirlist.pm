package Tk86::Dirlist;
use v5.44;
use Carp       ();
use Cwd        qw(getcwd);
use DirHandle  ();
use File::Spec ();
use parent 'Tk86::HList';

my %META = (
    '-directory'    => [ 'directory',    'Directory',    '.' ],
    '-sort'         => [ 'sort',         'Sort',         'name' ],
    '-showsymlinks' => [ 'showsymlinks', 'Showsymlinks', 0 ],
    '-lazyload'     => [ 'lazyload',     'Lazyload',     0 ],
    '-batchsize'    => [ 'batchsize',    'Batchsize',    200 ],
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

sub new ( $class, $parent, %args ) {
    my $directory    = delete $args{-directory}    // '.';
    my $sort         = delete $args{-sort}         // 'name';
    my $showsymlinks = delete $args{-showsymlinks} // 0;
    my $lazyload     = delete $args{-lazyload}     // 0;
    my $batchsize    = delete $args{-batchsize}    // 200;
    $args{-separator} = '/' unless exists $args{-separator};
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_options}{-directory}    = $directory;
    $self->{_options}{-sort}         = $sort;
    $self->{_options}{-showsymlinks} = $showsymlinks;
    $self->{_options}{-lazyload}     = $lazyload;
    $self->{_options}{-batchsize}    = $batchsize;
    $self->directory ($directory);
    return $self;
}

sub _cancel_pending ($self) {
    if ( my $after = delete $self->{_pending_after} ) {
        Tk86::afterCancel ($after);
    }
    delete $self->{_pending};
    return;
}

sub _add_directory_entry ( $self, $full, $name ) {
    my $path  = File::Spec->catfile ( $full, $name );
    my $image = $self->getimage ( $self->choose_image ($path) );
    $self->add (
        $path,
        -text  => $self->_display_name ( $path, $name ),
        -image => $image,
    ) unless $self->infoExists ($path);
    return;
}

sub _flush_pending ($self) {
    my $pending = $self->{_pending} or return $self;
    my $full    = $pending->{full};
    my @names   = @{ $pending->{names} };
    delete $self->{_pending};
    $self->_cancel_pending;
    $self->suspendDraw;
    my $ok = eval {
        $self->_add_directory_entry ( $full, $_ ) for @names;
        1;
    };
    my $error = $@;
    $self->resumeDraw;
    Carp::croak ($error) unless $ok;
    return $self;
}

sub _load_next_batch ($self) {
    delete $self->{_pending_after};
    my $pending = $self->{_pending} or return $self;
    my $full    = $pending->{full};
    my $names   = $pending->{names};
    my $size    = $self->{_options}{-batchsize} // 200;
    $size = 1 if $size < 1;
    my $count = @{$names} < $size ? scalar @{$names} : $size;
    my @chunk = splice @{$names}, 0, $count;
    $self->suspendDraw;
    my $ok = eval {
        $self->_add_directory_entry ( $full, $_ ) for @chunk;
        1;
    };
    my $error = $@;
    $self->resumeDraw;
    Carp::croak ($error) unless $ok;

    if ( @{$names} ) {
        $self->{_pending_after} =
            Tk86::after ( 0, sub { $self->_load_next_batch; return } );
    }
    else {
        delete $self->{_pending};
    }
    return $self;
}

sub destroy ($self) {
    $self->_cancel_pending;
    return $self->SUPER::destroy;
}

sub _display_name ( $self, $path, $name ) {
    return $name . '@' if $self->{_options}{-showsymlinks} && -l $path;
    return $name;
}

sub _make_icon ( $self, $key ) {
    require Tk86::Photo;
    my $photo = Tk86::Photo->new ( $self, -width => 16, -height => 16 );
    my $put   = sub { $photo->put ( $_[0], -to => @_[ 1 .. 4 ] ) };
    if ( $key eq 'folder' || $key eq 'act_fold' ) {
        my $base = $key eq 'act_fold' ? '#c08000' : '#f0c000';
        $put-> ( '#806000', 1, 1, 8,  4 );
        $put-> ( $base,     1, 4, 14, 14 );
    }
    elsif ( $key eq 'srcfile' ) {
        $put-> ( 'gray',  1, 1, 14, 14 );
        $put-> ( 'white', 2, 2, 13, 13 );
        $put-> ( 'green', 4, 5, 11, 5 );
        $put-> ( 'green', 4, 7, 11, 7 );
        $put-> ( 'green', 4, 9, 9,  9 );
    }
    elsif ( $key eq 'textfile' ) {
        $put-> ( 'gray',    1, 1, 14, 14 );
        $put-> ( 'white',   2, 2, 13, 13 );
        $put-> ( '#808080', 4, 5, 11, 5 );
        $put-> ( '#808080', 4, 7, 11, 7 );
        $put-> ( '#808080', 4, 9, 9,  9 );
    }
    else {
        $put-> ( 'gray',  1, 1, 14, 14 );
        $put-> ( 'white', 2, 2, 13, 13 );
    }
    return $photo;
}

sub getimage ( $self, $key ) {
    $self->{_icons} //= {};
    return $self->{_icons}{$key} //= $self->_make_icon ($key);
}

sub fullpath ( $self, $path = undef ) {
    $path //= $self;
    my $cwd = getcwd;
    if ( chdir($path) ) {
        my $full = getcwd;
        chdir($cwd);
        return $full;
    }
    return $path;
}

sub AddDir ( $self, $dir ) {
    my $path   = '';
    my $prefix = '';
    for my $name ( split m{/}, $dir ) {
        if ( $name eq '' ) {
            $path = '/';
            $name = '/';
        }
        else {
            $path .= $prefix . $name;
            $prefix = '/';
        }
        $self->add ( $path, -text => $name, -image => $self->getimage ('folder') )
            unless $self->infoExists ($path);
    }
    return;
}

sub choose_image ( $self, $path ) {
    return 'folder'   if -d $path;
    return 'srcfile'  if $path =~ /\.[ch]\z/;
    return 'textfile' if -T $path;
    return 'file';
}

sub _sorted_names ( $self, $full, @names ) {
    my $mode = $self->{_options}{-sort} // 'name';
    return @names if $mode eq 'none';
    if ( $mode eq 'size' ) {
        return CORE::sort { ( -s "$full/$b" ) <=> ( -s "$full/$a" ) || lc($a) cmp lc($b) } @names;
    }
    if ( $mode eq 'date' ) {
        return CORE::sort { ( -M "$full/$a" ) <=> ( -M "$full/$b" ) || lc($a) cmp lc($b) } @names;
    }
    if ( $mode eq 'type' ) {
        return
            CORE::sort { ( -d "$full/$a" ? 0 : 1 ) <=> ( -d "$full/$b" ? 0 : 1 ) || lc($a) cmp lc($b) }
            @names;
    }
    return CORE::sort { lc($a) cmp lc($b) } @names;
}

sub sortmode ( $self, $value = undef ) {
    if ( defined($value) ) {
        return $self->{_options}{-sort}
            if defined( $self->{_options}{-sort} )
            && $value eq $self->{_options}{-sort};
        $self->{_options}{-sort} = $value;
        $self->directory ( $self->{_directory} )
            if defined( $self->{_directory} );
    }
    return $self->{_options}{-sort};
}

sub directory ( $self, $value = undef ) {
    if ( defined($value) ) {
        my $full = $self->fullpath ($value);
        Carp::croak ("cannot open Tk86 directory: $value") unless -d $full;
        my $handle = DirHandle->new ($full);
        if ( $full eq '/' ) {
            $self->delete ('all');
        }
        elsif ( $self->infoExists ($full) ) {
            $self->delete ( 'entry', $full );
        }
        $self->_cancel_pending;
        $self->AddDir ($full);
        if ($handle) {
            my @names = $self->_sorted_names ( $full, grep { $_ !~ /^\.+$/ } $handle->read );
            my $size  = $self->{_options}{-batchsize} // 200;
            $size = 1 if $size < 1;
            $self->suspendDraw;
            my $ok = eval {
                if ( $self->{_options}{-lazyload} && @names > $size ) {
                    my @first = splice @names, 0, $size;
                    $self->_add_directory_entry ( $full, $_ ) for @first;
                    $self->{_pending} = { full => $full, names => \@names };
                    $self->{_pending_after} =
                        Tk86::after ( 0, sub { $self->_load_next_batch; return } );
                }
                else {
                    $self->_add_directory_entry ( $full, $_ ) for @names;
                }
                1;
            };
            my $error = $@;
            $self->resumeDraw;
            Carp::croak ($error) unless $ok;
        }
        if ( $self->infoExists ($full) ) {
            $self->itemConfigure ( $full, 0, -image => $self->getimage ('act_fold') );
        }
        $self->{_directory} = $full;
        $self->{_options}{-directory} = $full;
        $self->_exposed_option_set ( -directory => $full );
    }
    return $self->{_directory};
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::list_result ( $self->_custom_option_row ( $args[0] ) )
            if exists $META{ $args[0] };
        return $self->SUPER::configure ( $args[0] );
    }
    if ( !@args ) {
        return $self->SUPER::configure;
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args         = @args;
    my $sort         = delete $args{-sort};
    my $dir          = delete $args{-directory};
    my $showsymlinks = delete $args{-showsymlinks};
    my $lazyload     = delete $args{-lazyload};
    my $batchsize    = delete $args{-batchsize};
    $self->SUPER::configure (%args) if %args;
    $self->sortmode         ($sort) if defined($sort);
    $self->{_options}{-showsymlinks} = $showsymlinks if defined($showsymlinks);
    $self->{_options}{-lazyload}     = $lazyload     if defined($lazyload);
    $self->{_options}{-batchsize}    = $batchsize    if defined($batchsize);
    $self->_flush_pending if defined($lazyload) && !$lazyload;
    $self->directory ($dir) if defined($dir);
    $self->directory ( $self->{_directory} )
        if defined($showsymlinks) && !defined($dir) && defined( $self->{_directory} );
    return $self;
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -directory -sort -showsymlinks -lazyload -batchsize ) );

1;
