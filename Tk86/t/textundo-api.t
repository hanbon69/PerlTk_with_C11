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

$undo->EmptyDocument;
$undo->ResetUndo;
$undo->addGlobStart;
is ( $undo->GlobCount, 1, 'addGlobStart increments the glob count' );
$undo->Insert ( '1.0', 'a' );
$undo->Insert ( 'end', 'b' );
$undo->addGlobEnd;
is ( $undo->GlobCount, 0, 'addGlobEnd clears the glob count' );
$undo->GlobStart;
is ( $undo->GlobCount, 1, 'GlobStart aliases addGlobStart' );
$undo->GlobEnd;
is ( $undo->GlobCount, 0, 'GlobEnd aliases addGlobEnd' );
is_deeply (
    $undo->GlobStart_UNDO,
    [ 'GlobEnd', 'GlobEnd_UNDO' ],
    'GlobStart_UNDO builds the matching marker'
);
is_deeply (
    $undo->GlobEnd_UNDO,
    [ 'GlobStart', 'GlobStart_UNDO' ],
    'GlobEnd_UNDO builds the matching marker'
);
is ( Tk86::TextUndo->ClassInit ($mw), 'Tk86::TextUndo', 'ClassInit returns the class' );
is ( $undo->numberChanges,            1,                'glob operations record one undo step' );
is ( $undo->Get ( '1.0', 'end-1c' ),  'ab',             'glob operations keep the text' );
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), '', 'glob undo removes all grouped edits' );
$undo->redo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'ab', 'glob redo restores all grouped edits' );

$undo->EmptyDocument;
$undo->insert ( '1.0', 'x' );
is ( $undo->numberChanges, 1, 'lowercase insert records undo' );
$undo->delete ('1.0');
is ( $undo->numberChanges, 2, 'lowercase delete records undo' );
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'x', 'undo restores lowercase delete' );

$undo->EmptyDocument;
$undo->Insert ( '1.0', 'alpha beta' );
$undo->tagAdd ( 'sel', '1.0', '1.5' );
is ( $undo->clipboardCut,            'alpha', 'clipboardCut returns the selection' );
is ( $undo->Get ( '1.0', 'end-1c' ), ' beta', 'clipboardCut removes the selection' );
$undo->markSet ( 'insert', '1.0' );
$undo->clipboardPaste;
is ( $undo->Get ( '1.0', 'end-1c' ), 'alpha beta', 'clipboardPaste restores the selection text' );

$undo->EmptyDocument;
$undo->Insert ( '1.0', "ab\ncd" );
$undo->tagAdd ( 'sel', '1.0', '2.2' );
$undo->clipboardColumnCut;
is ( $undo->Get ( '1.0', 'end-1c' ), "\n", 'clipboardColumnCut removes the column' );
$undo->unselectAll;
$undo->markSet ( 'insert', '1.0' );
$undo->clipboardColumnPaste;
is ( $undo->Get ( '1.0', 'end-1c' ), "ab\ncd", 'clipboardColumnPaste restores the column' );

$undo->EmptyDocument;
$undo->Insert ( '1.0', "ab\ncd" );
$undo->tagAdd ( 'sel', '1.0', '2.2' );
my $changes_before_column = $undo->numberChanges;
$undo->Column_Copy_or_Cut (1);
is ( $undo->Get ( '1.0', 'end-1c' ), "\n", 'Column_Copy_or_Cut removes the selected column' );
is ( $undo->numberChanges, $changes_before_column + 1, 'Column_Copy_or_Cut records one undo step' );
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), "ab\ncd", 'Column_Copy_or_Cut undo restores the column' );

$undo->EmptyDocument;
$undo->Insert  ( '1.0', 'abc' );
$undo->markSet ( 'insert', '1.3' );
$undo->Delete  ( '1.2', '1.3' );
my $changes_before_merge = $undo->numberChanges;
$undo->InsertKeypress ('d');
is ( $undo->Get ( '1.0', 'end-1c' ), 'abd', 'InsertKeypress inserts text' );
is ( $undo->numberChanges, $changes_before_merge,
    'InsertKeypress merges type-ahead into the previous delete' );
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'abc', 'merged type-ahead undoes together with the delete' );

$undo->EmptyDocument;
$undo->Insert         ( '1.0', 'abc' );
$undo->markSet        ( 'insert', '1.1' );
$undo->OverstrikeMode (1);
my $changes_before_overstrike = $undo->numberChanges;
$undo->InsertKeypress ('X');
is ( $undo->Get ( '1.0', 'end-1c' ), 'aXc', 'overstrike replaces one character' );
is (
    $undo->numberChanges,
    $changes_before_overstrike + 1,
    'overstrike replacement is a single undo step'
);
$undo->undo;
is ( $undo->Get ( '1.0', 'end-1c' ), 'abc', 'overstrike undo restores text' );
$undo->OverstrikeMode (0);

my $progress = $undo->TextUndoFileProgress ( 'Loading', 'doc.txt', 10, 5, 10 );
isa_ok ( $progress, 'Tk86::Toplevel', 'file progress popup' );
is     ( $progress->{ACTION},           'Loading',           'file progress action' );
is     ( $progress->{COUNT},            'lines: 10',         'file progress line count' );
is     ( $progress->{FILENAME},         'Filename: doc.txt', 'file progress filename' );
is     ( $progress->{PROGBAR}->manager, 'place',             'file progress bar is placed' );
$undo->TextUndoFileProgress ( 'Loading', 'doc.txt', 10, undef, undef );
is ( $progress->{PROGBAR}->manager, '', 'file progress bar hides without totals' );
$undo->CloseFileProgress;
ok ( !$progress->Exists, 'CloseFileProgress destroys the popup' );

$undo->ResetUndo;
$undo->Delete ( '1.0', 'end' );
$undo->Insert ( '1.0', 'base' );
$undo->ResetUndo;
$undo->GlobStart;
$undo->Insert ( 'end-1c', ' one' );
$undo->Insert ( 'end-1c', ' two' );
is ( $undo->numberChanges, 0, 'operations inside a glob are not recorded separately' );
$undo->GlobEnd;
is ( $undo->numberChanges, 1, 'GlobEnd records one combined change' );
$undo->undo;
is ( $undo->_text, 'base', 'undo restores the text from before the glob' );
$undo->redo;
is ( $undo->_text, 'base one two', 'redo restores the whole glob' );

$undo->ResetUndo;
$undo->Insert ( 'end-1c', '!' );
$undo->focus;
$undo->eventGenerate ('<<Undo>>');
$mw->update;
is ( $undo->_text, 'base one two', '<<Undo>> invokes undo' );
$undo->eventGenerate ('<<Redo>>');
$mw->update;
is ( $undo->_text, 'base one two!', '<<Redo>> invokes redo' );

my $popup = $mw->TextUndo;
my ( $load_fh, $load_name ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
print {$load_fh} 'popup load';
close($load_fh);
{
    no warnings 'redefine';
    local *Tk86::TextUndo::CreateFileSelect = sub { return $load_name };
    is ( $popup->FileLoadPopup, 1, 'FileLoadPopup loads a selected file' );
}
is ( $popup->Get ( '1.0', 'end-1c' ), 'popup load', 'FileLoadPopup loads the text' );
is ( $popup->FileName,                $load_name,   'FileLoadPopup records the file name' );

my ( $save_fh, $save_name ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
close($save_fh);
$popup->Insert ( 'end', '!' );
{
    no warnings 'redefine';
    local *Tk86::TextUndo::CreateFileSelect = sub { return $save_name };
    is ( $popup->FileSaveAsPopup, 1, 'FileSaveAsPopup saves a selected file' );
}
is ( $popup->FileName, $save_name, 'FileSaveAsPopup records the file name' );
open( my $saved_popup, '<', $save_name ) or die "open $save_name: $!";
local $/;
my $saved_popup_text = <$saved_popup>;
close($saved_popup);
is ( $saved_popup_text, 'popup load!', 'FileSaveAsPopup writes the text' );

my ( $include_fh, $include_name ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
print {$include_fh} ' included';
close($include_fh);
{
    no warnings 'redefine';
    local *Tk86::TextUndo::CreateFileSelect = sub { return $include_name };
    is ( $popup->IncludeFilePopup, 1, 'IncludeFilePopup includes a selected file' );
}
like ( $popup->Get ( '1.0', 'end' ), qr/popup load! included/,
    'IncludeFilePopup appends the file' );

$popup->FileName (undef);
$popup->Insert   ( 'end', '?' );
{
    no warnings 'redefine';
    local *Tk86::TextUndo::CreateFileSelect = sub { return undef };
    is ( $popup->Save, 0, 'Save cancels when the SaveAs dialog is cancelled' );
}
my ( $fallback_fh, $fallback_name ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
close($fallback_fh);
{
    no warnings 'redefine';
    local *Tk86::TextUndo::CreateFileSelect = sub { return $fallback_name };
    is ( $popup->Save, 1, 'Save falls back to SaveAs without a file name' );
}
open( my $fallback_read, '<', $fallback_name ) or die "open $fallback_name: $!";
local $/;
my $fallback_text = <$fallback_read>;
close($fallback_read);
like ( $fallback_text, qr/popup load! included\?/, 'Save fallback writes the current text' );

$popup->FileName (undef);
$popup->Insert   ( 'end', '#' );
{
    no warnings 'redefine';
    local *Tk86::MainWindow::messageBox = sub { return 'Cancel' };
    is ( $popup->ConfirmDiscard, 0, 'ConfirmDiscard honors Cancel' );
}
{
    no warnings 'redefine';
    local *Tk86::MainWindow::messageBox = sub { return 'No' };
    is ( $popup->ConfirmDiscard, 1, 'ConfirmDiscard honors No' );
}
my ( $confirm_fh, $confirm_name ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
close($confirm_fh);
{
    no warnings 'redefine';
    local *Tk86::MainWindow::messageBox     = sub { return 'Yes' };
    local *Tk86::TextUndo::CreateFileSelect = sub { return $confirm_name };
    is ( $popup->ConfirmDiscard, 1, 'ConfirmDiscard saves through SaveAs' );
}
open( my $confirm_read, '<', $confirm_name ) or die "open $confirm_name: $!";
local $/;
my $confirm_text = <$confirm_read>;
close($confirm_read);
like ( $confirm_text, qr/popup load! included\?#/, 'ConfirmDiscard SaveAs writes the text' );
{
    no warnings 'redefine';
    local *Tk86::MainWindow::messageBox     = sub { return 'Yes' };
    local *Tk86::TextUndo::CreateFileSelect = sub { return undef };
    $popup->FileName (undef);
    $popup->Insert   ( 'end', '$' );
    is ( $popup->ConfirmDiscard, 0, 'ConfirmDiscard stops when SaveAs is cancelled' );
}
{
    no warnings 'redefine';
    local *Tk86::MainWindow::messageBox = sub { return 'No' };
    $popup->ConfirmEmptyDocument;
    is ( $popup->Get ( '1.0', 'end-1c' ), '', 'ConfirmEmptyDocument clears after confirmation' );
}

my $exit_top  = $mw->Toplevel;
my $exit_edit = $exit_top->TextUndo;
$exit_edit->ConfirmExit;
ok ( !$exit_top->Exists, 'ConfirmExit destroys an unchanged toplevel' );

my $undo_helper = $mw->TextUndo;
my $insert_undo = $undo_helper->insert_UNDO ( '1.0', "ab\ncd" );
is_deeply (
    $insert_undo,
    [ 'delete', '1.0', '2.2' ],
    'TextUndo insert_UNDO computes the delete range'
);
$undo_helper->Insert ( '1.0', 'plain' );
my $delete_undo = $undo_helper->delete_UNDO ( '1.0', '1.5' );
is_deeply (
    $delete_undo,
    [ 'insert', '1.0', 'plain', [] ],
    'TextUndo delete_UNDO returns insertion data'
);
$undo_helper->Delete ( '1.0', 'end' );
$undo_helper->Insert ( '1.0', 'ab' );
$undo_helper->tagAdd ( 'bold', '1.0', '1.2' );
my $tagged_undo = $undo_helper->delete_UNDO ( '1.0', '1.2' );
is_deeply (
    $tagged_undo,
    [ 'insert', '1.0', 'ab', ['bold'] ],
    'TextUndo delete_UNDO preserves tags'
);

$mw->destroy;
done_testing ();
