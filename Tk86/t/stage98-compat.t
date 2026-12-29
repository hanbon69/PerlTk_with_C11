use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use Tk86::MainWindow;
use Tk86::TextUndo ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
my $u  = $mw->TextUndo ( -width => 30, -height => 5 );
$u->pack;
$mw->update;

# 1. Undo/redo stack and operation mode return contracts.
{
    is ( $u->ResetUndo,               undef, 'ResetUndo returns undef' );
    is ( $u->PushUndo ('a'),          1,     'PushUndo first item returns stack size' );
    is ( $u->PushUndo ( 'b', 'c' ),   3,     'PushUndo multiple items returns stack size' );
    is ( $u->numberChanges,           3,     'PushUndo updates undo stack size' );
    is ( $u->PushRedo ('r1'),         1,     'PushRedo first item returns stack size' );
    is ( $u->PushRedo ( 'r2', 'r3' ), 3,     'PushRedo multiple items returns stack size' );
    is ( $u->SizeRedo,                3,     'PushRedo updates redo stack size' );
    is ( $u->getUndoAtIndex (0),      'a',   'getUndoAtIndex returns first item' );
    is ( $u->getUndoAtIndex (99),     undef, 'getUndoAtIndex missing returns undef' );
    is ( $u->getRedoAtIndex (0),      'r1',  'getRedoAtIndex returns first item' );
    is ( $u->getRedoAtIndex (99),     undef, 'getRedoAtIndex missing returns undef' );
    is ( $u->PopUndo,                 'c',   'PopUndo returns last item' );
    is ( $u->PopRedo,                 'r3',  'PopRedo returns last item' );
    is ( $u->ShiftRedo,               'r1',  'ShiftRedo returns oldest item' );
    is ( $u->numberChanges,           2,     'PopUndo leaves expected undo count' );
    is ( $u->SizeRedo,                1,     'PopRedo/ShiftRedo leave expected redo count' );

    is ( $u->OperationMode,          'normal', 'OperationMode default is normal' );
    is ( $u->OperationMode ('undo'), 'undo',   'OperationMode setter returns new mode' );
    is ( $u->OperationMode,          'undo',   'OperationMode query returns set mode' );
    is ( $u->GlobCount,              0,        'GlobCount default is zero' );
    is ( $u->GlobCount (2),          2,        'GlobCount setter returns assigned count' );
    is ( $u->GlobCount,              2,        'GlobCount query returns assigned count' );
    $u->GlobCount (0);

    $u->ResetUndo;
    $u->OperationMode ('normal');
    is ( $u->AddOperation ('op1'), 1, 'AddOperation normal returns undo stack size' );
    $u->OperationMode ('undo');
    is ( $u->AddOperation ('op2'), 1, 'AddOperation undo returns redo stack size' );
    $u->OperationMode ('redo');
    is ( $u->AddOperation ('op3'), 2, 'AddOperation redo returns undo stack size' );
    $u->ResetUndo;
    $u->OperationMode ('normal');
    $u->PushRedo      ('redo-check');
    $u->CheckForRedoShuffle;
    is ( $u->SizeRedo, 1, 'CheckForRedoShuffle no-op keeps redo stack' );

    # Restore Tk 8.4 empty mode behavior separately.
    $u->OperationMode ('normal');
    is ( $u->OperationMode (undef), undef, 'OperationMode undef setter returns undef' );
    $u->OperationMode ('normal');
    $u->ResetUndo;
    is ( $u->CheckForRedoShuffle, undef, 'CheckForRedoShuffle returns undef' );
    is ( $u->dump_array ('why'),  undef, 'dump_array returns undef' );
}

# 2. Glob grouping return contracts while preserving grouped undo state.
{
    $u->EmptyDocument;
    $u->ResetUndo;
    $u->OperationMode ('normal');
    is ( $u->addGlobStart, 1,     'addGlobStart returns new glob count' );
    is ( $u->GlobCount,    1,     'addGlobStart increments glob count' );
    is ( $u->addGlobEnd,   undef, 'addGlobEnd returns undef' );
    is ( $u->GlobCount,    0,     'addGlobEnd clears glob count' );

    is ( $u->GlobStart, 1, 'GlobStart returns new glob count' );
    is ( $u->GlobCount, 1, 'GlobStart increments glob count' );
    $u->Insert ( '1.0', 'a' );
    $u->Insert ( 'end', 'b' );
    is ( $u->GlobEnd,       0, 'GlobEnd returns resulting glob count' );
    is ( $u->GlobCount,     0, 'GlobEnd clears glob count' );
    is ( $u->numberChanges, 1, 'grouped edits record one undo step' );
    $u->undo;
    is ( $u->Get ( '1.0', 'end-1c' ), '', 'grouped undo removes grouped edits' );
    $u->redo;
    is ( $u->Get ( '1.0', 'end-1c' ), 'ab', 'grouped redo restores grouped edits' );

    is_deeply (
        $u->GlobStart_UNDO,
        [ 'GlobEnd', 'GlobEnd_UNDO' ],
        'GlobStart_UNDO marker contract'
    );
    is_deeply (
        $u->GlobEnd_UNDO,
        [ 'GlobStart', 'GlobStart_UNDO' ],
        'GlobEnd_UNDO marker contract'
    );
    is_deeply (
        $u->GlobStart_UNDO ('custom'),
        [ 'GlobEnd', 'custom' ],
        'GlobStart_UNDO custom marker'
    );
    is_deeply (
        $u->GlobEnd_UNDO ('custom'),
        [ 'GlobStart', 'custom' ],
        'GlobEnd_UNDO custom marker'
    );
}

# 3. Editing operation return contracts and undo/redo state.
{
    is ( $u->EmptyDocument,           undef, 'EmptyDocument returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ), '',    'EmptyDocument clears text' );
    is ( $u->numberChanges,           0,     'EmptyDocument resets undo stack' );
    is ( $u->FileName,                undef, 'EmptyDocument clears file name' );

    is ( $u->Insert ( '1.0', 'abc' ),       undef,    'Insert returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ),       'abc',    'Insert writes text' );
    is ( $u->Insert ( '1.3', 'def' ),       undef,    'second Insert returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ),       'abcdef', 'second Insert appends text' );
    is ( $u->Delete ( '1.0', '1.1' ),       undef,    'Delete returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ),       'bcdef',  'Delete removes text' );
    is ( $u->Replace ( '1.0', '1.1', 'Z' ), undef,    'Replace extension returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ),       'Zcdef',  'Replace updates text' );

    my $insert_undo = $u->insert_UNDO ( '1.0', 'xy' );
    is        ( ref($insert_undo), 'ARRAY', 'insert_UNDO returns arrayref' );
    is_deeply ( $insert_undo, [ 'delete', '1.0', '1.2' ], 'insert_UNDO computes delete range' );
    my $delete_undo = $u->delete_UNDO ( '1.0', '1.2' );
    is        ( ref($delete_undo), 'ARRAY', 'delete_UNDO returns arrayref' );
    is_deeply ( $delete_undo, [ 'insert', '1.0', 'Zc', [] ], 'delete_UNDO preserves text data' );

    is ( $u->insert ( '1.0', 'P' ),   0,        'lowercase insert returns zero' );
    is ( $u->Get ( '1.0', 'end-1c' ), 'PZcdef', 'lowercase insert updates text' );
    is ( $u->delete ( '1.0', '1.1' ), undef,    'lowercase delete returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ), 'Zcdef',  'lowercase delete removes text' );
    is ( $u->InsertKeypress ('Q'),    undef,    'InsertKeypress returns undef' );
    is ( $u->InsertKeypress (''),     undef,    'InsertKeypress empty returns undef' );
    $u->OverstrikeMode (1);
    is ( $u->InsertKeypress ('W'), undef, 'Overstrike InsertKeypress returns undef' );
    $u->OverstrikeMode (0);

    $u->EmptyDocument;
    $u->Insert ( '1.0', 'abc' );
    is ( $u->undo,                    undef,    'undo returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ), '',       'undo restores document' );
    is ( $u->redo,                    'normal', 'redo returns normal mode' );
    is ( $u->Get ( '1.0', 'end-1c' ), 'abc',    'redo restores text' );
    $u->ResetUndo;
    is ( $u->undo, undef, 'empty undo returns undef' );
    is ( $u->redo, undef, 'empty redo returns undef' );
}

# 4. Clipboard, selection helper, and menu return contracts.
{
    $u->EmptyDocument;
    $u->Insert ( '1.0', 'alpha beta' );
    is ( $u->ReplaceSelectionsWith ('Q'), undef, 'ReplaceSelectionsWith returns undef' );

    $u->EmptyDocument;
    $u->Insert ( '1.0', 'ab' );
    $u->tagAdd ( 'sel', '1.0', '1.1' );
    is ( $u->clipboardCut,            'a', 'clipboardCut returns selected value extension' );
    is ( $u->Get ( '1.0', 'end-1c' ), 'b', 'clipboardCut removes selected text' );
    $u->markSet ( 'insert', '1.0' );
    is ( $u->clipboardPaste,          undef, 'clipboardPaste returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ), 'ab',  'clipboardPaste restores text' );

    $u->EmptyDocument;
    $u->Insert ( '1.0', "ab\ncd" );
    $u->tagAdd ( 'sel', '1.0', '2.2' );
    is ( $u->clipboardColumnCut,      undef, 'clipboardColumnCut returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ), "\n",  'clipboardColumnCut removes column' );
    $u->unselectAll;
    $u->markSet ( 'insert', '1.0' );
    is ( $u->clipboardColumnPaste,    undef,    'clipboardColumnPaste returns undef' );
    is ( $u->Get ( '1.0', 'end-1c' ), "ab\ncd", 'clipboardColumnPaste restores column' );

    $u->EmptyDocument;
    $u->Insert ( '1.0', "ab\ncd" );
    $u->tagAdd ( 'sel', '1.0', '2.2' );
    is ( $u->Column_Copy_or_Cut (0), '', 'Column_Copy_or_Cut returns empty string' );

    is ( ref( $u->FileMenuItems ), 'ARRAY', 'FileMenuItems returns arrayref' );
    is ( ref( $u->EditMenuItems ), 'ARRAY', 'EditMenuItems returns arrayref' );
    $u->EmptyDocument;
    $u->Insert ( '1.0', "a\nb\nc" );
    $u->tagAdd ( 'sel', '1.0', '2.1' );
    is ( $u->MarkSelectionsSavePositions, 0, 'MarkSelectionsSavePositions returns zero' );
    is_deeply (
        [ $u->GetMarkedSelectedLineNumbers ],
        [ 1, 2 ],
        'GetMarkedSelectedLineNumbers returns selected lines'
    );
    is ( $u->RestoreSelectionsMarkedSaved, undef, 'RestoreSelectionsMarkedSaved returns undef' );
    is ( $u->insertStringAtStartOfSelectedLines ('# '),
        undef, 'insertStringAtStartOfSelectedLines returns undef' );
    is ( $u->deleteStringAtStartOfSelectedLines ('# '),
        undef, 'deleteStringAtStartOfSelectedLines returns undef' );
}

# 5. File helper return contracts and Tk86 safe-IO extensions.
{
    is ( $u->FileName,               undef,       'FileName default is undef' );
    is ( $u->FileName ('draft.txt'), 'draft.txt', 'FileName setter returns value' );
    is ( $u->FileName,               'draft.txt', 'FileName getter returns value' );
    is ( $u->PerlIO_layers,          '',          'PerlIO_layers default is empty string' );
    is ( $u->PerlIO_layers (''),     '',          'PerlIO_layers setter returns empty string' );

    $u->EmptyDocument;
    is ( $u->Load ('/no/such/tk86/file'),        0, 'Load missing file returns zero' );
    is ( $u->IncludeFile ('/no/such/tk86/file'), 0, 'IncludeFile missing file returns zero' );

    my ( $fh, $path ) = tempfile ( SUFFIX => '.txt', UNLINK => 1 );
    print {$fh} 'file text';
    close($fh);
    is   ( $u->Load ($path),            1,           'Load existing file returns one' );
    is   ( $u->Get ( '1.0', 'end-1c' ), 'file text', 'Load reads file content' );
    is   ( $u->Save ($path),            1,           'Save returns one' );
    is   ( $u->IncludeFile ($path),     1,           'IncludeFile returns one' );
    like ( $u->Get ( '1.0', 'end-1c' ), qr/file textfile text/, 'IncludeFile appends content' );
    is   ( $u->CloseFileProgress, undef, 'CloseFileProgress without popup returns undef' );
}

$u->destroy;
$mw->destroy;
done_testing ();
