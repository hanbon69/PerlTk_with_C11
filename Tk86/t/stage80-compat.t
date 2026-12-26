use v5.44;
use Test::More;
use Tk86::MainWindow ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Stage80' );
$mw->geometry ('640x480+20+20');

sub returns_undef {
    my ( $label, $code ) = @_;
    my $result = eval { $code-> () };
    is ( $@,      '',    "$label succeeds" );
    is ( $result, undef, "$label returns undef" );
    return;
}

# 1. Listbox raw command and convenience return contracts.
{
    my $list = $mw->Listbox ( -selectmode => 'extended', -width => 12, -height => 6 )->pack;
    $mw->update;

    returns_undef ( 'Listbox insert',       sub { $list->insert ( 'end', 'a', 'b', 'c' ) } );
    returns_undef ( 'Listbox delete',       sub { $list->delete (1) } );
    returns_undef ( 'Listbox delete range', sub { $list->delete ( 0, 1 ) } );
    $list->delete ( '0', 'end' );
    $list->insert ( 'end', 'a', 'b', 'c' );

    is ( $list->size,    3,   'Listbox size query' );
    is ( $list->get (0), 'a', 'Listbox get single scalar' );
    is_deeply ( [ $list->get ( 0, 1 ) ], [ 'a', 'b' ], 'Listbox get range list' );

    returns_undef ( 'Listbox selectionSet', sub { $list->selectionSet ( 0, 2 ) } );
    is_deeply ( [ $list->curselection ], [ 0, 1, 2 ], 'Listbox curselection query' );
    is ( $list->selectionIncludes (1), 1, 'Listbox selectionIncludes hit' );
    is ( $list->selectionIncludes (9), 0, 'Listbox selectionIncludes miss' );
    returns_undef ( 'Listbox selectionAnchor setter', sub { $list->selectionAnchor (1) } );
    returns_undef ( 'Listbox selectionClear',         sub { $list->selectionClear ( 0, 1 ) } );
    returns_undef ( 'Listbox selection raw set',      sub { $list->selection ( 'set',   2 ) } );
    returns_undef ( 'Listbox selection raw clear',    sub { $list->selection ( 'clear', 2 ) } );
    is_deeply ( [ $list->curselection ], [], 'Listbox selection clear leaves no selection' );

    returns_undef ( 'Listbox activate',     sub { $list->activate (1) } );
    returns_undef ( 'Listbox see',          sub { $list->see (0) } );
    returns_undef ( 'Listbox scan mark',    sub { $list->scan ( 'mark',   1, 1 ) } );
    returns_undef ( 'Listbox scan dragto',  sub { $list->scan ( 'dragto', 2, 2 ) } );
    returns_undef ( 'Listbox Insert alias', sub { $list->Insert ( 'end', 'd' ) } );
    returns_undef ( 'Listbox Delete alias', sub { $list->Delete ('end') } );
    returns_undef ( 'Listbox See alias',    sub { $list->See (0) } );

    is ( $list->nearest (1), 0, 'Listbox nearest query' );
    is ( $list->index (0),   0, 'Listbox index query' );
    my $bbox = $list->bbox (0);
    is ( ref($bbox), 'ARRAY', 'Listbox bbox scalar returns arrayref' );

    my $xview = $list->xview;
    is        ( ref($xview), 'ARRAY', 'Listbox xview query scalar arrayref' );
    is_deeply ( [ $list->xview ], $xview, 'Listbox xview query list matches' );
    my $yview = $list->yview;
    is ( ref($yview), 'ARRAY', 'Listbox yview query scalar arrayref' );
    returns_undef ( 'Listbox xview moveto', sub { $list->xview ( 'moveto', 0 ) } );
    returns_undef ( 'Listbox xview scroll', sub { $list->xview ( 'scroll', 1, 'units' ) } );
    returns_undef ( 'Listbox yview moveto', sub { $list->yview ( 'moveto', 0 ) } );
    returns_undef ( 'Listbox yview scroll', sub { $list->yview ( 'scroll', 1, 'units' ) } );

    is ( $list->itemcget ( 0, '-background' ), undef, 'Listbox itemcget empty is undef' );
    returns_undef ( 'Listbox itemconfigure setter',
        sub { $list->itemconfigure ( 0, '-background', '#112233' ) } );
    is ( $list->itemcget ( 0, '-background' ),
        '#112233', 'Listbox itemcget reads configured value' );
    my $row = scalar $list->itemconfigure ( 0, '-background' );
    is ( ref($row),         'ARRAY', 'Listbox itemconfigure single option returns row arrayref' );
    is ( scalar( @{$row} ), 5,       'Listbox itemconfigure row has five fields' );
    my $rows = scalar $list->itemconfigure (0);
    is ( ref($rows), 'ARRAY', 'Listbox itemconfigure all returns arrayref' );
    ok ( ref( $rows->[0] ) eq 'ARRAY', 'Listbox itemconfigure all rows are arrayrefs' );

    returns_undef ( 'Listbox SetList',        sub { $list->SetList ( 'a', 'b', 'c' ) } );
    returns_undef ( 'Listbox selectAll',      sub { $list->selectAll } );
    returns_undef ( 'Listbox unselectAll',    sub { $list->unselectAll } );
    returns_undef ( 'Listbox SelectAll',      sub { $list->SelectAll } );
    returns_undef ( 'Listbox UpDown',         sub { $list->UpDown (1) } );
    returns_undef ( 'Listbox BeginSelect',    sub { $list->BeginSelect (1) } );
    returns_undef ( 'Listbox Motion',         sub { $list->Motion (2) } );
    returns_undef ( 'Listbox BeginToggle',    sub { $list->BeginToggle (2) } );
    returns_undef ( 'Listbox deleteSelected', sub { $list->deleteSelected } );
    returns_undef ( 'Listbox clipboardPaste', sub { $list->clipboardPaste } );
    is ( $list->getSelected, undef, 'Listbox getSelected empty is undef' );

    $list->destroy;
}

# 2. Entry raw command and convenience return contracts.
{
    my $entry = $mw->Entry ( -width => 20 )->pack;
    $mw->update;

    is ( $entry->get, '', 'Entry get empty remains empty string' );
    returns_undef ( 'Entry insert',            sub { $entry->insert ( 0, 'abcd' ) } );
    returns_undef ( 'Entry icursor',           sub { $entry->icursor (0) } );
    returns_undef ( 'Entry insert alias case', sub { $entry->Insert ('X') } );
    is ( $entry->get, 'Xabcd', 'Entry Insert edits at the insert cursor' );

    returns_undef ( 'Entry icursor 2',      sub { $entry->icursor (2) } );
    returns_undef ( 'Entry selectionRange', sub { $entry->selectionRange ( 0, 2 ) } );
    is ( $entry->selectionPresent, 1, 'Entry selection present after range' );
    returns_undef ( 'Entry selectionClear', sub { $entry->selectionClear } );
    is ( $entry->selectionPresent, 0, 'Entry selection clear removes selection' );
    returns_undef ( 'Entry selectionAdjust',     sub { $entry->selectionAdjust (3) } );
    returns_undef ( 'Entry selectionFrom',       sub { $entry->selectionFrom (0) } );
    returns_undef ( 'Entry selectionTo',         sub { $entry->selectionTo (2) } );
    returns_undef ( 'Entry selection raw clear', sub { $entry->selection ('clear') } );
    is ( $entry->selection ('present'), 0, 'Entry selection present query after raw clear' );
    returns_undef ( 'Entry selection raw range',   sub { $entry->selection ( 'range', 0, 2 ) } );
    returns_undef ( 'Entry selection raw clear 2', sub { $entry->selection ('clear') } );
    is ( $entry->validate, 1, 'Entry validate query' );

    returns_undef ( 'Entry delete',       sub { $entry->delete (1) } );
    returns_undef ( 'Entry delete range', sub { $entry->delete ( 0, 1 ) } );
    returns_undef ( 'Entry Delete alias', sub { $entry->Delete (0) } );
    is ( $entry->get, 'cd', 'Entry Delete alias edits text' );

    is ( $entry->index ('end'), 2, 'Entry index query' );
    my $bbox = $entry->bbox (0);
    is ( ref($bbox), 'ARRAY', 'Entry bbox scalar returns arrayref' );
    my $xview = $entry->xview;
    is        ( ref($xview), 'ARRAY', 'Entry xview query scalar arrayref' );
    is_deeply ( [ $entry->xview ], $xview, 'Entry xview query list matches' );
    returns_undef ( 'Entry xview moveto', sub { $entry->xview ( 'moveto', 0 ) } );
    returns_undef ( 'Entry xview scroll', sub { $entry->xview ( 'scroll', 1, 'units' ) } );
    returns_undef ( 'Entry scan mark',    sub { $entry->scan ( 'mark',   1 ) } );
    returns_undef ( 'Entry scan dragto',  sub { $entry->scan ( 'dragto', 2 ) } );

    returns_undef ( 'Entry SetCursor', sub { $entry->SetCursor (1) } );
    returns_undef ( 'Entry KeySelect', sub { $entry->KeySelect (2) } );
    returns_undef ( 'Entry SeeInsert', sub { $entry->SeeInsert } );
    returns_undef ( 'Entry Backspace', sub { $entry->Backspace } );
    returns_undef ( 'Entry Transpose', sub { $entry->Transpose } );
    returns_undef ( 'Entry tabFocus',  sub { $entry->tabFocus } );

    $entry->destroy;
}

# 3. Spinbox return contracts inherited from Entry and locally defined.
{
    my $spin = $mw->Spinbox ( -from => 0, -to => 10 )->pack;
    $mw->update;

    returns_undef ( 'Spinbox delete all', sub { $spin->delete ( 0, 'end' ) } );
    returns_undef ( 'Spinbox insert',     sub { $spin->insert ( 0, '5' ) } );
    is ( $spin->get, '5', 'Spinbox get after insert' );
    returns_undef ( 'Spinbox selectionRange', sub { $spin->selectionRange ( 0, 1 ) } );
    is ( $spin->selectionPresent, 1, 'Spinbox selection present' );
    returns_undef ( 'Spinbox selectionClear', sub { $spin->selectionClear } );
    returns_undef ( 'Spinbox delete',         sub { $spin->delete (0) } );
    returns_undef ( 'Spinbox icursor',        sub { $spin->icursor (0) } );
    returns_undef ( 'Spinbox xview setter',   sub { $spin->xview ( 'moveto', 0 ) } );
    returns_undef ( 'Spinbox scan mark',      sub { $spin->scan ( 'mark', 0 ) } );

    is ( $spin->set (7),               7,     'Spinbox set returns the assigned value' );
    is ( $spin->get,                   7,     'Spinbox set updates value' );
    is ( $spin->identify ( 999, 999 ), undef, 'Spinbox identify outside returns undef' );
    my $inside = $spin->identify ( 5, 5 );
    ok ( defined($inside) && length($inside), 'Spinbox identify inside returns an element' );
    returns_undef ( 'Spinbox invoke',           sub { $spin->invoke ('buttonup') } );
    returns_undef ( 'Spinbox selectionElement', sub { $spin->selectionElement ('none') } );
    returns_undef ( 'Spinbox Invoke wrapper',   sub { $spin->Invoke ('buttonup') } );

    $spin->destroy;
}

# 4. Scale return contracts and identify normalization.
{
    my $scale = $mw->Scale (
        -from   => 0,
        -to     => 100,
        -orient => 'horizontal',
        -length => 120,
        -width  => 20,
    )->pack;
    $mw->update;

    returns_undef ( 'Scale set', sub { $scale->set (42) } );
    is ( $scale->get, 42, 'Scale get after set' );
    my $coords = $scale->coords;
    is ( ref($coords),                  'ARRAY', 'Scale coords scalar arrayref' );
    is ( scalar( @{$coords} ),          2,       'Scale coords has two elements' );
    is ( $scale->identify ( 999, 999 ), undef,   'Scale identify outside returns undef' );
    my $inside = $scale->identify ( -1, -1 );
    is ( $inside, undef, 'Scale identify negative out-of-range returns undef' );

    returns_undef ( 'Scale Activate',   sub { $scale->Activate ( 30, 10 ) } );
    returns_undef ( 'Scale Enter',      sub { $scale->Enter ( 30, 10 ) } );
    returns_undef ( 'Scale Leave',      sub { $scale->Leave } );
    returns_undef ( 'Scale ButtonDown', sub { $scale->ButtonDown ( 30, 10 ) } );
    returns_undef ( 'Scale Drag',       sub { $scale->Drag ( 40, 10 ) } );
    returns_undef ( 'Scale ButtonUp',   sub { $scale->ButtonUp ( 40, 10 ) } );
    returns_undef ( 'Scale Increment',  sub { $scale->Increment ( 'up', 'little', 'noRepeat' ) } );
    returns_undef ( 'Scale EndDrag',    sub { $scale->EndDrag } );
    returns_undef ( 'Scale ControlPress', sub { $scale->ControlPress ( 5, 10 ) } );

    $scale->destroy;
}

# 5. Scrollbar return contracts, numeric delta/fraction handling, and identify.
{
    my $scroll = $mw->Scrollbar ( -width => 20, -orient => 'vertical' )->pack (
        -fill   => 'y',
        -expand => 1
    );
    $mw->update;

    returns_undef ( 'Scrollbar set fractional', sub { $scroll->set ( 0.1, 0.5 ) } );
    my @range = $scroll->get;
    is ( scalar(@range), 2, 'Scrollbar get fractional returns two values' );
    returns_undef ( 'Scrollbar set units', sub { $scroll->set ( 0, 100, 20, 60 ) } );
    @range = $scroll->get;
    is ( scalar(@range), 4, 'Scrollbar get units returns four values' );
    returns_undef ( 'Scrollbar activate', sub { $scroll->activate ('arrow1') } );

    is ( $scroll->identify ( 999, 999 ), undef, 'Scrollbar identify outside returns undef' );

    my $delta_float = $scroll->delta ( 0.2, 0.3 );
    is ( $delta_float, 0, 'Scrollbar delta accepts fractional numeric coordinates' );
    my $delta_int = $scroll->delta ( 2, 3 );
    ok ( defined($delta_int) && length($delta_int), 'Scrollbar delta returns a number' );
    is ( $scroll->delta ( 2.9, 3.9 ),
        $delta_int, 'Scrollbar delta truncates fractional numeric coordinates' );
    like ( $scroll->delta ( 0, 0 ), qr/\A0\z/, 'Scrollbar delta zero formats as 0' );

    my $fraction_float = $scroll->fraction ( 10.5, 50.5 );
    is (
        $fraction_float,
        $scroll->fraction ( 10, 50 ),
        'Scrollbar fraction truncates fractional numeric coordinates'
    );
    like ( $scroll->fraction ( 0,   0 ), qr/\A0\z/, 'Scrollbar fraction zero formats as 0' );
    like ( $scroll->fraction ( 999, 999 ), qr/\A1\z/,
        'Scrollbar fraction clamps and formats as 1' );

    returns_undef ( 'Scrollbar Enter',         sub { $scroll->Enter ( 5, 5 ) } );
    returns_undef ( 'Scrollbar Leave',         sub { $scroll->Leave } );
    returns_undef ( 'Scrollbar Motion',        sub { $scroll->Motion ( 5, 5 ) } );
    returns_undef ( 'Scrollbar ButtonDown',    sub { $scroll->ButtonDown ( 5, 5, 1 ) } );
    returns_undef ( 'Scrollbar ButtonUp',      sub { $scroll->ButtonUp ( 5, 5 ) } );
    returns_undef ( 'Scrollbar Select',        sub { $scroll->Select ('arrow1') } );
    returns_undef ( 'Scrollbar StartDrag',     sub { $scroll->StartDrag ( 5, 5 ) } );
    returns_undef ( 'Scrollbar Drag',          sub { $scroll->Drag ( 6, 6 ) } );
    returns_undef ( 'Scrollbar EndDrag',       sub { $scroll->EndDrag ( 6, 6 ) } );
    returns_undef ( 'Scrollbar ScrlByUnits',   sub { $scroll->ScrlByUnits ( 'v', 1 ) } );
    returns_undef ( 'Scrollbar ScrlByPages',   sub { $scroll->ScrlByPages ( 'v', 1 ) } );
    returns_undef ( 'Scrollbar ScrlToPos',     sub { $scroll->ScrlToPos (0.5) } );
    returns_undef ( 'Scrollbar ScrlTopBottom', sub { $scroll->ScrlTopBottom ( 5, 5 ) } );

    $scroll->destroy;
}

# 6. Canvas raw command and convenience return contracts.
{
    my $canvas = $mw->Canvas ( -width => 100, -height => 80 )->pack;
    $mw->update;
    my $id = $canvas->createRectangle ( 10, 10, 20, 20 );

    is ( ref( $canvas->coords ($id) ), 'ARRAY', 'Canvas coords query scalar arrayref' );
    returns_undef ( 'Canvas coords setter', sub { $canvas->coords ( $id, 12, 12, 22, 22 ) } );
    is ( $canvas->itemcget ( $id, '-fill' ), undef, 'Canvas itemcget empty option is undef' );
    returns_undef ( 'Canvas itemconfigure setter',
        sub { $canvas->itemconfigure ( $id, '-fill', 'red' ) } );
    is ( $canvas->itemcget ( $id, '-fill' ), 'red', 'Canvas itemcget reads configured fill' );
    returns_undef ( 'Canvas itemconfigure option clear',
        sub { $canvas->itemconfigure ( $id, '-fill', '' ) } );
    is ( $canvas->itemcget ( $id, '-fill' ), undef, 'Canvas itemcget reads cleared option' );
    my $row = scalar $canvas->itemconfigure ( $id, '-width' );
    is ( ref($row),         'ARRAY', 'Canvas itemconfigure single option returns row arrayref' );
    is ( scalar( @{$row} ), 5,       'Canvas itemconfigure row has five fields' );
    my $rows = scalar $canvas->itemconfigure ($id);
    is ( ref($rows), 'ARRAY', 'Canvas itemconfigure all returns arrayref' );
    ok ( ref( $rows->[0] ) eq 'ARRAY', 'Canvas itemconfigure all rows are arrayrefs' );

    is ( $canvas->type ($id),        'rectangle', 'Canvas type query' );
    is ( ref( $canvas->bbox ($id) ), 'ARRAY',     'Canvas bbox scalar arrayref' );
    is_deeply ( [ $canvas->find ( 'withtag', 'missing' ) ], [], 'Canvas find no match list' );
    is ( scalar $canvas->find ( 'withtag', 'missing' ), undef,
        'Canvas find no match scalar undef' );

    returns_undef ( 'Canvas move',   sub { $canvas->move ( $id, 5, 5 ) } );
    returns_undef ( 'Canvas scale',  sub { $canvas->scale ( $id, 0, 0, 2, 2 ) } );
    returns_undef ( 'Canvas addtag', sub { $canvas->addtag ( 'tag1', 'withtag', $id ) } );
    is_deeply ( [ $canvas->gettags ($id) ], ['tag1'], 'Canvas gettags query list' );
    returns_undef ( 'Canvas dtag',         sub { $canvas->dtag ( 'tag1', $id ) } );
    returns_undef ( 'Canvas lower',        sub { $canvas->lower ($id) } );
    returns_undef ( 'Canvas raise',        sub { $canvas->raise ($id) } );
    returns_undef ( 'Canvas select clear', sub { $canvas->select ('clear') } );
    is ( $canvas->select ('item'), undef, 'Canvas select item query empty is undef' );
    returns_undef ( 'Canvas scan mark',    sub { $canvas->scan ( 'mark',   1, 1 ) } );
    returns_undef ( 'Canvas scan dragto',  sub { $canvas->scan ( 'dragto', 2, 2 ) } );
    returns_undef ( 'Canvas scanMark',     sub { $canvas->scanMark ( 1, 1 ) } );
    returns_undef ( 'Canvas scanDrag',     sub { $canvas->scanDrag ( 2, 2 ) } );
    returns_undef ( 'Canvas xview moveto', sub { $canvas->xview ( 'moveto', 0 ) } );
    returns_undef ( 'Canvas xview scroll', sub { $canvas->xview ( 'scroll', 1, 'units' ) } );
    returns_undef ( 'Canvas yview moveto', sub { $canvas->yview ( 'moveto', 0 ) } );
    is ( ref( $canvas->xview ), 'ARRAY', 'Canvas xview query scalar arrayref' );
    is ( ref( $canvas->yview ), 'ARRAY', 'Canvas yview query scalar arrayref' );

    my $text_id = $canvas->createText ( 5, 5, -text => 'abc' );
    returns_undef ( 'Canvas focusItem setter', sub { $canvas->focusItem ($text_id) } );
    is ( $canvas->focusItem, $text_id, 'Canvas focusItem query returns focused item' );
    returns_undef ( 'Canvas insert',  sub { $canvas->insert ( $text_id, 1, 'X' ) } );
    returns_undef ( 'Canvas dchars',  sub { $canvas->dchars ( $text_id, 0, 1 ) } );
    returns_undef ( 'Canvas icursor', sub { $canvas->icursor ( $text_id, 0 ) } );
    returns_undef (
        'Canvas tagBind setter',
        sub {
            $canvas->tagBind ( 'tag1', '<Button-1>', sub { return } );
        }
    );

    returns_undef ( 'Canvas delete',       sub { $canvas->delete ($id) } );
    returns_undef ( 'Canvas Delete alias', sub { $canvas->Delete ($text_id) } );
    returns_undef ( 'Canvas delete all',   sub { $canvas->delete ('all') } );

    $canvas->destroy;
}

# 7. Text raw command, query, and convenience return contracts.
{
    my $text = $mw->Text ( -width => 20, -height => 4 )->pack;
    $mw->update;

    returns_undef ( 'Text insert',   sub { $text->insert ( '1.0', 'hello world' ) } );
    returns_undef ( 'Text insert 2', sub { $text->insert ( '1.5', 'XYZ' ) } );
    is ( $text->get ( '1.0', 'end-1c' ), 'helloXYZ world', 'Text get query' );
    is ( $text->get ( '2.0', '2.0' ), '', 'Text get empty range remains empty string' );
    is ( $text->index ('1.3'), '1.3', 'Text index query' );
    is ( $text->search ( 'world', '1.0' ), '1.9', 'Text search hit' );
    is ( $text->search ( 'missing', '1.0' ), undef, 'Text search miss returns undef' );

    returns_undef ( 'Text markSet', sub { $text->markSet ( 'm1', '1.2' ) } );
    is ( $text->markGravity ('m1'), 'right', 'Text markGravity query' );
    returns_undef ( 'Text markGravity setter', sub { $text->markGravity ( 'm1', 'left' ) } );
    is ( $text->markGravity ('m1'),     'left', 'Text markGravity setter updates gravity' );
    is ( $text->mark ( 'next', 'end' ), undef,  'Text mark next at end returns undef' );
    returns_undef ( 'Text markUnset',    sub { $text->markUnset ('m1') } );
    returns_undef ( 'Text mark raw set', sub { $text->mark ( 'set', 'm2', '1.1' ) } );

    returns_undef ( 'Text tagAdd', sub { $text->tagAdd ( 't1', '1.0', '1.5' ) } );
    is_deeply ( [ $text->tagRanges ('t1') ], [ '1.0', '1.5' ], 'Text tagRanges query list' );
    is ( $text->tagRanges ('missing'), undef,   'Text tagRanges empty returns undef' );
    is ( ref( $text->tagNames ),       'ARRAY', 'Text tagNames query scalar arrayref' );
    is ( ref( $text->markNames ),      'ARRAY', 'Text markNames query scalar arrayref' );
    returns_undef ( 'Text tagConfigure setter',
        sub { $text->tagConfigure ( 't1', '-background', 'yellow' ) } );
    is ( $text->tagCget ( 't1', '-background' ), 'yellow', 'Text tagCget reads configured value' );
    is ( $text->tagCget ( 't1', '-foreground' ), undef, 'Text tagCget empty option returns undef' );
    returns_undef ( 'Text tagConfigure empty setter',
        sub { $text->tagConfigure ( 't1', '-background', '' ) } );
    is ( $text->tagCget ( 't1', '-background' ),
        undef, 'Text tagCget cleared option returns undef' );
    returns_undef ( 'Text tagRemove', sub { $text->tagRemove ( 't1', '1.0', '1.2' ) } );
    returns_undef ( 'Text tagDelete', sub { $text->tagDelete ('t1') } );
    returns_undef (
        'Text tagBind setter',
        sub {
            $text->tagBind ( 't1', '<Button-1>', sub { return } );
        }
    );

    returns_undef ( 'Text see',                  sub { $text->see ('1.0') } );
    returns_undef ( 'Text scan mark',            sub { $text->scan ( 'mark',   1, 1 ) } );
    returns_undef ( 'Text scan dragto',          sub { $text->scan ( 'dragto', 2, 2 ) } );
    returns_undef ( 'Text replace',              sub { $text->replace ( '1.0', '1.1', 'H' ) } );
    returns_undef ( 'Text edit reset',           sub { $text->edit ('reset') } );
    returns_undef ( 'Text edit separator',       sub { $text->edit ('separator') } );
    returns_undef ( 'Text edit undo',            sub { $text->edit ('undo') } );
    returns_undef ( 'Text edit redo',            sub { $text->edit ('redo') } );
    returns_undef ( 'Text edit modified setter', sub { $text->edit ( 'modified', 0 ) } );
    is ( $text->edit ('modified'), 0, 'Text edit modified query' );

    returns_undef ( 'Text xview moveto', sub { $text->xview ( 'moveto', 0 ) } );
    returns_undef ( 'Text xview scroll', sub { $text->xview ( 'scroll', 1, 'units' ) } );
    returns_undef ( 'Text yview moveto', sub { $text->yview ( 'moveto', 0 ) } );
    returns_undef ( 'Text yview scroll', sub { $text->yview ( 'scroll', 1, 'units' ) } );
    is ( ref( $text->xview ), 'ARRAY', 'Text xview query scalar arrayref' );
    is ( ref( $text->yview ), 'ARRAY', 'Text yview query scalar arrayref' );

    returns_undef ( 'Text delete', sub { $text->delete ( '1.5', '1.6' ) } );
    is ( $text->get ( '1.0', 'end-1c' ), 'HelloYZ world', 'Text delete edits text' );
    returns_undef ( 'Text Delete alias', sub { $text->Delete ( '1.0', '1.1' ) } );
    returns_undef ( 'Text Insert alias', sub { $text->Insert ('H') } );
    returns_undef ( 'Text selectAll',    sub { $text->selectAll } );
    returns_undef ( 'Text unselectAll',  sub { $text->unselectAll } );
    returns_undef ( 'Text selectLine',   sub { $text->selectLine } );
    returns_undef ( 'Text selectWord',   sub { $text->selectWord } );
    returns_undef ( 'Text SeeInsert',    sub { $text->SeeInsert } );
    returns_undef ( 'Text SetCursor',    sub { $text->SetCursor ('1.0') } );

    $text->destroy;
}

$mw->destroy;
done_testing ();
