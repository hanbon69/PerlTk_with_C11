use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new ( -title => 'Tcl 8.6' );
my $eval = sub ($script) { return Tk::Tk86::eval ($script) };

is_deeply (
    [ Tk::Tk86::splitList ( $eval-> ('dict map {k v} {a 1 b 2} {expr {$v * 2}}') ) ],
    [ 'a', '2', 'b', '4' ],
    'Tcl 8.6 dict map'
);
is_deeply (
    [ Tk::Tk86::splitList ( $eval-> ('lmap x {1 2 3} {expr {$x * $x}}') ) ],
    [ 1, 4, 9 ],
    'Tcl 8.6 lmap'
);
is ( $eval-> ('try {error "boom"} on error {message opts} {return $message}'),
    'boom', 'Tcl 8.6 try/on error' );
is ( $eval-> ('proc ::perl86Tail {x} {tailcall list $x}; ::perl86Tail 42'), 42,
    'Tcl 8.6 tailcall' );
is ( $eval-> ('set l {a}; lset l end+1 b; lindex $l 1'), 'b',        'Tcl 8.6 lset end+1' );
is ( $eval-> ('string is entier -strict 42'),            1,          'Tcl 8.6 string is entier' );
is ( $eval-> ('binary encode base64 Tcl86'),             'VGNsODY=', 'Tcl 8.6 binary encode' );
is ( $eval-> ('zlib crc32 abc'),                         891568578,  'Tcl 8.6 zlib command' );
is ( Tk::Tk86::invoke ( 'binary', 'encode', 'hex', Tk::Tk86::binary ("\x00\x80\xff") ),
    '0080ff', 'Binary wrapper preserves raw non-UTF-8 bytes' );
my $unicode = "\x{80}";
utf8::upgrade ($unicode);
is ( Tk::Tk86::invoke ( 'binary', 'encode', 'hex', Tk::Tk86::binary ($unicode) ),
    'c280', 'Binary wrapper encodes UTF-8 characters' );

$eval-> (
    q{
    proc ::perl86Steps {} {
        yield first
        yield second
        return done
    }
    set coroutineStart [coroutine ::perl86Coroutine ::perl86Steps]
}
);
is ( $eval-> ('set coroutineStart'), 'first', 'Tcl 8.6 coroutine first yield' );
is ( $eval-> ('coroutine ::perl86InfoCoroutine apply {{} {yield [info coroutine]}}'),
    '::perl86InfoCoroutine', 'Tcl 8.6 info coroutine' );
is ( $eval-> ('::perl86Coroutine'), 'second', 'Tcl 8.6 coroutine second yield' );
is ( $eval-> ('::perl86Coroutine'), 'done',   'Tcl 8.6 coroutine return' );
is ( $eval-> ('llength [info commands ::perl86Coroutine]'),
    0, 'completed coroutine command removed' );

is (
    $eval-> (
        q{
        oo::class create Perl86Counter {
            variable value
            constructor {start} {set value $start}
            method add {delta} {incr value $delta; return $value}
            method get {} {return $value}
        }
        set counter [Perl86Counter new 5]
        $counter add 7
    }
    ),
    12,
    'Tcl 8.6 oo::class and methods'
);
is ( $eval-> ('$counter get'), 12, 'Tcl 8.6 object variable' );

$eval-> ('set channels [chan pipe]');
is ( $eval-> ('string length [lindex $channels 0]') > 0, 1, 'Tcl 8.6 chan pipe' );
$eval-> ('foreach ch $channels {close $ch}');

$mw->destroy;
done_testing;
