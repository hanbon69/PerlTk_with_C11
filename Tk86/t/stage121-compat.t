use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new ( -title => 'Tk86 stage121' );
my $text = $mw->Text ( -width => 40, -height => 10 );

sub reset_text ($content) {
    $text->Contents  ($content);
    $text->tagRemove ( 'sel', '1.0', 'end' );
    $text->markSet   ( 'insert', '1.0' );
    return;
}

sub sel_ranges () {
    return join ',', Tk86::splitList ( $text->tagRanges ('sel') );
}

# 1. FindNext forward wrap, current mark, and insertion cursor contract.
{
    reset_text ('one two one three');
    is ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ),
        1, 'FindNext forward finds first match' );
    is ( sel_ranges (),            '1.0,1.3', 'FindNext first match selection' );
    is ( $text->Index ('insert'),  '1.3',     'FindNext first insert index' );
    is ( $text->Index ('current'), '1.3',     'FindNext first current mark' );

    is ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ),
        1, 'FindNext forward finds second match' );
    is ( sel_ranges (),            '1.8,1.11', 'FindNext second match selection' );
    is ( $text->Index ('insert'),  '1.11',     'FindNext second insert index' );
    is ( $text->Index ('current'), '1.11',     'FindNext second current mark' );

    is ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ),
        1, 'FindNext forward wraps to first match' );
    is ( sel_ranges (),            '1.0,1.3', 'FindNext wrapped selection' );
    is ( $text->Index ('insert'),  '1.3',     'FindNext wrapped insert index' );
    is ( $text->Index ('current'), '1.3',     'FindNext wrapped current mark' );
    is ( $text->getSelected,       'one',     'FindNext wrapped selected text' );
}

# 2. FindNext backward wrap, current mark, and no-match behavior.
{
    reset_text ('one two one three');
    $text->markSet ( 'insert', 'end' );
    is ( $text->FindNext ( '-backward', '-exact', '-case', 'one' ),
        1, 'FindNext backward finds last match' );
    is ( sel_ranges (),            '1.8,1.11', 'FindNext backward last selection' );
    is ( $text->Index ('insert'),  '1.8',      'FindNext backward insert index' );
    is ( $text->Index ('current'), '1.8',      'FindNext backward current mark' );

    is ( $text->FindNext ( '-backward', '-exact', '-case', 'one' ),
        1, 'FindNext backward finds earlier match' );
    is ( sel_ranges (),           '1.0,1.3', 'FindNext backward earlier selection' );
    is ( $text->Index ('insert'), '1.0',     'FindNext backward earlier insert index' );

    is ( $text->FindNext ( '-backward', '-exact', '-case', 'one' ),
        1, 'FindNext backward wraps to last match' );
    is ( sel_ranges (),            '1.8,1.11', 'FindNext backward wrapped selection' );
    is ( $text->Index ('insert'),  '1.8',      'FindNext backward wrapped insert index' );
    is ( $text->Index ('current'), '1.8',      'FindNext backward wrapped current mark' );

    reset_text ('alpha beta');
    $text->markSet ( 'insert', '1.4' );
    is ( $text->FindNext ( '-forward', '-exact', '-case', 'missing' ),
        0, 'FindNext no match returns 0' );
    is ( $text->Index ('insert'), '1.4', 'FindNext no match preserves insert' );
    is ( sel_ranges (),           '',    'FindNext no match clears selection' );

    reset_text ('one two');
    is ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ),
        1, 'FindNext single match first call' );
    is ( $text->FindNext ( '-forward', '-exact', '-case', 'one' ),
        0, 'FindNext wrapping to same match returns 0' );
    is ( sel_ranges (),           '1.0,1.3', 'FindNext same-match wrap keeps selection' );
    is ( $text->Index ('insert'), '1.3',     'FindNext same-match wrap keeps insert' );
}

# 3. FindNext case and regexp modes after wrapping.
{
    reset_text ('Alpha one ALPHA one');
    is ( $text->FindNext ( '-forward', '-exact', '-nocase', 'alpha' ),
        1, 'FindNext nocase finds first match' );
    is ( sel_ranges (), '1.0,1.5', 'FindNext nocase selection' );
    is ( $text->FindNext ( '-forward', '-exact', '-nocase', 'alpha' ),
        1, 'FindNext nocase finds second match' );
    is ( sel_ranges (), '1.10,1.15', 'FindNext nocase second selection' );
    is ( $text->FindNext ( '-forward', '-exact', '-nocase', 'alpha' ),
        1, 'FindNext nocase wraps to first match' );
    is ( sel_ranges (), '1.0,1.5', 'FindNext nocase wrapped selection' );

    reset_text ('item12 item34 item56');
    is ( $text->FindNext ( '-forward', '-regexp', '-case', 'item\d\d' ),
        1, 'FindNext regexp finds first match' );
    is ( $text->getSelected, 'item12', 'FindNext regexp selected text' );
    is ( $text->FindNext ( '-forward', '-regexp', '-case', 'item\d\d' ),
        1, 'FindNext regexp finds second match' );
    is ( $text->getSelected, 'item34', 'FindNext regexp second selected text' );
    is ( $text->FindNext ( '-forward', '-regexp', '-case', 'item\d\d' ),
        1, 'FindNext regexp finds third match' );
    is ( $text->getSelected, 'item56', 'FindNext regexp third selected text' );
    is ( $text->FindNext ( '-forward', '-regexp', '-case', 'item\d\d' ),
        1, 'FindNext regexp wraps to first match' );
    is ( $text->getSelected, 'item12', 'FindNext regexp wrapped selected text' );
}

# 4. FindAll remains non-wrapping and reports exact match count.
{
    reset_text ('one two one three one');
    is ( $text->FindAll ( '-exact', '-case', 'one' ), 3, 'FindAll returns match count' );
    is ( sel_ranges (), '1.0,1.3,1.8,1.11,1.18,1.21',    'FindAll selects non-wrapped ranges' );
    reset_text ('alpha beta');
    is ( $text->FindAll ( '-exact', '-case', 'missing' ), 0, 'FindAll no match returns 0' );
    is ( sel_ranges (), '', 'FindAll no match leaves selection empty' );
    reset_text ('aaaa');
    is ( $text->FindAll ( '-exact', '-case', 'aa' ), 2, 'FindAll counts non-overlapping matches' );
    is ( sel_ranges (), '1.0,1.4', 'FindAll adjacent non-overlapping ranges merge' );
}

# 5. ReplaceSelectionsWith updates all ranges, insert cursor, and cleans marks.
{
    reset_text ('abcdef');
    $text->tagAdd  ( 'sel', '1.0', '1.1' );
    $text->tagAdd  ( 'sel', '1.4', '1.5' );
    $text->markSet ( 'insert', '1.0' );
    is ( $text->ReplaceSelectionsWith ('X'), undef,    'ReplaceSelectionsWith returns undef' );
    is ( $text->Get ( '1.0', 'end-1c' ),     'XbcdXf', 'ReplaceSelectionsWith updates all ranges' );
    is ( $text->Index ('insert'),
        '1.5', 'ReplaceSelectionsWith moves insert to last replacement end' );
    my @marks = $text->markNames;
    ok ( !( grep { /^mark_sel_/ } @marks ),  'ReplaceSelectionsWith unsets temporary marks' );
    ok ( ( grep { $_ eq 'insert' } @marks ), 'ReplaceSelectionsWith keeps insert mark' );

    reset_text ('abcdef');
    $text->tagAdd ( 'sel', '1.1', '1.3' );
    $text->tagAdd ( 'sel', '1.4', '1.5' );
    is ( $text->ReplaceSelectionsWith ('YZ'),
        undef, 'ReplaceSelectionsWith multi-char returns undef' );
    is ( $text->Get ( '1.0', 'end-1c' ),
        'aYZdYZf', 'ReplaceSelectionsWith multi-char updates ranges' );
    is ( $text->Index ('insert'), '1.6', 'ReplaceSelectionsWith multi-char insert cursor' );
    @marks = $text->markNames;
    ok ( !( grep { /^mark_sel_/ } @marks ), 'ReplaceSelectionsWith multi-char unsets marks' );

    reset_text ('abcdef');
    $text->markSet ( 'insert', '1.2' );
    is ( $text->ReplaceSelectionsWith ('X'),
        undef, 'ReplaceSelectionsWith no selection returns undef' );
    is ( $text->Get ( '1.0', 'end-1c' ), 'abcdef',
        'ReplaceSelectionsWith no selection keeps text' );
    is ( $text->Index ('insert'), '1.2', 'ReplaceSelectionsWith no selection keeps insert' );
    @marks = $text->markNames;
    ok ( !( grep { /^mark_sel_/ } @marks ), 'ReplaceSelectionsWith no selection creates no marks' );

    reset_text ('abcdef');
    $text->tagAdd ( 'sel', '1.0', '1.1' );
    is ( $text->ReplaceSelectionsWith (''), undef, 'ReplaceSelectionsWith empty returns undef' );
    is ( $text->Get ( '1.0', 'end-1c' ), 'bcdef', 'ReplaceSelectionsWith empty deletes selection' );
    is ( $text->Index ('insert'),        '1.0',   'ReplaceSelectionsWith empty insert position' );
}

# 6. FindAndReplaceAll remains bounded and records one TextUndo step.
{
    reset_text ('a a a');
    is ( $text->FindAndReplaceAll ( '-exact', '-case', 'a', 'aa' ),
        3, 'FindAndReplaceAll replacement containing match terminates' );
    is ( $text->Get ( '1.0', 'end-1c' ),
        'aa aa aa', 'FindAndReplaceAll replacement containing match result' );
    is ( $text->Index ('insert'), '1.8', 'FindAndReplaceAll inserts at final replacement end' );

    reset_text ('one two one');
    my $undo = $mw->TextUndo;
    $undo->Insert ( '1.0', 'one two one' );
    my $changes = $undo->numberChanges;
    is ( $undo->FindAndReplaceAll ( '-exact', '-case', 'one', 'ONE' ),
        2, 'TextUndo FindAndReplaceAll match count' );
    is ( $undo->Index ('insert'), '1.11',       'TextUndo FindAndReplaceAll insert cursor' );
    is ( $undo->numberChanges,    $changes + 1, 'TextUndo FindAndReplaceAll uses one change' );
    $undo->undo;
    is ( $undo->Get ( '1.0', 'end-1c' ), 'one two one', 'TextUndo undo restores replacement' );
    $undo->destroy;
}

$text->destroy;
$mw->destroy;
done_testing ();
