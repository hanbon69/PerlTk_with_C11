package Tk::Tk86::DirTree;
use v5.44;
use Carp       ();
use Cwd        qw(abs_path getcwd);
use DirHandle  ();
use File::Spec ();
use parent 'Tk::Tk86::Tree';

sub new ( $class, $parent, %args ) {
    my $directory  = delete $args{-directory}  // '.';
    my $showhidden = delete $args{-showhidden} // 0;
    my $dircmd     = delete $args{-dircmd};
    delete $args{-image};
    my $self = $class->SUPER::new ( $parent, %args );
    $self->{_directory}       = $directory;
    $self->{_showhidden}      = $showhidden;
    $self->{_dircmd_callback} = $dircmd;
    $self->set_dir ($directory);
    return $self;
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

sub dirnames ( $self, $dir ) {
    if ( ref( $self->{_dircmd_callback} ) eq 'CODE' ) {
        return $self->{_dircmd_callback}-> ( $dir, $self->{_showhidden} );
    }
    return $self->DirCmd ( $dir, $self->{_showhidden} );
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
        $self->add_to_tree ( $subdir, $name );
    }
    $self->SUPER::OpenCmd ($dir);
    return;
}

sub configure ( $self, @args ) {
    if ( @args == 1 && !ref( $args[0] ) ) {
        return [
            $args[0], $args[0], ucfirst( substr( $args[0], 1 ) ),
            undef,    $self->cget ( $args[0] )
            ]
            if $args[0] =~ /\A-(?:directory|showhidden|dircmd|image)\z/;
    }
    Carp::croak ('odd number of arguments to configure') if @args % 2;
    my %args = @args;
    $self->directory ( delete $args{-directory} ) if exists $args{-directory};
    $self->{_showhidden}      = delete $args{-showhidden} if exists $args{-showhidden};
    $self->{_dircmd_callback} = delete $args{-dircmd}     if exists $args{-dircmd};
    delete $args{-image};
    $self->SUPER::configure (%args) if %args;
    return $self;
}

sub cget ( $self, $option ) {
    return $self->{_directory}       if $option eq '-directory';
    return $self->{_showhidden}      if $option eq '-showhidden';
    return $self->{_dircmd_callback} if $option eq '-dircmd';
    return $self->{_directory}       if $option eq '-image';
    return $self->SUPER::cget ($option);
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -dircmd -directory -showhidden -image ) );

# Tk86 option exposure wrapper
{
    my $tk86_original_configure = \&configure;
    no warnings 'redefine';
    *configure = sub {
        my ( $self, @args ) = @_;
        if ( !@args ) {
            my @rows = eval { $self->$tk86_original_configure (@args) };
            @rows = Tk::Tk86::Widget::configure ($self)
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
