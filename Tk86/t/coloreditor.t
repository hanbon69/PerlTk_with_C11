use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk86::MainWindow->new;
my $target  = $mw->Label ( -text => 'target', -background => 'white' );
my $applied = 0;
my $editor  = $mw->ColorEditor (
    -widgets   => [$target],
    -color     => 'red',
    -highlight => 'background',
    -command   => sub { $applied++ },
);
isa_ok ( $editor, 'Tk86::ColorEditor' );
isa_ok ( $editor->Subwidget ('colorselect'), 'Tk86::ColorSelect', 'embedded ColorSelect' );
is     ( $editor->cget ('-color'), 'red',          'initial color' );
is     ( $editor->highlight,       'background',   'highlight attribute' );
is     ( $editor->title,           'Color Editor', 'base title is preserved' );
like (
    Tk86::invoke ( 'wm', 'title', $editor->PathName ),
    qr/background/,
    'set_title includes the highlight attribute'
);

$editor->color ('blue');
is ( $editor->color, 'blue', 'color can be changed' );
$editor->Apply;
is ( $target->cget ('-background'), 'blue', 'Apply updates target widgets' );
is ( $applied,                      1,      'Apply invokes the command callback' );

$editor->configure ( -highlight => 'foreground' );
is ( $editor->cget ('-highlight'), 'foreground', 'configure updates highlight' );
like (
    Tk86::invoke ( 'wm', 'title', $editor->PathName ),
    qr/foreground/,
    'set_title follows highlight changes'
);
$editor->title ('Picker');
is ( $editor->title, 'Picker', 'title setter preserves the base title' );
like (
    Tk86::invoke ( 'wm', 'title', $editor->PathName ),
    qr/Picker - foreground/,
    'set_title combines title and highlight'
);
$editor->Show;
is ( $editor->state, 'normal', 'Show deiconifies the editor' );
$editor->Close;
is ( $editor->state, 'withdrawn', 'Close withdraws the editor' );

isa_ok ( $editor->Subwidget ('menubar'),   'Tk86::Frame',      'menu bar' );
isa_ok ( $editor->Subwidget ('filemenu'),  'Tk86::Menubutton', 'File menu' );
isa_ok ( $editor->Subwidget ('colors'),    'Tk86::Menubutton', 'Colors menu' );
isa_ok ( $editor->Subwidget ('colormenu'), 'Tk86::Menu',       'Colors submenu' );
isa_ok ( $editor->Subwidget ('status'),    'Tk86::Label',      'status label' );

my $color_menu = $editor->Subwidget ('colormenu');
my ( $foreground_index, $apply_default_index );
my $last = $color_menu->index ('end');
for my $index ( 0 .. $last ) {
    my $label = eval { $color_menu->entrycget ( $index, '-label' ) };
    $foreground_index    = $index if defined($label) && $label eq 'foreground';
    $apply_default_index = $index if defined($label) && $label eq 'Apply Default Colors';
}
ok ( defined($foreground_index),    'foreground attribute is in the menu' );
ok ( defined($apply_default_index), 'Apply Default Colors is in the menu' );
$color_menu->invoke ($foreground_index);
is ( $editor->highlight, 'foreground', 'color menu changes the highlight' );

$editor->color ('blue');
$editor->Apply;
like (
    $editor->Subwidget ('status')->cget ('-text'),
    qr/foreground: blue/,
    'status label shows the current attribute and color'
);

is ( $editor->cget ('-display_status'), 0, 'display_status default' );
$editor->configure ( -display_status => 1 );
is     ( $editor->cget ('-display_status'), 1, 'display_status configure' );
isa_ok ( $editor->Subwidget ('status_window'),       'Tk86::Toplevel', 'status Toplevel' );
isa_ok ( $editor->Subwidget ('status_window_label'), 'Tk86::Label',    'status Toplevel label' );
$editor->color ('orange');
$editor->Apply;
is (
    $editor->{_status_window}->title,
    'Configure foreground',
    'status Toplevel follows the applied attribute'
);
like ( $editor->{_status_window_label}->cget ('-text'),
    qr/WIDGET:/, 'status Toplevel reports the target widget' );
is ( $editor->{_status_window}->state, 'withdrawn', 'status Toplevel hides after applying' );

$editor->setPalette ('green');
is ( $editor->color,                'green',      'setPalette changes the color' );
is ( $editor->highlight,            'background', 'setPalette selects background' );
is ( $target->cget ('-background'), 'green',      'setPalette applies the target color' );
like (
    $editor->Subwidget ('status')->cget ('-text'),
    qr/background: green/,
    'status follows setPalette'
);

ok (
    ( grep { $_ eq 'background' } $editor->highlight_list ),
    'default highlight list contains standard attributes'
);
$editor->add_menu_item ('customColor');
ok ( ( grep { $_ eq 'customColor' } $editor->highlight_list ),
    'add_menu_item appends to the list' );
my $custom_index = $color_menu->index ('end');
my $found_custom;

for my $index ( 0 .. $custom_index ) {
    my $label = eval { $color_menu->entrycget ( $index, '-label' ) };
    $found_custom = 1 if defined($label) && $label eq 'customColor';
}
ok ( $found_custom, 'add_menu_item adds a menu entry' );
$editor->delete_menu_item ('customColor');
ok ( !( grep { $_ eq 'customColor' } $editor->highlight_list ),
    'delete_menu_item removes from the list' );

ok ( scalar( $editor->palette ), 'ColorEditor exposes the palette' );
my $added_palette = $editor->add_color ('#123456');
ok ( defined($added_palette),           'ColorEditor add_color delegates to ColorSelect' );
ok ( $editor->delete_color ('#123456'), 'ColorEditor delete_color delegates to ColorSelect' );
$editor->set_palette ( 'red', 'green', 'blue' );
is_deeply (
    [ $editor->palette ],
    [ 'red', 'green', 'blue' ],
    'ColorEditor set_palette replaces the palette'
);

$mw->update;
$mw->destroy;
done_testing ();
