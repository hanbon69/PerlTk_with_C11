use v5.44;
use Test::More;
use Tk86;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

# 1. Pure-Perl list fallback and lsearch work before Tk initialization.
{
    my $quoted = 'a "b c" {d e}';
    is_deeply (
        [ Tk86::SplitString ($quoted) ],
        [ 'a', 'b c', 'd e' ],
        'SplitString parses quotes and braces before Tk init'
    );
    is ( Tk86::SplitString ($quoted), 'd e', 'SplitString scalar returns the last list item' );
    is_deeply (
        [ Tk86::splitList ('x "y z" w') ],
        [ 'x', 'y z', 'w' ],
        'splitList uses the pure-Perl fallback before Tk init'
    );
    is_deeply (
        [ Tk86::SplitString ('a "b\"c" d') ],
        [ 'a', 'b"c', 'd' ],
        'SplitString parses escaped quotes in the fallback'
    );
    is_deeply (
        [ Tk86::SplitString ('a\ b c') ],
        [ 'a b', 'c' ],
        'SplitString parses backslash-escaped whitespace in the fallback'
    );
    is_deeply (
        [ Tk86::SplitString ('  x   y  ') ],
        [ 'x', 'y' ],
        'SplitString trims surrounding whitespace in the fallback'
    );
    is_deeply (
        [ Tk86::SplitString ('a {b {c d}} e') ],
        [ 'a', 'b {c d}', 'e' ],
        'SplitString preserves nested braces in the fallback'
    );
    is_deeply ( [ Tk86::SplitString ('') ], [], 'SplitString returns an empty list' );

    is ( Tk86::lsearch ( [ 'a', 'b', 'c' ], 'b' ),  1, 'lsearch finds an exact array item' );
    is ( Tk86::lsearch ( [ 'a', 'b', 'c' ], 'z' ), -1, 'lsearch reports missing items' );
    is ( Tk86::lsearch ( [ 'alpha', 'beta' ], 'ph' ),
        -1, 'lsearch uses exact comparison rather than a substring match' );
    is ( Tk86::lsearch ( [ '1', '2' ], 2 ),    1, 'lsearch compares numeric values as strings' );
    is ( Tk86::lsearch ( [],           'a' ), -1, 'lsearch handles an empty array' );
    is ( Tk86::lsearch ( undef,        'a' ), -1, 'lsearch handles an undef array' );

    my $first  = bless {}, 'Local::Stage79Find';
    my $second = bless {}, 'Local::Stage79Find';
    is ( Tk86::lsearch ( [ $first, $second ], $second ),
        1, 'lsearch preserves object identity order' );
    is ( Tk86::lsearch ( [ $first, $second ], $first ),
        0, 'lsearch finds the first object identity' );
}

my $mw     = Tk86::MainWindow->new;
my $button = $mw->Button ( -text => 'Stage79' )->pack;
$mw->update;

# 2. Tk utility functions after initialization.
{
    my $interps = Tk86::interps ($mw);
    is     ( ref($interps), 'ARRAY', 'interps scalar returns arrayref' );
    cmp_ok ( scalar( @{$interps} ), '>=', 1, 'interps arrayref is populated' );
    my @names = Tk86::interps ($mw);
    is_deeply ( \@names, $interps, 'interps list matches scalar arrayref' );
    my $widget_interps = $mw->interps;
    is ( ref($widget_interps), 'ARRAY', 'Widget interps alias returns arrayref' );

    my $first_time = Tk86::Time_So_Far ();
    cmp_ok ( $first_time, '>', 0, 'Time_So_Far returns positive elapsed time' );
    select undef, undef, undef, 0.01;
    my $second_time = Tk86::Time_So_Far ();
    cmp_ok ( $second_time, '>=', $first_time, 'Time_So_Far is monotonic' );

    is ( Tk86::catch ( sub { return 7 } ),        7,     'catch returns callback result' );
    is ( Tk86::catch ( sub { die "stage79\n" } ), undef, 'catch returns undef on die' );
    is_deeply (
        [ Tk86::SplitString ('a "b c" {d e}') ],
        [ 'a', 'b c', 'd e' ],
        'SplitString keeps Tcl list semantics after Tk init'
    );
}

# 3. send and Receive wrappers.
{
    ok ( $button->can ('send'), 'Widget exposes send' );
    ok ( $mw->can ('send'),     'MainWindow exposes send' );
    my $widget_send_ok = eval { $button->send ( 'nosuchinterp', 'expr 1+1' ); 1 };
    ok   ( !$widget_send_ok, 'Widget send rejects an unknown interpreter' );
    like ( $@, qr/no application named/, 'Widget send reports the unknown interpreter' );
    my $tk_send_ok = eval { Tk86::send ( 'nosuchinterp', 'expr 1+1' ); 1 };
    ok   ( !$tk_send_ok, 'Tk send rejects an unknown interpreter' );
    like ( $@, qr/no application named/, 'Tk send reports the unknown interpreter' );
}

# 4. Widget auxiliary method return contracts.
{
    my $label = $mw->Label->pack;
    is ( $label->SetAmpText ('E&xit'), undef,  'SetAmpText returns undef' );
    is ( $label->cget ('-text'),       'Exit', 'SetAmpText updates text' );
    is ( $label->cget ('-underline'),  1,      'SetAmpText updates underline' );

    my $tag_frame = $mw->Frame;
    is ( $tag_frame->AddBindTag ('Stage79ExtraTag'), undef, 'AddBindTag returns undef' );
    is ( $tag_frame->AddBindTag ('Stage79ExtraTag'), undef, 'AddBindTag duplicate returns undef' );
    is ( scalar( grep { $_ eq 'Stage79ExtraTag' } $tag_frame->bindtags ),
        1, 'AddBindTag adds a tag only once' );
    is ( $tag_frame->SetBindtags, undef, 'SetBindtags returns undef' );
    is_deeply (
        [ $tag_frame->bindtags ],
        [
            ref($tag_frame),      $tag_frame->class,
            $tag_frame->PathName, $tag_frame->toplevel->PathName,
            'all'
        ],
        'SetBindtags restores standard tags'
    );

    for my $method (
        qw(PriorNextBind XMouseWheelBind YMouseWheelBind MouseWheelBind
        XscrollBind YscrollBind XYscrollBind)
        )
    {
        is ( $button->$method ('Stage79BindClass'), undef, "$method returns undef" );
    }
    ok (
        length( Tk86::invoke ( 'bind', 'Stage79BindClass', '<Next>' ) ),
        'YscrollBind installs Next binding on the class tag'
    );
    ok (
        length( Tk86::invoke ( 'bind', 'Stage79BindClass', '<Left>' ) ),
        'XscrollBind installs Left binding on the class tag'
    );

    my $alt_hits = 0;
    my $alt      = $mw->Button ( -text => 'Placeholder' )->pack;
    $alt->SetAmpText ('&Quit');
    $mw->update;
    $alt->bind ( '<<AltUnderlined>>', sub { $alt_hits++; return } );
    is ( $mw->AltKeyInDialog ('q'),   undef, 'AltKeyInDialog returns undef' );
    is ( $alt_hits,                   1,     'AltKeyInDialog fires the mnemonic event' );
    is ( $mw->FindAltKeyTarget ('q'), $alt,  'FindAltKeyTarget returns the matching widget' );
}

$mw->destroy;
done_testing ();
