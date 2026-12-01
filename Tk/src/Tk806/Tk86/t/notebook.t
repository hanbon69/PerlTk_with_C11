use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new;
my $nb = $mw->NoteBook;
isa_ok ( $nb, 'Tk::Tk86::NoteBook' );
$nb->pack ( -fill => 'both', -expand => 1 );

my $page1 = $nb->add ( 'page1', -label => 'page(1)' );
isa_ok    ( $page1, 'Tk::Tk86::Frame' );
is_deeply ( [ $nb->pages ], ['page1'], 'pages returns page names' );
is ( $nb->page_widget ('page1'),          $page1,    'page_widget returns the page frame' );
is ( $nb->pagecget ( 'page1', '-label' ), 'page(1)', 'pagecget returns metadata' );
is ( $nb->FindMenu ('x'),                 undef,     'FindMenu returns undef for no match' );
is ( $nb->FindMenu ('p'),                 $nb,       'FindMenu returns the notebook for a match' );
is ( $page1->manager,                     'pack',    'first page is raised' );

my $page2 = $nb->add ( 'page2', -label => 'page(2)', -underline => 4 );
$nb->raise ('page2');
is ( $page2->manager, 'pack', 'raise packs the selected page' );
is ( $page1->manager, '',     'raise hides the previous page' );
$nb->pageconfigure ( 'page2', -label => 'renamed' );
is ( $nb->pagecget ( 'page2', '-label' ), 'renamed', 'pageconfigure updates label' );

$nb->delete ('page2');
is_deeply ( [ $nb->pages ], ['page1'], 'delete removes a page' );

$mw->update;
$mw->destroy;
done_testing ();
