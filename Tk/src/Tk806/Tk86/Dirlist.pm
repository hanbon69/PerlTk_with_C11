package Tk::Tk86::Dirlist;
use v5.44;
use Carp      ();
use Cwd       qw(getcwd);
use DirHandle ();
use parent 'Tk::Tk86::HList';

sub new ( $class, $parent, %args ) {
    my $directory = delete $args{-directory} // '.';
    my $self      = $class->SUPER::new ( $parent, %args );
    $self->directory ($directory);
    return $self;
}

sub getimage ( $self, $key ) {
    return $self->{_images}{$key} //= { name => $key };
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
        $self->add ( $path, -text => $name ) unless $self->infoExists ($path);
    }
    return;
}

sub choose_image ( $self, $path ) {
    return 'folder'   if -d $path;
    return 'srcfile'  if $path =~ /\.[ch]\z/;
    return 'textfile' if -T $path;
    return 'file';
}

sub directory ( $self, $value = undef ) {
    if ( defined($value) ) {
        my $full = $self->fullpath ($value);
        Carp::croak ("cannot open Tk86 directory: $value") unless -d $full;
        my $handle = DirHandle->new ($full);
        $self->AddDir ($full);
        if ($handle) {
            for my $name ( sort $handle->read ) {
                next if $name =~ /^\.+$/;
                my $path = "$full/$name";
                $self->add ( $path, -text => $name ) unless $self->infoExists ($path);
            }
        }
        $self->{_directory} = $full;
    }
    return $self->{_directory};
}

use Tk::Tk86::WidgetOptions ();
Tk::Tk86::WidgetOptions::register ( __PACKAGE__, qw( -directory ) );

1;
