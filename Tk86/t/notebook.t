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

my $create_hits = 0;
my $raise_hits  = 0;
my $page3       = $nb->add (
    'page3',
    -label     => 'Third',
    -underline => 1,
    -state     => 'disabled',
    -createcmd => sub { $create_hits++ },
    -raisecmd  => sub { $raise_hits++ },
);
is ( $nb->{_meta}{page3}{tab}->cget ('-underline'), 1, 'underline reaches the tab button' );
is ( $nb->{_meta}{page3}{tab}->cget ('-state'),     'disabled', 'disabled state reaches the tab' );
$nb->raise ('page3');
is ( $nb->{_active}, 'page1', 'disabled page cannot be raised' );

$nb->pageconfigure (
    'page3',
    -state     => 'normal',
    -underline => 2,
    -createcmd => sub { $create_hits++ },
    -raisecmd  => sub { $raise_hits++ },
);
$nb->raise ('page3');
$nb->raise ('page3');
is ( $create_hits,                                  1, 'createcmd runs only once' );
is ( $raise_hits,                                   2, 'raisecmd runs on each raise' );
is ( $nb->{_meta}{page3}{tab}->cget ('-underline'), 2, 'pageconfigure updates underline' );

my $page4 = $nb->add ( 'page4', -label => 'Fourth' );
$nb->raise ('page3');
$nb->Next;
is ( $nb->{_active}, 'page4', 'Next selects the following page' );
$nb->Next;
is ( $nb->{_active}, 'page1', 'Next wraps to the first page' );
$nb->Prev;
is ( $nb->{_active}, 'page4', 'Prev wraps to the last page' );

is ( $nb->FindPage ('i'), 'page3', 'FindPage matches the underlined character' );
is ( $nb->FindMenu ('i'), $nb,     'FindMenu raises the matching page' );
is ( $nb->{_active},      'page3', 'FindMenu changes the active page' );

ok ( length( Tk::Tk86::invoke ( 'bind', $nb->PathName, '<Control-Tab>' ) ),
    'Control-Tab is bound' );
$nb->delete ('page3');
is ( $nb->{_active}, 'page1', 'deleting the active page selects the next page' );

$mw->update;
$mw->destroy;
done_testing ();
