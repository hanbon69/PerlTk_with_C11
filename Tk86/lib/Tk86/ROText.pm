package Tk86::ROText;
use v5.44;
use utf8;
use parent 'Tk86::Text';
use Scalar::Util qw(blessed);
use Tk86         ();

my @READ_ONLY_EVENTS = qw(
    <BackSpace> <Delete> <Control-h> <Control-d> <Control-k> <Control-o>
    <Control-t> <Control-v> <Control-x> <Shift-Insert>
    <ButtonPress-2> <ButtonRelease-2>
);

sub ClassInit ( $class, $mw ) {
    return $class unless defined($mw);
    Tk86::Text::_bind_text_class_actions ( $class, $mw, 1 );
    my $val  = $class->bindRdOnly ($mw);
    my $next = 'tk::TextSetCursor %W [tk::TextScrollPages %W 1]; break';
    my $prev = 'tk::TextSetCursor %W [tk::TextScrollPages %W -1]; break';
    $mw->bindClass ( $class, '<Next>',      $next );
    $mw->bindClass ( $class, '<Prior>',     $prev );
    $mw->bindClass ( $class, '<space>',     $next );
    $mw->bindClass ( $class, '<BackSpace>', $prev );
    $mw->bindClass ( $class, '<<Cut>>',     'break' );
    $mw->bindClass ( $class, '<<Paste>>',   'break' );
    $mw->bindClass ( $class, '<<Clear>>',   'break' );
    $mw->bindClass ( $class, '<<Copy>>',    'tk_textCopy %W; break' );
    return $val;
}

sub _option_meta ($self) {
    my $meta = $self->SUPER::_option_meta;
    return {
        %{$meta},
        '-background' => [ undef, undef, undef ],
        '-foreground' => [ undef, undef, undef ],
    };
}

sub new ( $class, $parent, %args ) {
    my %normalized = $class->_normalize_text_args (%args);
    my $self       = $class->_create ( $parent, 'text', 'rotext', %normalized );
    $class->ClassInit ( $self->MainWindow );
    $self->bind       ( $_, 'break' ) for @READ_ONLY_EVENTS;
    return $self;
}

sub configure ( $self, @args ) {
    if ( @args > 1 && @args % 2 == 0 ) {
        $self->SUPER::configure (@args);
        return wantarray ? () : [];
    }
    return $self->SUPER::configure (@args);
}

sub cget ( $self, $option ) {
    my $value = eval { $self->SUPER::cget ($option) };
    return $value unless $@;
    return undef if $@ =~ /unknown option/i;
    die $@;
}

sub clipEvents ($self) {
    return qw(Copy);
}

sub menu ( $self, @args ) {
    return $self->SUPER::menu (@args) if @args;
    my $needs_prune = !$self->{_menu_object};
    my $menu        = $self->SUPER::menu;
    if ( $needs_prune && $menu ) {
        my $search_index = eval { $menu->index ('Search') };
        if ( defined($search_index) && $search_index =~ /^\d+\z/ ) {
            my $search = eval { $menu->entrycget ( $search_index, '-menu' ) };
            $search = $self->MainWindow->_find_widget ($search)
                if defined($search) && !blessed ($search);
            if ( blessed ($search) && eval { $search->isa ('Tk86::Menu') } ) {
                my $last = eval { $search->index ('end') };
                if ( defined($last) && $last =~ /^\d+\z/ ) {
                    for ( my $index = $last ; $index >= 0 ; $index-- ) {
                        my $label = eval { $search->entrycget ( $index, '-label' ) };
                        $search->delete ($index)
                            if defined($label) && $label eq 'Replace';
                    }
                }
            }
        }
    }
    return $menu;
}

1;
