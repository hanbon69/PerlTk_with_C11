use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TextList;
$list->pack;
$mw->update;

# Custom tags shift with edits before their range.
$list->SetList ( 'a', 'b', 'c', 'd' );
$list->tagAdd  ( 'custom', 1, 2 );
is ( $list->tagNextRange ( 'custom', 0, 9 ), 1, 'custom tag starts on the second line' );
$list->insert ( 0, 'x' );
is ( $list->tagNextRange ( 'custom', 0, 9 ),
    2, 'custom tag shifts down after inserting a line before it' );
is ( ( $list->get (2) )[0], 'b', 'tagged line text is unchanged after insert' );
$list->delete (0);
is ( $list->tagNextRange ( 'custom', 0, 9 ),
    1, 'custom tag shifts back after deleting a line before it' );

# Selection follows insert/delete through the text tags.
$list->selection ( 'set', 2 );
is_deeply ( [ $list->selection ('get') ], [2], 'selection starts at line 2' );
$list->insert ( 0, 'y' );
is_deeply ( [ $list->selection ('get') ],
    [3], 'selection shifts down after inserting a line before it' );
is_deeply ( [ $list->getSelected ], ['c'], 'selected text stays on the same content' );
$list->delete (0);
is_deeply ( [ $list->selection ('get') ],
    [2], 'selection shifts back after deleting a line before it' );

# Deleting a selected range keeps the remaining lines.
$list->selection ( 'set', 1, 2 );
$list->deleteSelected;
is ( $list->size, 2, 'deleteSelected removes the selected range' );
is_deeply (
    [ $list->get (0), $list->get (1) ],
    [ 'a',            'd' ],
    'deleteSelected keeps the surrounding lines'
);
is_deeply ( [ $list->selection ('get') ], [], 'selection is empty after deleteSelected' );

# Active element index follows edits.
$list->SetList  ( 'a', 'b', 'c', 'd' );
$list->activate (2);
is ( $list->{_active}, 2, 'active line is at index 2' );
$list->insert ( 0, 'z' );
is ( $list->{_active}, 3, 'active line shifts after insert' );
$list->delete (0);
is ( $list->{_active}, 2, 'active line shifts back after delete' );
$list->delete (2);
is ( $list->{_active}, 2, 'deleting the active line keeps a valid active index' );
is ( ( $list->get ( $list->{_active} ) )[0], 'd', 'active line moves to the next entry' );

# SetList clears selection and active state.
$list->selectAll;
$list->activate (1);
$list->SetList  ( 'x', 'y' );
is_deeply ( [ $list->selection ('get') ], [], 'SetList clears the selection' );
is ( $list->{_active},      undef, 'SetList clears the active index' );
is ( ( $list->get (0) )[0], 'x',   'SetList writes the new contents' );

# Marks are preserved and shifted by text edits.
$list->SetList ( 'a', 'b', 'c' );
$list->markSet ( 'saved', 1 );
is ( $list->index ('saved'), 1, 'mark starts on the second line' );
$list->insert ( 0, 'z' );
is ( $list->index ('saved'), 2, 'mark shifts after insert' );
$list->delete (0);
is ( $list->index ('saved'), 1, 'mark shifts back after delete' );

$mw->destroy;
done_testing ();
