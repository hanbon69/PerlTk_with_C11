use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. Scrolled Tk 8.4 defaults, target delegation, and option metadata.
{
    my $scrolled = $mw->Scrolled ( 'Text', -scrollbars => 'se' );
    my $inner    = $scrolled->Subwidget ('scrolled');
    is ( $scrolled->cget ('-scrollbars'),   'se', 'Scrolled scrollbars default' );
    is ( $scrolled->cget ('-autohidetime'), 0,    'Scrolled autohidetime default' );
    is (
        $scrolled->cget ('-background'),
        $inner->cget ('-background'),
        'Scrolled background delegates to the inner widget'
    );
    is (
        $scrolled->cget ('-foreground'),
        $inner->cget ('-foreground'),
        'Scrolled foreground delegates to the inner widget'
    );
    is (
        $scrolled->cget ('-width'),
        $inner->cget ('-width'),
        'Scrolled width delegates to the inner widget'
    );
    is (
        $scrolled->cget ('-height'),
        $inner->cget ('-height'),
        'Scrolled height delegates to the inner widget'
    );

    my $scrollbars_row = $scrolled->configure ('-scrollbars');
    is ( $scrollbars_row->[0], '-scrollbars', 'Scrolled scrollbars row option' );
    is ( $scrollbars_row->[1], 'scrollbars',  'Scrolled scrollbars database name' );
    is ( $scrollbars_row->[2], 'Scrollbars',  'Scrolled scrollbars class name' );
    is ( $scrollbars_row->[3], 'sw',          'Scrolled scrollbars row default' );
    is ( $scrollbars_row->[4], 'se',          'Scrolled scrollbars row current' );

    my $autohide_row = $scrolled->configure ('-autohidetime');
    is ( $autohide_row->[1], 'autoHideTime', 'Scrolled autohidetime database name' );
    is ( $autohide_row->[2], 'AutoHideTime', 'Scrolled autohidetime class name' );
    is ( $autohide_row->[3], 0,              'Scrolled autohidetime row default' );
    is ( $autohide_row->[4], 0,              'Scrolled autohidetime row current' );

    my $background_row = $scrolled->configure ('-background');
    is ( $background_row->[1], 'background', 'Scrolled background database name' );
    is ( $background_row->[2], 'Background', 'Scrolled background class name' );
    is ( $background_row->[3], undef,        'Scrolled background row default' );
    is (
        $background_row->[4],
        $inner->cget ('-background'),
        'Scrolled background row current delegates to inner widget'
    );

    my $foreground_row = $scrolled->configure ('-foreground');
    is ( $foreground_row->[1], 'foreground', 'Scrolled foreground database name' );
    is ( $foreground_row->[2], 'Foreground', 'Scrolled foreground class name' );
    is ( $foreground_row->[3], undef,        'Scrolled foreground row default' );
    is (
        $foreground_row->[4],
        $inner->cget ('-foreground'),
        'Scrolled foreground row current delegates to inner widget'
    );

    my $fg_row = $scrolled->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'Scrolled fg alias row option' );
    is ( $fg_row->[1], 'foreground', 'Scrolled fg alias database name' );
    is ( $fg_row->[2], 'Foreground', 'Scrolled fg alias class name' );
    is (
        $fg_row->[4],
        $inner->cget ('-foreground'),
        'Scrolled fg alias row current delegates to inner widget'
    );

    my $width_row  = $scrolled->configure ('-width');
    my $height_row = $scrolled->configure ('-height');
    is ( $width_row->[0],  '-width',  'Scrolled width row option' );
    is ( $height_row->[0], '-height', 'Scrolled height row option' );
    is (
        $width_row->[3],
        $inner->configure ('-width')->[3],
        'Scrolled width row default delegates to inner widget'
    );
    is (
        $width_row->[4],
        $inner->cget ('-width'),
        'Scrolled width row current delegates to inner widget'
    );
    is (
        $height_row->[4],
        $inner->cget ('-height'),
        'Scrolled height row current delegates to inner widget'
    );

    my $map = row_map ($scrolled);
    for my $option (qw(-scrollbars -autohidetime -background -foreground -fg -width -height)) {
        ok ( exists $map->{$option}, "Scrolled configure exposes $option" );
    }
    is ( $map->{'-scrollbars'}->[4], 'se', 'Scrolled configure list scrollbars value' );
    is (
        $map->{'-width'}->[4],
        $inner->cget ('-width'),
        'Scrolled configure list width delegates to inner widget'
    );
    is (
        $map->{'-background'}->[4],
        $inner->cget ('-background'),
        'Scrolled configure list background delegates to inner widget'
    );
    $scrolled->destroy;
}

# 2. Scrolled constructor options, configure propagation, and corner color.
{
    my $scrolled = $mw->Scrolled (
        'Text',
        -scrollbars   => 'nw',
        -autohidetime => 50,
        -width        => 20,
        -height       => 5,
        -background   => '#abcdef',
        -foreground   => '#123456',
    );
    my $inner  = $scrolled->Subwidget ('scrolled');
    my $corner = $scrolled->Subwidget ('corner');
    is ( $scrolled->cget ('-scrollbars'),   'nw',      'Scrolled constructor scrollbars' );
    is ( $scrolled->cget ('-autohidetime'), 50,        'Scrolled constructor autohidetime' );
    is ( $scrolled->cget ('-width'),        '20',      'Scrolled constructor width' );
    is ( $scrolled->cget ('-height'),       '5',       'Scrolled constructor height' );
    is ( $scrolled->cget ('-background'),   '#abcdef', 'Scrolled constructor background' );
    is ( $scrolled->cget ('-foreground'),   '#123456', 'Scrolled constructor foreground' );
    is ( $inner->cget ('-width'),  20, 'Scrolled constructor width reaches inner widget' );
    is ( $inner->cget ('-height'), 5,  'Scrolled constructor height reaches inner widget' );
    is ( $inner->cget ('-background'),
        '#abcdef', 'Scrolled constructor background reaches inner widget' );
    is ( $inner->cget ('-foreground'),
        '#123456', 'Scrolled constructor foreground reaches inner widget' );
    is ( $corner->cget ('-background'),
        '#abcdef', 'Scrolled constructor background reaches corner' );
    is ( $corner->cget ('-relief'),                 'raised', 'Scrolled corner has raised relief' );
    is ( $scrolled->configure ('-scrollbars')->[4], 'nw',     'Scrolled row reflects scrollbars' );
    is ( $scrolled->configure ('-autohidetime')->[4], 50, 'Scrolled row reflects autohidetime' );
    is ( $scrolled->configure ('-background')->[4], '#abcdef', 'Scrolled row reflects background' );
    is ( $scrolled->configure ('-width')->[4],      20,        'Scrolled row reflects width' );

    $scrolled->configure ( -scrollbars => 'osoe', -autohidetime => 25 );
    is ( $scrolled->cget ('-scrollbars'),   'osoe', 'Scrolled configure scrollbars' );
    is ( $scrolled->cget ('-autohidetime'), 25,     'Scrolled configure autohidetime' );
    $scrolled->configure (
        -width      => 30,
        -height     => 8,
        -background => '#112233',
        -foreground => '#445566',
    );
    is ( $scrolled->cget ('-width'),      30,        'Scrolled configure width' );
    is ( $scrolled->cget ('-height'),     8,         'Scrolled configure height' );
    is ( $scrolled->cget ('-background'), '#112233', 'Scrolled configure background' );
    is ( $scrolled->cget ('-foreground'), '#445566', 'Scrolled configure foreground' );
    is ( $inner->cget ('-width'),         30, 'Scrolled configure width reaches inner widget' );
    is ( $inner->cget ('-height'),        8,  'Scrolled configure height reaches inner widget' );
    is ( $inner->cget ('-background'),
        '#112233', 'Scrolled configure background reaches inner widget' );
    is ( $inner->cget ('-foreground'),
        '#445566', 'Scrolled configure foreground reaches inner widget' );
    is ( $corner->cget ('-background'), '#112233', 'Scrolled configure background reaches corner' );
    is ( $scrolled->configure ('-width')->[4], 30, 'Scrolled row reflects configured width' );
    is ( $scrolled->configure ('-background')->[4],
        '#112233', 'Scrolled row reflects configured background' );

    $scrolled->Subwidget ('scrolled')->configure ( -background => '#778899' );
    is ( $scrolled->sync_corner_color,
        '#778899', 'Scrolled sync_corner_color follows direct inner configure' );
    is ( $corner->cget ('-background'), '#778899', 'Scrolled sync_corner_color updates corner' );
    is ( $scrolled->cornerBackground ('#aabbcc'),
        '#aabbcc', 'Scrolled cornerBackground setter returns color' );
    is ( $corner->cget ('-background'), '#aabbcc', 'Scrolled cornerBackground updates corner' );
    $scrolled->destroy;
}

# 3. AddScrollbars option metadata and placement configuration.
{
    my $frame = $mw->Frame;
    my $text  = $frame->Text ( -width => 10, -height => 3 );
    is ( ref( $frame->AddScrollbars ($text) ),
        'HASH', 'AddScrollbars returns configuration specs hashref' );
    isa_ok ( $frame->Subwidget ('scrolled'), 'Tk86::Text',
        'AddScrollbars advertises inner widget' );
    isa_ok ( $frame->Subwidget ('xscrollbar'),
        'Tk86::Scrollbar', 'AddScrollbars creates x scrollbar' );
    isa_ok ( $frame->Subwidget ('yscrollbar'),
        'Tk86::Scrollbar', 'AddScrollbars creates y scrollbar' );
    isa_ok ( $frame->Subwidget ('corner'), 'Tk86::Frame', 'AddScrollbars creates corner' );
    is     ( $frame->cget ('-scrollbars'), 'sw', 'AddScrollbars default placement' );

    my $row = $frame->configure ('-scrollbars');
    is ( $row->[0], '-scrollbars', 'AddScrollbars scrollbars row option' );
    is ( $row->[1], 'scrollbars',  'AddScrollbars scrollbars database name' );
    is ( $row->[2], 'Scrollbars',  'AddScrollbars scrollbars class name' );
    is ( $row->[3], 'sw',          'AddScrollbars scrollbars row default' );
    is ( $row->[4], 'sw',          'AddScrollbars scrollbars row current' );

    $frame->scrollbars ('ne');
    is ( $frame->scrollbars,           'ne', 'AddScrollbars scrollbars setter changes placement' );
    is ( $frame->cget ('-scrollbars'), 'ne', 'AddScrollbars cget follows placement' );
    is ( $frame->configure ('-scrollbars')->[4],
        'ne', 'AddScrollbars row reflects configured placement' );
    $frame->configure ( -scrollbars => 'sw' );
    is ( $frame->cget ('-scrollbars'), 'sw', 'AddScrollbars configure updates placement' );
    is ( $frame->configure ('-scrollbars')->[3],
        'sw', 'AddScrollbars configure preserves initial placement default' );
    is ( $frame->configure ('-scrollbars')->[4],
        'sw', 'AddScrollbars configure row current follows placement' );

    my $map = row_map ($frame);
    ok ( exists $map->{'-scrollbars'}, 'AddScrollbars configure exposes -scrollbars' );
    is ( $map->{'-scrollbars'}->[4], 'sw', 'AddScrollbars configure list scrollbars value' );

    my $plain = $mw->Frame;
    my $label = $plain->Label ( -text => 'plain' );
    is ( $plain->AddScrollbars ($label),
        0, 'AddScrollbars ignores widgets without scroll commands' );
    ok ( !defined( $plain->Subwidget ('xscrollbar') ),
        'AddScrollbars creates no x bar for a non-scrollable widget' );
    ok ( !defined( $plain->Subwidget ('yscrollbar') ),
        'AddScrollbars creates no y bar for a non-scrollable widget' );
    $plain->destroy;
    $frame->destroy;
}

$mw->destroy;
done_testing ();
