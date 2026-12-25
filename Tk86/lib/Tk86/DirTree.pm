package Tk86::DirTree;
use v5.44;
use Carp       ();
use Cwd        qw(abs_path getcwd);
use DirHandle  ();
use File::Spec ();
use parent 'Tk86::Tree';

my %META = (
    '-dircmd'       => [ 'dirCmd',       'DirCmd',       undef ],
    '-directory'    => [ 'directory',    'Directory',    '.' ],
    '-value'        => [ '-directory',   'Directory',    '.' ],
    '-showhidden'   => [ 'showHidden',   'ShowHidden',   0 ],
    '-image'        => [ 'image',        'Image',        'folder' ],
    '-sort'         => [ 'sort',         'Sort',         'name' ],
    '-showsymlinks' => [ 'showsymlinks', 'Showsymlinks', 0 ],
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
    my $directory = delete $args{-directory};
    my $value     = delete $args{-value};
    $directory //= $value // '.';
    my $showhidden   = delete $args{-showhidden} // 0;
    my $dircmd       = delete $args{-dircmd};
    my $image        = delete $args{-image}        // 'folder';
    my $sort         = delete $args{-sort}         // 'name';
    my $showsymlinks = delete $args{-showsymlinks} // 0;
    $args{-separator} = '/'         unless exists $args{-separator};
    $args{-itemtype}  = 'imagetext' unless exists $args{-itemtype};
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_directory}       = $directory;
    $self->{_showhidden}      = $showhidden;
    $self->{_dircmd_callback} = $dircmd;
    $self->{_image}           = $image;
    $self->{_sort}            = $sort;
    $self->{_showsymlinks}    = $showsymlinks;
    $self->set_dir ($directory);
    return $self;
}

sub _display_name ( $self, $path, $name ) {
    return $name . '@' if $self->{_showsymlinks} && -l $path;
    return $name;
}

sub fullpath ( $self, $path = undef ) {
    $path //= $self;
    my $absolute = abs_path ($path);
    return defined($absolute) ? $absolute : $path;
}

sub DirCmd ( $self, $dir, $showhidden = 0 ) {
    my $handle = DirHandle->new ($dir) or return;
    my @names  = grep { $_ ne '.' && $_ ne '..' } $handle->read;
    @names = grep { !/^\./ } @names unless $showhidden;
    return @names;
}

sub dircmd ( $self, @args ) { return $self->DirCmd (@args) }

sub _sort_names ( $self, $dir, @names ) {
    my $mode = $self->{_sort} // 'name';
    return @names if $mode eq 'none';
    if ( $mode eq 'size' ) {
        return CORE::sort {
            ( ( -s File::Spec->catfile ( $dir, $b ) ) // 0 )
                <=> ( ( -s File::Spec->catfile ( $dir, $a ) ) // 0 )
                || lc($a) cmp lc($b)
        } @names;
    }
    if ( $mode eq 'date' ) {
        return CORE::sort {
            ( ( -M File::Spec->catfile ( $dir, $a ) ) // 0 )
                <=> ( ( -M File::Spec->catfile ( $dir, $b ) ) // 0 )
                || lc($a) cmp lc($b)
        } @names;
    }
    if ( $mode eq 'type' ) {
        return CORE::sort {
            ( -d File::Spec->catfile ( $dir, $a ) ? 0 : 1 )
                <=> ( -d File::Spec->catfile ( $dir, $b ) ? 0 : 1 )
                || lc($a) cmp lc($b)
        } @names;
    }
    return CORE::sort { lc($a) cmp lc($b) } @names;
}

sub dirnames ( $self, $dir ) {
    my @names;
    if ( defined( $self->{_dircmd_callback} ) ) {
        @names = $self->_call_callback ( $self->{_dircmd_callback}, $dir, $self->{_showhidden} );
    }
    else {
        @names = $self->DirCmd ( $dir, $self->{_showhidden} );
    }
    return $self->_sort_names ( $dir, @names );
}

sub sortmode ( $self, $value = undef ) {
    if ( defined($value) ) {
        return $self->{_sort} if defined( $self->{_sort} ) && $value eq $self->{_sort};
        $self->{_sort} = $value;
        $self->set_dir ( $self->{_directory} )
            if defined( $self->{_directory} );
    }
    return $self->{_sort};
}

sub has_subdir ( $self, $dir ) {
    for my $name ( $self->dirnames ($dir) ) {
        return 1 if -d File::Spec->catfile ( $dir, $name );
    }
    return 0;
}

sub _resolve_image ( $self, $image ) {
    return unless defined($image);
    return $image if ref($image) && eval { $image->isa ('Tk86::Image') };
    my @names = eval { Tk86::splitList ( Tk86::invoke ( 'image', 'names' ) ) };
    return $image if grep { $_ eq $image } @names;
    my $resolved = eval { $self->Getimage ($image) };
    return defined($resolved) ? $resolved : $image;
}

sub add_to_tree ( $self, $dir, $name = undef, $parent = undef ) {
    return $dir if $self->infoExists ($dir);
    $name //= $dir;
    $parent = $self->_parent_name ($dir) unless defined $parent;
    my %args  = ( -text => $name );
    my $image = $self->_resolve_image ( $self->{_image} );
    $args{-image} = $image if defined($image);
    if ( ( $self->{_sort} // 'name' ) eq 'name' ) {
        for my $sibling ( $self->infoChildren ($parent) ) {
            next if $sibling eq $dir;
            if ( lc($sibling) gt lc($dir) ) {
                $args{-before} = $sibling;
                last;
            }
        }
    }
    $self->add     ( $dir, %args );
    $self->setmode ( $dir, 'open' ) if $self->has_subdir ($dir);
    return $dir;
}

sub set_dir ( $self, $value ) {
    my $full = $self->fullpath ($value);
    Carp::croak ("cannot open Tk86 directory: $value") unless -d $full;
    $self->{_directory} = $full;
    $self->delete ('all');
    $self->{_tree_mode} = {};
    $self->add_to_tree ( '/', '/' ) unless $self->infoExists ('/');
    my @parts  = grep { length } split m{/}, $full;
    my $parent = '/';

    for my $part (@parts) {
        my $dir = $parent eq '/' ? "/$part" : "$parent/$part";
        $self->add_to_tree ( $dir, $part, $parent ) unless $self->infoExists ($dir);
        $parent = $dir;
    }
    $self->OpenCmd ($parent);
    $self->{_tree_mode}{$parent} = 'close';
    $self->_set_indicator ( $parent, 'close' );
    return $full;
}

sub directory ( $self, $value = undef ) {
    return $self->set_dir ($value) if defined($value);
    return $self->{_directory};
}

sub chdir ( $self, $value = undef ) {
    return $self->set_dir ($value) if defined($value);
    return $self->{_directory};
}

sub opencmd ( $self, @args ) {
    return $self->OpenCmd (@args);
}

sub OpenCmd ( $self, $dir ) {
    $self->suspendDraw;
    my $ok = eval {
        for my $name ( $self->dirnames ($dir) ) {
            my $subdir = File::Spec->catfile ( $dir, $name );
            next unless -d $subdir;
            if ( $self->infoExists ($subdir) ) {
                $self->show ( 'entry', $subdir );
            }
            else {
                $self->add_to_tree ( $subdir, $self->_display_name ( $subdir, $name ), $dir );
            }
        }
        $self->SUPER::OpenCmd ($dir);
        1;
    };
    my $error = $@;
    $self->resumeDraw;
    Carp::croak ($error) unless $ok;
    return;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        return Tk86::list_result ( $self->_custom_option_row ( $args[0] ) )
            if exists $META{ $args[0] };
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args            = @args;
    my $symlink_changed = exists $args{-showsymlinks}
        && ( $args{-showsymlinks} ? 1 : 0 ) != ( $self->{_showsymlinks} ? 1 : 0 );
    my $showhidden_changed = exists $args{-showhidden}
        && ( $args{-showhidden} ? 1 : 0 ) != ( $self->{_showhidden} ? 1 : 0 );
    my $dircmd_changed = exists $args{-dircmd};
    my $image_changed  = exists $args{-image};
    if ( !exists $args{-directory} && exists $args{-value} ) {
        $args{-directory} = delete $args{-value};
    }
    else {
        delete $args{-value};
    }
    $self->{_showhidden}      = delete $args{-showhidden} if exists $args{-showhidden};
    $self->{_dircmd_callback} = delete $args{-dircmd}     if exists $args{-dircmd};
    $self->{_image}           = delete $args{-image}      if exists $args{-image};
    $self->sortmode ( delete $args{-sort} )              if exists $args{-sort};
    $self->{_showsymlinks} = delete $args{-showsymlinks} if exists $args{-showsymlinks};
    if ($image_changed) {
        my $image = $self->_resolve_image ( $self->{_image} );
        for my $entry ( @{ $self->{_entries} } ) {
            $self->itemConfigure ( $entry->{name}, 0, -image => $image );
        }
    }
    if ( exists $args{-directory} ) {
        $self->directory ( delete $args{-directory} );
    }
    elsif ( $symlink_changed || $showhidden_changed || $dircmd_changed ) {
        $self->set_dir ( $self->{_directory} ) if defined( $self->{_directory} );
    }
    $self->SUPER::configure (%args) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_directory}       if $option eq '-directory' || $option eq '-value';
    return $self->{_showhidden}      if $option eq '-showhidden';
    return $self->{_dircmd_callback} if $option eq '-dircmd';
    return $self->{_image}           if $option eq '-image';
    return $self->{_sort}            if $option eq '-sort';
    return $self->{_showsymlinks}    if $option eq '-showsymlinks';
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -dircmd -directory -value -showhidden -image -sort -showsymlinks ) );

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
        return $self;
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
        return $self->$tk86_original_cget ($option);
    };
}

1;
