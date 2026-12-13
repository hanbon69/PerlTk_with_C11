use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub pump {
    for ( 1 .. 80 ) {
        Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
        select undef, undef, undef, 0.005;
    }
    return;
}

my $mw = Tk86::MainWindow->new;

{
    require Tk86::After;
    my $count = 0;
    my $after = Tk86::After->new ( $mw, 10, sub { $count++ } );
    pump ();
    is ( $count, 1, 'After runs once' );
    $after->cancel;

    my $repeat = 0;
    my $object = $mw->repeat ( 10, sub { $repeat++ } );
    pump ();
    ok ( $repeat > 1, 'repeat runs more than once' );
    $object->cancel;

    my $repeat_count  = 0;
    my $repeat_object = Tk86::After->new ( $mw, 5, sub { $repeat_count++ } )->repeat;
    for ( 1 .. 100 ) {
        last if $repeat_count >= 3;
        $mw->doOneEvent (Tk86::DONT_WAIT);
        select undef, undef, undef, 0.002;
    }
    cmp_ok ( $repeat_count, '>=', 3, 'After repeat runs multiple times' );
    $repeat_object->cancel;
    my $frozen = $repeat_count;
    for ( 1 .. 20 ) {
        $mw->doOneEvent (Tk86::DONT_WAIT);
        select undef, undef, undef, 0.002;
    }
    is ( $repeat_count, $frozen, 'After cancel stops the repeat' );

    my $rescheduled_count = 0;
    my $rescheduled       = Tk86::After->new ( $mw, 60000, sub { $rescheduled_count++ } );
    is ( $rescheduled->time (5), 5, 'After time updates the interval' );
    for ( 1 .. 100 ) {
        last if $rescheduled_count >= 1;
        $mw->doOneEvent (Tk86::DONT_WAIT);
        select undef, undef, undef, 0.002;
    }
    is ( $rescheduled_count, 1, 'After resubmits at the new interval' );
    $rescheduled->cancel;

    my $once_count  = 0;
    my $once_object = Tk86::After->new ( $mw, 5, sub { $once_count++ } )->repeat->once;
    for ( 1 .. 100 ) {
        last if $once_count >= 1;
        $mw->doOneEvent (Tk86::DONT_WAIT);
        select undef, undef, undef, 0.002;
    }
    $once_object->cancel;
    is ( $once_count, 1, 'After once stops repeating after one invocation' );

    my $destroyed       = $mw->Toplevel;
    my $destroyed_count = 0;
    Tk86::After->new ( $destroyed, 5, sub { $destroyed_count++ } )->repeat;
    $destroyed->destroy;
    for ( 1 .. 20 ) {
        $mw->doOneEvent (Tk86::DONT_WAIT);
        select undef, undef, undef, 0.002;
    }
    is ( $destroyed_count, 0, 'widget destroy cancels After callbacks' );
}

{
    require Tk86::Trace;
    my $value = 0;
    my @events;
    my $write = 0;
    $mw->traceVariable (
        \$value,
        'rwu',
        sub {
            my ( $index, $new, $op ) = @_;
            push @events, $op;
            return $op eq 'w' && $write ? 5 : $new;
        }
    );
    $value = 7;
    $write = 1;
    $value = 9;
    my $copy = $value;
    is ( $value, 5, 'write trace can override value' );
    ok ( ( grep { $_ eq 'w' } @events ), 'write trace ran' );
    ok ( ( grep { $_ eq 'r' } @events ), 'read trace ran' );
    $mw->traceVdelete ( \$value );
    is ( $value, 5, 'trace delete leaves value' );
}

{
    my $value          = 1;
    my $reads          = 0;
    my $writes         = 0;
    my $read_callback  = sub { $reads++ };
    my $write_callback = sub { $writes++ };
    $mw->traceVariable ( \$value, 'r', $read_callback );
    $mw->traceVariable ( \$value, 'w', $write_callback );
    my $copy = $value;
    is ( $reads, 1, 'read trace runs' );
    $value = 2;
    is ( $writes, 1, 'write trace runs' );
    $mw->traceVdelete ( \$value, 'r', $read_callback );
    $copy = $value;
    is ( $reads, 1, 'deleted read trace no longer runs' );
    $value = 3;
    is ( $writes, 2, 'write trace remains after deleting the read trace' );
    ok ( tied($value), 'variable remains tied while a trace remains' );
    $mw->traceVdelete ( \$value, 'w', $write_callback );
    ok ( !tied($value), 'deleting the last trace releases the variable' );
}

{
    require Tk86::Region;
    my $region_frame = $mw->Frame ( -width => 40, -height => 30 )->pack;
    my $region       = Tk86::Region->new (
        $region_frame,
        -x      => 2,
        -y      => 3,
        -width  => 10,
        -height => 5,
    );
    my $rows = $region->configure;
    is ( ref($rows), 'ARRAY', 'Region configure returns option rows' );
    is ( scalar( grep { $_->[0] eq '-width' } @{$rows} ),
        1, 'Region configure lists each option once' );
    is ( $region->configure ('-width')->[4], 10, 'Region configure queries one option' );
}

{
    require Tk86::Wm;
    $mw->wmTitle ('Tk86 support');
    is ( $mw->title, 'Tk86 support', 'wmTitle delegates to wm title' );
    ok ( $mw->can ('WmDeleteWindow'),   'WmDeleteWindow is a Widget method' );
    ok ( $mw->can ('MoveResizeWindow'), 'MoveResizeWindow is a Widget method' );
    ok ( $mw->can ('Post'),             'Post is a Widget method' );
    ok ( $mw->can ('FullScreen'),       'FullScreen is a Widget method' );

    my $top = $mw->Toplevel;
    $top->overrideredirect (1);
    $top->geometry         ('200x100+60+60');
    $top->update;
    $top->MoveResizeWindow ( 20, 30, 150, 80 );
    $top->update;
    like ( $top->geometry, qr/^150x80\+20\+30\z/, 'MoveResizeWindow applies position and size' );
    $top->Post ( 40, 50 );
    $top->update;
    like ( $top->geometry, qr/\+40\+50\z/, 'Post moves the toplevel' );
    $top->FullScreen;
    $top->update;
    my $screen_width  = $mw->winfo ('screenwidth');
    my $screen_height = $mw->winfo ('screenheight');
    like ( $top->geometry, qr/\+0\+0\z/, 'FullScreen moves to the origin' );
    like (
        $top->geometry,
        qr/^\Q${screen_width}x${screen_height}\E\+0\+0\z/,
        'FullScreen uses the screen size'
    );

    my $delete_hits = 0;
    $top->protocol ( 'WM_DELETE_WINDOW', sub { $delete_hits++ } );
    $top->WmDeleteWindow;
    is ( $delete_hits, 1, 'WmDeleteWindow invokes the protocol callback' );
    my $child = $top->Frame;
    $child->WmDeleteWindow;
    is ( $delete_hits, 2, 'WmDeleteWindow delegates from a child widget' );
    $top->destroy;

    my $plain = $mw->Toplevel;
    $plain->WmDeleteWindow;
    ok ( !$plain->Exists, 'WmDeleteWindow destroys without a protocol handler' );
    my $maxsize = $mw->wmMaxsize;
    ok ( defined($maxsize) && length($maxsize), 'wmMaxsize returns size' );
}

{
    require Tk86::Region;
    my $region = Tk86::Region->new ( $mw, -x => 2, -y => 3, -width => 10, -height => 20 );
    is ( $region->x,     2,  'Region x' );
    is ( $region->width, 10, 'Region width' );
    is_deeply ( [ $region->bbox ], [ 2, 3, 12, 23 ], 'Region bbox' );
    my $query = $region->configure ('-height');
    is ( $query->[4], 20, 'Region configure query' );
}

{
    require Tk86::X11Font;
    my $font = Tk86::X11Font->new ( $mw, '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*' );
    isa_ok ( $font, 'Tk86::X11Font' );
    like   ( $font->Pattern, qr/helvetica/, 'X11Font pattern' );
    is     ( "$font", scalar $font->Name, 'X11Font string overload' );
    my @names = $font->Name;
    cmp_ok ( scalar(@names), '<=', 128, 'X11Font Name returns a bounded list in list context' );
    my @few = $font->Name (2);
    cmp_ok ( scalar(@few), '<=', 2, 'X11Font Name honors the maximum count' );
    my $clone = $font->Clone ( family => 'courier' );
    is ( $clone->family, 'courier', 'X11Font Clone overrides fields' );
    $font->elem ( 'family', 'mono' );
    is ( $font->family, 'mono', 'X11Font elem sets fields' );
}

{
    require Tk86::Xrm;
    Tk86::Xrm->add ( '*Tk86Test.background', 'red', 50 );
    is ( Tk86::Xrm->get ( 'background', 'Tk86Test', 'blue' ), 'red', 'Xrm add/get' );
    Tk86::Xrm->add ( '*Tk86Keep.foreground',  'green',  50 );
    Tk86::Xrm->add ( '*Tk86Clear.background', 'yellow', 50 );
    is ( Tk86::Xrm->get ( 'foreground', 'Tk86Keep', 'black' ),
        'green', 'Xrm keeps multiple resources' );
    Tk86::Xrm->clear ('*Tk86Clear.background');
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Clear', 'blue' ),
        'blue',
        'Xrm clear removes a matching resource'
    );
    is (
        Tk86::Xrm->get ( 'foreground', 'Tk86Keep', 'black' ),
        'green',
        'Xrm clear keeps unrelated resources'
    );
    is ( Tk86::Xrm->clear (), 'Tk86::Xrm', 'Xrm clear returns the class' );
    is (
        Tk86::Xrm->get ( 'background', 'Tk86Test', 'blue' ),
        'blue',
        'Xrm clear all removes stored resources'
    );
}

{
    my $menu = $mw->Menu;
    $menu->command ( -label => 'Clone', -command => sub { return } );
    my $clone = $menu->clone;
    is ( $clone->entrycget ( 0, '-label' ), 'Clone', 'Menu clone copies entries' );
}

{
    require Tk86::Pretty;
    is ( Tk86::Pretty::Pretty ( [ 1, 2 ] ), '[1,2]', 'Pretty formats arrays' );
    require Tk86::DummyEncode;
    my $encoding = Tk86::DummyEncode->getEncoding ('iso8859-1');
    is ( $encoding->encode ('abc'), 'abc', 'DummyEncode iso8859-1 round trip' );
    require Tk86::Clipboard;
    ok ( Tk86::Widget->can ('clipboardOperations'), 'Clipboard installs clipboardOperations' );
}

{
    require Tk86::Ev;
    my $ev = Tk86::Ev->new ('x');
    is ( "$ev", '%x', 'Ev stringifies to an event substitution' );
    require Tk86::Callback;
    my $got;
    my $callback = Tk86::Callback->new ( sub { $got = join ':', @_ }, 'prefix' );
    $callback->Call ('value');
    is ( $got, 'prefix:value', 'Callback Call prepends stored arguments' );
}

$mw->destroy;
done_testing ();
