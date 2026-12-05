use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $undo = $mw->TextUndo ( -width => 30, -height => 4 );

$undo->Insert  ( '1.0', 'alpha beta' );
$undo->tagAdd  ( 'keep', '1.0', '1.5' );
$undo->markSet ( 'custom', '1.2' );
$undo->Insert  ( 'end', ' gamma' );

is ( $undo->Get ( '1.0', 'end-1c' ), 'alpha beta gamma', 'second insert recorded' );
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'alpha beta', 'undo restores the previous text' );
is_deeply (
    [ Tk86::splitList ( $undo->tagRanges ('keep') ) ],
    [ '1.0', '1.5' ],
    'undo restores tag ranges'
);
is ( $undo->index ('custom'), '1.2', 'undo restores marks' );

$undo->redo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'alpha beta gamma', 'redo restores the next text' );
is_deeply (
    [ Tk86::splitList ( $undo->tagRanges ('keep') ) ],
    [ '1.0', '1.5' ],
    'redo restores tag ranges'
);
is ( $undo->index ('custom'), '1.2', 'redo restores marks' );

my $entry = $undo->getUndoAtIndex (1);
is ( $entry->[0], 'alpha beta',       'undo history keeps the before text' );
is ( $entry->[1], 'alpha beta gamma', 'undo history keeps the after text' );

$mw->destroy;
done_testing ();
