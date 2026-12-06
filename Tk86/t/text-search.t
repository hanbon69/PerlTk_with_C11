use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $text = $mw->Text;

$text->Insert ( '1.0', 'one two one three one' );
is ( $text->FindAll ( '-exact', '-case', 'one' ), 3, 'FindAll finds every match' );
my @ranges = Tk86::splitList ( $text->tagRanges ('sel') );
is ( scalar(@ranges), 6, 'FindAll selects every match range' );

$text->unselectAll;
$text->markSet ( 'insert', '1.0' );
ok ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ), 'FindNext finds a match' );
is ( $text->getSelected, 'one', 'FindNext selects the match' );
ok ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ), 'FindNext advances' );
is ( $text->Index ('insert'), '1.11', 'FindNext leaves insert at the end of the match' );

$text->unselectAll;
$text->markSet ( 'insert', 'end' );
ok ( $text->FindNext ( '-backward', '-exact', '-case', 'one' ), 'FindNext searches backward' );
is ( $text->getSelected, 'one', 'backward FindNext selects a match' );

$text->unselectAll;
is ( $text->FindAndReplaceAll ( '-exact', '-case', 'one', 'ONE' ),
    3, 'FindAndReplaceAll replaces every match' );
is ( $text->Get ( '1.0', 'end-1c' ), 'ONE two ONE three ONE',
    'FindAndReplaceAll updates the text' );

$text->delete                ( '1.0', 'end' );
$text->Insert                ( '1.0', 'abcdef' );
$text->tagAdd                ( 'sel', '1.0', '1.1' );
$text->tagAdd                ( 'sel', '1.4', '1.5' );
$text->ReplaceSelectionsWith ('X');
is ( $text->Get ( '1.0', 'end-1c' ), 'XbcdXf', 'ReplaceSelectionsWith replaces all selections' );

my $undo = $mw->TextUndo;
$undo->Insert ( '1.0', 'one two one' );
my $changes = $undo->numberChanges;
is ( $undo->FindAndReplaceAll ( '-exact', '-case', 'one', 'ONE' ),
    2, 'TextUndo FindAndReplaceAll replaces matches' );
is ( $undo->Get ( '1.0', 'end-1c' ), 'ONE two ONE', 'TextUndo replace updates the text' );
is ( $undo->numberChanges,           $changes + 1,  'TextUndo replace records one undo step' );
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'one two one', 'undo restores the replace operation' );

$mw->destroy;
done_testing ();
