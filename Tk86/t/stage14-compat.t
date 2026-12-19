use v5.44;
use utf8;
use Test::More;
use File::Temp qw(tempdir);
use Tk86::MainWindow;
use Tk86 ();
use Tk86::Callback;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub option_rows {
    my ($widget) = @_;
    my $rows = $widget->configure;
    return unless ref($rows) eq 'ARRAY';
    return $rows;
}

sub row_map {
    my ($rows) = @_;
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. Core synonym alias rows are exposed with five fields and unique names.
{
    my @factories = (
        [ 'Button',      sub { $mw->Button } ],
        [ 'Checkbutton', sub { $mw->Checkbutton } ],
        [ 'Entry',       sub { $mw->Entry } ],
        [ 'Frame',       sub { $mw->Frame } ],
        [ 'Canvas',      sub { $mw->Canvas } ],
        [ 'Label',       sub { $mw->Label } ],
        [ 'Labelframe',  sub { $mw->Labelframe } ],
        [ 'Listbox',     sub { $mw->Listbox } ],
        [ 'Menu',        sub { $mw->Menu } ],
        [ 'Menubutton',  sub { $mw->Menubutton } ],
        [ 'Message',     sub { $mw->Message } ],
        [ 'Panedwindow', sub { $mw->Panedwindow } ],
        [ 'Radiobutton', sub { $mw->Radiobutton } ],
        [ 'Scale',       sub { $mw->Scale } ],
        [ 'Scrollbar',   sub { $mw->Scrollbar } ],
        [ 'Spinbox',     sub { $mw->Spinbox } ],
        [ 'Text',        sub { $mw->Text } ],
        [ 'Toplevel',    sub { $mw->Toplevel } ],
    );
    for my $factory (@factories) {
        my ( $name, $make ) = @{$factory};
        my $widget = $make-> ();
        my $rows   = option_rows ($widget);
        ok ( ref($rows) eq 'ARRAY', "$name configure returns rows" ) or next;
        my @bad = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
        is ( scalar(@bad), 0, "$name configure rows all have five fields" );
        my %seen;
        my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
        is ( scalar(@dups), 0, "$name configure option names are unique" );
        my $map = row_map ($rows);

        for my $alias (qw(-bd -bg)) {
            ok ( exists $map->{$alias}, "$name exposes $alias alias row" );
            my $row = $map->{$alias};
            is ( ref($row),         'ARRAY', "$name $alias row is an array ref" );
            is ( scalar( @{$row} ), 5,       "$name $alias row has five fields" );
        }
        my %no_fg = map { $_ => 1 } qw(Canvas Panedwindow Scrollbar);
        if ( !$no_fg{$name} ) {
            ok ( exists $map->{-fg}, "$name exposes -fg alias row" );
            is ( scalar( @{ $map->{-fg} } ), 5, "$name -fg row has five fields" );
            ok ( exists $map->{-foreground}, "$name exposes -foreground row" );
        }
        if ( $name eq 'Entry' || $name eq 'Spinbox' ) {
            for my $alias (qw(-vcmd -invcmd)) {
                ok ( exists $map->{$alias}, "$name exposes $alias alias row" );
                is ( scalar( @{ $map->{$alias} } ), 5, "$name $alias row has five fields" );
            }
        }
        my $single = $widget->configure ('-bd');
        is ( ref($single),         'ARRAY', "$name configure -bd query works" );
        is ( scalar( @{$single} ), 5,       "$name configure -bd query has five fields" );
        is ( $single->[0], '-borderwidth',  "$name configure -bd resolves the canonical option" );
        $widget->destroy;
    }
}

# 2. Alias configure/cget behavior for core options.
{
    my $button = $mw->Button ( -bd => 3, -bg => '#112233', -fg => '#445566' );
    is ( $button->cget ('-borderwidth'), 3,         'Button -bd configures borderwidth' );
    is ( $button->cget ('-background'),  '#112233', 'Button -bg configures background' );
    is ( $button->cget ('-foreground'),  '#445566', 'Button -fg configures foreground' );
    $button->configure ( -bd => 5, -bg => '#223344', -fg => '#556677' );
    is ( $button->cget ('-borderwidth'), 5,         'Button -bd reconfigures borderwidth' );
    is ( $button->cget ('-background'),  '#223344', 'Button -bg reconfigures background' );
    is ( $button->cget ('-foreground'),  '#556677', 'Button -fg reconfigures foreground' );
    $button->destroy;

    my $entry = $mw->Entry;
    is ( $entry->cget ('-validatecommand'), undef, 'Entry validatecommand defaults to undef' );
    is ( $entry->cget ('-invalidcommand'),  undef, 'Entry invalidcommand cget defaults to undef' );
    is ( $entry->cget ('-vcmd'),            undef, 'Entry vcmd defaults to undef' );
    is ( $entry->cget ('-invcmd'),          undef, 'Entry invcmd defaults to undef' );
    my $vr = $entry->configure ('-validatecommand');
    is ( $vr->[3], undef, 'Entry validatecommand row default is undef' );
    is ( $vr->[4], undef, 'Entry validatecommand row value is undef' );
    my $ir = $entry->configure ('-invalidcommand');
    is ( $ir->[3], '',    'Entry invalidcommand row default is empty string' );
    is ( $ir->[4], undef, 'Entry invalidcommand row value is undef' );
    my $aq = $entry->configure ('-vcmd');
    is ( $aq->[0], '-validatecommand', 'Entry configure -vcmd resolves validatecommand' );
    is ( $aq->[4], undef,              'Entry configure -vcmd value is undef' );

    my $valid;
    $entry->configure ( -vcmd => sub { $valid = $_[0]; return 1 } );
    isa_ok ( $entry->cget ('-vcmd'), 'Tk86::Callback', 'Entry -vcmd stores a callback' );
    isa_ok ( $entry->cget ('-validatecommand'),
        'Tk86::Callback', 'Entry -vcmd aliases validatecommand' );
    $valid = 0;
    $entry->configure ( -invalidcommand => sub { $valid = 2 } );
    isa_ok ( $entry->cget ('-invcmd'),
        'Tk86::Callback', 'Entry -invalidcommand visible via -invcmd' );

    my $spin = $mw->Spinbox;
    is ( $spin->cget ('-validatecommand'), undef, 'Spinbox validatecommand defaults to undef' );
    is ( $spin->cget ('-invcmd'),          undef, 'Spinbox invcmd defaults to undef' );
    my $srows = row_map ( option_rows ($spin) );
    ok ( exists $srows->{-vcmd} && scalar( @{ $srows->{-vcmd} } ) == 5,
        'Spinbox full configure exposes -vcmd row' );
    ok ( exists $srows->{-invcmd} && scalar( @{ $srows->{-invcmd} } ) == 5,
        'Spinbox full configure exposes -invcmd row' );
    $spin->destroy;
    $entry->destroy;
}

# 3. Frame and Labelframe foreground and label options.
{
    my $frame = $mw->Frame;
    is ( $frame->cget ('-foreground'), '#000000', 'Frame foreground has a default' );
    is ( $frame->cget ('-fg'),         '#000000', 'Frame fg aliases foreground' );
    $frame->configure ( -foreground => '#123456' );
    is ( $frame->cget ('-foreground'), '#123456', 'Frame configure foreground' );
    is ( $frame->cget ('-fg'),         '#123456', 'Frame fg follows foreground' );
    my $fq = $frame->configure ('-fg');
    is ( $fq->[0], '-fg',     'Frame configure -fg query names alias' );
    is ( $fq->[4], '#123456', 'Frame configure -fg query value' );
    $frame->configure ( -fg => '#654321' );
    is ( $frame->cget ('-foreground'), '#654321', 'Frame -fg configures foreground' );

    my $font_frame = $mw->Frame ( -label => 'Fancy', -labelFont => '-family Courier' );
    is ( $font_frame->cget ('-label'), 'Fancy', 'Frame constructor delegates label' );
    isa_ok ( $font_frame->cget ('-labelFont'),
        'Tk86::Font', 'Frame constructor delegates labelFont' );
    $font_frame->configure ( -labelForeground => '#abcdef' );
    is ( $font_frame->Subwidget ('label')->cget ('-foreground'),
        '#abcdef', 'Frame configure delegates label options' );
    $font_frame->destroy;
    $frame->destroy;

    my $label_frame = $mw->Labelframe ( -label => 'Caption' );
    is ( $label_frame->cget ('-label'), 'Caption', 'Labelframe -label is accepted' );
    is ( $label_frame->cget ('-text'),  '',        'Labelframe native text remains separate' );
    my $label_widget = $label_frame->Subwidget ('label');
    isa_ok ( $label_widget, 'Tk86::Label', 'Labelframe -label creates a label child' );
    like ( $label_widget->PathName, qr/\.labelframe\d*\.label\z/,
        'Labelframe label uses the legacy child suffix' );
    is ( $label_widget->cget ('-text'), 'Caption', 'Labelframe label child receives text' );
    ok ( scalar( $label_frame->cget ('-labelPack') ), 'Labelframe labelPack reports packing' );
    $label_frame->configure ( -label => 'Changed' );
    is ( $label_frame->cget ('-label'), 'Changed', 'Labelframe configure updates label' );
    my $lftext = 'Native';
    my $native = $mw->Labelframe ( -label => 'Child', -text => $lftext );
    is ( $native->cget ('-label'), 'Child',  'Labelframe label child option' );
    is ( $native->cget ('-text'),  'Native', 'Labelframe native text option' );
    my $lfvar = 'Value';
    $native->configure ( -labelVariable => \$lfvar );
    ok ( $native->cget ('-labelVariable') == \$lfvar, 'Labelframe labelVariable stores reference' );
    $native->configure ( -foreground => '#334455' );
    is ( $native->cget ('-foreground'), '#334455', 'Labelframe native foreground configures' );
    is ( $native->cget ('-fg'),         '#334455', 'Labelframe fg follows foreground' );
    my $lmap = row_map ( option_rows ($native) );

    for my $option (qw(-label -labelPack -labelVariable -fg -foreground)) {
        ok ( exists $lmap->{$option}, "Labelframe configure exposes $option" );
    }
    $native->destroy;
    $label_frame->destroy;
}

# 4. Toplevel title, foreground, and Wm popup options.
{
    my $top = $mw->Toplevel;
    is ( $top->cget ('-title'), 'Toplevel', 'Toplevel default title is its class' );
    is ( $top->title,           'Toplevel', 'Toplevel wm title default matches' );
    my $top_map = row_map ( option_rows ($top) );
    for my $option (qw(-title -foreground -fg -overanchor -popanchor -popover)) {
        ok ( exists $top_map->{$option}, "Toplevel configure exposes $option" );
    }
    $top->destroy;

    my $popup = $mw->Toplevel (
        -title      => 'Initial',
        -foreground => '#102030',
        -popover    => 'cursor',
        -popanchor  => 'nw',
        -overanchor => 'se',
    );
    is ( $popup->cget ('-title'),      'Initial', 'Toplevel constructor title' );
    is ( $popup->title,                'Initial', 'Toplevel constructor updates wm title' );
    is ( $popup->cget ('-foreground'), '#102030', 'Toplevel constructor foreground' );
    is ( $popup->cget ('-fg'),         '#102030', 'Toplevel constructor fg alias' );
    is ( $popup->cget ('-popover'),    'cursor',  'Toplevel constructor popover' );
    is ( $popup->cget ('-popanchor'),  'nw',      'Toplevel constructor popanchor' );
    is ( $popup->cget ('-overanchor'), 'se',      'Toplevel constructor overanchor' );
    $popup->configure ( -title => 'Renamed', -fg => '#405060' );
    is ( $popup->cget ('-title'),      'Renamed', 'Toplevel configure title' );
    is ( $popup->title,                'Renamed', 'Toplevel configure updates wm title' );
    is ( $popup->cget ('-foreground'), '#405060', 'Toplevel configure fg updates foreground' );
    $popup->configure ( -popover => 'cursor', -popanchor => 'c', -overanchor => 'n' );
    is ( $popup->cget ('-popover'),    'cursor', 'Toplevel popover reconfigures' );
    is ( $popup->cget ('-popanchor'),  'c',      'Toplevel popanchor reconfigures' );
    is ( $popup->cget ('-overanchor'), 'n',      'Toplevel overanchor reconfigures' );
    my $title_query = $popup->configure ('-title');
    is ( $title_query->[0], '-title',  'Toplevel configure -title query option' );
    is ( $title_query->[4], 'Renamed', 'Toplevel configure -title query value' );
    $popup->destroy;

    $mw->title     ('Main Title');
    $mw->configure ( -foreground => '#111111' );
    is ( $mw->cget ('-title'), 'Main Title', 'MainWindow title option' );
    is ( $mw->cget ('-fg'),    '#111111',    'MainWindow foreground option' );
    $mw->configure ( -title => 'Main Renamed', -foreground => '#222222' );
    is ( $mw->title,                'Main Renamed', 'MainWindow configure title' );
    is ( $mw->cget ('-foreground'), '#222222',      'MainWindow configure foreground' );
    my $main_map = row_map ( option_rows ($mw) );
    ok ( exists $main_map->{-title},      'MainWindow configure exposes -title' );
    ok ( exists $main_map->{-foreground}, 'MainWindow configure exposes -foreground' );
}

# 5. Menu popup anchor options.
{
    my $menu = $mw->Menu (
        -tearoff    => 0,
        -popover    => 'cursor',
        -popanchor  => 'sw',
        -overanchor => 'ne',
    );
    is ( $menu->cget ('-popover'),    'cursor', 'Menu constructor popover' );
    is ( $menu->cget ('-popanchor'),  'sw',     'Menu constructor popanchor' );
    is ( $menu->cget ('-overanchor'), 'ne',     'Menu constructor overanchor' );
    $menu->configure ( -popover => $mw, -popanchor => 'n', -overanchor => 's' );
    is ( $menu->cget ('-popover'),    $mw, 'Menu configure popover accepts widget' );
    is ( $menu->cget ('-popanchor'),  'n', 'Menu configure popanchor' );
    is ( $menu->cget ('-overanchor'), 's', 'Menu configure overanchor' );
    my $map = row_map ( option_rows ($menu) );

    for my $option (qw(-popover -popanchor -overanchor -fg -foreground -title)) {
        ok ( exists $map->{$option}, "Menu configure exposes $option" );
    }
    my $q = $menu->configure ('-popover');
    is ( $q->[0], '-popover', 'Menu configure -popover query' );
    $menu->destroy;
}

# 6. Canvas legacy options and inherited ProgressBar exposure.
{
    my $canvas = $mw->Canvas;
    is ( $canvas->cget ('-activegroup'),  0,     'Canvas activegroup default' );
    is ( $canvas->cget ('-tile'),         undef, 'Canvas tile default undef' );
    is ( $canvas->cget ('-disabledtile'), undef, 'Canvas disabledtile default undef' );
    $canvas->configure ( -activegroup => 1, -tile => 'gray75', -disabledtile => 'gray50' );
    is ( $canvas->cget ('-activegroup'),  1,        'Canvas activegroup configures' );
    is ( $canvas->cget ('-tile'),         'gray75', 'Canvas tile configures' );
    is ( $canvas->cget ('-disabledtile'), 'gray50', 'Canvas disabledtile configures' );
    my $cmap = row_map ( option_rows ($canvas) );

    for my $option (qw(-activegroup -tile -disabledtile -bd -bg)) {
        ok ( exists $cmap->{$option}, "Canvas configure exposes $option" );
    }
    my $q = $canvas->configure ('-tile');
    is ( $q->[0], '-tile',  'Canvas configure single legacy query option' );
    is ( $q->[4], 'gray75', 'Canvas configure single legacy query value' );
    my $bdq = $canvas->configure ('-bd');
    is ( $bdq->[0], '-borderwidth', 'Canvas configure -bd query resolves borderwidth' );
    $canvas->destroy;

    my $bar = $mw->ProgressBar ( -fg => 'red' );
    is ( $bar->cget ('-foreground'), 'red', 'ProgressBar foreground option' );
    my $bmap = row_map ( option_rows ($bar) );
    for my $option (qw(-foreground -fg -activegroup -tile -disabledtile)) {
        ok ( exists $bmap->{$option}, "ProgressBar configure exposes $option" );
    }
    $bar->configure ( -activegroup => 1, -tile => 'gray75' );
    is ( $bar->cget ('-activegroup'), 1,        'ProgressBar activegroup via Canvas legacy' );
    is ( $bar->cget ('-tile'),        'gray75', 'ProgressBar tile via Canvas legacy' );
    $bar->destroy;
}

# 7. ColorSelect, ColorEditor, and legacy high-level options.
{
    my $select = $mw->ColorSelect;
    is ( $select->cget ('-fg'),         '#000000', 'ColorSelect fg default' );
    is ( $select->cget ('-foreground'), '#000000', 'ColorSelect foreground default' );
    $select->configure ( -fg => '#aabbcc' );
    is ( $select->cget ('-foreground'), '#aabbcc', 'ColorSelect -fg configures foreground' );
    my $smap = row_map ( option_rows ($select) );
    for my $option (qw(-fg -foreground -initialcolor -color)) {
        ok ( exists $smap->{$option}, "ColorSelect configure exposes $option" );
    }
    $select->destroy;

    my $editor = $mw->ColorEditor ( -initialcolor => '#112233' );
    is ( $editor->cget ('-initialcolor'), '#112233', 'ColorEditor initialcolor option' );
    is ( $editor->cget ('-color'),        '#112233', 'ColorEditor initialcolor aliases color' );
    $editor->configure ( -initialcolor => '#445566' );
    is ( $editor->cget ('-initialcolor'), '#445566', 'ColorEditor configure initialcolor' );
    is ( $editor->cget ('-color'),        '#445566', 'ColorEditor configure updates color' );
    my $emap = row_map ( option_rows ($editor) );
    for my $option (qw(-initialcolor -fg -foreground -title)) {
        ok ( exists $emap->{$option}, "ColorEditor configure exposes $option" );
    }
    $editor->destroy;
}

# 8. LabEntry label option delegation (constructor, configure, cget, queries).
{
    my @delegated = qw(
        -labelActivebackground -labelActiveforeground -labelAnchor -labelBackground
        -labelBitmap -labelBorderwidth -labelCompound -labelCursor
        -labelDisabledforeground -labelFont -labelForeground -labelHeight
        -labelHighlightbackground -labelHighlightcolor -labelHighlightthickness
        -labelImage -labelJustify -labelPadx -labelPady -labelRelief -labelState
        -labelTakefocus -labelUnderline -labelWidth -labelWraplength
    );
    my $entry = $mw->LabEntry (
        -label       => 'Name',
        -labelFont   => '-family Courier',
        -labelAnchor => 'w',
        -labelRelief => 'groove',
    );
    is ( $entry->cget ('-label'),       'Name',   'LabEntry label text' );
    is ( $entry->cget ('-labelAnchor'), 'w',      'LabEntry constructor labelAnchor delegated' );
    is ( $entry->cget ('-labelRelief'), 'groove', 'LabEntry constructor labelRelief delegated' );
    isa_ok ( $entry->cget ('-labelFont'), 'Tk86::Font',
        'LabEntry constructor labelFont delegated' );
    my $map = row_map ( option_rows ($entry) );

    for my $option (@delegated) {
        ok ( exists $map->{$option}, "LabEntry configure exposes $option" );
        is ( scalar( @{ $map->{$option} } ), 5, "LabEntry $option row has five fields" );
        my $q = $entry->configure ($option);
        is ( ref($q), 'ARRAY', "LabEntry configure query $option" );
        is ( $q->[0], $option, "LabEntry configure query $option names option" );
    }
    $entry->configure ( -labelAnchor => 'e', -labelRelief => 'flat', -labelUnderline => 2 );
    is ( $entry->Subwidget ('label')->cget ('-anchor'), 'e', 'LabEntry labelAnchor reaches label' );
    is ( $entry->Subwidget ('label')->cget ('-relief'),
        'flat', 'LabEntry labelRelief reaches label' );
    is ( $entry->Subwidget ('label')->cget ('-underline'),
        2, 'LabEntry labelUnderline reaches label' );
    is ( $entry->cget ('-labelAnchor'), 'e', 'LabEntry cget reads delegated label option' );
    $entry->destroy;

    my $entry_only = $mw->LabEntry ( -label => 'Only' );
    $entry_only->configure ( -labelForeground => '#123456' );
    is ( $entry_only->Subwidget ('label')->cget ('-foreground'),
        '#123456', 'LabEntry labelForeground delegates' );
    $entry_only->destroy;
}

# 9. FileSelect label, button, listbox, and derived option parity.
{
    my $dir             = tempdir ( CLEANUP => 1 );
    my @label_delegates = qw(
        -labelActivebackground -labelActiveforeground -labelAnchor -labelBackground
        -labelBitmap -labelBorderwidth -labelCompound -labelCursor
        -labelDisabledforeground -labelFont -labelForeground -labelHeight
        -labelHighlightbackground -labelHighlightcolor -labelHighlightthickness
        -labelImage -labelJustify -labelPadx -labelPady -labelRelief -labelState
        -labelTakefocus -labelUnderline -labelWidth -labelWraplength
    );
    my $select = $mw->FileSelect (
        -directory     => $dir,
        -acceptlabel   => 'Go',
        -cancellabel   => 'Stop',
        -resetlabel    => 'Clear',
        -homelabel     => 'Root',
        -filelabel     => 'Document',
        -filelistlabel => 'Entries',
        -dirlabel      => 'Folder',
        -dirlistlabel  => 'Folders',
        -label         => 'Shown',
        -labelFont     => '-family Courier',
        -title         => 'Picker',
        -foreground    => '#123456',
        -selectmode    => 'single',
        -state         => 'normal',
        -font          => '-family Helvetica',
        -scrollbars    => 'se',
        -overanchor    => 'n',
        -popanchor     => 's',
        -popover       => 'cursor',
        -overanchor    => 'c',
    );
    is     ( $select->cget ('-acceptlabel'),   'Go',       'FileSelect acceptlabel option' );
    is     ( $select->cget ('-cancellabel'),   'Stop',     'FileSelect cancellabel option' );
    is     ( $select->cget ('-resetlabel'),    'Clear',    'FileSelect resetlabel option' );
    is     ( $select->cget ('-homelabel'),     'Root',     'FileSelect homelabel option' );
    is     ( $select->cget ('-filelabel'),     'Document', 'FileSelect filelabel option' );
    is     ( $select->cget ('-filelistlabel'), 'Entries',  'FileSelect filelistlabel option' );
    is     ( $select->cget ('-dirlabel'),      'Folder',   'FileSelect dirlabel option' );
    is     ( $select->cget ('-dirlistlabel'),  'Folders',  'FileSelect dirlistlabel option' );
    is     ( $select->cget ('-title'),         'Picker',   'FileSelect title option' );
    is     ( $select->cget ('-foreground'),    '#123456',  'FileSelect foreground option' );
    is     ( $select->cget ('-fg'),            '#123456',  'FileSelect fg option' );
    is     ( $select->cget ('-label'),         'Shown',    'FileSelect label option' );
    isa_ok ( $select->cget ('-labelFont'), 'Tk86::Font', 'FileSelect labelFont option' );
    is     ( $select->cget ('-selectmode'), 'single', 'FileSelect selectmode option' );
    is     ( $select->cget ('-state'),      'normal', 'FileSelect state option' );
    is     ( $select->cget ('-scrollbars'), 'se',     'FileSelect scrollbars option' );
    is     ( $select->cget ('-popover'),    'cursor', 'FileSelect popover option' );
    is     ( $select->cget ('-popanchor'),  's',      'FileSelect popanchor option' );
    is     ( $select->cget ('-overanchor'), 'c',      'FileSelect overanchor option' );
    is     ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->cget ('-selectmode'),
        'single', 'FileSelect selectmode reaches file list' );

    $select->configure (
        -label           => 'Other',
        -labelAnchor     => 'e',
        -labelForeground => '#654321',
        -acceptlabel     => 'Open',
        -cancellabel     => 'Close',
        -filelabel       => 'FileChosen',
        -dirlabel        => 'DirectoryChanged',
        -title           => 'Renamed',
        -fg              => '#222222',
        -selectmode      => 'browse',
        -state           => 'disabled',
        -scrollbars      => 'escape',
        -popover         => $mw,
        -popanchor       => 'nw',
        -overanchor      => 'se',
    );
    is ( $select->cget ('-label'),       'Other', 'FileSelect reconfigures label' );
    is ( $select->cget ('-labelAnchor'), 'e',     'FileSelect labelAnchor reconfigures' );
    is ( $select->Subwidget ('label')->cget ('-foreground'),
        '#654321', 'FileSelect labelForeground reaches label' );
    is ( $select->cget ('-acceptlabel'), 'Open',     'FileSelect acceptlabel reconfigures' );
    is ( $select->cget ('-cancellabel'), 'Close',    'FileSelect cancellabel reconfigures' );
    is ( $select->cget ('-title'),       'Renamed',  'FileSelect title reconfigures' );
    is ( $select->title,                 'Renamed',  'FileSelect title reaches wm' );
    is ( $select->cget ('-foreground'),  '#222222',  'FileSelect foreground reconfigures' );
    is ( $select->cget ('-selectmode'),  'browse',   'FileSelect selectmode reconfigures' );
    is ( $select->cget ('-state'),       'disabled', 'FileSelect state reconfigures' );
    is ( $select->cget ('-popover'),     $mw,        'FileSelect popover reconfigures' );
    is ( $select->cget ('-popanchor'),   'nw',       'FileSelect popanchor reconfigures' );
    is ( $select->cget ('-overanchor'),  'se',       'FileSelect overanchor reconfigures' );
    is ( $select->Subwidget ('file_list')->Subwidget ('scrolled')->cget ('-state'),
        'disabled', 'FileSelect state reaches file list' );

    my $map = row_map ( option_rows ($select) );
    for my $option (
        @label_delegates,
        qw(-label -labelPack -labelVariable -scrollbars -selectmode -state -font
        -exportselection -selectbackground -selectforeground -title -fg -foreground
        -popover -popanchor -overanchor -acceptlabel -cancellabel -resetlabel
        -homelabel -filelabel -filelistlabel -dirlabel -dirlistlabel)
        )
    {
        ok ( exists $map->{$option}, "FileSelect configure exposes $option" );
        if ( exists $map->{$option} ) {
            is ( scalar( @{ $map->{$option} } ), 5, "FileSelect $option row has five fields" );
        }
    }
    my $q = $select->configure ('-labelFont');
    is ( $q->[0], '-labelFont', 'FileSelect configure -labelFont query' );
    my $dq = $select->configure ('-selectmode');
    is ( $dq->[0], '-selectmode', 'FileSelect configure single delegated query succeeds' );
    $select->destroy;
}

# 10. Derived foreground/fg and Tix legacy options.
{
    my @widgets = (
        [ 'Pane',        sub { $mw->Pane } ],
        [ 'Table',       sub { $mw->Table } ],
        [ 'Tiler',       sub { $mw->Tiler } ],
        [ 'IconList',    sub { $mw->IconList } ],
        [ 'Adjuster',    sub { $mw->Adjuster } ],
        [ 'MsgBox',      sub { $mw->MsgBox } ],
        [ 'ErrorDialog', sub { $mw->ErrorDialog } ],
    );
    for my $spec (@widgets) {
        my ( $name, $make ) = @{$spec};
        my $widget = eval { $make-> () };
        ok ( $widget, "$name creates" ) or next;
        my $map = row_map ( option_rows ($widget) );
        for my $option (qw(-bd -bg -fg -foreground)) {
            ok ( exists $map->{$option}, "$name configure exposes $option" );
        }
        my $before = $widget->cget ('-foreground');
        $widget->configure ( -fg => '#334455' );
        is ( $widget->cget ('-foreground'), '#334455', "$name -fg configures foreground" );
        my $q = $widget->configure ('-background');
        is ( ref($q), 'ARRAY', "$name configure -background query succeeds" );
        $widget->destroy if $widget->Exists;
    }

    my $hlist = $mw->HList;
    is ( $hlist->cget ('-exportselection'), 0, 'HList exportselection default' );
    $hlist->configure ( -exportselection => 1, -fg => '#445566' );
    is ( $hlist->cget ('-exportselection'), 1,         'HList exportselection configures' );
    is ( $hlist->cget ('-foreground'),      '#445566', 'HList -fg configures foreground' );
    is ( $hlist->cget ('-fg'),              '#445566', 'HList -fg query' );
    my $hmap = row_map ( option_rows ($hlist) );
    ok ( exists $hmap->{-exportselection}, 'HList configure exposes -exportselection' );
    ok ( exists $hmap->{-fg},              'HList configure exposes -fg' );
    $hlist->destroy;

    my $tlist = $mw->TList;
    $tlist->configure ( -fg => '#556677' );
    is ( $tlist->cget ('-foreground'), '#556677', 'TList -fg configures foreground' );
    is ( $tlist->cget ('-fg'),         '#556677', 'TList -fg query' );
    my $tmap = row_map ( option_rows ($tlist) );
    ok ( exists $tmap->{-fg}, 'TList configure exposes -fg' );
    $tlist->destroy;

    my $dir     = tempdir ( CLEANUP => 1 );
    my $dirlist = $mw->Dirlist ( -directory => $dir );
    is ( $dirlist->cget ('-exportselection'), 0, 'Dirlist exportselection default' );
    $dirlist->configure ( -exportselection => 1, -fg => '#667788' );
    is ( $dirlist->cget ('-exportselection'), 1,         'Dirlist exportselection configures' );
    is ( $dirlist->cget ('-foreground'),      '#667788', 'Dirlist -fg configures foreground' );
    my $dmap = row_map ( option_rows ($dirlist) );
    ok ( exists $dmap->{-exportselection}, 'Dirlist configure exposes -exportselection' );
    ok ( exists $dmap->{-fg},              'Dirlist configure exposes -fg' );
    $dirlist->destroy;
}

$mw->destroy;
done_testing ();
