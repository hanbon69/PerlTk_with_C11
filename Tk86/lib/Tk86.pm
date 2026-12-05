package Tk86;
use v5.44;
use Exporter ();
use Tk::Tk86 ();

our $VERSION   = $Tk::Tk86::VERSION;
our @ISA       = ('Tk::Tk86');
our @EXPORT    = ( 'Ev', @Tk::Tk86::EXPORT );
our @EXPORT_OK = @Tk::Tk86::EXPORT_OK;

sub Ev {
    require Tk::Tk86::Ev;
    return Tk::Tk86::Ev->new (@_);
}

sub import {
    my $class   = shift;
    my $callpkg = caller;
    require Exporter::Heavy;
    if (@_) {
        my @what = grep { $_ ne 'Ev' } @_;
        Exporter::Heavy::heavy_export ( 'Tk::Tk86', $callpkg, @what ) if @what;
    }
    else {
        Exporter::Heavy::heavy_export ( 'Tk::Tk86', $callpkg );
    }
    no strict 'refs';
    *{"${callpkg}::Ev"} = \&Ev;
    return;
}

BEGIN {
    unshift @INC, sub {
        my ( undef, $filename ) = @_;
        return unless defined($filename) && $filename =~ m{\ATk86/(.+)\.pm\z};
        my $rest   = $1;
        my $target = "Tk/Tk86/$rest.pm";
        for my $dir (@INC) {
            next if ref($dir);
            my $path = "$dir/$target";
            next unless -f $path;
            my $ok = eval { require $target; 1 };
            die $@ unless $ok;
            my $target_package = 'Tk::Tk86::' . join( '::', split m{/}, $rest );
            my $alias_package  = 'Tk86::' . join( '::', split m{/}, $rest );
            my $stub           = "package $alias_package;\nour \@ISA = ('$target_package');\n1;\n";
            open( my $handle, '<', \$stub ) or return;
            return $handle;
        }
        return;
    };
}

require Tk86::MainWindow;

1;
