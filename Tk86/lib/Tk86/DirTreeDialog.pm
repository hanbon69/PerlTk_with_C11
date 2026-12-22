package Tk86::DirTreeDialog;
use v5.44;
use Carp ();
use Cwd  qw(getcwd);
use parent 'Tk86::Toplevel';
use Tk86          ();
use Tk86::Frame   ();
use Tk86::Button  ();
use Tk86::DirTree ();

sub _toplevel_tk84_enabled ($class) {
    return 1;
}

sub _toplevel_tk84_meta ($self) {
    my $meta = $self->_toplevel_tk84_native_meta;
    return { %{$meta}, '-title' => [ undef, undef, 'Choose directory:' ], };
}

sub new ( $class, $parent, %args ) {
    my $initial = delete $args{-initialdir} // getcwd ();
    my $title   = delete $args{-title};
    $title = 'Choose directory:' unless defined($title) && length($title);
    my $mustexist = delete $args{-mustexist} // 0;
    my %tree_options;
    for my $option (qw(-showhidden -sort -showsymlinks -dircmd)) {
        $tree_options{$option} = delete $args{$option}
            if exists $args{$option};
    }
    $args{-class} = 'DirTreeDialog' unless exists $args{-class};
    my $self = $class->SUPER::new ( $parent, -title => $title, %args );
    $self->{curr_dir}   = $initial;
    $self->{ok}         = 0;
    $self->{_done}      = 0;
    $self->{_mustexist} = $mustexist;
    if ( $parent && eval { $parent->can ('toplevel') && $parent->toplevel } ) {
        $self->transient ( $parent->toplevel->PathName );
    }

    my $buttons = Tk86::Frame->new ($self);
    $buttons->pack ( -side => 'bottom', -fill => 'x' );
    my $scrolled = $self->Scrolled (
        'DirTree',
        -scrollbars      => 'osoe',
        -width           => 35,
        -height          => 20,
        -selectmode      => 'browse',
        -exportselection => 1,
        -directory       => $initial,
        -browsecmd       => sub {
            my ( $tree, $path ) = @_;
            $self->{curr_dir} = $path if defined($path) && length($path);
            return;
        },
        -command => sub {
            $self->{ok}    = 1;
            $self->{_done} = 1;
            return;
        },
        %tree_options,
    );
    $scrolled->pack ( -side => 'top', -expand => 1, -fill => 'both' );
    my $tree = $scrolled->Subwidget ('scrolled');
    $self->{_scrolled} = $scrolled;
    $self->{_tree}     = $tree;

    my $ok = Tk86::Button->new (
        $buttons,
        -text    => 'Ok',
        -command => sub { $self->{ok} = 1; $self->{_done} = 1; return },
    );
    $ok->pack ( -side => 'left' );
    my $cancel = Tk86::Button->new (
        $buttons,
        -text    => 'Cancel',
        -command => sub { $self->{ok} = -1; $self->{_done} = 1; return },
    );
    $cancel->pack ( -side => 'left' );
    $self->{okBtn}     = $ok;
    $self->{cancelBtn} = $cancel;
    $self->protocol  ( 'WM_DELETE_WINDOW', sub { $self->{ok} = -1; $self->{_done} = 1; return } );
    $self->bind      ( '<Return>', sub { $self->{ok} = 1;  $self->{_done} = 1; return } );
    $self->bind      ( '<Escape>', sub { $self->{ok} = -1; $self->{_done} = 1; return } );
    $self->OnDestroy ( sub { $self->{ok} = -1; return } );
    $self->withdraw;
    return $self;
}

sub Show ($self) {
    $self->{ok}    = 0;
    $self->{_done} = 0;
    my $old_focus = eval { $self->focusSave } // sub { return };
    my $old_grab  = eval { $self->grabSave }  // sub { return };
    $self->deiconify if $self->Exists;
    $self->safeGrab;
    $self->lift;
    my $flags = Tk86::ALL_EVENTS;

    while ( !$self->{_done} && !$self->{ok} && $self->Exists ) {
        Tk86::doOneEvent ($flags);
    }
    my $result = $self->{ok} == 1 ? $self->{curr_dir} : undef;
    if ( defined($result) && $self->{_mustexist} && !( -d $result ) ) {
        $result = undef;
    }
    eval { $self->safeGrabRelease } if $self->Exists;
    eval { $old_focus-> () };
    eval { $old_grab-> () };
    eval { $self->destroy } if $self->Exists;
    return $result;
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
