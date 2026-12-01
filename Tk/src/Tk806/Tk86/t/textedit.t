use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk::Tk86::MainWindow->new;
my $edit = $mw->TextEdit ( -width => 30, -height => 5 );
isa_ok ( $edit, 'Tk::Tk86::TextEdit' );
isa_ok ( $edit, 'Tk::Tk86::TextUndo' );

$edit->Insert ( '1.0', "one\ntwo\nthree" );
is ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree", 'Insert records text' );

$edit->tagAdd ( 'sel', '1.0', '2.0' );
$edit->IndentSelectedLines;
is ( $edit->Get ( '1.0', 'end-1c' ), "\tone\n\ttwo\nthree", 'IndentSelectedLines' );
$edit->UnindentSelectedLines;
is ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree", 'UnindentSelectedLines' );

$edit->tagAdd ( 'sel', '1.0', '2.0' );
$edit->CommentSelectedLines;
is ( $edit->Get ( '1.0', 'end-1c' ), "# one\n# two\nthree", 'CommentSelectedLines' );
$edit->UncommentSelectedLines;
is     ( $edit->Get ( '1.0', 'end-1c' ), "one\ntwo\nthree", 'UncommentSelectedLines' );
cmp_ok ( $edit->numberChanges, '>', 0, 'TextEdit still records undo history' );

my $called = 0;
$edit->SetGUICallbacks ( [ sub { $called++ } ] );
$edit->CallNextGUICallback;
is ( $called, 1, 'GUI callback queue runs' );

$mw->destroy;
done_testing ();
