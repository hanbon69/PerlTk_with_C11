use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $undo = $mw->TextUndo;

$undo->PushUndo ('first');
is ( $undo->numberChanges, 1,       'PushUndo adds a history item' );
is ( $undo->PopUndo,       'first', 'PopUndo returns the last item' );
is ( $undo->PopUndo,       undef,   'PopUndo on an empty stack returns undef' );

$undo->PushRedo ('redo-one');
$undo->PushRedo ('redo-two');
is ( $undo->ShiftRedo, 'redo-one', 'ShiftRedo removes the oldest redo item' );
is ( $undo->PopRedo,   'redo-two', 'PopRedo removes the newest redo item' );

is ( $undo->OperationMode, 'normal', 'default operation mode is normal' );
$undo->OperationMode ('undo');
$undo->AddOperation  ('while-undoing');
is ( $undo->SizeRedo, 1, 'AddOperation in undo mode records redo' );
$undo->OperationMode ('redo');
$undo->AddOperation  ('while-redoing');
is ( $undo->numberChanges, 1, 'AddOperation in redo mode records undo' );
$undo->OperationMode ('normal');

my $bad_mode = eval { $undo->OperationMode ('broken'); $undo->AddOperation ('x'); 1 };
ok   ( !$bad_mode, 'invalid operation mode is rejected' );
like ( $@, qr/invalid Tk86 undo operation mode/, 'invalid mode reports an error' );
$undo->OperationMode ('normal');
$undo->ResetUndo;

is ( $undo->FileName, undef, 'FileName starts undefined' );
$undo->FileName ('draft.txt');
is ( $undo->FileName,      'draft.txt', 'FileName stores a name' );
is ( $undo->PerlIO_layers, '',          'PerlIO_layers defaults to empty' );
$undo->PerlIO_layers (':encoding(UTF-8)');
is ( $undo->PerlIO_layers, ':encoding(UTF-8)', 'PerlIO_layers stores layers' );
$undo->PerlIO_layers ('');

my ( $file, $filename ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
close($file);
$undo->Insert ( '1.0', 'saved text' );
ok ( $undo->Save ($filename), 'Save writes the document' );
is ( $undo->FileName,      $filename, 'Save records the file name' );
is ( $undo->numberChanges, 0,         'Save resets undo history' );
open( my $saved, '<', $filename ) or die "open $filename: $!";
local $/;
my $saved_text = <$saved>;
close($saved);
is ( $saved_text, 'saved text', 'Save writes the current text' );

$undo->EmptyDocument;
is ( $undo->Get ( '1.0', 'end-1c' ), '',    'EmptyDocument clears the text' );
is ( $undo->FileName,                undef, 'EmptyDocument clears the file name' );
ok ( $undo->Load ($filename), 'Load reads a document' );
is ( $undo->Get ( '1.0', 'end-1c' ), 'saved text', 'Load restores the file text' );
is ( $undo->FileName,                $filename,    'Load records the file name' );

my ( $include_file, $include_name ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
print {$include_file} 'included';
close($include_file);
$undo->EmptyDocument;
$undo->Insert ( '1.0', 'base' );
ok   ( $undo->IncludeFile ($include_name), 'IncludeFile appends a file' );
like ( $undo->Get ( '1.0', 'end' ), qr/base\s*included/, 'IncludeFile appends file contents' );
ok   ( !$undo->IncludeFile ('/no/such/tk86/file'), 'IncludeFile rejects a missing file' );

$undo->EmptyDocument;
$undo->Insert  ( '1.0', 'abcdef' );
$undo->tagAdd  ( 'sel', '1.0', '1.2' );
$undo->tagAdd  ( 'sel', '1.4', '1.6' );
$undo->markSet ( 'insert', '1.3' );
$undo->MarkSelectionsSavePositions;
is_deeply ( [ Tk86::splitList ( $undo->tagRanges ('sel') ) ],
    [], 'selection marks clear sel ranges' );
$undo->RestoreSelectionsMarkedSaved;
is_deeply (
    [ Tk86::splitList ( $undo->tagRanges ('sel') ) ],
    [ '1.0', '1.2', '1.4', '1.6' ],
    'selection marks restore sel ranges'
);
is ( $undo->Index ('insert'), '1.3', 'selection marks restore the insert mark' );

$undo->EmptyDocument;
$undo->Insert ( '1.0', "a\nb\nc" );
$undo->tagAdd ( 'sel', '1.0', '2.1' );
$undo->MarkSelectionsSavePositions;
is_deeply (
    [ $undo->GetMarkedSelectedLineNumbers ],
    [ 1, 2 ],
    'marked selection reports line numbers'
);
$undo->RestoreSelectionsMarkedSaved;
$undo->insertStringAtStartOfSelectedLines ('# ');
is ( $undo->Get ( '1.0', 'end-1c' ),
    "# a\n# b\nc", 'insertStringAtStartOfSelectedLines prefixes selected lines' );
$undo->deleteStringAtStartOfSelectedLines ('# ');
is ( $undo->Get ( '1.0', 'end-1c' ),
    "a\nb\nc", 'deleteStringAtStartOfSelectedLines removes selected prefixes' );

$mw->destroy;
done_testing ();
