use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;
use Tk::Tk86::Ttk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 ttk detail' );

my $tree  = $mw->TtkTreeview ( -columns => ['value'], -show => 'tree headings' )->pack;
my $root  = $tree->insert    ( '',    'end', -text => 'root' );
my $child = $tree->insert    ( $root, 'end', -text => 'child' );
is ( $tree->exists ($root),  1, 'ttk Treeview item exists' );
is ( $tree->exists ('none'), 0, 'ttk Treeview missing item' );
is ( $tree->index ($child),  0, 'ttk Treeview index' );
is_deeply ( [ $tree->tag ('names') ], [], 'ttk Treeview tag names query' );
$tree->tag ( 'add', 'marked', $child );
is_deeply ( [ Tk::Tk86::splitList ( $tree->tag ('names') ) ],
    ['marked'], 'ttk Treeview generic tag add' );
$tree->tag   ( 'remove', 'marked', $child );
$tree->focus ($child);
is ( $tree->focus, $child, 'ttk Treeview focus' );
$tree->see ($child);
ok ( defined( $tree->xview ), 'ttk Treeview xview' );
ok ( defined( $tree->yview ), 'ttk Treeview yview' );

my $page1    = $mw->TtkFrame ()->pack;
my $page2    = $mw->TtkFrame ()->pack;
my $notebook = $mw->TtkNotebook ()->pack;
$notebook->add ( $page1, -text => 'One' );
$notebook->add ( $page2, -text => 'Two' );
is ( $notebook->tab ( $page1, '-text' ), 'One', 'ttk Notebook tab option query' );
$notebook->tab ( $page1, -text => 'First' );
is ( $notebook->tab ( $page1, '-text' ), 'First', 'ttk Notebook tab option set' );
$notebook->hide ($page2);
$notebook->show ($page2);
is ( $notebook->index ('current'), 0, 'ttk Notebook current tab' );
ok ( defined( $notebook->identify ( 1, 1 ) ), 'ttk Notebook identify' );

my $pane1 = $mw->TtkFrame ()->pack;
my $pane2 = $mw->TtkFrame ()->pack;
my $paned = $mw->TtkPanedwindow ( -orient => 'horizontal' )->pack;
$paned->add ( $pane1, -weight => 1 );
$paned->add ( $pane2, -weight => 2 );
is_deeply ( [ $paned->panes ], [ $pane1->PathName, $pane2->PathName ], 'ttk Panedwindow panes' );
$paned->pane ( $pane1, -weight => 3 );
is ( $paned->pane ( $pane1, '-weight' ), '3', 'ttk Panedwindow pane set' );
ok ( defined( $paned->identify ( 1, 1 ) ), 'ttk Panedwindow identify' );

my $combo = $mw->TtkCombobox ( -values => [ 'a', 'b' ] )->pack;
$mw->update;
ok ( defined( $combo->popdownWindow ), 'ttk Combobox popdown window' );

my $style  = Tk::Tk86::Ttk->style ('Tk86Detail.TButton');
my $layout = $style->layout;
ok ( defined($layout), 'ttk style layout exists' );
my @elements = Tk::Tk86::Ttk->elementNames;
ok ( scalar(@elements), 'ttk element names' );

$mw->destroy;
done_testing;
