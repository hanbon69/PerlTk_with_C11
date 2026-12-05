package Tk::Tk86::DirTreeDialog;
use v5.44;
use Carp ();
use Cwd  qw(getcwd);
use parent 'Tk::Tk86::Toplevel';
use Tk::Tk86          ();
use Tk::Tk86::Frame   ();
use Tk::Tk86::Button  ();
use Tk::Tk86::DirTree ();

sub new ( $class, $parent, %args ) {
    my $initial   = delete $args{-initialdir} // getcwd ();
    my $title     = delete $args{-title}      // 'Choose directory:';
    my $mustexist = delete $args{-mustexist}  // 0;
    my $self      = $class->SUPER::new ( $parent, -title => $title, %args );
    $self->{curr_dir}   = $initial;
    $self->{ok}         = 0;
    $self->{_done}      = 0;
    $self->{_mustexist} = $mustexist;

    my $buttons = Tk::Tk86::Frame->new ($self);
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $tree = Tk::Tk86::DirTree->new ( $self, -directory => $initial );
    $tree->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $select_dir = sub {
        my ($name) = $tree->info ('selection');
        $self->{curr_dir} = $name if defined($name) && length($name);
        return;
    };
    $tree->bind ( '<<TreeSelect>>',    $select_dir );
    $tree->bind ( '<ButtonRelease-1>', $select_dir );
    $self->{_tree} = $tree;

    my $ok = Tk::Tk86::Button->new (
        $buttons,
        -text    => 'OK',
        -command => sub { $self->{ok} = 1; $self->{_done} = 1 },
    );
    $ok->pack ( -side => 'right', -padx => 4, -pady => 4 );
    my $cancel = Tk::Tk86::Button->new (
        $buttons,
        -text    => 'Cancel',
        -command => sub { $self->{ok} = -1; $self->{_done} = 1 },
    );
    $cancel->pack   ( -side => 'right', -padx => 4, -pady => 4 );
    $self->protocol ( 'WM_DELETE_WINDOW', sub { $self->{ok} = -1; $self->{_done} = 1 } );
    $self->bind     ( '<Return>', sub { $self->{ok} = 1;  $self->{_done} = 1 } );
    $self->bind     ( '<Escape>', sub { $self->{ok} = -1; $self->{_done} = 1 } );
    $self->withdraw;
    return $self;
}

sub Show ($self) {
    $self->{ok}    = 0;
    $self->{_done} = 0;
    $self->deiconify;
    $self->safeGrab;
    $self->lift;
    my $flags = Tk::Tk86::ALL_EVENTS;
    while ( !$self->{_done} && !$self->{ok} && $self->Exists ) {
        Tk::Tk86::doOneEvent ($flags);
    }
    $self->safeGrabRelease;
    $self->withdraw if $self->Exists;
    return undef    if $self->{ok} <= 0;
    return undef
        if $self->{_mustexist} && !( defined( $self->{curr_dir} ) && -d $self->{curr_dir} );
    return $self->{curr_dir};
}

sub tree ($self) { return $self->{_tree} }

sub directory ( $self, $value = undef ) {
    if ( defined($value) ) {
        $self->{curr_dir} = $value;
        $self->{_tree}->directory ($value);
    }
    return $self->{curr_dir};
}

1;
