use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TextList;
$list->pack;
$list->insert ( 'end', 'one', 'two', 'three' );
$mw->update;

$list->selectAll;
is_deeply ( [ $list->getSelected ], [ 'one', 'two', 'three' ], 'selectAll selects all lines' );
$list->unselectAll;
is_deeply ( [ $list->getSelected ], [], 'unselectAll clears selection' );

$list->selection ( 'set', 0, 1 );
is_deeply ( [ $list->getSelected ], [ 'one', 'two' ], 'getSelected returns selected lines' );
is        ( $list->getSelected, 'one', 'getSelected returns the first line in scalar context' );
$list->clipboardCopy;
like ( $list->clipboardGet, qr/one.*two/s, 'clipboardCopy stores selected lines' );

$list->clipboardCut;
is ( $list->size,           1,       'clipboardCut removes selected lines' );
is ( ( $list->get (0) )[0], 'three', 'clipboardCut keeps unselected lines' );

$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
is ( ( $list->get (1) )[0], 'alpha', 'clipboardPaste appends the first line' );
is ( ( $list->get (2) )[0], 'beta',  'clipboardPaste appends subsequent lines' );

ok ( !( grep { $_ eq 'Text' } $list->bindtags ),
    'TextList bindtags do not include the Text class' );

$list->selectAll;
$list->eventGenerate ('<<Copy>>');
like ( $list->clipboardGet, qr/three.*alpha.*beta/s, '<<Copy>> stores all selected list lines' );
$list->selection     ( 'set', 0 );
$list->eventGenerate ('<<Cut>>');
is ( $list->size, 2, '<<Cut>> removes the selected list line' );
$list->eventGenerate ('<<Paste>>');
is ( $list->size, 3, '<<Paste>> appends clipboard lines' );
$list->eventGenerate ('<<SelectAll>>');
is_deeply (
    [ $list->getSelected ],
    [ 'alpha', 'beta', 'three' ],
    '<<SelectAll>> selects every line'
);
$list->eventGenerate ('<<Clear>>');
is ( $list->size, 0, '<<Clear>> removes all selected lines' );

$list->SetList ( 'a', 'b', 'c' );
is ( $list->size,                     3,   'SetList replaces the list contents' );
is ( $list->getChar ( '2.0', '2.1' ), 'b', 'getChar reads by character index' );
$list->insertChar ( '1.0', '>' );
is ( $list->getChar ( '1.0', '1.1' ), '>', 'insertChar inserts at a character index' );
$list->deleteChar ( '1.0', '1.1' );
is ( $list->getChar ( '1.0', '1.1' ), 'a',   'deleteChar removes by character index' );
is ( $list->indexChar ('2.0'),        '2.0', 'indexChar uses character indexes' );
$list->tagAdd ( 'test', 0, 1 );
is ( $list->tagNextRange ( 'test', 0, 2 ), 0, 'tagNextRange maps elements' );
is ( $list->tagPrevRange ( 'test', 2, 0 ), 0, 'tagPrevRange maps elements' );
$list->tagRemove ( 'test', 0, 1 );
ok ( !defined $list->tagNextRange ( 'test', 0, 2 ), 'tagRemove removes the element tag' );
$list->markSet ( 'alpha', 0 );
is ( $list->markNext (0),     'alpha', 'markSet/markNext map elements' );
is ( $list->markPrevious (1), 'alpha', 'markPrevious maps elements' );
$list->selectionAnchor (1);
is ( $list->indexChar ('anchor'), '2.0', 'selectionAnchor sets the anchor mark' );
$list->activate (1);
$list->UpDown   (1);
is ( $list->{_active}, 2, 'UpDown moves the active element' );
$list->Cntrl_Home;
is ( $list->{_active}, 0, 'Cntrl_Home moves to the first element' );
$list->Cntrl_End;
is ( $list->{_active}, 2, 'Cntrl_End moves to the last element' );
$list->focusForce;
$list->eventGenerate ('<Control-Home>');
is ( $list->{_active}, 0, 'Control-Home activates the first line' );
$list->eventGenerate ('<Down>');
is ( $list->{_active}, 1, 'Down activates the next line' );
$list->eventGenerate ('<Control-End>');
is ( $list->{_active}, 2, 'Control-End activates the last line' );
$list->eventGenerate ('<space>');
is_deeply ( [ $list->getSelected ], ['c'], 'space selects the active line' );

$list->SetList     ( 'a', 'b', 'c', 'd' );
$list->configure   ( -selectmode => 'extended' );
$list->BeginSelect (1);
is_deeply ( [ $list->getSelected ], ['b'], 'TextList BeginSelect selects the line' );
$list->BeginExtend (3);
is_deeply (
    [ $list->getSelected ],
    [ 'b', 'c', 'd' ],
    'TextList BeginExtend extends the selection'
);
$list->activate     (2);
$list->ExtendUpDown (1);
is ( $list->{_active}, 3, 'TextList ExtendUpDown moves the active line' );
is_deeply (
    [ $list->getSelected ],
    [ 'b', 'c', 'd' ],
    'TextList ExtendUpDown keeps the anchor range'
);
$list->DataExtend (0);
is_deeply (
    [ $list->getSelected ],
    [ 'a', 'b' ],
    'TextList DataExtend extends backwards from the anchor'
);
$list->selectionSet (2);
$list->BeginToggle  (2);
ok ( !$list->selectionIncludes (2), 'TextList BeginToggle removes an included line' );
$list->BeginToggle (2);
ok ( $list->selectionIncludes (2), 'TextList BeginToggle restores a toggled line' );
$list->configure ( -selectmode => 'multiple' );
$list->selectionClear;
$list->BeginSelect (0);
$list->BeginSelect (2);
is_deeply (
    [ $list->getSelected ],
    [ 'a', 'c' ],
    'TextList BeginSelect toggles lines in multiple mode'
);
$list->BeginSelect (0);
is_deeply ( [ $list->getSelected ], ['c'], 'TextList BeginSelect toggles off an included line' );
$list->configure ( -selectmode => 'browse' );
$list->Motion    (3);
is_deeply ( [ $list->getSelected ], ['d'], 'TextList Motion selects in browse mode' );

$list->SetList   ( map { "line$_" } 0 .. 39 );
$list->configure ( -height => 4 );
$mw->update;
my @view_before = Tk86::splitList ( $list->yview );
$list->AutoScan ( 0, 1000 );
$mw->update;
my @view_after = Tk86::splitList ( $list->yview );
cmp_ok ( $view_after[0], '>', $view_before[0], 'TextList AutoScan scrolls down' );
$list->AutoScan        ( 0, 0 );
$list->ButtonRelease_1 (1);
is ( $list->{_active}, 1, 'TextList ButtonRelease_1 activates the released line' );

$mw->destroy;
done_testing ();
