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
    my $initial = delete $args{-initialdir} // getcwd ();
    my $title   = delete $args{-title}      // 'Choose directory:';
    my $self    = $class->SUPER::new ( $parent, -title => $title, %args );
    $self->{curr_dir} = $initial;
    $self->{ok}       = 0;
    $self->{_done}    = 0;

    my $buttons = Tk::Tk86::Frame->new ($self);
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $tree = Tk::Tk86::DirTree->new ( $self, -directory => $initial );
    $tree->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    $tree->bind (
        '<<TreeSelect>>',
        sub {
            my ($name) = $tree->info ('selection');
            $self->{curr_dir} = $name if defined($name);
        }
    );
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
    $self->withdraw;
    return $self;
}

sub Show ($self) {
    $self->{ok}    = 0;
    $self->{_done} = 0;
    $self->deiconify;
    $self->lift;
    my $flags = Tk::Tk86::ALL_EVENTS;
    while ( !$self->{_done} && !$self->{ok} && $self->Exists ) {
        Tk::Tk86::doOneEvent ($flags);
    }
    $self->withdraw if $self->Exists;
    return $self->{ok} > 0 ? $self->{curr_dir} : undef;
}

sub tree ($self) { return $self->{_tree} }

1;
