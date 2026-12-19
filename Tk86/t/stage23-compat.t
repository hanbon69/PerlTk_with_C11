use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86           ();
use Tk86::NBFrame  ();
use Tk86::NoteBook ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub option_row {
    my ( $widget, $option ) = @_;
    my $row = $widget->configure ($option);
    return $row;
}

sub font_name {
    my ($font) = @_;
    return $font if !ref($font);
    return eval { $font->Name } // "$font";
}

# 1. NoteBook configure list/scalar context and custom option rows.
{
    my $nb   = $mw->NoteBook;
    my @rows = $nb->configure;
    ok ( scalar(@rows) > 20, 'NoteBook configure returns all option rows in list context' );
    is ( ref( $rows[0] ), 'ARRAY', 'NoteBook configure list elements are option rows' );
    ok ( ref( $rows[0][0] ) ne 'ARRAY',
        'NoteBook configure does not wrap the row list in a single arrayref' );
    my $scalar_rows = $nb->configure;
    is ( ref($scalar_rows), 'ARRAY', 'NoteBook configure returns an arrayref in scalar context' );
    is ( scalar( @{$scalar_rows} ),
        scalar(@rows), 'NoteBook scalar and list configure return the same number of rows' );

    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    for my $option (
        qw(-backpagecolor -disabledforeground -focuscolor -font
        -inactivebackground -ipadx -ipady -slave -tabpadx -tabpady
        -dynamicgeometry -takefocus)
        )
    {
        ok ( exists $by_option{$option}, "NoteBook configure exposes $option" );
    }
    is ( $by_option{-backpagecolor}[3],      '#d9d9d9', 'NoteBook backpagecolor default row' );
    is ( $by_option{-disabledforeground}[3], '#a3a3a3', 'NoteBook disabledforeground default row' );
    is ( $by_option{-focuscolor}[3],         'Black',   'NoteBook focuscolor default row' );
    is ( $by_option{-font}[3],               'TkDefaultFont', 'NoteBook font default row' );
    is ( $by_option{-inactivebackground}[3], '#c3c3c3', 'NoteBook inactivebackground default row' );
    is ( $by_option{-ipadx}[3],              0,         'NoteBook ipadx default row' );
    is ( $by_option{-ipady}[3],              0,         'NoteBook ipady default row' );

    my $row = $nb->configure ('-backpagecolor');
    is ( ref($row), 'ARRAY',          'NoteBook single custom configure returns a row arrayref' );
    is ( $row->[0], '-backpagecolor', 'NoteBook single configure row option name' );
    is ( $row->[4], '#d9d9d9',        'NoteBook single configure row value' );
    my $scalar_row = scalar $nb->configure ('-backpagecolor');
    is ( ref($scalar_row), 'ARRAY', 'NoteBook single configure scalar returns an arrayref' );
    $nb->destroy;
}

# 2. NoteBook Tk 8.4 defaults and tab/body style forwarding.
{
    my $nb = $mw->NoteBook;
    is ( $nb->cget ('-backpagecolor'),      '#d9d9d9', 'NoteBook backpagecolor default' );
    is ( $nb->cget ('-disabledforeground'), '#a3a3a3', 'NoteBook disabledforeground default' );
    is ( $nb->cget ('-focuscolor'),         'Black',   'NoteBook focuscolor default' );
    is ( $nb->cget ('-font'),               'TkDefaultFont', 'NoteBook font default' );
    is ( $nb->cget ('-inactivebackground'), '#c3c3c3', 'NoteBook inactivebackground default' );
    is ( $nb->cget ('-ipadx'),              0,         'NoteBook ipadx default' );
    is ( $nb->cget ('-ipady'),              0,         'NoteBook ipady default' );
    is ( $nb->cget ('-slave'),              1,         'NoteBook slave default' );
    is ( $nb->cget ('-tabpadx'),            6,         'NoteBook tabpadx default' );
    is ( $nb->cget ('-tabpady'),            5,         'NoteBook tabpady default' );
    is ( $nb->cget ('-takefocus'),          1,         'NoteBook takefocus default' );
    is ( $nb->cget ('-dynamicgeometry'),    0,         'NoteBook dynamicgeometry default' );
    is ( $nb->cget ('-borderwidth'),        2,         'NoteBook borderwidth default' );
    is ( $nb->cget ('-relief'),             'raised',  'NoteBook relief default' );
    is ( $nb->{_body}->cget ('-background'),
        '#d9d9d9', 'NoteBook default body background follows backpagecolor' );

    my $page = $nb->add ( 'one', -label => 'One' );
    my $tab  = $nb->{_meta}{one}{tab};
    is ( $tab->cget ('-background'),         '#c3c3c3', 'NoteBook tab inactivebackground default' );
    is ( $tab->cget ('-disabledforeground'), '#a3a3a3', 'NoteBook tab disabledforeground default' );
    is ( $tab->cget ('-highlightcolor'),     'Black',   'NoteBook tab focuscolor default' );
    is ( font_name ( $tab->cget ('-font') ), 'TkDefaultFont', 'NoteBook tab font default' );
    is ( $tab->cget ('-padx'),               6,               'NoteBook tab padx default' );
    is ( $tab->cget ('-pady'),               5,               'NoteBook tab pady default' );

    $nb->configure (
        -backpagecolor      => '#dddddd',
        -disabledforeground => 'gray',
        -focuscolor         => 'red',
        -font               => 'TkFixedFont',
        -inactivebackground => '#eeeeee',
        -tabpadx            => 9,
        -tabpady            => 7,
        -foreground         => 'blue',
        -slave              => 0,
        -ipadx              => 2,
        -ipady              => 3,
    );
    is ( $nb->{_body}->cget ('-background'), '#dddddd', 'NoteBook backpagecolor reaches the body' );
    is ( $tab->cget ('-background'), '#eeeeee', 'NoteBook inactivebackground reaches the tab' );
    is ( $tab->cget ('-disabledforeground'), 'gray',
        'NoteBook disabledforeground reaches the tab' );
    is ( $tab->cget ('-highlightcolor'),     'red',         'NoteBook focuscolor reaches the tab' );
    is ( font_name ( $tab->cget ('-font') ), 'TkFixedFont', 'NoteBook font reaches the tab' );
    is ( $tab->cget ('-foreground'),         'blue',        'NoteBook foreground reaches the tab' );
    is ( $tab->cget ('-padx'),               9,             'NoteBook tabpadx reaches the tab' );
    is ( $tab->cget ('-pady'),               7,             'NoteBook tabpady reaches the tab' );
    is ( $nb->cget ('-slave'),               0,             'NoteBook slave configures' );
    is ( $nb->cget ('-ipadx'),               2,             'NoteBook ipadx configures' );
    is ( $nb->cget ('-ipady'),               3,             'NoteBook ipady configures' );

    my $page2 = $nb->add ( 'two', -label => 'Two' );
    my $tab2  = $nb->{_meta}{two}{tab};
    is ( $tab2->cget ('-background'), '#eeeeee', 'NoteBook new tab inherits inactivebackground' );
    is ( $tab2->cget ('-disabledforeground'),
        'gray', 'NoteBook new tab inherits disabledforeground' );
    is ( $tab2->cget ('-highlightcolor'),     'red', 'NoteBook new tab inherits focuscolor' );
    is ( font_name ( $tab2->cget ('-font') ), 'TkFixedFont', 'NoteBook new tab inherits font' );
    is ( $tab2->cget ('-foreground'),         'blue', 'NoteBook new tab inherits foreground' );
    is ( $tab2->cget ('-padx'),               9,      'NoteBook new tab inherits tabpadx' );
    is ( $tab2->cget ('-pady'),               7,      'NoteBook new tab inherits tabpady' );

    $nb->configure ( -dynamicgeometry => 1 );
    is ( $nb->cget ('-dynamicgeometry'), 1, 'NoteBook dynamicgeometry configures' );
    my $changed_row = option_row ( $nb, '-backpagecolor' );
    is ( $changed_row->[4], '#dddddd', 'NoteBook configure row reflects changed value' );
    $nb->configure ( -fg => 'green' );
    is ( $tab->cget ('-foreground'), 'green', 'NoteBook -fg alias reaches the tab' );
    $nb->destroy;
}

# 3. NoteBook constructor options and custom configure rows.
{
    my $nb = $mw->NoteBook (
        -backpagecolor      => '#f0f0f0',
        -disabledforeground => '#999999',
        -focuscolor         => 'navy',
        -font               => 'TkFixedFont',
        -inactivebackground => '#d0d0d0',
        -ipadx              => 1,
        -ipady              => 2,
        -slave              => 0,
        -tabpadx            => 4,
        -tabpady            => 3,
        -dynamicgeometry    => 1,
        -takefocus          => 0,
        -borderwidth        => 1,
        -relief             => 'groove',
    );
    is ( $nb->cget ('-backpagecolor'),      '#f0f0f0', 'NoteBook constructor backpagecolor' );
    is ( $nb->cget ('-disabledforeground'), '#999999', 'NoteBook constructor disabledforeground' );
    is ( $nb->cget ('-focuscolor'),         'navy',    'NoteBook constructor focuscolor' );
    is ( $nb->cget ('-font'),               'TkFixedFont', 'NoteBook constructor font' );
    is ( $nb->cget ('-inactivebackground'), '#d0d0d0', 'NoteBook constructor inactivebackground' );
    is ( $nb->cget ('-ipadx'),              1,         'NoteBook constructor ipadx' );
    is ( $nb->cget ('-ipady'),              2,         'NoteBook constructor ipady' );
    is ( $nb->cget ('-slave'),              0,         'NoteBook constructor slave' );
    is ( $nb->cget ('-tabpadx'),            4,         'NoteBook constructor tabpadx' );
    is ( $nb->cget ('-tabpady'),            3,         'NoteBook constructor tabpady' );
    is ( $nb->cget ('-dynamicgeometry'),    1,         'NoteBook constructor dynamicgeometry' );
    is ( $nb->cget ('-takefocus'),          0,         'NoteBook constructor takefocus' );
    is ( $nb->cget ('-borderwidth'),        1,         'NoteBook constructor borderwidth' );
    is ( $nb->cget ('-relief'),             'groove',  'NoteBook constructor relief' );

    $nb->add ( 'first', -label => 'First' );
    my $tab = $nb->{_meta}{first}{tab};
    is ( $nb->{_body}->cget ('-background'),
        '#f0f0f0', 'NoteBook constructor backpagecolor reaches body' );
    is ( $tab->cget ('-background'),
        '#d0d0d0', 'NoteBook constructor inactivebackground reaches tab' );
    is ( $tab->cget ('-disabledforeground'),
        '#999999', 'NoteBook constructor disabledforeground reaches tab' );
    is ( $tab->cget ('-highlightcolor'), 'navy', 'NoteBook constructor focuscolor reaches tab' );
    is ( font_name ( $tab->cget ('-font') ),
        'TkFixedFont', 'NoteBook constructor font reaches tab' );
    is ( $tab->cget ('-padx'), 4, 'NoteBook constructor tabpadx reaches tab' );
    is ( $tab->cget ('-pady'), 3, 'NoteBook constructor tabpady reaches tab' );

    my $rows = $nb->configure;
    my ($row) = grep { $_->[0] eq '-backpagecolor' } @{$rows};
    is ( $row->[4], '#f0f0f0', 'NoteBook configure list includes constructor value' );
    $nb->destroy;
}

# 4. NBFrame default colors/font and option forwarding parity.
{
    my $nb = $mw->NBFrame;
    is ( $nb->cget ('-backpagecolor'),      '#d9d9d9',       'NBFrame backpagecolor default' );
    is ( $nb->cget ('-disabledforeground'), '#a3a3a3',       'NBFrame disabledforeground default' );
    is ( $nb->cget ('-focuscolor'),         'Black',         'NBFrame focuscolor default' );
    is ( $nb->cget ('-font'),               'TkDefaultFont', 'NBFrame font default' );
    is ( $nb->cget ('-foreground'),         'Black',         'NBFrame foreground default' );
    is ( $nb->cget ('-inactivebackground'), '#c3c3c3',       'NBFrame inactivebackground default' );
    is ( $nb->cget ('-slave'),              1,               'NBFrame slave default' );
    is ( $nb->cget ('-tabpadx'),            6,               'NBFrame tabpadx default' );
    is ( $nb->cget ('-tabpady'),            5,               'NBFrame tabpady default' );
    is ( $nb->cget ('-takefocus'),          1,               'NBFrame takefocus default' );
    is ( $nb->{_body}->cget ('-background'),
        '#d9d9d9', 'NBFrame default body background follows backpagecolor' );

    my $page = $nb->add ( 'one', -label => 'One' );
    my $tab  = $nb->{_pages}{one}{tab};
    is ( $tab->cget ('-background'),         '#c3c3c3', 'NBFrame tab inactivebackground default' );
    is ( $tab->cget ('-foreground'),         'Black',   'NBFrame tab foreground default' );
    is ( $tab->cget ('-disabledforeground'), '#a3a3a3', 'NBFrame tab disabledforeground default' );
    is ( $tab->cget ('-highlightcolor'),     'Black',   'NBFrame tab focuscolor default' );
    is ( font_name ( $tab->cget ('-font') ), 'TkDefaultFont', 'NBFrame tab font default' );
    is ( $tab->cget ('-padx'),               6,               'NBFrame tab padx default' );
    is ( $tab->cget ('-pady'),               5,               'NBFrame tab pady default' );

    $nb->configure (
        -backpagecolor      => '#e0e0e0',
        -disabledforeground => 'gray',
        -focuscolor         => 'red',
        -font               => 'TkFixedFont',
        -foreground         => 'blue',
        -inactivebackground => '#eeeeee',
        -tabpadx            => 8,
        -tabpady            => 6,
    );
    is ( $nb->{_body}->cget ('-background'), '#e0e0e0', 'NBFrame backpagecolor configures body' );
    is ( $tab->cget ('-background'), '#eeeeee',      'NBFrame inactivebackground configures tab' );
    is ( $tab->cget ('-foreground'), 'blue',         'NBFrame foreground configures tab' );
    is ( $tab->cget ('-disabledforeground'), 'gray', 'NBFrame disabledforeground configures tab' );
    is ( $tab->cget ('-highlightcolor'),     'red',  'NBFrame focuscolor configures tab' );
    is ( font_name ( $tab->cget ('-font') ), 'TkFixedFont', 'NBFrame font configures tab' );
    is ( $tab->cget ('-padx'),               8,             'NBFrame tabpadx configures tab' );
    is ( $tab->cget ('-pady'),               6,             'NBFrame tabpady configures tab' );

    my $row = option_row ( $nb, '-font' );
    is ( $row->[4], 'TkFixedFont', 'NBFrame configure row reflects changed font' );
    $nb->destroy;
}

$mw->destroy;
done_testing ();
