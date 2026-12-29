use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use Tk86::MainWindow;
use Tk86::Tk ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage100' );

# 1. Tk86 utility function return and lookup contracts.
{
    is_deeply (
        [ Tk86::SplitString ('a "b c" {d e}') ],
        [ 'a', 'b c', 'd e' ],
        'SplitString list context parses Tcl list items'
    );
    is ( Tk86::SplitString ('a "b c" {d e}'), 'd e', 'SplitString scalar returns last item' );
    is_deeply ( [ Tk86::SplitString ('') ], [], 'SplitString empty returns empty list' );

    local $ENV{HOME} = '/tmp/stage100home';
    is (
        Tk86::TranslateFileName ('~/stage100'),
        '/tmp/stage100home/stage100',
        'TranslateFileName expands leading tilde'
    );
    is (
        Tk86::TranslateFileName ('/tmp/stage100'),
        '/tmp/stage100',
        'TranslateFileName keeps absolute path'
    );
    is ( Tk86::TranslateFileName (''), '', 'TranslateFileName empty returns empty' );

    my $found = Tk86::findINC ( 'Tk86', 'Tk.pm' );
    ok ( defined($found) && $found =~ m{Tk86/Tk\.pm\z}, 'findINC locates Tk86 module path' );
    is ( Tk86::findINC ('NoSuchStage100Module'), undef, 'findINC missing module returns undef' );

    is ( Tk86::NoOp (),                     undef, 'NoOp returns undef' );
    is ( Tk86::catch ( sub { return 42 } ), 42,    'catch returns callback result' );
    is ( Tk86::catch ( sub { die "stage100 error\n" } ),
        undef, 'catch returns undef when callback dies' );

    my $die_handler_hits = 0;
    my $caught;
    {
        local $SIG{__DIE__} = sub { $die_handler_hits++ };
        $caught = Tk86::catch ( sub { die "stage100 suppressed\n" } );
    }
    is ( $caught,           undef, 'catch with die handler still returns undef' );
    is ( $die_handler_hits, 0,     'catch suppresses user SIG DIE handler' );

    my $break_ok = eval { Tk86::break (); 1 };
    ok ( !$break_ok, 'break throws' );
    is ( $@, "_TK_BREAK_\n", 'break uses Tk compatible sentinel' );

    ok ( Tk86::Exists ($mw), 'Exists function sees live MainWindow' );
    is ( Tk86::Exists (undef), 0, 'Exists function rejects undef' );
    my $exists_method = eval { Tk86->Exists ($mw) };
    is ( $exists_method, 0, 'Exists class-call form is false without arguments error' );
    my $destroyed = $mw->Toplevel;
    $destroyed->destroy;
    is ( Tk86::Exists ($destroyed), 0, 'Exists function reports destroyed widget' );

    is ( scalar $mw->backtrace ('Stage100Backtrace'),
        "Stage100Backtrace\n", 'backtrace scalar context is empty without frames' );
    my $trace = sub { return $mw->backtrace ('Stage100MethodBacktrace') }
        -> ();
    like (
        $trace,
        qr/\AStage100MethodBacktrace\n .* at .* line \d+\n\z/s,
        'backtrace method includes caller frames'
    );
    my $trace_ok = eval { $mw->die_with_trace ('Stage100Die'); 1 };
    ok   ( !$trace_ok, 'die_with_trace throws' );
    like ( $@, qr/\AStage100Die\n/s, 'die_with_trace prefixes message and frames' );

    my $receive_ok;
    {
        local $SIG{__WARN__} = sub { return };
        $receive_ok = eval { Tk86::Receive ( $mw, 'stage100' ); 1 };
    }
    ok   ( !$receive_ok, 'Receive rejects send' );
    like ( $@, qr/Tk86 rejects send\(stage100\)/, 'Receive reports rejected send payload' );

    my $own_ok = eval { Tk86::Selection ( $mw, 'own' ); 1 };
    ok   ( !$own_ok, 'Selection own throws' );
    like ( $@, qr/Use SelectionOwn\/SelectionOwner/, 'Selection own guidance' );
    my $clear_ok = eval { Tk86::Selection ( $mw, 'clear' ); 1 };
    ok   ( !$clear_ok, 'Selection clear throws' );
    like ( $@, qr/Use SelectionClear/, 'Selection clear guidance' );
}

# 2. Encoding alias table and DummyEncode fallback.
{
    is ( Tk86::getEncoding ('iso8859-1')->name, 'iso-8859-1', 'getEncoding resolves iso8859-1' );
    is (
        Tk86::getEncoding ('jis0208')->name,
        'jis0208-raw',
        'getEncoding maps jis0208 to jis0208-raw'
    );
    is (
        Tk86::getEncoding ('jis0212')->name,
        'jis0212-raw',
        'getEncoding maps jis0212 to jis0212-raw'
    );
    is (
        Tk86::getEncoding ('ksc5601')->name,
        'ksc5601-raw',
        'getEncoding maps ksc5601 to ksc5601-raw'
    );
    is ( Tk86::getEncoding ('gb2312')->name, 'gb2312-raw',
        'getEncoding maps gb2312 to gb2312-raw' );
    is ( Tk86::getEncoding ('unicode')->name, 'UCS-2LE', 'getEncoding maps unicode to UCS-2LE' );
    is ( Tk86::getEncoding ('ucs-2le')->name, 'UCS-2LE',
        'getEncoding keeps native ucs-2le lookup' );
    is (
        Tk86::getEncoding ('iso8859-1_1')->name,
        'iso-8859-1',
        'getEncoding strips trailing suffix'
    );
    is ( Tk86::getEncoding ('no-such-stage100-encoding'),
        undef, 'getEncoding unknown returns undef' );
    my $dummy = Tk86::getEncoding ('X11ControlChars');
    isa_ok ( $dummy, 'Tk86::DummyEncode::X11ControlChars', 'getEncoding X11ControlChars' );
    is ( $dummy->encode ("a\tb"),
        '\\x{61}\\x{9}\\x{62}', 'X11ControlChars dummy encoding escapes characters' );
    is ( $Tk86::font_encoding{jis0208}, 'jis0208-raw', 'font_encoding table exported' );
}

# 3. Tk86::Tk class state/query convenience contracts.
{
    my $old_scaling = Tk86::Tk->scaling;
    cmp_ok ( $old_scaling, '>', 0, 'Tk scaling query positive' );
    is     ( Tk86::Tk->scaling (1.5), undef, 'Tk scaling setter returns undef' );
    cmp_ok ( abs( Tk86::Tk->scaling - 1.5 ), '<', 0.01, 'Tk scaling setter updates query' );
    Tk86::Tk->scaling ($old_scaling);
    is ( Tk86::Tk->windowingsystem, $mw->windowingsystem, 'Tk windowingsystem matches MainWindow' );
    is ( Tk86::Tk->windowingsystem, 'x11',                'Tk windowingsystem reports x11' );

    my $initial_app = Tk86::Tk->appname;
    is (
        Tk86::Tk->appname ('Stage100ClassApp'),
        'Stage100ClassApp',
        'Tk appname setter returns name'
    );
    is ( $mw->appname, 'Stage100ClassApp', 'Tk appname setter reaches MainWindow' );
    Tk86::Tk->appname ($initial_app);
    is ( $mw->appname, $initial_app, 'Tk appname restored' );

    my $inactive = Tk86::Tk->inactive;
    like ( $inactive, qr/\A-?\d+\z/, 'Tk inactive query returns integer' );
    is   ( Tk86::Tk->inactive ('reset'), '', 'Tk inactive reset returns empty string' );
    like ( Tk86::Tk->inactive, qr/\A-?\d+\z/, 'Tk inactive query after reset returns integer' );

    my $old_methods = Tk86::Tk->useinputmethods;
    ok ( defined($old_methods), 'Tk useinputmethods query is defined' );
    is ( 0 + Tk86::Tk->useinputmethods (0), 0, 'Tk useinputmethods setter returns state' );
    is ( 0 + Tk86::Tk->useinputmethods,     0, 'Tk useinputmethods setter updates query' );
    is (
        0 + Tk86::Tk->useinputmethods ($old_methods),
        0 + $old_methods,
        'Tk useinputmethods restores previous state'
    );

    is ( Tk86::Tk->caret ( $mw->PathName, -x => 13, -y => 9, -height => 19 ),
        '', 'Tk caret setter returns empty string' );
    my %caret = @{ [ Tk86::Tk->caret ( $mw->PathName ) ] };
    is_deeply (
        [ @caret{qw(-x -y -height)} ],
        [ 13, 9, 19 ],
        'Tk caret list context returns option pairs'
    );
    like (
        Tk86::Tk->caret ( $mw->PathName ),
        qr/-x\s+13/,
        'Tk caret scalar context returns raw option string'
    );

    is (
        Tk86::Tk->fontchooser ( 'configure', '-font' ),
        'TkDefaultFont',
        'Tk fontchooser class query reads default font'
    );
    is ( 0 + Tk86::Tk->fontchooser ( 'configure', '-visible' ),
        0, 'Tk fontchooser class query reads visible state' );

    is ( Tk86::Tk->darken ( '#ffffff', 50 ), '#7f7f7f', 'Tk darken computes darkened color' );
    is (
        Tk86::Tk->darken ( '#336699', 75 ),
        $mw->Darken ( '#336699', 75 ),
        'Tk darken matches Widget Darken'
    );

    is ( Tk86::Tk->clipboardClear, undef, 'Tk clipboard clear returns undef' );
    is ( Tk86::Tk->clipboardAppend ( '--', 'stage100 clip' ),
        undef, 'Tk clipboard append returns undef' );
    is ( Tk86::Tk->clipboardGet,   'stage100 clip', 'Tk clipboard get returns appended text' );
    is ( Tk86::Tk->clipboardClear, undef,           'Tk final clipboard clear returns undef' );
}

# 4. Tk/Widget option database return, query, and widget-path contracts.
{
    my $frame = $mw->Frame;
    my ( $fh, $file ) = tempfile ( SUFFIX => '.opt', UNLINK => 1 );
    print {$fh} "*stage100file: filevalue\n";
    close $fh;

    is ( Tk86::Tk->optionClear, undef, 'Tk optionClear returns undef' );
    is ( Tk86::Tk->optionAdd ( '*stage100class', 'classvalue', 60 ),
        undef, 'Tk optionAdd returns undef' );
    is (
        Tk86::Tk->optionGet ( 'stage100class', 'Stage100Class' ),
        'classvalue',
        'Tk optionGet returns stored value'
    );
    is ( Tk86::Tk->optionGet ( 'stage100missing', 'Stage100Missing' ),
        undef, 'Tk optionGet missing returns undef' );
    is ( Tk86::Tk->optionReadfile ($file), undef, 'Tk optionReadfile returns undef' );
    is (
        Tk86::Tk->optionGet ( 'stage100file', 'Stage100File' ),
        'filevalue',
        'Tk optionReadfile loads resource file'
    );
    is ( Tk86::Tk->optionClear, undef, 'Tk optionClear clears database' );
    is ( Tk86::Tk->optionGet ( 'stage100class', 'Stage100Class' ),
        undef, 'Tk optionGet after clear returns undef' );

    is ( $frame->optionClear, undef, 'Widget optionClear returns undef' );
    is ( $frame->optionAdd ( '*stage100generic', 'generic', 60 ),
        undef, 'Widget optionAdd returns undef' );
    is ( $frame->optionGet ( 'stage100generic', 'Stage100Generic' ),
        'generic', 'Widget optionGet reads generic resource' );
    is ( $frame->optionGet ( 'stage100missing', 'Stage100Missing' ),
        undef, 'Widget optionGet missing returns undef' );

    is ( $frame->option ( 'get', 'stage100generic', 'Stage100Generic' ),
        'generic', 'Widget option get auto-inserts widget path' );
    is ( $frame->option ( 'add', '*stage100raw', 'rawvalue', 60 ),
        undef, 'Widget option add returns undef' );
    is ( $frame->option ( 'get', 'stage100raw', 'Stage100Raw' ),
        'rawvalue', 'Widget option get reads raw added resource' );
    is ( $frame->option ('clear'), undef, 'Widget option clear returns undef' );
    is ( $frame->option ( 'get', 'stage100raw', 'Stage100Raw' ),
        undef, 'Widget option get missing after raw clear returns undef' );

    is ( $frame->option ( 'readfile', $file ), undef, 'Widget option readfile returns undef' );
    is ( $frame->option ( 'get', 'stage100file', 'Stage100File' ),
        'filevalue', 'Widget option readfile loads resource' );
    is ( $frame->optionClear, undef, 'Widget optionClear clears loaded resource' );

    is ( $mw->optionAdd ( '*Frame.stage100frame', 'framevalue', 60 ),
        undef, 'Frame-specific option add returns undef' );
    is ( $frame->optionGet ( 'stage100frame', 'Stage100Frame' ),
        'framevalue', 'Widget optionGet matches Frame resource' );
    is ( $frame->option ( 'get', 'stage100frame', 'Stage100Frame' ),
        'framevalue', 'Widget option get matches Frame path' );
    is ( $mw->optionGet ( 'stage100frame', 'Stage100Frame' ),
        undef, 'MainWindow optionGet does not match Frame-specific resource' );
    is ( $frame->optionClear ('*ignored-pattern'),
        undef, 'Widget optionClear accepts compatibility pattern and returns undef' );
    is ( $mw->optionClear, undef, 'MainWindow optionClear returns undef' );
    $frame->destroy;
}

# 5. Image list, idle, interps, and update utilities.
{
    my $photo = $mw->Photo ( -width => 4, -height => 3 );
    my @names = Tk86::ImageNames ();
    ok ( ( grep { $_ eq $photo->Name } @names ), 'ImageNames list includes Photo' );
    ok ( ( grep { $_ eq $photo->Name } Tk86::splitList ( scalar Tk86::ImageNames ) ),
        'ImageNames scalar list contains Photo' );
    my @types = Tk86::ImageTypes ();
    ok ( ( grep { $_ eq 'photo' } @types ), 'ImageTypes list includes photo' );
    ok ( ( grep { $_ eq 'photo' } Tk86::splitList ( scalar Tk86::ImageTypes ) ),
        'ImageTypes scalar list contains photo' );
    $photo->destroy;

    my $idle_hits = 0;
    $mw->afterIdle ( sub { $idle_hits++; return } );
    is ( Tk86::idletasks ($mw),     undef, 'idletasks function returns undef' );
    is ( $idle_hits,                1,     'idletasks function flushes idle callbacks' );
    is ( Tk86::updateWidgets ($mw), $mw,   'updateWidgets function returns widget' );

    my @interps = Tk86::interps ($mw);
    ok ( scalar(@interps) >= 1, 'interps list includes current interpreter' );
    my $scalar_interps = Tk86::interps ($mw);
    is_deeply ( $scalar_interps, \@interps, 'interps scalar matches list context' );
}

$mw->destroy;
done_testing ();
