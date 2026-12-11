package Tk86::DirTree;
use v5.44;
use Carp       ();
use Cwd        qw(abs_path getcwd);
use DirHandle  ();
use File::Spec ();
use parent 'Tk86::Tree';

sub new ( $class, $parent, %args ) {
    my $directory    = delete $args{-directory}  // '.';
    my $showhidden   = delete $args{-showhidden} // 0;
    my $dircmd       = delete $args{-dircmd};
    my $sort         = delete $args{-sort}         // 'name';
    my $showsymlinks = delete $args{-showsymlinks} // 0;
    delete $args{-image};
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_directory}       = $directory;
    $self->{_showhidden}      = $showhidden;
    $self->{_dircmd_callback} = $dircmd;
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
            ( -s File::Spec->catfile ( $dir, $b ) ) <=> ( -s File::Spec->catfile ( $dir, $a ) )
                || lc($a) cmp lc($b)
        } @names;
    }
    if ( $mode eq 'date' ) {
        return CORE::sort {
            ( -M File::Spec->catfile ( $dir, $a ) ) <=> ( -M File::Spec->catfile ( $dir, $b ) )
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
    if ( ref( $self->{_dircmd_callback} ) eq 'CODE' ) {
        @names = $self->{_dircmd_callback}-> ( $dir, $self->{_showhidden} );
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

sub add_to_tree ( $self, $dir, $name = undef, $parent = undef ) {
    return $dir if $self->infoExists ($dir);
    $name //= $dir;
    $self->add     ( $dir, -text => $name );
    $self->setmode ( $dir, 'close' ) if $self->has_subdir ($dir);
    return $dir;
}

sub set_dir ( $self, $value ) {
    my $full = $self->fullpath ($value);
    Carp::croak ("cannot open Tk86 directory: $value") unless -d $full;
    $self->{_directory} = $full;
    $self->delete ('all');
    $self->{_tree_mode} = {};
    $self->add_to_tree ( $full, $full );
    $self->OpenCmd     ($full);
    return $full;
}

sub directory ( $self, $value = undef ) {
    return $self->set_dir ($value) if defined($value);
    return $self->{_directory};
}

sub OpenCmd ( $self, $dir ) {
    for my $name ( $self->dirnames ($dir) ) {
        my $subdir = File::Spec->catfile ( $dir, $name );
        next unless -d $subdir;
        $self->add_to_tree ( $subdir, $self->_display_name ( $subdir, $name ) );
    }
    $self->SUPER::OpenCmd ($dir);
    return;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        if ( $args[0] =~ /\A-(?:directory|showhidden|dircmd|image|sort|showsymlinks)\z/ ) {
            return [
                $args[0], $args[0], ucfirst( substr( $args[0], 1 ) ),
                undef,    $self->cget ( $args[0] )
            ];
        }
        return $self->SUPER::configure ( $args[0] );
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args            = @args;
    my $symlink_changed = exists $args{-showsymlinks}
        && ( $args{-showsymlinks} ? 1 : 0 ) != ( $self->{_showsymlinks} ? 1 : 0 );
    $self->directory ( delete $args{-directory} ) if exists $args{-directory};
    $self->{_showhidden}      = delete $args{-showhidden} if exists $args{-showhidden};
    $self->{_dircmd_callback} = delete $args{-dircmd}     if exists $args{-dircmd};
    $self->sortmode ( delete $args{-sort} )              if exists $args{-sort};
    $self->{_showsymlinks} = delete $args{-showsymlinks} if exists $args{-showsymlinks};
    delete $args{-image};
    $self->set_dir ( $self->{_directory} )
        if $symlink_changed && defined( $self->{_directory} );
    $self->SUPER::configure (%args) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_directory}       if $option eq '-directory';
    return $self->{_showhidden}      if $option eq '-showhidden';
    return $self->{_dircmd_callback} if $option eq '-dircmd';
    return $self->{_directory}       if $option eq '-image';
    return $self->{_sort}            if $option eq '-sort';
    return $self->{_showsymlinks}    if $option eq '-showsymlinks';
    return $self->SUPER::cget ($option);
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -dircmd -directory -showhidden -image -sort -showsymlinks ) );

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
                return $row;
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
