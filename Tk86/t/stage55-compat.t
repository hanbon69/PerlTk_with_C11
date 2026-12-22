use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86                  ();
use Tk86::Text            ();
use Tk86::ROText          ();
use Tk86::TextUndo        ();
use Tk86::TextEdit        ();
use Tk86::ReindexedText   ();
use Tk86::ReindexedROText ();
use Tk86::TextList        ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my @text_meta = (
    [ '-autoseparators',      'autoSeparators',      'AutoSeparators',  1,             1 ],
    [ '-background',          'background',          'Background',      '#d9d9d9',     '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',     2,             2 ],
    [ '-cursor',              'cursor',              'Cursor',          'xterm',       'xterm' ],
    [ '-exportselection',     'exportSelection',     'ExportSelection', 1,             1 ],
    [ '-font',                'font',                'Font',            'Courier -12', '__FONT__' ],
    [ '-foreground',          'foreground',          'Foreground',      'Black',       'Black' ],
    [ '-height',              'height',              'Height',          24,            24 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  1,         1 ],
    [ '-insertbackground',    'insertBackground',    'Foreground',          'Black',   'Black' ],
    [ '-insertborderwidth',   'insertBorderWidth',   'BorderWidth',         0,         0 ],
    [ '-insertofftime',       'insertOffTime',       'OffTime',             300,       300 ],
    [ '-insertontime',        'insertOnTime',        'OnTime',              600,       600 ],
    [ '-insertwidth',         'insertWidth',         'InsertWidth',         2,         2 ],
    [ '-maxundo',             'maxUndo',             'MaxUndo',             0,         0 ],
    [ '-padx',                'padX',                'Pad',                 1,         1 ],
    [ '-pady',                'padY',                'Pad',                 1,         1 ],
    [ '-relief',              'relief',              'Relief',              'sunken',  'sunken' ],
    [ '-selectbackground',    'selectBackground',    'Foreground',          '#c3c3c3', '#c3c3c3' ],
    [ '-selectborderwidth',   'selectBorderWidth',   'BorderWidth',         1,         1 ],
    [ '-selectforeground',    'selectForeground',    'Background',          'Black',   'Black' ],
    [ '-setgrid',             'setGrid',             'SetGrid',             0,         0 ],
    [ '-spacing1',            'spacing1',            'Spacing',             0,         0 ],
    [ '-spacing2',            'spacing2',            'Spacing',             0,         0 ],
    [ '-spacing3',            'spacing3',            'Spacing',             0,         0 ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-tabs',                'tabs',                'Tabs',                '',        undef ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           undef,     '' ],
    [ '-undo',                'undo',                'Undo',                0,         0 ],
    [ '-width',               'width',               'Width',               80,        80 ],
    [ '-wrap',                'wrap',                'Wrap',                'char',    'char' ],
    [ '-xscrollcommand',      'xScrollCommand',      'ScrollCommand',       '',        undef ],
    [ '-yscrollcommand',      'yScrollCommand',      'ScrollCommand',       '',        undef ],
);

my @reindex_meta = (
    [ '-linestart',    'lineStart',    'LineStart',    0,     0 ],
    [ '-toindexcmd',   'toIndexCmd',   'ToIndexCmd',   undef, undef ],
    [ '-fromindexcmd', 'fromIndexCmd', 'FromIndexCmd', undef, undef ],
);

sub override_meta {
    my ( $meta, %override ) = @_;
    my @out;
    for my $spec ( @{$meta} ) {
        my $option = $spec->[0];
        push @out, exists $override{$option} ? $override{$option} : $spec;
    }
    for my $option ( sort keys %override ) {
        next if grep { $_->[0] eq $option } @out;
        push @out, $override{$option};
    }
    return \@out;
}

my $ro_override = {
    '-background' => [ '-background', undef, undef, undef, '#d9d9d9' ],
    '-foreground' => [ '-foreground', undef, undef, undef, 'Black' ],
};
my @rotext_meta     = @{ override_meta ( \@text_meta, %{$ro_override} ) };
my @ro_reindex_meta = @{
    override_meta ( \@rotext_meta,
        '-state' => [ '-state', 'state', 'State', 'normal', 'disabled' ] )
};
push @ro_reindex_meta, @reindex_meta;

my $textlist_override = {
    '-background'       => [ '-background', undef, undef, undef, '#d9d9d9' ],
    '-foreground'       => [ '-foreground', undef, undef, undef, 'Black' ],
    '-selectforeground' =>
        [ '-selectforeground', 'selectForeground', 'Background', 'Black', 'Black' ],
    '-takefocus'   => [ '-takefocus',   'takeFocus',  'TakeFocus',  1,        1 ],
    '-spacing3'    => [ '-spacing3',    undef,        undef,        3,        3 ],
    '-insertwidth' => [ '-insertwidth', undef,        undef,        0,        0 ],
    '-selectmode'  => [ '-selectmode',  'selectMode', 'SelectMode', 'browse', 'browse' ],
};
my @textlist_meta = @{ override_meta ( \@text_meta, %{$textlist_override} ) };
push @textlist_meta, @reindex_meta;

my @text_aliases = (
    [ '-bd', 'borderWidth', 'BorderWidth', '-borderwidth' ],
    [ '-bg', 'background',  'Background',  '-background' ],
    [ '-fg', 'foreground',  'Foreground',  '-foreground' ],
);

sub check_row_values {
    my ( $row, $spec, $label, $widget ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,  "$label $option row option" );
    is ( $row->[1], $db,      "$label $option database name" );
    is ( $row->[2], $class,   "$label $option class name" );
    is ( $row->[3], $default, "$label $option row default" );
    if ( defined($current) && $current =~ /\A__FONT__(?::(.*))?\z/ ) {
        my $font_name = defined($1) ? $1 : $default;
        is ( ref( $row->[4] ),    'Tk86::Font', "$label $option row current font object" );
        is ( scalar( $row->[4] ), $font_name,   "$label $option row current font string" );
    }
    else {
        is ( $row->[4], $current, "$label $option row current" );
    }
}

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

sub check_configure_shape {
    my ( $widget, $label ) = @_;
    my $rows = $widget->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, "$label configure rows all have five fields" );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, "$label configure option names are unique" );
    return row_map ($widget);
}

sub check_aliases {
    my ( $widget, $label ) = @_;
    my $map = row_map ($widget);
    for my $alias (@text_aliases) {
        my ( $short, $db, $class, $long ) = @{$alias};
        is ( $widget->cget ($short), $widget->cget ($long), "$label cget $short alias" );
        my $short_row = $widget->configure ($short);
        my $long_row  = $widget->configure ($long);
        for my $index ( 0 .. 4 ) {
            is ( $short_row->[$index], $long_row->[$index],
                "$label configure $short field $index resolves canonical" );
        }
        ok ( exists $map->{$short}, "$label configure exposes $short" );
        my $row = $map->{$short};
        is ( $row->[0], $short, "$label list $short option" );
        for my $index ( 1 .. 4 ) {
            is (
                $row->[$index],
                $map->{$long}->[$index],
                "$label list $short field $index matches canonical"
            );
        }
    }
    return;
}

sub check_widget_defaults {
    my ( $widget, $meta, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        if ( defined($current) && $current eq '__FONT__' ) {
            is ( ref( $widget->cget ($option) ), 'Tk86::Font', "$label cget $option font object" );
            is ( scalar( $widget->cget ($option) ), $default,  "$label cget $option font name" );
        }
        else {
            is ( $widget->cget ($option), $current, "$label cget $option" );
        }
        my $row = $widget->configure ($option);
        check_row_values ( $row, $spec, "$label query", $widget );
    }
    my $map = check_configure_shape ( $widget, $label );
    for my $spec ( @{$meta} ) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "$label configure exposes $option" );
        check_row_values ( $map->{$option}, $spec, "$label list", $widget );
    }
    for my $option (
        qw(-blockcursor -endline -inactiveselectbackground -insertunfocussed -startline -tabstyle))
    {
        ok ( exists $map->{$option}, "$label configure exposes Tk 8.6 $option" );
        is ( scalar( @{ $map->{$option} } ), 5, "$label $option row has five fields" );
    }
    check_aliases ( $widget, $label );
    return;
}

sub check_widget_current {
    my ( $widget, $expected, $label ) = @_;
    for my $option ( sort keys %{$expected} ) {
        my $want = $expected->{$option};
        if ( $option eq '-font' ) {
            is ( ref( $widget->cget ($option) ), 'Tk86::Font', "$label cget $option font object" );
            is ( scalar( $widget->cget ($option) ), $want,     "$label cget $option font name" );
            my $row = $widget->configure ($option);
            is ( ref( $row->[4] ),    'Tk86::Font', "$label row $option font object" );
            is ( scalar( $row->[4] ), $want,        "$label row $option font name" );
        }
        else {
            my $row = $widget->configure ($option);
            is ( $widget->cget ($option), $want, "$label cget $option" );
            is ( $row->[4],               $want, "$label row $option current" );
        }
    }
    return;
}

sub check_row_defaults {
    my ( $widget, $meta, $label ) = @_;
    for my $spec ( @{$meta} ) {
        my $row = $widget->configure ( $spec->[0] );
        is ( $row->[3], $spec->[3], "$label $spec->[0] row default stays" );
    }
    return;
}

my @families = (
    [ 'ROText',          \@rotext_meta,                 sub { $mw->ROText (@_) } ],
    [ 'TextUndo',        \@text_meta,                   sub { $mw->TextUndo (@_) } ],
    [ 'TextEdit',        \@text_meta,                   sub { $mw->TextEdit (@_) } ],
    [ 'ReindexedText',   [ @text_meta, @reindex_meta ], sub { $mw->ReindexedText (@_) } ],
    [ 'ReindexedROText', \@ro_reindex_meta,             sub { $mw->ReindexedROText (@_) } ],
    [ 'TextList',        \@textlist_meta,               sub { $mw->TextList (@_) } ],
);

# 1. Text-derived widgets inherit Tk 8.4 defaults and option metadata.
for my $family (@families) {
    my ( $name, $meta, $make ) = @{$family};
    my $widget = $make-> ();
    isa_ok ( $widget, "Tk86::$name" );
    check_widget_defaults ( $widget, $meta, $name );
    $widget->destroy;
}

# 2. Text-derived constructor, configure, aliases, and empty normalization.
for my $family (@families) {
    my ( $name, $meta, $make ) = @{$family};
    my $widget = $make-> (
        -autoseparators      => 0,
        -background          => '#101010',
        -borderwidth         => 4,
        -cursor              => 'hand2',
        -exportselection     => 0,
        -font                => 'Courier 12',
        -foreground          => '#202020',
        -height              => 10,
        -highlightbackground => '#303030',
        -highlightcolor      => '#404040',
        -highlightthickness  => 2,
        -insertbackground    => '#505050',
        -insertborderwidth   => 1,
        -insertofftime       => 400,
        -insertontime        => 700,
        -insertwidth         => 3,
        -maxundo             => 10,
        -padx                => 3,
        -pady                => 4,
        -relief              => 'raised',
        -selectbackground    => '#606060',
        -selectborderwidth   => 2,
        -selectforeground    => '#707070',
        -setgrid             => 1,
        -spacing1            => 2,
        -spacing2            => 3,
        -spacing3            => 4,
        -state               => 'disabled',
        -takefocus           => 1,
        -undo                => 1,
        -width               => 40,
        -wrap                => 'word',
    );
    check_widget_current (
        $widget,
        {
            '-autoseparators'      => 0,
            '-background'          => '#101010',
            '-borderwidth'         => 4,
            '-cursor'              => 'hand2',
            '-exportselection'     => 0,
            '-font'                => 'Courier 12',
            '-foreground'          => '#202020',
            '-height'              => 10,
            '-highlightbackground' => '#303030',
            '-highlightcolor'      => '#404040',
            '-highlightthickness'  => 2,
            '-insertbackground'    => '#505050',
            '-insertborderwidth'   => 1,
            '-insertofftime'       => 400,
            '-insertontime'        => 700,
            '-insertwidth'         => 3,
            '-maxundo'             => 10,
            '-padx'                => 3,
            '-pady'                => 4,
            '-relief'              => 'raised',
            '-selectbackground'    => '#606060',
            '-selectborderwidth'   => 2,
            '-selectforeground'    => '#707070',
            '-setgrid'             => 1,
            '-spacing1'            => 2,
            '-spacing2'            => 3,
            '-spacing3'            => 4,
            '-state'               => 'disabled',
            '-tabs'                => undef,
            '-takefocus'           => 1,
            '-undo'                => 1,
            '-width'               => 40,
            '-wrap'                => 'word',
            '-xscrollcommand'      => undef,
            '-yscrollcommand'      => undef,
        },
        "$name constructor"
    );
    check_configure_shape ( $widget, "$name constructor" );
    check_row_defaults    ( $widget, $meta, "$name constructor" );

    $widget->configure (
        -autoseparators      => 1,
        -background          => '#111111',
        -borderwidth         => 3,
        -cursor              => 'watch',
        -exportselection     => 1,
        -font                => 'Helvetica 14',
        -foreground          => '#222222',
        -height              => 12,
        -highlightbackground => '#333333',
        -highlightcolor      => '#444444',
        -highlightthickness  => 1,
        -insertbackground    => '#555555',
        -insertborderwidth   => 0,
        -insertofftime       => 500,
        -insertontime        => 800,
        -insertwidth         => 4,
        -maxundo             => 20,
        -padx                => 2,
        -pady                => 3,
        -relief              => 'sunken',
        -selectbackground    => '#666666',
        -selectborderwidth   => 3,
        -selectforeground    => '#777777',
        -setgrid             => 0,
        -spacing1            => 3,
        -spacing2            => 4,
        -spacing3            => 5,
        -state               => 'normal',
        -takefocus           => 0,
        -undo                => 0,
        -width               => 50,
        -wrap                => 'none',
    );
    check_widget_current (
        $widget,
        {
            '-autoseparators'      => 1,
            '-background'          => '#111111',
            '-borderwidth'         => 3,
            '-cursor'              => 'watch',
            '-exportselection'     => 1,
            '-font'                => 'Helvetica 14',
            '-foreground'          => '#222222',
            '-height'              => 12,
            '-highlightbackground' => '#333333',
            '-highlightcolor'      => '#444444',
            '-highlightthickness'  => 1,
            '-insertbackground'    => '#555555',
            '-insertborderwidth'   => 0,
            '-insertofftime'       => 500,
            '-insertontime'        => 800,
            '-insertwidth'         => 4,
            '-maxundo'             => 20,
            '-padx'                => 2,
            '-pady'                => 3,
            '-relief'              => 'sunken',
            '-selectbackground'    => '#666666',
            '-selectborderwidth'   => 3,
            '-selectforeground'    => '#777777',
            '-setgrid'             => 0,
            '-spacing1'            => 3,
            '-spacing2'            => 4,
            '-spacing3'            => 5,
            '-state'               => 'normal',
            '-tabs'                => undef,
            '-takefocus'           => 0,
            '-undo'                => 0,
            '-width'               => 50,
            '-wrap'                => 'none',
            '-xscrollcommand'      => undef,
            '-yscrollcommand'      => undef,
        },
        "$name configured"
    );
    check_configure_shape ( $widget, "$name configured" );
    check_row_defaults    ( $widget, $meta, "$name configured" );

    $widget->configure (
        -tabs           => '',
        -xscrollcommand => '',
        -yscrollcommand => '',
    );
    for my $option (qw(-tabs -xscrollcommand -yscrollcommand)) {
        is ( $widget->cget ($option),           undef, "$name empty $option becomes undef" );
        is ( $widget->configure ($option)->[4], undef, "$name $option row current undef" );
    }
    $widget->configure ( -takefocus => '' );
    is ( $widget->cget ('-takefocus'), '', "$name empty takefocus stays empty string" );
    $widget->destroy;
}

# 3. Text-derived widget aliases in constructor and configure.
for my $family (@families) {
    my ( $name, $meta, $make ) = @{$family};
    my $widget = $make-> ( -bd => 4, -bg => '#123456', -fg => '#654321' );
    is ( $widget->cget ('-borderwidth'), 4,         "$name constructor bd updates borderwidth" );
    is ( $widget->cget ('-bd'),          4,         "$name constructor bd cget" );
    is ( $widget->cget ('-background'),  '#123456', "$name constructor bg updates background" );
    is ( $widget->cget ('-bg'),          '#123456', "$name constructor bg cget" );
    is ( $widget->cget ('-foreground'),  '#654321', "$name constructor fg updates foreground" );
    is ( $widget->cget ('-fg'),          '#654321', "$name constructor fg cget" );
    my $map = check_configure_shape ( $widget, "$name aliases" );
    is ( $map->{'-bd'}->[4], 4,         "$name constructor list bd current" );
    is ( $map->{'-bg'}->[4], '#123456', "$name constructor list bg current" );
    is ( $map->{'-fg'}->[4], '#654321', "$name constructor list fg current" );
    is ( $widget->configure ('-bd')->[0],
        '-borderwidth', "$name configure -bd query resolves canonical option" );
    is ( $widget->configure ('-bg')->[0],
        '-background', "$name configure -bg query resolves canonical option" );
    is ( $widget->configure ('-fg')->[0],
        '-foreground', "$name configure -fg query resolves canonical option" );
    check_aliases ( $widget, $name );

    $widget->configure ( -bd => 5, -bg => '#223344', -fg => '#556677' );
    is ( $widget->cget ('-borderwidth'), 5,         "$name configure bd updates borderwidth" );
    is ( $widget->cget ('-bd'),          5,         "$name configure bd cget" );
    is ( $widget->cget ('-background'),  '#223344', "$name configure bg updates background" );
    is ( $widget->cget ('-bg'),          '#223344', "$name configure bg cget" );
    is ( $widget->cget ('-foreground'),  '#556677', "$name configure fg updates foreground" );
    is ( $widget->cget ('-fg'),          '#556677', "$name configure fg cget" );
    $map = row_map ($widget);
    is ( $map->{'-bd'}->[4], 5,         "$name configured list bd current" );
    is ( $map->{'-bg'}->[4], '#223344', "$name configured list bg current" );
    is ( $map->{'-fg'}->[4], '#556677', "$name configured list fg current" );
    $widget->destroy;
}

# 4. ReindexedText/ReindexedROText/TextList custom options and TextList defaults.
{
    for my $entry (
        [ 'ReindexedText',   sub { $mw->ReindexedText (@_) } ],
        [ 'ReindexedROText', sub { $mw->ReindexedROText (@_) } ],
        [ 'TextList',        sub { $mw->TextList (@_) } ],
        )
    {
        my ( $name, $make ) = @{$entry};
        my $widget = $make-> (
            -linestart    => 7,
            -toindexcmd   => sub { return $_[0] },
            -fromindexcmd => sub { return $_[0] },
        );
        is ( $widget->cget ('-linestart'), 7, "$name constructor linestart" );
        ok ( ref( $widget->cget ('-toindexcmd') ) eq 'CODE',   "$name constructor toindexcmd" );
        ok ( ref( $widget->cget ('-fromindexcmd') ) eq 'CODE', "$name constructor fromindexcmd" );
        is ( $widget->configure ('-linestart')->[4], 7, "$name linestart row current" );
        ok ( ref( $widget->configure ('-toindexcmd')->[4] ) eq 'CODE',
            "$name toindexcmd row current" );
        ok ( ref( $widget->configure ('-fromindexcmd')->[4] ) eq 'CODE',
            "$name fromindexcmd row current" );
        $widget->configure (
            -linestart    => 3,
            -toindexcmd   => undef,
            -fromindexcmd => undef,
        );
        is ( $widget->cget ('-linestart'),            3,     "$name configure linestart" );
        is ( $widget->cget ('-toindexcmd'),           undef, "$name configure toindexcmd undef" );
        is ( $widget->cget ('-fromindexcmd'),         undef, "$name configure fromindexcmd undef" );
        is ( $widget->configure ('-toindexcmd')->[4], undef, "$name toindexcmd row undef" );
        is ( $widget->configure ('-fromindexcmd')->[4], undef, "$name fromindexcmd row undef" );
        $widget->destroy;
    }

    my $list = $mw->TextList;
    is ( $list->cget ('-selectmode'),       'browse',      'TextList selectmode default' );
    is ( $list->cget ('-foreground'),       'Black',       'TextList foreground default' );
    is ( $list->cget ('-selectforeground'), 'Black',       'TextList selectforeground default' );
    is ( scalar( $list->cget ('-font') ),   'Courier -12', 'TextList font default' );
    $list->configure ( -selectmode => 'extended' );
    is ( $list->cget ('-selectmode'),           'extended', 'TextList configure selectmode' );
    is ( $list->configure ('-selectmode')->[4], 'extended', 'TextList selectmode row current' );
    $list->destroy;
}

$mw->destroy;
done_testing ();
