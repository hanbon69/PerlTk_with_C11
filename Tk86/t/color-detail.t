use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 color detail' );

my $select  = $mw->ColorSelect ( -initialcolor => 'red' );
my @palette = $select->palette;
ok ( scalar @palette,                   'ColorSelect loads a palette' );
ok ( ( grep { $_ eq 'red' } @palette ), 'ColorSelect palette contains red' );
is ( $select->hex ( 65535, 0, 0 ), '#ffff00000000', 'ColorSelect lowercase hex alias' );
$select->color_space ('cmy');
is ( $select->color_space, 'cmy', 'ColorSelect cmy color space' );
my $red_index = $select->{_palette_index}{red};
ok ( defined($red_index), 'palette index contains red' );
is_deeply ( [ $select->{_names}->curselection ],
    [$red_index], 'initial color selects the palette entry' );
my $blue_index = $select->{_palette_index}{blue};

if ( defined($blue_index) ) {
    $select->{_names}->selectionClear ( 0, 'end' );
    $select->{_names}->selectionSet   ($blue_index);
    is ( $select->_palette_selected, 'blue', 'palette selection returns the color name' );
    is ( $select->color,             'blue', 'palette selection updates the color' );
    is_deeply ( [ $select->{_names}->curselection ],
        [$blue_index], 'palette selection remains selected' );
}
$select->color_space   ('rgb');
$select->scale_changed ( 0, 500 );
like ( $select->color, qr/^#/, 'scale changes produce a hex color' );
like ( $select->{_swatch}->itemCget ( $select->{_swatch_item}, '-fill' ),
    qr/^#/, 'scale changes update the swatch' );
my $bad_color = eval { $select->color ('definitely-not-a-color'); 1 };
ok     ( !$bad_color, 'invalid color is rejected' );
like   ( $@, qr/invalid Tk86 color/, 'invalid color reports an error' );
is     ( $select->cget ('-color'), $select->color, 'cget color follows the selection' );
isa_ok ( $select->{_palette_add},    'Tk86::Button', 'palette Add button' );
isa_ok ( $select->{_palette_delete}, 'Tk86::Button', 'palette Delete button' );
my $added = $select->add_color ('#123456');
ok ( defined($added), 'add_color appends a valid color' );
is ( $select->{_palette_index}{'#123456'}, $added, 'added color is indexed' );
ok ( !defined $select->add_color ('#123456'),      'duplicate color is rejected' );
ok ( $select->delete_color ('#123456'),            'delete_color removes a color' );
ok ( !exists $select->{_palette_index}{'#123456'}, 'deleted color is unindexed' );
$select->set_palette ( 'red', 'green', 'blue' );
is_deeply ( [ $select->palette ], [ 'red', 'green', 'blue' ], 'set_palette replaces the palette' );
is        ( $select->{_names}->size, 3, 'set_palette rebuilds the listbox' );
$select->destroy;

my $custom = $mw->ColorSelect ( -palette => [ 'red', 'green', '#010203' ] );
is_deeply (
    [ $custom->palette ],
    [ 'red', 'green', '#010203' ],
    'initial palette option builds the palette'
);
is        ( $custom->{_names}->size, 3, 'initial palette fills the listbox' );
is_deeply ( $custom->cget ('-palette'), [ 'red', 'green', '#010203' ], 'cget exposes the palette' );
$custom->configure ( -palette => [ 'blue', 'white' ] );
is_deeply ( [ $custom->palette ], [ 'blue', 'white' ], 'configure replaces the palette' );
is        ( $custom->{_names}->size, 2, 'configure rebuilds the listbox' );
$custom->set_palette ( 'red', 'red', 'definitely-not-a-color', 'green' );
is_deeply ( [ $custom->palette ], [ 'red', 'green' ], 'set_palette dedupes and validates names' );
$custom->color ('green');
my $green_index = $custom->{_palette_index}{green};
is_deeply ( [ $custom->{_names}->curselection ],
    [$green_index], 'current color selects its palette row' );
$custom->add_color ('red');
is_deeply (
    [ $custom->{_names}->curselection ],
    [ $custom->{_palette_index}{red} ],
    'duplicate add_color selects the existing row'
);
$custom->destroy;

my $dialog = $mw->ColorDialog ( -initialcolor => 'red', -color_space => 'rgb' );
is ( $dialog->color_space, 'rgb', 'ColorDialog color space option' );
$dialog->color_space ('hsb');
is ( $dialog->color_space, 'hsb', 'ColorDialog changes color space' );
$dialog->color ('blue');
is ( $dialog->color, 'blue', 'ColorDialog color accessor' );

my $target = $mw->Label ( -background => 'white' );
my $editor = $mw->ColorEditor (
    -widgets     => [$target],
    -color       => 'red',
    -highlight   => 'background',
    -color_space => 'rgb',
);
is ( $editor->cget ('-color_space'), 'rgb', 'ColorEditor color space option' );
$editor->color ('blue');
$editor->Apply;
is ( $target->cget ('-background'), 'blue', 'ColorEditor Apply updates target' );
$editor->ApplyDefault;
is ( $target->cget ('-background'), 'white', 'ColorEditor ApplyDefault restores target' );
ok ( length( Tk86::invoke ( 'bind', $editor->PathName, '<Return>' ) ), 'ColorEditor binds Return' );
ok ( length( Tk86::invoke ( 'bind', $editor->PathName, '<Escape>' ) ), 'ColorEditor binds Escape' );
$editor->destroy;

my $config_select = $mw->ColorSelect;
my $select_bg     = $config_select->configure ('-background');
is ( ref($select_bg), 'ARRAY',       'ColorSelect configure single native option' );
is ( $select_bg->[0], '-background', 'ColorSelect option row name' );
$config_select->destroy;

$dialog->destroy;
$mw->destroy;
done_testing;
