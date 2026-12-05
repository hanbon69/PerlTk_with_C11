use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $list = $mw->TList;
isa_ok ( $list, 'Tk::Tk86::TList' );
isa_ok ( $list->Subwidget ('listbox'), 'Tk::Tk86::Listbox', 'inner listbox' );
$list->pack ( -fill => 'both', -expand => 1 );

$list->insert ( 'end', 'one', 'two', 'three' );
is ( $list->size,                     3,     'insert adds entries' );
is ( $list->entrycget ( 0, '-text' ), 'one', 'entrycget text' );
$list->selection ( 'set', 0 );
is ( ( $list->info ('selection') )[0], 0, 'selection info' );
$list->anchor ( 'set', 1 );
is ( $list->info ('anchor'), 1, 'anchor follows the anchor set' );

$list->entryconfigure ( 0, -text => 'first' );
is ( $list->entrycget ( 0, '-text' ), 'first', 'entryconfigure updates text' );
$list->delete ( 'entry', 1 );
is ( $list->size,                     2,       'delete entry' );
is ( $list->entrycget ( 1, '-text' ), 'three', 'entries shift after delete' );
$list->delete ('all');
is ( $list->size, 0, 'delete all' );

$list->insert ( 'end', 'root', 'root.a', 'root.b', 'other' );
is ( $list->size, 4, 'hierarchy insert keeps all entries' );
my $listbox = $list->Subwidget ('listbox');
is ( $listbox->Size,           2,       'closed children are not displayed' );
is ( ( $listbox->get (0) )[0], '+root', 'closed parent shows a plus indicator' );
$list->open (0);
is ( $listbox->Size,    4,          'open parent displays its children' );
is ( $listbox->get (1), '  root.a', 'child entry is indented' );
is ( $listbox->get (0), '-root',    'open parent shows a minus indicator' );

$mw->update;
$list->selection ( 'set', 1 );
is_deeply ( [ $list->info ('selection') ],
    [1], 'selection maps visible rows back to entry indices' );
is ( $list->nearest (20), 1, 'nearest maps a row back to an entry index' );
$list->close (0);
is ( $listbox->Size, 2, 'close hides children again' );
$list->open (0);

my ( $browse_index, $browse_text, $command_index );
$list->configure (
    -browsecmd => sub { $browse_index  = $_[1] },
    -command   => sub { $command_index = $_[1] },
);
$list->selection ( 'set', 1 );
$list->_browse_selection;
is ( $browse_index, 1, 'browsecmd receives the entry index' );
$list->_invoke_selection;
is ( $command_index, 1, 'command receives the selected entry index' );

$list->addchild ( 'root', 'c' );
is ( $list->size,                     5,   'addchild appends a child entry' );
is ( $list->entrycget ( 4, '-text' ), 'c', 'addchild text' );

$list->delete ( 'entry', 0 );
is_deeply ( [ $list->info ('selection') ], [], 'deleting a parent clears its selection' );
ok ( ( grep { $_->{text} eq 'root.a' } @{ $list->{_entries} } ),
    'deleting a parent keeps its children' );
ok ( scalar( grep { $_->{text} eq 'root.a' && $_->{parent} eq '' } @{ $list->{_entries} } ),
    'orphaned children are reparented' );

$mw->destroy;
done_testing ();
