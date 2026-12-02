use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub pump {
    for ( 1 .. 80 ) {
        Tk::Tk86::doOneEvent ( Tk::Tk86::ALL_EVENTS | Tk::Tk86::DONT_WAIT );
        select undef, undef, undef, 0.005;
    }
    return;
}

my $mw = Tk::Tk86::MainWindow->new;

{
    require Tk::Tk86::After;
    my $count = 0;
    my $after = Tk::Tk86::After->new ( $mw, 10, sub { $count++ } );
    pump ();
    is ( $count, 1, 'After runs once' );
    $after->cancel;

    my $repeat = 0;
    my $object = $mw->repeat ( 10, sub { $repeat++ } );
    pump ();
    ok ( $repeat > 1, 'repeat runs more than once' );
    $object->cancel;
}

{
    require Tk::Tk86::Trace;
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
    require Tk::Tk86::Wm;
    $mw->wmTitle ('Tk86 support');
    is ( $mw->title, 'Tk86 support', 'wmTitle delegates to wm title' );
    my $maxsize = $mw->wmMaxsize;
    ok ( defined($maxsize) && length($maxsize), 'wmMaxsize returns size' );
}

{
    require Tk::Tk86::Region;
    my $region = Tk::Tk86::Region->new ( $mw, -x => 2, -y => 3, -width => 10, -height => 20 );
    is ( $region->x,     2,  'Region x' );
    is ( $region->width, 10, 'Region width' );
    is_deeply ( [ $region->bbox ], [ 2, 3, 12, 23 ], 'Region bbox' );
    my $query = $region->configure ('-height');
    is ( $query->[4], 20, 'Region configure query' );
}

{
    require Tk::Tk86::X11Font;
    my $font = Tk::Tk86::X11Font->new ( $mw, '-*-helvetica-medium-r-normal--*-120-*-*-*-*-*-*' );
    isa_ok ( $font, 'Tk::Tk86::X11Font' );
    like   ( $font->Pattern, qr/helvetica/, 'X11Font pattern' );
    is     ( "$font", $font->Name, 'X11Font string overload' );
}

{
    require Tk::Tk86::Xrm;
    Tk::Tk86::Xrm->add ( '*Tk86Test.background', 'red', 50 );
    is ( Tk::Tk86::Xrm->get ( 'background', 'Tk86Test', 'blue' ), 'red', 'Xrm add/get' );
}

{
    my $menu = $mw->Menu;
    $menu->command ( -label => 'Clone', -command => sub { return } );
    my $clone = $menu->clone;
    is ( $clone->entrycget ( 0, '-label' ), 'Clone', 'Menu clone copies entries' );
}

{
    require Tk::Tk86::Pretty;
    is ( Tk::Tk86::Pretty::Pretty ( [ 1, 2 ] ), '[1,2]', 'Pretty formats arrays' );
    require Tk::Tk86::DummyEncode;
    my $encoding = Tk::Tk86::DummyEncode->getEncoding ('iso8859-1');
    is ( $encoding->encode ('abc'), 'abc', 'DummyEncode iso8859-1 round trip' );
    require Tk::Tk86::Clipboard;
    ok ( Tk::Tk86::Widget->can ('clipboardOperations'), 'Clipboard installs clipboardOperations' );
}

{
    require Tk::Tk86::Ev;
    my $ev = Tk::Tk86::Ev->new ('x');
    is ( "$ev", '%x', 'Ev stringifies to an event substitution' );
    require Tk::Tk86::Callback;
    my $got;
    my $callback = Tk::Tk86::Callback->new ( sub { $got = join ':', @_ }, 'prefix' );
    $callback->Call ('value');
    is ( $got, 'prefix:value', 'Callback Call prepends stored arguments' );
}

$mw->destroy;
done_testing ();
