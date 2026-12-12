use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86::Ttk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 ttk' );

my @widgets = qw(
    Button Checkbutton Combobox Entry Frame Label Labelframe Menubutton
    Notebook Panedwindow Progressbar Radiobutton Scale Scrollbar Separator
    Sizegrip Spinbox Treeview
);
for my $name (@widgets) {
    my $method = "Ttk$name";
    my $widget = $mw->$method ();
    isa_ok ( $widget, "Tk86::Ttk::$name", "$name widget" );
    ok     ( $widget->PathName =~ /^\.ttk\Q$name\E/, "$name widget path" );
}

my $called = 0;
my $button = $mw->TtkButton ( -text => '한글' )->pack;
isa_ok ( $button, 'Tk86::Ttk::Button' );
is     ( $button->cget ('-text'), '한글', 'ttk Unicode option' );
$button->configure ( -command => sub { $called++ } );
$button->invoke;
is ( $called, 1, 'ttk Button invoke callback' );

my $entry = $mw->TtkEntry ()->pack;
$entry->insert ( 'end', '입력한글' );
is ( $entry->get, '입력한글', 'ttk Entry insert/get' );

my $combo = $mw->TtkCombobox ( -values => [ '하나', '둘', '셋' ] )->pack;
is_deeply (
    [ Tk86::splitList ( $combo->cget ('-values') ) ],
    [ '하나', '둘', '셋' ],
    'ttk Combobox Tcl list values'
);
$combo->current (1);
is ( $combo->get, '둘', 'ttk Combobox current/get' );

my $spin = $mw->TtkSpinbox ( -from => 0, -to => 10, -increment => 2 )->pack;
is ( $spin->get, '', 'ttk Spinbox introduced in Tk 8.6' );
$spin->set (7);
is ( $spin->get, '7', 'ttk Spinbox set/get' );

my $tree  = $mw->TtkTreeview ( -columns => ['value'], -show => 'tree' )->pack;
my $root  = $tree->insert    ( '',    'end', -text => '루트', -values => ['한글'] );
my $child = $tree->insert    ( $root, 'end', -text => '자식', -values => ['값'] );
is_deeply ( [ $tree->children ($root) ], [$child],                            'Treeview children' );
is_deeply ( [ Tk86::splitList ( $tree->item ( $child, '-values' ) ) ], ['값'], 'Treeview values' );
$tree->tagAdd ( 'marked', $child );
is_deeply ( [ Tk86::splitList ( $tree->tag ('names') ) ],
    ['marked'], 'Treeview tag names added in Tk 8.6' );
$tree->tagRemove ( 'marked', $child );
is ( $tree->tag ( 'has', 'marked', $child ), 0, 'Treeview tag remove added in Tk 8.6' );

my $page1    = $mw->TtkFrame ()->pack;
my $page2    = $mw->TtkFrame ()->pack;
my $notebook = $mw->TtkNotebook ()->pack;
$notebook->add ( $page1, -text => '첫 페이지' );
$notebook->add ( $page2, -text => '둘째 페이지' );
is_deeply ( [ $notebook->tabs ], [ $page1->PathName, $page2->PathName ], 'Notebook tabs' );
$notebook->select ($page2);
is ( $notebook->index ('current'), 1, 'Notebook select/index' );

my $progress = $mw->TtkProgressbar ( -maximum => 10, -value => 4 )->pack;
is ( $progress->cget ('-value'), '4', 'Progressbar value' );
$progress->step (2);
cmp_ok ( $progress->cget ('-value'), '==', 6, 'Progressbar step' );
$progress->stop;

my $pane      = $mw->TtkPanedwindow ( -orient => 'horizontal' )->pack;
my $paneChild = $mw->Frame          ( -width => 80, -height => 40 )->pack;
$pane->add ($paneChild);
is ( $pane->pane ( $paneChild, '-weight' ), '0', 'Panedwindow pane lookup' );

my %themes = map { $_ => 1 } Tk86::Ttk->themes;
ok ( $themes{default}, 'default ttk theme' );
ok ( $themes{clam},    'portable clam ttk theme' );
my $originalTheme = Tk86::Ttk->theme;
Tk86::Ttk->setTheme ('clam');
is ( Tk86::Ttk->theme, 'clam', 'ttk theme selection' );
Tk86::Ttk->setTheme ($originalTheme);

my $style = Tk86::Ttk->style ('Perl86.TButton');
$style->configure ( -padding => 7, -background => '#123456' );
is ( $style->lookup ('-padding'), '7', 'ttk style configure/lookup' );
$style->map ( '-background', [ 'disabled', '#654321', 'active', '#abcdef' ] );
like ( $style->lookup ( '-background', 'disabled' ), qr/#654321/, 'ttk style state map' );
like ( $style->lookup ( '-background', ['disabled'] ), qr/#654321/,
    'ttk style array state lookup' );

$mw->update;
cmp_ok ( $button->Width, '>', 0, 'ttk button realized' );

$mw->destroy;
done_testing;
