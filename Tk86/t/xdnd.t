use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub pump_until ($condition) {
    for ( 1 .. 200 ) {
        return 1 if $condition-> ();
        Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
        select undef, undef, undef, 0.005;
    }
    return 0;
}

my $mw = Tk86::MainWindow->new;
$mw->geometry ('+120+120');
$mw->update;
my $target = $mw->Frame ( -width => 120, -height => 80 );
$target->pack;
$mw->update;

my $got_text;
my $got_calls = 0;
Tk86::xdnd_register (
    $target->PathName,
    sub {
        $got_calls++;
        $got_text = $_[0];
        return;
    }
);
$target->SelectionOwn    ('XdndSelection');
$target->SelectionHandle ( 'XdndSelection', 'UTF8_STRING', sub { return 'drop payload' } );

Tk86::xdnd_send_test ( $target->PathName, 'XdndEnter',    $target->PathName, 0, 0, 0 );
Tk86::xdnd_send_test ( $target->PathName, 'XdndPosition', $target->PathName, 0, 0, 0 );
Tk86::xdnd_send_test ( $target->PathName, 'XdndDrop',     $target->PathName, 0, 0, 0 );
ok                   ( pump_until ( sub { defined $got_text } ), 'drop callback runs' );
is                   ( $got_text,  'drop payload', 'XDND target receives UTF8 selection text' );
is                   ( $got_calls, 1,              'drop callback runs once' );

$got_text = undef;
Tk86::xdnd_send_test ( $target->PathName, 'XdndEnter',    $target->PathName, 0, 0, 0 );
Tk86::xdnd_send_test ( $target->PathName, 'XdndPosition', $target->PathName, 0, 0, 0 );
Tk86::xdnd_send_test ( $target->PathName, 'XdndDrop',     $target->PathName, 0, 0, 0 );
ok                   ( pump_until ( sub { defined $got_text } ), 'second drop callback runs' );
is                   ( $got_text,  'drop payload', 'second drop receives the selection text' );
is                   ( $got_calls, 2,              'second drop callback runs once' );

Tk86::xdnd_unregister ( $target->PathName );
Tk86::xdnd_send_test  ( $target->PathName, 'XdndEnter',    $target->PathName, 0, 0, 0 );
Tk86::xdnd_send_test  ( $target->PathName, 'XdndPosition', $target->PathName, 0, 0, 0 );
Tk86::xdnd_send_test  ( $target->PathName, 'XdndDrop',     $target->PathName, 0, 0, 0 );
Tk86::doOneEvent      ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT ) for 1 .. 20;
is                    ( $got_calls, 2, 'unregistered target ignores further drops' );

my $bad = eval { Tk86::xdnd_register ( $target->PathName, 'not-a-coderef' ); 1 };
ok   ( !$bad, 'xdnd_register rejects a non-code callback' );
like ( $@, qr/code reference/, 'invalid callback reports an error' );

$target->SelectionClear ('XdndSelection');
my $empty = $mw->Frame ( -width => 80, -height => 40 );
$empty->pack;
$mw->update;
my $empty_calls = 0;
my $empty_text  = 'unchanged';
Tk86::xdnd_register (
    $empty->PathName,
    sub {
        $empty_calls++;
        $empty_text = $_[0];
        return;
    }
);
Tk86::xdnd_send_test ( $empty->PathName, 'XdndEnter',    $empty->PathName, 0, 0, 0 );
Tk86::xdnd_send_test ( $empty->PathName, 'XdndPosition', $empty->PathName, 0, 0, 0 );
Tk86::xdnd_send_test ( $empty->PathName, 'XdndDrop',     $empty->PathName, 0, 0, 0 );
ok ( pump_until ( sub { $empty_calls > 0 } ), 'failed conversion still calls back' );
ok ( !defined($empty_text),                   'failed conversion reports undef text' );
Tk86::xdnd_unregister ( $empty->PathName );

my $grid = $mw->TixGrid ( -width => 300, -height => 200 );
$grid->set ( 0, 0, -text => 'cell' );
$grid->pack;
$mw->update;
my ( $drop_text, $drop_x, $drop_y, $grid_calls );
$grid->configure (
    -xdndcommand => sub {
        my ( $widget, $text, $x, $y ) = @_;
        $grid_calls++;
        $drop_text = $text;
        $drop_x    = $x;
        $drop_y    = $y;
        return;
    }
);
is ( ref( $grid->cget ('-xdndcommand') ), 'CODE', 'TixGrid exposes -xdndcommand' );
my $grid_canvas = $grid->Subwidget ('canvas');
$grid_canvas->SelectionOwn    ('XdndSelection');
$grid_canvas->SelectionHandle ( 'XdndSelection', 'UTF8_STRING', sub { return 'grid payload' } );
my $grid_x = $grid_canvas->rootx + 10;
my $grid_y = $grid_canvas->rooty + 10;
Tk86::xdnd_send_test ( $grid_canvas->PathName, 'XdndEnter',
    $grid_canvas->PathName, 0, $grid_x, $grid_y );
Tk86::xdnd_send_test ( $grid_canvas->PathName, 'XdndPosition',
    $grid_canvas->PathName, 0, $grid_x, $grid_y );
Tk86::xdnd_send_test ( $grid_canvas->PathName, 'XdndDrop',
    $grid_canvas->PathName, 0, $grid_x, $grid_y );
ok ( pump_until ( sub { defined $drop_text } ), 'TixGrid receives an XDND drop' );
is ( $drop_text, 'grid payload', 'TixGrid XDND text is delivered' );
ok ( defined($drop_x) && defined($drop_y), 'TixGrid XDND drop reports cell coordinates' );
is ( $grid_calls, 1, 'TixGrid XDND callback runs once' );

$grid->configure ( -xdndcommand => undef );
Tk86::xdnd_send_test ( $grid_canvas->PathName, 'XdndEnter',
    $grid_canvas->PathName, 0, $grid_x, $grid_y );
Tk86::xdnd_send_test ( $grid_canvas->PathName, 'XdndPosition',
    $grid_canvas->PathName, 0, $grid_x, $grid_y );
Tk86::xdnd_send_test ( $grid_canvas->PathName, 'XdndDrop',
    $grid_canvas->PathName, 0, $grid_x, $grid_y );
Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT ) for 1 .. 20;
is               ( $grid_calls, 1, 'clearing -xdndcommand unregisters the TixGrid canvas' );

my $drag_tl = $mw->Toplevel;
$drag_tl->overrideredirect (1);
$drag_tl->geometry         ('200x80+200+200');
my $source = $drag_tl->Frame ( -width => 90, -height => 40 );
$source->pack ( -side => 'left' );
my $sink = $drag_tl->Frame ( -width => 90, -height => 40 );
$sink->pack ( -side => 'left' );
$drag_tl->update;
my $outgoing;
Tk86::xdnd_register ( $sink->PathName, sub { $outgoing = $_[0] } );
my $sink_x = $sink->rootx + 10;
my $sink_y = $sink->rooty + 10;
ok (
    $source->XDNDBegin ( 'outgoing text', $sink_x, $sink_y ),
    'XDND source finds a target under the pointer'
);
ok ( $source->XDNDActive,                      'XDND source is active' );
ok ( $source->XDNDMotion ( $sink_x, $sink_y ), 'XDND source sends motion' );
ok ( $source->XDNDDrop,                        'XDND source sends drop' );
ok ( pump_until ( sub { defined $outgoing } ), 'XDND target receives source drop' );
is ( $outgoing, 'outgoing text', 'XDND source text is delivered' );
ok ( pump_until ( sub { !$source->XDNDActive } ), 'XDND source receives finished' );
ok ( !$source->XDNDActive,                        'XDND source is inactive after finished' );

my $no_target = $source->XDNDBegin ( 'orphan', 0, 0 );
ok ( !$no_target,          'XDND source reports no target at the origin' );
ok ( !$source->XDNDActive, 'XDND source stays inactive without a target' );
$source->XDNDCancel;

my $export_tl = $mw->Toplevel;
$export_tl->overrideredirect (1);
$export_tl->geometry         ('160x80+220+220');
my $export_grid = $export_tl->TixGrid ( -width => 120, -height => 60 );
$export_grid->pack;
$export_grid->set ( 0, 0, -text => 'export payload' );
$export_tl->update;
my $sink_tl = $mw->Toplevel;
$sink_tl->overrideredirect (1);
$sink_tl->geometry         ('120x60+420+220');
my $export_sink = $sink_tl->Frame ( -width => 100, -height => 50 );
$export_sink->pack;
$sink_tl->update;
my $exported;
Tk86::xdnd_register ( $export_sink->PathName, sub { $exported = $_[0] } );
$export_grid->configure ( -xdndexport => 1 );
is ( $export_grid->cget ('-xdndexport'), 1, 'TixGrid exposes -xdndexport' );
$export_grid->_button_press ( 10, 10, 0 );
my $export_canvas = $export_grid->{_grid_canvas};
my $export_x      = $export_sink->rootx + 10 - $export_canvas->rootx;
my $export_y      = $export_sink->rooty + 10 - $export_canvas->rooty;
$export_grid->_drag_motion ( $export_x, $export_y );
ok ( $export_grid->{_xdnd_active}, 'TixGrid starts an XDND export drag' );
$export_grid->_drag_release ( $export_x, $export_y );
ok ( pump_until ( sub { defined $exported } ), 'XDND sink receives TixGrid export' );
is ( $exported, 'export payload', 'TixGrid export text is delivered' );

$mw->destroy;
done_testing ();
