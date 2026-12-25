use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86          ();
use Tk86::X11Font ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw         = Tk86::MainWindow->new;
my $exact_spec = '-misc-fixed-medium-r-normal--13-120-75-75-c-70-iso8859-1';
my @exact      = @{ Tk86::xlistfonts ( $exact_spec, 3 ) || [] };
plan skip_all => "X11 fixed font '$exact_spec' is required" unless @exact;
my $exact_resolved = $exact[0];

# 1. Exact XLFD fields, wildcard zero normalization, Name resolution, elem, Clone.
{
    my $font = Tk86::X11Font->new ( $mw, $exact_spec );
    isa_ok ( $font, 'Tk86::X11Font' );
    ok     ( !exists $font->{Name}, 'X11Font exact XLFD does not store Name' );
    is     ( $font->Foundry,  'misc',    'X11Font exact Foundry' );
    is     ( $font->Family,   'fixed',   'X11Font exact Family' );
    is     ( $font->Weight,   'medium',  'X11Font exact Weight' );
    is     ( $font->Slant,    'r',       'X11Font exact Slant' );
    is     ( $font->Swidth,   'normal',  'X11Font exact Swidth' );
    is     ( $font->Adstyle,  '*',       'X11Font empty Adstyle becomes wildcard' );
    is     ( $font->Pixel,    '13',      'X11Font exact Pixel' );
    is     ( $font->Point,    '120',     'X11Font exact Point' );
    is     ( $font->Xres,     '75',      'X11Font exact Xres' );
    is     ( $font->Yres,     '75',      'X11Font exact Yres' );
    is     ( $font->Space,    'c',       'X11Font exact Space' );
    is     ( $font->Avgwidth, '70',      'X11Font exact Avgwidth' );
    is     ( $font->Registry, 'iso8859', 'X11Font exact Registry' );
    is     ( $font->Encoding, '1',       'X11Font exact Encoding' );
    is     ( $font->family,   'fixed',   'X11Font lowercase field alias' );
    is (
        $font->Pattern,
        '-misc-fixed-medium-r-normal-*-13-120-75-75-c-70-iso8859-1',
        'X11Font Pattern joins fields with wildcard normalization'
    );

    my $scalar_name = $font->Name;
    is ( $scalar_name, $exact_resolved, 'X11Font scalar Name resolves through XListFonts' );
    is ( "$font",      $scalar_name,    'X11Font string overload uses scalar Name' );
    my @names = $font->Name;
    cmp_ok ( scalar(@names), '>=', 1, 'X11Font list Name returns matching names' );
    is     ( $names[0], $scalar_name, 'X11Font scalar Name matches first list entry' );
    my @two = $font->Name (2);
    cmp_ok ( scalar(@two), '<=', 2, 'X11Font list Name honors maximum count' );
    cmp_ok ( scalar(@two), '>=', 1, 'X11Font list Name returns at least one name' );
    is ( $two[0], $scalar_name, 'X11Font bounded Name starts with first match' );
    is ( $font->Name (2),
        $scalar_name, 'X11Font scalar Name uses single-result semantics even with count' );

    my $old = $font->Family ('serif');
    is ( $old,          'fixed', 'X11Font Family setter returns previous value' );
    is ( $font->Family, 'serif', 'X11Font Family setter stores new value' );
    is (
        $font->Pattern,
        '-misc-serif-medium-r-normal-*-13-120-75-75-c-70-iso8859-1',
        'X11Font setter updates Pattern'
    );
    $old = $font->elem ( 'weight', 'bold' );
    is ( $old,                   'medium', 'X11Font elem setter returns previous value' );
    is ( $font->Weight,          'bold',   'X11Font elem setter stores new value' );
    is ( $font->elem ('weight'), 'bold',   'X11Font elem getter returns current value' );
    $old = $font->family ('fixed');
    is ( $old,          'serif', 'X11Font lowercase setter returns previous value' );
    is ( $font->Family, 'fixed', 'X11Font lowercase setter stores value' );

    my $clone = $font->Clone ( family => 'fixed', weight => 'medium' );
    isa_ok ( $clone, 'Tk86::X11Font' );
    ok     ( !exists $clone->{Name}, 'X11Font Clone preserves absent Name' );
    is     ( $clone->Family, 'fixed',  'X11Font Clone applies family override' );
    is     ( $clone->Weight, 'medium', 'X11Font Clone applies weight override' );
    is     ( $font->Weight,  'bold',   'X11Font Clone does not mutate source' );
    my $clone_ok = eval { $font->Clone ( family => undef ); 1 };
    ok   ( !$clone_ok, 'X11Font Clone rejects missing override value' );
    like ( $@, qr/Clone/, 'X11Font Clone missing value error names Clone' );
    $clone_ok = eval { $font->Clone ('family'); 1 };
    ok   ( !$clone_ok, 'X11Font Clone rejects odd override arguments' );
    like ( $@, qr/odd number/, 'X11Font Clone odd argument error' );
}

# 2. Zero fields become wildcards like Tk 8.4 physical XLFD construction.
{
    my $zero = Tk86::X11Font->new ( $mw, '-misc-fixed-medium-r-normal--0-0-75-75-c-0-iso8859-1', );
    ok ( !exists $zero->{Name}, 'X11Font zero XLFD has no Name slot' );
    is ( $zero->Foundry,  'misc', 'X11Font zero XLFD keeps Foundry' );
    is ( $zero->Pixel,    '*',    'X11Font zero Pixel becomes wildcard' );
    is ( $zero->Point,    '*',    'X11Font zero Point becomes wildcard' );
    is ( $zero->Avgwidth, '*',    'X11Font zero Avgwidth becomes wildcard' );
    is ( $zero->Xres,     '75',   'X11Font zero XLFD keeps Xres' );
    is (
        $zero->Pattern,
        '-misc-fixed-medium-r-normal-*-*-*-75-75-c-*-iso8859-1',
        'X11Font zero XLFD Pattern matches Tk 8.4 normalization'
    );
    my $name = $zero->Name;
    ok ( defined($name) && length($name), 'X11Font zero XLFD resolves a concrete font' );
    my @names = $zero->Name;
    is ( $names[0], $name, 'X11Font zero XLFD scalar Name is first match' );
}

# 3. Wildcard, partial XLFD, nonmatching Name, empty Name, and option-pair construction.
{
    my $wild = Tk86::X11Font->new ( $mw, '-misc-fixed-medium-r-normal--*-120-*-*-*-*-*-*', );
    ok ( !exists $wild->{Name}, 'X11Font wildcard XLFD has no Name slot' );
    is ( $wild->Pixel, '*',   'X11Font wildcard Pixel stays wildcard' );
    is ( $wild->Point, '120', 'X11Font wildcard Point retained' );
    is (
        $wild->Pattern,
        '-misc-fixed-medium-r-normal-*-*-120-*-*-*-*-*-*',
        'X11Font wildcard Pattern'
    );
    my $wild_name = $wild->Name;
    ok ( defined($wild_name) && length($wild_name), 'X11Font wildcard Name resolves' );
    my @wild_names = $wild->Name;
    cmp_ok ( scalar(@wild_names), '>', 1, 'X11Font wildcard list has multiple matches' );
    is     ( $wild_names[0], $wild_name, 'X11Font wildcard scalar Name is first match' );
    my @wild_two = $wild->Name (2);
    cmp_ok ( scalar(@wild_two), '<=', 2, 'X11Font wildcard list honors maximum' );
    cmp_ok ( scalar(@wild_two), '>=', 1, 'X11Font wildcard list returns matches' );

    my $partial = Tk86::X11Font->new ( $mw, '-misc-fixed-*' );
    ok   ( !exists $partial->{Name}, 'X11Font partial XLFD resolved fields removes Name' );
    is   ( $partial->Foundry, 'misc',  'X11Font partial XLFD resolves Foundry' );
    is   ( $partial->Family,  'fixed', 'X11Font partial XLFD resolves Family' );
    is   ( $partial->Weight,  '*',     'X11Font partial XLFD leaves remaining fields wildcard' );
    like ( $partial->Pattern, qr/\A-misc-fixed-/, 'X11Font partial XLFD Pattern retains prefix' );
    my $partial_name = $partial->Name;
    ok ( defined($partial_name) && length($partial_name), 'X11Font partial XLFD Name resolves' );
    my @partial_names = $partial->Name;
    cmp_ok ( scalar(@partial_names), '<=', 128,
        'X11Font partial XLFD list respects default maximum' );
    is ( $partial_names[0], $partial_name,
        'X11Font partial XLFD scalar Name matches first list entry' );

    my $nomatch = Tk86::X11Font->new ( $mw, 'stage62-no-such-font' );
    ok ( exists $nomatch->{Name}, 'X11Font nonmatching name stores Name slot' );
    is (
        $nomatch->Pattern,
        '-*-*-*-*-*-*-*-*-*-*-*-*-*-*',
        'X11Font nonmatching name fields default to wildcards'
    );
    ok ( !defined( $nomatch->Name ), 'X11Font nonmatching scalar Name is undef' );
    my @none = $nomatch->Name;
    is ( scalar(@none),              0,     'X11Font nonmatching list Name is empty' );
    is ( $nomatch->Family,           undef, 'X11Font Name slot hides field getter' );
    is ( $nomatch->Family ('serif'), undef, 'X11Font Name slot rejects field setter' );
    is (
        $nomatch->Pattern,
        '-*-*-*-*-*-*-*-*-*-*-*-*-*-*',
        'X11Font Name slot field setter does not mutate Pattern'
    );
    my $named_clone = $nomatch->Clone ( family => 'serif', 'ignored-extra' );
    isa_ok ( $named_clone, 'Tk86::X11Font' );
    ok     ( exists $named_clone->{Name}, 'X11Font Clone preserves Name slot' );
    is ( $named_clone->Pattern, $nomatch->Pattern, 'X11Font Clone with Name ignores overrides' );
    is ( $named_clone->Family,  undef,             'X11Font named Clone fields remain hidden' );

    my $empty = Tk86::X11Font->new ( $mw, '' );
    ok ( exists $empty->{Name}, 'X11Font empty spec stores Name slot' );
    is ( $empty->{Name}, '', 'X11Font empty spec Name slot is empty string' );
    is (
        $empty->Pattern,
        '-*-*-*-*-*-*-*-*-*-*-*-*-*-*',
        'X11Font empty spec falls back to wildcard Pattern'
    );
    my $empty_name = $empty->Name;
    ok (
        defined($empty_name) && length($empty_name),
        'X11Font empty spec Name resolves wildcard first match'
    );
    my @empty_names = $empty->Name;
    cmp_ok ( scalar(@empty_names), '<=', 128, 'X11Font empty spec list respects default maximum' );
    is     ( $empty_names[0], $empty_name, 'X11Font empty spec scalar Name is first match' );

    my $pairs = Tk86::X11Font->new (
        $mw,
        family => 'fixed',
        weight => 'medium',
        pixel  => '13',
        point  => '120',
    );
    ok ( !exists $pairs->{Name}, 'X11Font pair constructor has no Name slot' );
    is ( $pairs->Foundry, '*',      'X11Font pair Foundry defaults wildcard' );
    is ( $pairs->Family,  'fixed',  'X11Font pair Family' );
    is ( $pairs->Weight,  'medium', 'X11Font pair Weight' );
    is ( $pairs->Pixel,   '13',     'X11Font pair Pixel' );
    is ( $pairs->Point,   '120',    'X11Font pair Point' );
    is ( $pairs->Pattern, '-*-fixed-medium-*-*-*-13-120-*-*-*-*-*-*', 'X11Font pair Pattern' );
    my $pairs_name = $pairs->Name;
    ok ( defined($pairs_name) && length($pairs_name), 'X11Font pair Name resolves concrete font' );
    my @pairs_names = $pairs->Name;
    is ( $pairs_names[0], $pairs_name, 'X11Font pair scalar Name is first match' );
    my $pairs_clone = $pairs->Clone ( family => 'courier' );
    is ( $pairs_clone->Family, 'courier', 'X11Font pair Clone override' );
    is ( $pairs->Family,       'fixed',   'X11Font pair Clone source unchanged' );

    my $bad = eval {
        Tk86::X11Font->new ( $mw, family => 'fixed', 'dangling' );
        1;
    };
    ok   ( !$bad, 'X11Font rejects odd option-pair arguments' );
    like ( $@, qr/odd number of arguments/, 'X11Font odd pair error' );
    $bad = eval { Tk86::X11Font->new ( 'not-a-widget', $exact_spec ); 1 };
    ok   ( !$bad, 'X11Font requires a widget' );
    like ( $@, qr/requires a widget/, 'X11Font widget requirement error' );
}

# 4. ascent/descent use resolved scalar Name metrics.
{
    my $font = Tk86::X11Font->new ( $mw, $exact_spec );
    my $name = scalar $font->Name;
    ok ( defined($name) && length($name), 'X11Font metrics fixture resolves Name' );
    is (
        $font->ascent,
        Tk86::invoke ( 'font', 'metrics', $name, '-ascent' ),
        'X11Font ascent matches resolved Name font metrics'
    );
    is (
        $font->descent,
        Tk86::invoke ( 'font', 'metrics', $name, '-descent' ),
        'X11Font descent matches resolved Name font metrics'
    );
    cmp_ok ( $font->ascent,  '>', 0, 'X11Font ascent is positive' );
    cmp_ok ( $font->descent, '>', 0, 'X11Font descent is positive' );

    my $wild = Tk86::X11Font->new ( $mw, '-misc-fixed-medium-r-normal--*-120-*-*-*-*-*-*', );
    cmp_ok ( $wild->ascent,  '>', 0, 'X11Font wildcard ascent is positive' );
    cmp_ok ( $wild->descent, '>', 0, 'X11Font wildcard descent is positive' );

    my $nomatch = Tk86::X11Font->new ( $mw, 'stage62-no-such-font' );
    my $ok      = eval { $nomatch->ascent; 1 };
    ok ( !$ok, 'X11Font ascent fails when Name cannot resolve' );
}

$mw->destroy;
done_testing ();
