use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $text = $mw->Text;
$text->pack;
$mw->update;

$text->Insert ( '1.0', "one two\nthree four" );
$text->selectAll;
like ( $text->getSelected, qr/one two\nthree four/, 'selectAll selects the text' );
$text->unselectAll;
is ( $text->getSelected, '', 'unselectAll clears the selection' );

$text->markSet ( 'insert', '1.5' );
$text->selectWord;
is ( $text->getSelected, 'two', 'selectWord selects the current word' );

$text->markSet ( 'insert', '2.3' );
$text->selectLine;
is ( $text->getSelected, 'three four', 'selectLine selects the current line' );

$text->tagRemove ( 'sel', '1.0', 'end' );
$text->markSet   ( 'insert', '2.6' );
$text->deleteBefore;
is (
    $text->Get ( '1.0', 'end-1c' ),
    "one two\nthreefour",
    'deleteBefore removes the previous character'
);

$text->tagAdd  ( 'sel', '1.0', '1.3' );
$text->markSet ( 'insert', '1.3' );
$text->Backspace;
is ( $text->Get ( '1.0', 'end-1c' ), " two\nthreefour", 'Backspace removes the selection' );

$text->delete         ( '1.0', 'end' );
$text->Insert         ( '1.0', 'abcd' );
$text->markSet        ( 'insert', '1.2' );
$text->OverstrikeMode (1);
$text->InsertKeypress ('X');
is ( $text->Get ( '1.0', 'end-1c' ), 'abXd', 'OverstrikeMode replaces the character at insert' );
ok ( !$text->ToggleInsertMode, 'ToggleInsertMode switches back to insert mode' );

$text->delete         ( '1.0', 'end' );
$text->Insert         ( '1.0', "one\ntwo\nthree" );
$text->GotoLineNumber (3);
is ( $text->Index ('insert'), '3.0', 'GotoLineNumber moves the insert mark' );

$text->tagAdd ( 'multi', '1.0', '1.2' );
$text->tagAdd ( 'multi', '3.0', '3.2' );
is ( $text->GetTextTaggedWith ('multi'), "on\nth", 'GetTextTaggedWith joins tagged ranges' );
$text->DeleteTextTaggedWith ('multi');
is ( $text->Get ( '1.0', 'end-1c' ),
    "e\ntwo\nree", 'DeleteTextTaggedWith removes all tagged ranges' );

$mw->destroy;
done_testing ();
