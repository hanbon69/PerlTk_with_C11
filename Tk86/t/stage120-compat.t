use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Event qw(
    $XS_VERSION DONT_WAIT WINDOW_EVENTS FILE_EVENTS
    TIMER_EVENTS IDLE_EVENTS ALL_EVENTS
);
use Tk86::InputO ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

# 1. Tk86::Event exports and constants.
{
    is ( $Tk86::Event::VERSION, '4.040',             'Event module version' );
    is ( $XS_VERSION,           '80600',             'Event XS_VERSION export' );
    is ( DONT_WAIT,             2,                   'DONT_WAIT value' );
    is ( WINDOW_EVENTS,         4,                   'WINDOW_EVENTS value' );
    is ( FILE_EVENTS,           8,                   'FILE_EVENTS value' );
    is ( TIMER_EVENTS,          16,                  'TIMER_EVENTS value' );
    is ( IDLE_EVENTS,           32,                  'IDLE_EVENTS value' );
    is ( ALL_EVENTS,            ~2,                  'ALL_EVENTS value' );
    is ( DONT_WAIT,             Tk86::DONT_WAIT,     'DONT_WAIT matches Tk86' );
    is ( WINDOW_EVENTS,         Tk86::WINDOW_EVENTS, 'WINDOW_EVENTS matches Tk86' );
    is ( FILE_EVENTS,           Tk86::FILE_EVENTS,   'FILE_EVENTS matches Tk86' );
    is ( TIMER_EVENTS,          Tk86::TIMER_EVENTS,  'TIMER_EVENTS matches Tk86' );
    is ( IDLE_EVENTS,           Tk86::IDLE_EVENTS,   'IDLE_EVENTS matches Tk86' );
    is ( ALL_EVENTS,            Tk86::ALL_EVENTS,    'ALL_EVENTS matches Tk86' );
    ok ( Tk86::Event->can ('DONT_WAIT'),     'Event exposes DONT_WAIT constant' );
    ok ( Tk86::Event::IO->can ('fileevent'), 'Event requires Event::IO' );
    ok ( Tk86::Event::IO->can ('TIEHANDLE'), 'Event::IO is loaded' );
    is ( Tk86::Event::IO::imode ('readable'), 2, 'Event::IO imode remains usable' );
    my $all_ok = eval { require Tk86::Event; 1 };
    ok ( $all_ok, 'Event module reloads cleanly' );
}

my $mw    = Tk86::MainWindow->new ( -title => 'Tk86 stage120' );
my $frame = $mw->Frame ( -width => 100, -height => 100 );

# 2. InputO construction, class, defaults, and bindtags.
{
    ok ( $mw->can ('InputO'),    'MainWindow can InputO' );
    ok ( $frame->can ('InputO'), 'Frame can InputO' );
    my $io = $frame->InputO;
    isa_ok ( $io, 'Tk86::InputO', 'InputO widget' );
    ok     ( $io->isa ('Tk86::Widget'), 'InputO inherits Widget' );
    is     ( $io->class,            'InputO',                     'InputO Tcl class' );
    is     ( $io->PathName,         $frame->PathName . '.inputo', 'InputO path name' );
    is     ( $io->cget ('-cursor'), '',                           'InputO default cursor' );
    is     ( $io->cget ('-width'),  0,                            'InputO default width' );
    is     ( $io->cget ('-height'), 0,                            'InputO default height' );
    is     ( $io->cget ('-c'),      '',                           'InputO cget prefix cursor' );
    is     ( $io->cget ('-w'),      0,                            'InputO cget prefix width' );
    is     ( $io->cget ('-h'),      0,                            'InputO cget prefix height' );

    my @rows = $io->configure;
    is ( scalar(@rows), 3, 'InputO configure exposes three options' );
    is_deeply (
        [ map { $_->[0] } @rows ],
        [ '-cursor', '-height', '-width' ],
        'InputO configure option order'
    );
    my $row = $io->configure ('-cursor');
    is ( ref($row), 'ARRAY', 'InputO cursor row scalar is arrayref' );
    is_deeply (
        $row,
        [ '-cursor', 'cursor', 'Cursor', '', undef ],
        'InputO cursor row metadata and default current'
    );
    my $width_row = $io->configure ('-width');
    is_deeply (
        $width_row,
        [ '-width', 'width', 'Width', 0, 0 ],
        'InputO width row metadata and default current'
    );
    my $all_scalar = $io->configure;
    is ( ref($all_scalar),           'ARRAY',   'InputO configure all scalar is arrayref' );
    is ( scalar( @{$all_scalar} ),   3,         'InputO configure all scalar has three rows' );
    is ( $io->configure ('-c')->[0], '-cursor', 'InputO configure prefix cursor' );

    my @tags = $io->bindtags;
    ok ( ( grep { $_ eq 'Tk86::InputO' } @tags ), 'InputO bindtags include Tk86 class' );
    ok ( ( grep { $_ eq 'InputO' } @tags ),       'InputO bindtags include Tcl class' );
    ok ( ( grep { $_ eq $io->PathName } @tags ),  'InputO bindtags include path' );
    is ( $io->bind ( '<Button-1>', sub { return } ), undef, 'InputO bind returns undef' );
    $io->destroy;
}

# 3. InputO option setters, pixel conversion, geometry, and errors.
{
    my $io = $frame->InputO (
        -width  => 20,
        -height => 10,
        -cursor => 'hand2',
    );
    is ( $io->cget ('-width'),            20,      'InputO constructor width' );
    is ( $io->cget ('-height'),           10,      'InputO constructor height' );
    is ( $io->cget ('-cursor'),           'hand2', 'InputO constructor cursor' );
    is ( $io->ReqWidth,                   20,      'InputO width geometry request' );
    is ( $io->ReqHeight,                  10,      'InputO height geometry request' );
    is ( $io->configure ('-width')->[4],  20,      'InputO width row current' );
    is ( $io->configure ('-cursor')->[4], 'hand2', 'InputO cursor row current' );

    is ( $io->configure ( '-width' => 30 ), undef, 'InputO width setter returns undef' );
    is ( $io->cget ('-width'),              30,    'InputO width updated' );
    is ( $io->ReqWidth,                     30,    'InputO width geometry request updated' );
    is ( scalar( $io->configure ( '-height' => 15 ) ),
        undef, 'InputO height setter scalar returns undef' );
    my @set_result = $io->configure ( '-height' => 18 );
    is ( scalar(@set_result),   0,  'InputO height setter list is empty' );
    is ( $io->cget ('-height'), 18, 'InputO height updated' );

    my $pixels = $frame->pixels ('2m');
    $io->configure ( '-width' => '2m' );
    is ( $io->cget ('-width'), int($pixels), 'InputO width pixel conversion' );
    $io->configure ( '-cursor' => 'watch' );
    is ( $io->cget ('-cursor'), 'watch', 'InputO cursor updated' );
    $io->configure ( '-cursor' => '' );
    is ( $io->cget ('-cursor'),           '',    'InputO empty cursor cget' );
    is ( $io->configure ('-cursor')->[4], undef, 'InputO empty cursor row current is undef' );

    my $bad_get = eval { $io->cget ('-background'); 1 };
    ok   ( !$bad_get, 'InputO cget rejects unsupported option' );
    like ( $@, qr/unknown option "-background"/, 'InputO cget unknown option error' );
    my $bad_row = eval { $io->configure ('-background'); 1 };
    ok   ( !$bad_row, 'InputO configure getter rejects unsupported option' );
    like ( $@, qr/unknown option "-background"/, 'InputO configure getter unknown option error' );
    my $bad_set = eval { $io->configure ( '-background' => 'red' ); 1 };
    ok   ( !$bad_set, 'InputO configure setter rejects unsupported option' );
    like ( $@, qr/Bad option `-background'/, 'InputO configure setter bad option error' );
    my $odd_set = eval { $io->configure ('-width'); 1 };
    ok ( $odd_set, 'InputO single option query is valid' );
    $odd_set = eval { $io->configure ( '-width', 30, '-height' ); 1 };
    ok   ( !$odd_set, 'InputO odd setter rejects' );
    like ( $@, qr/odd number of arguments/, 'InputO odd setter error' );

    my $bad_create = eval { $frame->InputO ( '-bogus' => 1 ); 1 };
    ok   ( !$bad_create, 'InputO rejects unknown constructor option' );
    like ( $@, qr/Bad option `-bogus'/, 'InputO unknown constructor option error' );
    my $odd_create = eval { $frame->InputO ('-width'); 1 };
    ok   ( !$odd_create, 'InputO rejects odd constructor arguments' );
    like ( $@, qr/Odd number of args/, 'InputO odd constructor error' );

    my $direct = Tk86::InputO->new ( $frame, -width => 12, -height => 6 );
    isa_ok ( $direct, 'Tk86::InputO', 'InputO direct constructor' );
    is     ( $direct->cget ('-width'),  12, 'InputO direct constructor width' );
    is     ( $direct->cget ('-height'), 6,  'InputO direct constructor height' );
    is     ( $direct->viewable,         0,  'InputO remains unviewable when unmanaged' );
    $direct->destroy;
    $io->destroy;
}

$frame->destroy;
$mw->destroy;
done_testing ();
