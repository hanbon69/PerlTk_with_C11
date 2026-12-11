package Tk86::FBox;
use v5.44;
use Carp ();
use parent 'Tk86::FileSelect';

sub new ( $class, $parent, %args ) {
    my $title = delete $args{-title};
    my $self  = $class->SUPER::new ( $parent, %args );
    $self->title ($title) if defined($title);
    return $self;
}

sub getOpenFile ( $self, @args ) {
    $self->{_directory_only} = 0;
    $self->configure (@args) if @args;
    my $selected = $self->Show;
    return $selected;
}

sub getSaveFile ( $self, @args ) {
    $self->{_create}         = 1;
    $self->{_directory_only} = 0;
    return $self->getOpenFile (@args);
}

sub getExistingDirectory ( $self, @args ) {
    $self->{_directory_only} = 1;
    $self->configure (@args) if @args;
    my $selected = $self->Show;
    return $selected;
}

sub FDialog ( $class, $parent, @args ) {
    return $class->new ( $parent, @args );
}

use Tk86::WidgetOptions ();
Tk86::WidgetOptions::register ( __PACKAGE__,
    qw( -title -initialdir -initialfile -filetypes -multiple -defaultextension -confirmoverwrite -typevariable -create -filter -directory -directoryonly )
);

1;
