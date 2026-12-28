use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::TextList ();
use Tk86::After    ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TextList ( -width => 40, -height => 10 );
$list->pack;
$mw->update;

# 1. TextList configure/cget setter and unknown option contracts.
{
    is ( $list->cget ('-nosuch'), undef, 'TextList cget unknown option returns undef' );
    my $cfg = $list->configure ( -state => 'disabled' );
    is ( ref($cfg),         'ARRAY', 'TextList configure base setter returns arrayref in scalar' );
    is ( scalar( @{$cfg} ), 0,       'TextList configure base setter scalar arrayref is empty' );
    is ( $list->cget ('-state'), 'disabled', 'TextList configure base setter applies value' );
    my @cfg_list = $list->configure ( -state => 'normal' );
    is ( scalar(@cfg_list), 0, 'TextList configure base setter returns empty list' );

    $cfg = $list->configure ( -selectmode => 'extended' );
    is ( ref($cfg),         'ARRAY', 'TextList configure selectmode setter returns arrayref' );
    is ( scalar( @{$cfg} ), 0,       'TextList configure selectmode setter arrayref is empty' );
    is ( $list->cget ('-selectmode'), 'extended', 'TextList selectmode setter applies value' );
    @cfg_list = $list->configure ( -selectmode => 'browse' );
    is ( scalar(@cfg_list), 0, 'TextList selectmode setter returns empty list' );

    $cfg = $list->configure ( -state => 'normal', -selectmode => 'extended' );
    is ( ref($cfg),         'ARRAY', 'TextList combined configure setter returns arrayref' );
    is ( scalar( @{$cfg} ), 0,       'TextList combined configure setter arrayref is empty' );
    is ( $list->cget ('-selectmode'), 'extended', 'combined setter updates selectmode' );
    is ( $list->cget ('-state'),      'normal',   'combined setter updates state' );
    $list->configure ( -selectmode => 'browse' );

    my $row = $list->configure ('-selectmode');
    is ( ref($row), 'ARRAY',       'TextList configure selectmode query returns arrayref' );
    is ( $row->[0], '-selectmode', 'TextList selectmode query row option' );
    is ( $row->[4], 'browse',      'TextList selectmode query row current' );
}

# 2. SetList, insert, get, and index query contracts.
{
    $list->configure ( -state => 'normal' );
    is ( $list->SetList ( 'one', 'two', 'three' ), 0, 'SetList returns zero' );
    is ( $list->size,                              3, 'SetList sets list size' );
    is ( $list->insert ( 1, 'inserted' ),          0, 'insert returns zero' );
    is ( $list->size,                              4, 'insert increases list size' );

    my $one_scalar = $list->get (1);
    is ( $one_scalar, 1, 'get scalar returns selected element count' );
    my @one_list = $list->get (1);
    is_deeply ( \@one_list, ['inserted'], 'get list returns single element' );
    my $range_scalar = $list->get ( 0, 2 );
    is ( $range_scalar, 3, 'get range scalar returns element count' );
    my @range_list = $list->get ( 0, 2 );
    is_deeply ( \@range_list, [ 'one', 'inserted', 'two' ], 'get range list returns elements' );
    my @end_list = $list->get ('end');
    is ( scalar(@end_list),         1,  'get end list has one empty trailing element' );
    is ( $end_list[0],              '', 'get end element is empty' );
    is ( scalar $list->get ('end'), 1,  'get end scalar returns one item' );

    is ( $list->index,      undef, 'index without argument returns undef' );
    is ( $list->index (0),  0,     'index converts first element to zero' );
    is ( $list->index (-1), 0,     'index clamps negative element to zero' );
    $list->SetList ( 'a', 'b', 'c', 'd' );
    is ( $list->index ('end'), 5, 'index end returns trailing element boundary' );

    my $char = $list->getChar ( '2.0', '2.1' );
    is ( $char,                              'b',   'getChar reads character range' );
    is ( $list->indexChar ('2.0'),           '2.0', 'indexChar preserves character index' );
    is ( $list->insertChar ( '1.0', '>' ),   undef, 'insertChar returns undef' );
    is ( $list->getChar ( '1.0', '1.1' ),    '>',   'insertChar inserts character' );
    is ( $list->deleteChar ( '1.0', '1.1' ), undef, 'deleteChar returns undef' );
    is ( $list->getChar ( '1.0', '1.1' ),    'a',   'deleteChar removes character' );
}

# 3. Element void methods, tags, marks, and query shapes.
{
    $list->SetList ( 'a', 'b', 'c', 'd' );
    is ( $list->activate (1),                 undef, 'activate returns undef' );
    is ( $list->see (1),                      undef, 'see returns undef' );
    is ( $list->selectionAnchor (1),          undef, 'selectionAnchor returns undef' );
    is ( $list->tagAdd ( 'foo', 1, 2 ),       undef, 'tagAdd returns undef' );
    is ( $list->tagNextRange ( 'foo', 0, 9 ), 1,     'tagNextRange maps element range' );
    is ( $list->tagPrevRange ( 'foo', 2, 0 ), 1,     'tagPrevRange maps element range' );
    is ( $list->tagRemove ( 'foo', 1, 2 ),    undef, 'tagRemove returns undef' );
    ok ( !defined $list->tagNextRange ( 'foo', 0, 9 ), 'tagRemove removes element tag' );

    $list->markUnset ('anchor');
    is ( $list->markSet ( 'm1', 2 ),                undef, 'markSet returns undef' );
    is ( $list->markNext (0),                       'm1',  'markNext returns next mark' );
    is ( $list->markPrevious (3),                   'm1',  'markPrevious returns previous mark' );
    is ( $list->tagAddChar ( 'bar', '1.0', '1.2' ), undef, 'tagAddChar returns undef' );
    my $next_char = $list->tagNextRangeChar ( 'bar', '1.0' );
    is ( ref($next_char), 'ARRAY', 'tagNextRangeChar scalar returns arrayref' );
    is ( $next_char->[0], '1.0',   'tagNextRangeChar returns translated start index' );
    is ( $list->tagRemoveChar ( 'bar', '1.0', '1.2' ), undef, 'tagRemoveChar returns undef' );
    is ( $list->markSetChar ( 'm2', '1.0' ),           undef, 'markSetChar returns undef' );
    is ( $list->markNextChar ('1.0'),                  'm2',  'markNextChar returns next mark' );
    is ( $list->markPreviousChar ('2.0'), 'm2', 'markPreviousChar returns previous mark' );
}

# 4. Selection query, setter, clear range, all-selected, and delete contracts.
{
    $list->SetList ( 'a', 'b', 'c', 'd' );
    is ( $list->curselection, 0, 'empty curselection scalar returns zero' );
    my @empty = $list->curselection;
    is ( scalar(@empty),               0,     'empty curselection list is empty' );
    is ( $list->selectionSet ( 0, 1 ), undef, 'selectionSet returns undef' );
    is ( $list->curselection,          2,     'selected curselection scalar returns count' );
    my @selected = $list->curselection;
    is_deeply ( \@selected, [ 0, 1 ], 'selected curselection list returns indices' );
    is ( $list->selectionIncludes (0), 1,   'selectionIncludes selected element' );
    is ( $list->selectionIncludes (2), 0,   'selectionIncludes unselected element' );
    is ( $list->getSelected,           'a', 'getSelected scalar returns first selected item' );
    my @selected_items = $list->getSelected;
    is_deeply ( \@selected_items, [ 'a', 'b' ], 'getSelected list returns selected items' );

    is        ( $list->selectionClear ( 0, 0 ), undef, 'selectionClear range returns undef' );
    is_deeply ( [ $list->curselection ], [1], 'selectionClear range removes first element' );
    is        ( $list->selectionClear, undef, 'selectionClear no-arg returns undef' );
    is        ( $list->curselection,   0,     'selectionClear no-arg clears selection' );
    is        ( $list->getSelected,    undef, 'getSelected scalar empty returns undef' );

    is        ( $list->selectAll, undef, 'selectAll returns undef' );
    is_deeply ( [ $list->curselection ], [ 0, 1, 2, 3 ], 'selectAll selects all elements' );
    is        ( $list->unselectAll,  undef, 'unselectAll returns undef' );
    is        ( $list->curselection, 0,     'unselectAll clears selection' );
    is        ( $list->SelectAll,    undef, 'SelectAll alias returns undef' );

    $list->selectionSet ( 1, 2 );
    is ( $list->Cancel,         undef, 'Cancel returns undef' );
    is ( $list->curselection,   0,     'Cancel clears selection' );
    is ( $list->selectAll,      undef, 'selectAll before deleteSelected returns undef' );
    is ( $list->deleteSelected, '',    'deleteSelected returns empty string' );
    is ( $list->size,           0,     'deleteSelected removes selected elements' );

    $list->SetList ( 'a', 'b', 'c' );
    is ( $list->Cntrl_backslash, '', 'Cntrl_backslash browse returns empty string' );
    is ( $list->curselection,    0,  'Cntrl_backslash browse leaves selection empty' );
    $list->configure    ( -selectmode => 'extended' );
    $list->selectionSet (0);
    is ( $list->Cntrl_backslash, undef, 'Cntrl_backslash extended returns undef' );
    is ( $list->curselection,    0,     'Cntrl_backslash extended clears selection' );
    $list->configure ( -selectmode => 'browse' );
}

# 5. Clipboard copy/cut return values while preserving multi-line clipboard content.
{
    $list->SetList      ( 'one', 'two', 'three' );
    $list->selectionSet ( 0, 1 );
    my $copied = $list->clipboardCopy;
    is   ( $copied, 'one', 'clipboardCopy returns first selected line' );
    like ( $list->clipboardGet, qr/one\ntwo/s, 'clipboardCopy stores all selected lines' );
    my $cut = $list->clipboardCut;
    is ( $cut,        'one', 'clipboardCut returns first selected line' );
    is ( $list->size, 1,     'clipboardCut removes selected lines' );
    is_deeply ( [ $list->get (0) ], ['three'], 'clipboardCut keeps unselected line' );
    $list->clipboardPaste;
    is        ( $list->size, 3, 'clipboardPaste appends clipboard lines' );
    is_deeply ( [ $list->get (1) ], ['one'], 'clipboardPaste restores first pasted line' );
}

# 6. Event helper return contracts.
{
    $list->SetList ( 'a', 'b', 'c', 'd' );
    is ( $list->BeginSelect (1), undef, 'BeginSelect returns undef' );
    $list->activate (1);
    is ( $list->UpDown (1), undef, 'UpDown returns undef' );
    is ( $list->{_active},  2,     'UpDown moves active element' );
    is ( $list->Cntrl_Home, undef, 'Cntrl_Home returns undef' );
    is ( $list->{_active},  0,     'Cntrl_Home moves active element' );
    is ( $list->Cntrl_End,  undef, 'Cntrl_End returns undef' );
    is ( $list->{_active},  3,     'Cntrl_End moves active element' );

    $list->selectionSet (0);
    $list->{_previous_element} = undef;
    is ( $list->Motion (1),          1,     'Motion browse returns selected element' );
    is ( $list->Motion (1),          undef, 'Motion repeated element returns undef' );
    is ( $list->BeginExtend (2),     '',    'BeginExtend browse returns empty string' );
    is ( $list->BeginToggle (2),     '',    'BeginToggle browse returns empty string' );
    is ( $list->ExtendUpDown (1),    undef, 'ExtendUpDown browse returns undef' );
    is ( $list->DataExtend (0),      '',    'DataExtend browse returns empty string' );
    is ( $list->ButtonRelease_1 (0), undef, 'ButtonRelease_1 returns undef' );
    is ( $list->AutoScan ( 0, 0 ),   undef, 'AutoScan stop returns undef' );

    $list->configure   ( -selectmode => 'extended' );
    $list->SetList     ( 'a', 'b', 'c', 'd' );
    $list->BeginSelect (1);
    $list->activate    (1);
    my $extended_return = $list->ExtendUpDown (1);
    is ( $extended_return, 2, 'ExtendUpDown extended returns Motion target' );
    is ( $list->{_active}, 2, 'ExtendUpDown extended moves active' );
    $list->configure ( -selectmode => 'browse' );
}

$list->destroy;
$mw->destroy;
done_testing ();
