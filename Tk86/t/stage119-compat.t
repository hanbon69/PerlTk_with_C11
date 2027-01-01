use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Mwm ();
use Tk86::Tk  ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new ( -title => 'Tk86 stage119' );
my $top   = $mw->Toplevel ( -title => 'Mwm toplevel' );
my $top2  = $mw->Toplevel ( -title => 'Mwm toplevel 2' );
my $frame = $mw->Frame;
$mw->update;

for my $method (qw(mwm mwmDecorations mwmIsmwmrunning mwmProtocol mwmTransientfor)) {
    ok ( $mw->can ($method),    "MainWindow exposes $method" );
    ok ( $top->can ($method),   "Toplevel exposes $method" );
    ok ( $frame->can ($method), "Frame exposes $method" );
}

# 1. Decorations defaults, queries, list/scalar context, and toplevel guard.
{
    my @default = $top->mwmDecorations;
    is_deeply (
        \@default,
        [ '-border 1', '-resizeh 1', '-title 1', '-menu 1', '-minimize 1', '-maximize 1', ],
        'default decorations list'
    );
    my $scalar_default = $top->mwmDecorations;
    is ( ref($scalar_default),         'ARRAY', 'decorations scalar context returns arrayref' );
    is ( scalar( @{$scalar_default} ), 6,       'decorations scalar arrayref has six rows' );

    is ( $top->mwmDecorations ('-border'),   '1', 'decorations query border' );
    is ( $top->mwmDecorations ('-resizeh'),  '1', 'decorations query resizeh' );
    is ( $top->mwmDecorations ('-title'),    '1', 'decorations query title' );
    is ( $top->mwmDecorations ('-menu'),     '1', 'decorations query menu' );
    is ( $top->mwmDecorations ('-minimize'), '1', 'decorations query minimize' );
    is ( $top->mwmDecorations ('-maximize'), '1', 'decorations query maximize' );
    is ( $top->mwmDecorations ('-b'),        '1', 'decorations accepts prefix option' );
    is_deeply (
        [ $top->mwm ('decorations') ],
        [ $top->mwmDecorations ],
        'mwm dispatcher decorations'
    );

    ok ( !$top->property ( 'exists', '_MOTIF_WM_HINTS' ),
        'decoration query leaves property unset' );

    my $frame_ok = eval { $frame->mwmDecorations; 1 };
    ok   ( !$frame_ok, 'decorations rejects non-toplevel widget' );
    like ( $@, qr/\.frame is not a toplevel window\./, 'decorations non-toplevel error' );
    my $frame_mwm_ok = eval { $frame->mwm ('decorations'); 1 };
    ok   ( !$frame_mwm_ok, 'mwm rejects non-toplevel widget' );
    like ( $@, qr/\.frame is not a toplevel window\./, 'mwm non-toplevel error' );

    my $bad_decor = eval { $top->mwmDecorations ('-bogus'); 1 };
    ok   ( !$bad_decor, 'decorations rejects unknown option' );
    like ( $@, qr/unknown decoration "-bogus"/, 'decorations unknown option error' );

    my $odd_decor = eval { $top->mwmDecorations ( '-border', 1, '-title' ); 1 };
    ok   ( !$odd_decor, 'decorations rejects missing option value' );
    like ( $@, qr/value missing for option "-title"/, 'decorations missing value error' );

    my $bad_bool = eval { $top->mwmDecorations ( '-border', 'bogus' ); 1 };
    ok   ( !$bad_bool, 'decorations rejects invalid boolean' );
    like ( $@, qr/expected boolean value but got "bogus"/, 'decorations boolean error' );
}

# 2. Decoration mutation, property persistence, -all handling, and stored fields.
{
    my $ret = $top->mwmDecorations ( '-border' => 0, '-title' => 0 );
    is ( $ret,                              undef, 'decorations setter returns undef' );
    is ( $top->mwmDecorations ('-border'),  '0',   'border decoration disabled' );
    is ( $top->mwmDecorations ('-title'),   '0',   'title decoration disabled' );
    is ( $top->mwmDecorations ('-resizeh'), '1',   'other decorations remain enabled' );

    my @hints = $top->property ( 'get', '_MOTIF_WM_HINTS' );
    is ( $hints[0],     '_MOTIF_WM_HINTS', 'decoration property type' );
    is ( 0 + $hints[1], 2,                 'decoration property flags' );
    is ( 0 + $hints[3], 116,               'decoration property bitmask' );
    is ( 0 + $hints[2], 0,                 'decoration property default functions' );
    is ( 0 + $hints[4], 0,                 'decoration property default input mode' );

    $top->property       ( 'set', '_MOTIF_WM_HINTS', '_MOTIF_WM_HINTS', 32, [ 2, 3, 116, 1 ] );
    $top->mwmDecorations ( '-resizeh' => 'no', '-menu' => 'off' );
    @hints = $top->property ( 'get', '_MOTIF_WM_HINTS' );
    is ( 0 + $hints[1], 2,       'decoration setter keeps flags' );
    is ( 0 + $hints[2], 3,       'decoration setter preserves functions' );
    is ( 0 + $hints[3], 32 + 64, 'decoration setter updates bitmask' );
    is ( 0 + $hints[4], 1,       'decoration setter preserves input mode' );

    $top->mwmDecorations ( '-all' => 0 );
    is_deeply (
        [ $top->mwmDecorations ],
        [ '-border 0', '-resizeh 0', '-title 0', '-menu 0', '-minimize 0', '-maximize 0' ],
        'decorations -all false clears every bit'
    );
    $top->mwmDecorations ( '-all' => 'yes' );
    is_deeply (
        [ $top->mwmDecorations ],
        [ '-border 1', '-resizeh 1', '-title 1', '-menu 1', '-minimize 1', '-maximize 1' ],
        'decorations -all true sets every bit'
    );
    is ( $top->mwm ( 'd', '-border' ), '1', 'mwm subcommand prefix dispatches decorations' );
    $top->property ( 'delete', '_MOTIF_WM_HINTS' );
}

# 3. ismwmrunning checks root _MOTIF_WM_INFO property.
{
    is ( $top->mwmIsmwmrunning,      '0', 'mwm not running without info property' );
    is ( $top->mwm ('ismwmrunning'), '0', 'mwm dispatcher ismwmrunning' );
    is ( $top->mwm ('i'),            '0', 'mwm ismwmrunning prefix' );
    is ( Tk86::Tk->mwmIsmwmrunning,  '0', 'Tk utility ismwmrunning uses main window' );

    $mw->propertyRoot ( 'set', '_MOTIF_WM_INFO', '_MOTIF_WM_INFO', 32, [ 1, 12345 ] );
    is ( $top->mwmIsmwmrunning, '1', 'info property with window reports running' );
    $mw->propertyRoot ( 'set', '_MOTIF_WM_INFO', 'CARDINAL', 32, [ 1, 12345 ] );
    is ( $top->mwmIsmwmrunning, '0', 'info property with wrong type reports stopped' );
    $mw->propertyRoot ( 'delete', '_MOTIF_WM_INFO' );
    is ( $top->mwmIsmwmrunning, '0', 'info property deletion restores stopped' );
}

# 4. Protocol registration, activation, deletion, properties, and isolation.
{
    is_deeply ( [ $top->mwmProtocol ], [], 'protocol list starts empty' );
    my $empty_scalar = $top->mwmProtocol;
    is ( $empty_scalar, undef, 'protocol scalar empty query returns undef' );

    is        ( $top->mwmProtocol ( 'add', 'P1', 'msg1' ), undef, 'protocol add returns undef' );
    is_deeply ( [ $top->mwmProtocol ], ['P1'], 'protocol add appears in query' );
    is_deeply ( [ $top->mwm ('p') ],   ['P1'], 'protocol dispatcher query' );

    my @messages = $top->property ( 'get', '_MOTIF_WM_MESSAGES' );
    is        ( $messages[0], 'ATOM', 'protocol messages property type' );
    is_deeply ( [ @messages[ 1 .. $#messages ] ], ['P1'], 'protocol messages active atom list' );

    my $menu = $top->property ( 'get', '_MOTIF_WM_MENU' );
    is   ( $top->property ( 'exists', '_MOTIF_WM_MENU' ), 8, 'protocol menu property format' );
    like ( $menu, qr/\Amsg1 f\.send_msg \d+\n\0?\z/, 'protocol menu property entry' );

    $top->mwmProtocol ( 'add', 'P1', 'msg2' );
    is_deeply ( [ $top->mwmProtocol ], ['P1'], 're-adding protocol does not duplicate' );
    $menu = $top->property ( 'get', '_MOTIF_WM_MENU' );
    like ( $menu, qr/\Amsg2 f\.send_msg \d+\n\0?\z/, 're-adding protocol updates menu text' );

    $top->mwmProtocol ( 'add', 'P2', 'second' );
    is_deeply ( [ $top->mwmProtocol ], [ 'P1', 'P2' ], 'second protocol appended' );
    $top->mwmProtocol ( 'deactivate', 'P1' );
    @messages = $top->property ( 'get', '_MOTIF_WM_MESSAGES' );
    is_deeply ( [ @messages[ 1 .. $#messages ] ],
        ['P2'], 'deactivated protocol omitted from active list' );
    $top->mwmProtocol ( 'activate', 'P1' );
    @messages = $top->property ( 'get', '_MOTIF_WM_MESSAGES' );
    is_deeply (
        [ @messages[ 1 .. $#messages ] ],
        [ 'P1', 'P2' ],
        'reactivated protocol restored to active list'
    );

    is ( $top2->mwmProtocol ( 'add', 'OTHER', 'other msg' ),
        undef, 'protocol added on other toplevel' );
    is_deeply ( [ $top2->mwmProtocol ], ['OTHER'],      'protocol state isolated per toplevel' );
    is_deeply ( [ $top->mwmProtocol ],  [ 'P1', 'P2' ], 'first toplevel protocol state unchanged' );

    $top->mwmProtocol ( 'delete', 'P2' );
    is_deeply ( [ $top->mwmProtocol ], ['P1'], 'protocol delete removes entry' );
    $top->mwmProtocol ( 'delete', 'P1' );
    is_deeply ( [ $top->mwmProtocol ], [], 'protocol delete removes last entry' );
    $top->mwmProtocol ( 'delete', 'P1' );
    is_deeply ( [ $top->mwmProtocol ], [], 'deleting missing protocol is harmless' );
    $top->mwmProtocol ( 'activate',   'MISSING' );
    $top->mwmProtocol ( 'deactivate', 'MISSING' );
    is_deeply ( [ $top->mwmProtocol ], [], 'activating missing protocol is harmless' );

    my $bad_option = eval { $top->mwmProtocol ( 'bogus', 'P1' ); 1 };
    ok ( !$bad_option, 'protocol rejects unknown option' );
    like (
        $@,
        qr/unknown option "bogus" should be add, activate, deactivate or delete/,
        'protocol unknown option error'
    );

    my $bad_add = eval { $top->mwmProtocol ( 'add', 'P3' ); 1 };
    ok   ( !$bad_add, 'protocol rejects incomplete add' );
    like ( $@, qr/unknown option "add"/, 'protocol incomplete add error' );

    $top2->mwmProtocol ( 'delete', 'OTHER' );
    $top2->property    ( 'delete', '_MOTIF_WM_MESSAGES' );
    $top2->property    ( 'delete', '_MOTIF_WM_MENU' );
    $top->property     ( 'delete', '_MOTIF_WM_MESSAGES' );
    $top->property     ( 'delete', '_MOTIF_WM_MENU' );
}

# 5. transientfor sets WM_TRANSIENT_FOR property and validates arguments.
{
    is ( $top->mwmTransientfor,       undef, 'transientfor getter returns undef' );
    is ( $top->mwmTransientfor ($mw), undef, 'transientfor setter returns undef' );
    my @transient = $top->property ( 'get', 'WM_TRANSIENT_FOR' );
    is ( $transient[0], 'WINDOW', 'transientfor property type' );
    my $mw_id = hex( $mw->winfo ('id') );
    is ( 0 + $transient[1], $mw_id, 'transientfor property holds master window id' );

    is ( $top->mwm ( 't', $top2 ), undef, 'mwm dispatcher transientfor' );
    @transient = $top->property ( 'get', 'WM_TRANSIENT_FOR' );
    my $top2_id = hex( $top2->winfo ('id') );
    is ( 0 + $transient[1], $top2_id, 'transientfor updates master window id' );

    my $bad_master = eval { $top->mwmTransientfor ('nosuchwidget'); 1 };
    ok   ( !$bad_master, 'transientfor rejects unknown widget path' );
    like ( $@, qr/bad window path name "nosuchwidget"/, 'transientfor unknown widget error' );

    my $too_many = eval { $top->mwmTransientfor ( $mw, $top2 ); 1 };
    ok ( !$too_many, 'transientfor rejects extra arguments' );

    my $frame_transient = eval { $frame->mwmTransientfor ($mw); 1 };
    ok ( !$frame_transient, 'transientfor rejects non-toplevel widget' );
    $top->property ( 'delete', 'WM_TRANSIENT_FOR' );
}

# 6. Dispatcher errors and Tk utility delegation.
{
    my $bad_mwm = eval { $top->mwm ('bogus'); 1 };
    ok   ( !$bad_mwm, 'mwm rejects unknown subcommand' );
    like ( $@, qr/unknown or ambiguous option "bogus"/, 'mwm unknown subcommand error' );

    my @utl_decor = Tk86::Tk->mwmDecorations ($top);
    is ( scalar(@utl_decor), 6, 'Tk utility mwmDecorations accepts widget' );
    is (
        Tk86::Tk->mwmDecorations ( $top, '-b' ),
        '1',
        'Tk utility mwmDecorations passes query option'
    );
    Tk86::Tk->mwmDecorations ( $top, '-border' => 0 );
    is ( $top->mwmDecorations ('-border'), '0', 'Tk utility mwmDecorations sets option' );
    Tk86::Tk->mwmDecorations ( $top, '-border' => 1 );
    is_deeply ( [ $top->mwm ('p') ], [ $top->mwmProtocol ], 'mwm raw dispatcher protocol query' );
}

$frame->destroy;
$top->destroy;
$top2->destroy;
$mw->destroy;
done_testing ();
