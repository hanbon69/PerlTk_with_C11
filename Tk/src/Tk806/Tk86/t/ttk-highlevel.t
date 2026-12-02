use v5.44;
use utf8;
use Test::More;
use Tk::Tk86::MainWindow;
use Tk::Tk86::Ttk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 ttk high level' );

my %themes = map { $_ => 1 } Tk::Tk86::Ttk->themeNames;
ok ( $themes{default}, 'ttk theme names contains default' );
ok ( $themes{clam},    'ttk theme names contains clam' );

Tk::Tk86::Ttk->themeCreate   ( 'Tk86Test', 'default' );
Tk::Tk86::Ttk->themeSettings ('Tk86Test');
ok ( ( grep { $_ eq 'Tk86Test' } Tk::Tk86::Ttk->themeNames ), 'ttk theme create/settings' );

my @elements = Tk::Tk86::Ttk->elementNames;
ok ( scalar(@elements), 'ttk element names' );

my $button = $mw->TtkButton ( -text => 'state' )->pack;
$button->state ( ['disabled'] );
is ( $button->instate ('disabled'), 1, 'ttk widget state/instate' );
$button->state ( ['!disabled'] );
is ( $button->instate ('disabled'), 0, 'ttk widget state clears states' );

my $combo = $mw->TtkCombobox ( -values => [ '하나', '둘' ] )->pack;
$combo->current (1);
is ( $combo->current, 1,   'ttk Combobox current' );
is ( $combo->get,     '둘', 'ttk Combobox get' );
$combo->set ('셋');
is        ( $combo->get, '셋', 'ttk Combobox set' );
is_deeply ( [ $combo->values ], [ '하나', '둘' ], 'ttk Combobox values' );

my $page1    = $mw->TtkFrame ()->pack;
my $page2    = $mw->TtkFrame ()->pack;
my $page3    = $mw->TtkFrame ()->pack;
my $notebook = $mw->TtkNotebook ()->pack;
$notebook->add    ( $page1, -text => 'One' );
$notebook->insert ( 'end', $page2, -text => 'Two' );
$notebook->add    ( $page3, -text => 'Three' );
is_deeply (
    [ $notebook->tabs ],
    [ $page1->PathName, $page2->PathName, $page3->PathName ],
    'ttk Notebook add/insert/tabs'
);
is ( $notebook->index ($page2),  1,                'ttk Notebook index' );
is ( $notebook->select ($page2), $page2->PathName, 'ttk Notebook select' );
$notebook->disable ($page3);
$notebook->enable  ($page3);
$notebook->forget  ($page3);
is ( scalar @{ [ $notebook->tabs ] }, 2, 'ttk Notebook forget' );

my $pane1 = $mw->TtkFrame ()->pack;
my $pane2 = $mw->TtkFrame ()->pack;
my $paned = $mw->TtkPanedwindow ( -orient => 'horizontal' )->pack;
$paned->add    ( $pane1, -weight => 1 );
$paned->insert ( 'end', $pane2, -weight => 2 );
is_deeply (
    [ $paned->panes ],
    [ $pane1->PathName, $pane2->PathName ],
    'ttk Panedwindow add/insert/panes'
);
is ( $paned->pane ( $pane2, '-weight' ), '2', 'ttk Panedwindow pane query' );
$paned->forget ($pane2);
is ( scalar @{ [ $paned->panes ] }, 1, 'ttk Panedwindow forget' );

my $progress = $mw->TtkProgressbar ( -maximum => 10, -value => 2 )->pack;
is ( $progress->value, '2', 'ttk Progressbar value' );
$progress->step (3);
cmp_ok ( $progress->value, '==', 5, 'ttk Progressbar step' );
$progress->start (20);
$progress->stop;
pass 'ttk Progressbar start/stop';

my $spin = $mw->TtkSpinbox ( -from => 0, -to => 10 )->pack;
$spin->set (4);
is ( $spin->get, '4', 'ttk Spinbox set/get' );

my $scale = $mw->TtkScale ( -from => 0, -to => 10 )->pack;
$scale->set (6);
cmp_ok ( $scale->get, '==', 6, 'ttk Scale set/get' );
is     ( scalar @{ [ $scale->coords (5) ] }, 2, 'ttk Scale coords' );

my $tree  = $mw->TtkTreeview ( -columns => ['value'], -show => 'tree headings' )->pack;
my $root  = $tree->insert    ( '',    'end', -text => 'root' );
my $child = $tree->insert    ( $root, 'end', -text => 'child' );
$tree->item ( $child, -values => ['changed'] );
is_deeply ( [ Tk::Tk86::splitList ( $tree->item ( $child, '-values' ) ) ],
    ['changed'], 'ttk Treeview item query' );
$tree->set ( $child, 'value', 'seven' );
is ( $tree->get ( $child, 'value' ), 'seven', 'ttk Treeview set/get' );
is ( $tree->parent ($child),         $root,   'ttk Treeview parent' );
is ( $tree->next ($root),            '',      'ttk Treeview next' );
$tree->column ( 'value', -width => 100 );
is ( $tree->column ( 'value', '-width' ), '100', 'ttk Treeview column' );
$tree->heading ( 'value', -text => 'Value' );
is ( $tree->heading ( 'value', '-text' ), 'Value', 'ttk Treeview heading' );

my $style = Tk::Tk86::Ttk->style ('Tk86.TButton');
ok ( defined( $style->layout ),      'ttk style layout query' );
ok ( scalar( $style->elementNames ), 'ttk style element names' );

$mw->destroy;
done_testing;
