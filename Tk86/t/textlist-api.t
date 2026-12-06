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
is ( $list->size,    1,       'clipboardCut removes selected lines' );
is ( $list->get (0), 'three', 'clipboardCut keeps unselected lines' );

$list->clipboardSet ( '--', "alpha\nbeta" );
$list->clipboardPaste;
is ( $list->get (1), 'alpha', 'clipboardPaste appends the first line' );
is ( $list->get (2), 'beta',  'clipboardPaste appends subsequent lines' );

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

$list->insert ( 'end', 'a', 'b', 'c' );
$list->focus;
$list->eventGenerate ('<Control-Home>');
is ( $list->{_active}, 0, 'Control-Home activates the first line' );
$list->eventGenerate ('<Down>');
is ( $list->{_active}, 1, 'Down activates the next line' );
$list->eventGenerate ('<Control-End>');
is ( $list->{_active}, 2, 'Control-End activates the last line' );
$list->eventGenerate ('<space>');
is_deeply ( [ $list->getSelected ], ['c'], 'space selects the active line' );

$mw->destroy;
done_testing ();
