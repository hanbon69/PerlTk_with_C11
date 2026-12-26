use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Stage82' );

# 1. HList entry, item, header, indicator, column, and site contracts.
{
    my $hlist = $mw->HList ( -itemtype => 'text', -columns => 3, -header => 1 );
    $hlist->pack;
    $mw->update;

    is ( $hlist->add ( 'a', -text => 'A' ), 'a', 'HList add returns entry name' );
    is ( $hlist->add ( 'b', -text => 'B' ), 'b', 'HList second add returns entry name' );
    is ( $hlist->addchild ( 'a', -text => 'C' ), 'a.0', 'HList addchild returns child name' );

    is ( $hlist->entrycget ( 'a', '-text' ),      'A',      'HList entrycget text' );
    is ( $hlist->entrycget ( 'a', '-state' ),     'normal', 'HList entrycget state default' );
    is ( $hlist->entrycget ( 'a', '-itemtype' ),  'text',   'HList entrycget itemtype default' );
    is ( $hlist->entrycget ( 'a', '-style' ),     '',       'HList entrycget style default' );
    is ( $hlist->entrycget ( 'a', '-underline' ), -1,       'HList entrycget underline default' );
    ok ( !defined $hlist->entrycget ( 'a', '-data' ), 'HList entrycget data default undef' );
    my $entry_unknown = eval { $hlist->entrycget ( 'a', '-nosuch' ); 1 };
    ok   ( !$entry_unknown, 'HList entrycget rejects unknown option' );
    like ( $@, qr/unknown option "-nosuch"/, 'HList entrycget unknown option error' );

    my @entry_rows = $hlist->entryconfigure ('a');
    is ( scalar(@entry_rows), 4, 'HList entryconfigure lists text item options' );
    my %entry_row_by_name = map { $_->[0] => $_ } @entry_rows;
    is ( $entry_row_by_name{'-itemtype'}[3],  'text', 'HList entryconfigure itemtype default' );
    is ( $entry_row_by_name{'-itemtype'}[4],  'text', 'HList entryconfigure itemtype value' );
    is ( $entry_row_by_name{'-style'}[3],     '',     'HList entryconfigure style default' );
    is ( $entry_row_by_name{'-text'}[4],      'A',    'HList entryconfigure text value' );
    is ( $entry_row_by_name{'-underline'}[3], -1,     'HList entryconfigure underline default' );
    is ( ref( scalar $hlist->entryconfigure ('a') ),
        'ARRAY', 'HList entryconfigure all scalar arrayref' );
    my $entry_text_row = $hlist->entryconfigure ( 'a', '-text' );
    is ( $entry_text_row->[3], '',  'HList single option row default field empty' );
    is ( $entry_text_row->[4], 'A', 'HList single option row value' );
    is ( $hlist->entryconfigure ( 'a', -text => 'AA' ),
        undef, 'HList entryconfigure setter returns undef' );
    is ( $hlist->entrycget ( 'a', '-text' ), 'AA', 'HList entryconfigure updates text' );
    is ( $hlist->entryconfigure ( 'a', -state => 'disabled' ),
        undef, 'HList entryconfigure state setter returns undef' );
    is ( $hlist->entrycget ( 'a', '-state' ), 'disabled', 'HList entryconfigure updates state' );
    $hlist->entryconfigure ( 'a', -state => 'normal' );
    $hlist->entryconfigure ( 'a', -data  => 'payload' );
    is ( $hlist->entrycget ( 'a', '-data' ), 'payload', 'HList entryconfigure stores data option' );

    is ( $hlist->itemCreate ( 'a', 1, -text => 'col1' ), undef, 'HList itemCreate returns undef' );
    is ( $hlist->itemCreate ( 'a', 2, -text => 'col2' ),
        undef, 'HList second itemCreate returns undef' );
    is ( $hlist->itemExists ( 'a', 1 ),        1,      'HList itemExists sees column item' );
    is ( $hlist->itemCget ( 'a', 1, '-text' ), 'col1', 'HList itemCget reads option' );
    my @item_rows = $hlist->itemConfigure ( 'a', 1 );
    is ( scalar(@item_rows), 4, 'HList itemConfigure lists text item options' );
    my %item_row_by_name = map { $_->[0] => $_ } @item_rows;
    is ( $item_row_by_name{'-text'}[4], 'col1', 'HList itemConfigure text value' );
    my $item_text_row = $hlist->itemConfigure ( 'a', 1, '-text' );
    is ( $item_text_row->[3], '',     'HList item single row default field empty' );
    is ( $item_text_row->[4], 'col1', 'HList item single row value' );
    is ( $hlist->itemConfigure ( 'a', 1, -text => 'C1' ),
        undef, 'HList itemConfigure setter returns undef' );
    is ( $hlist->itemCget ( 'a', 1, '-text' ), 'C1', 'HList itemConfigure updates value' );
    my $item_bad_col = eval { $hlist->itemCreate ( 'a', 9, -text => 'x' ); 1 };
    ok   ( !$item_bad_col, 'HList itemCreate rejects missing column' );
    like ( $@, qr/Column "9" does not exist/, 'HList itemCreate column error' );
    my $item_col0 = eval { $hlist->itemDelete ( 'a', 0 ); 1 };
    ok   ( !$item_col0, 'HList itemDelete rejects column 0' );
    like ( $@, qr/Cannot delete item at column 0/, 'HList itemDelete column 0 error' );
    is   ( $hlist->itemExists ( 'a', 0 ), 1,     'HList itemDelete column 0 keeps item' );
    is   ( $hlist->itemDelete ( 'a', 1 ), undef, 'HList itemDelete returns undef' );
    is   ( $hlist->itemExists ( 'a', 1 ), 0,     'HList itemDelete removes column item' );

    is ( $hlist->selectionSet ('a'),      undef, 'HList selectionSet returns undef' );
    is ( $hlist->selectionIncludes ('a'), 1,     'HList selectionIncludes reports selected' );
    is_deeply ( [ $hlist->selection ('get') ], ['a'], 'HList selection get list' );
    is ( ref( scalar $hlist->selection ('get') ), 'ARRAY', 'HList selection get scalar arrayref' );
    is_deeply ( [ $hlist->info ('selection') ], ['a'], 'HList info selection' );
    is        ( $hlist->selectionClear ('a'), undef, 'HList selectionClear returns undef' );
    is_deeply ( [ $hlist->selection ('get') ], [], 'HList selection clear empties selection' );
    is        ( $hlist->anchorSet ('a'),       undef, 'HList anchorSet returns undef' );
    is        ( $hlist->info ('anchor'),       'a',   'HList anchorSet updates info anchor' );
    is        ( $hlist->anchor ( 'set', 'b' ), undef, 'HList anchor set returns undef' );
    is        ( $hlist->info ('anchor'),       'b',   'HList anchor set updates info anchor' );
    my $anchor_get = eval { $hlist->anchor ('get'); 1 };
    ok   ( !$anchor_get, 'HList anchor get is rejected' );
    like ( $@, qr/wrong option "get", must be clear or set/, 'HList anchor get error' );
    is   ( $hlist->anchorClear, undef, 'HList anchorClear returns undef' );
    ok   ( !defined $hlist->info ('anchor'), 'HList info anchor is undef after clear' );
    my $info_size = eval { $hlist->info ('size'); 1 };
    ok   ( !$info_size, 'HList info size is rejected' );
    like ( $@, qr/unknown option "size"/, 'HList info size error' );
    my $info_unknown = eval { $hlist->info ('bogus'); 1 };
    ok   ( !$info_unknown, 'HList info rejects unknown option' );
    like ( $@, qr/unknown option "bogus"/, 'HList info unknown option error' );

    is ( ( $hlist->infoChildren ('a') )[0],        'a.0',   'HList infoChildren list' );
    is ( ref( scalar $hlist->infoChildren ('a') ), 'ARRAY', 'HList infoChildren scalar arrayref' );
    my $entry = $hlist->_entry ('a');
    my @bbox  = $hlist->info ( 'bbox', 'a' );
    is ( scalar(@bbox), 4, 'HList info bbox list returns four numbers' );
    is ( ref( scalar $hlist->info ( 'bbox', 'a' ) ), 'ARRAY', 'HList info bbox scalar arrayref' );
    my @info_item = $hlist->info ( 'item', @bbox[ 0, 1 ] );
    is ( scalar(@info_item), 4, 'HList info item list returns four values' );
    is ( scalar $hlist->info ( 'item', @bbox[ 0, 1 ] ),
        'a', 'HList info item scalar returns entry name' );
    is ( $hlist->hide ( 'entry', 'a' ),  undef, 'HList hide returns undef' );
    is ( $hlist->info ( 'hidden', 'a' ), 1,     'HList hide marks entry hidden' );
    is ( $hlist->show ( 'entry', 'a' ),  undef, 'HList show returns undef' );
    is ( $hlist->info ( 'hidden', 'a' ), 0,     'HList show marks entry visible' );

    is ( $hlist->headerCreate ( 0, -text => 'Head' ), undef, 'HList headerCreate returns undef' );
    is ( $hlist->header ( 'exists', 0 ),              1,     'HList header exists after create' );
    my @header_size = $hlist->headerSize (0);
    is ( scalar(@header_size), 2, 'HList headerSize list returns width and height' );
    is ( ref( scalar $hlist->headerSize (0) ),
        'ARRAY', 'HList headerSize scalar returns arrayref' );
    is_deeply ( scalar $hlist->headerSize (0), \@header_size, 'HList headerSize shapes match' );
    my @header_rows = $hlist->header ( 'configure', 0 );
    is ( scalar(@header_rows), 4, 'HList header configure lists text item options' );
    my %header_row = map { $_->[0] => $_ } @header_rows;
    is ( $header_row{'-text'}[4],     'Head', 'HList header configure text value' );
    is ( $header_row{'-itemtype'}[3], 'text', 'HList header configure itemtype default' );
    my $header_text_row = $hlist->header ( 'configure', 0, '-text' );
    is ( $header_text_row->[3], '',     'HList header single row default empty' );
    is ( $header_text_row->[4], 'Head', 'HList header single row value' );
    is ( $hlist->header ( 'configure', 0, -text => 'Title' ),
        undef, 'HList header configure setter returns undef' );
    is ( $hlist->headerCget ( 0, '-text' ), 'Title', 'HList headerCget reads updated text' );
    my $header_missing_cget = eval { $hlist->headerCget ( 1, '-text' ); 1 };
    ok   ( !$header_missing_cget, 'HList headerCget rejects missing header' );
    like ( $@, qr/Column "1" does not have a header/, 'HList headerCget missing header error' );
    my $header_missing_size = eval { $hlist->headerSize (1); 1 };
    ok   ( !$header_missing_size, 'HList headerSize rejects missing header' );
    like ( $@, qr/Column "1" does not have a header/, 'HList headerSize missing header error' );
    my $header_bad_column = eval { $hlist->headerSize (3); 1 };
    ok   ( !$header_bad_column, 'HList headerSize rejects invalid column' );
    like ( $@, qr/Column "3" does not exist/, 'HList headerSize invalid column error' );
    is   ( $hlist->headerDelete (0),       undef, 'HList headerDelete returns undef' );
    is   ( $hlist->header ( 'exists', 0 ), 0,     'HList header exists false after delete' );

    is ( $hlist->indicatorCreate ( 'b', -text => '+' ),
        undef, 'HList indicatorCreate returns undef' );
    is ( $hlist->indicatorExists ('b'),          1,   'HList indicatorExists reports indicator' );
    is ( $hlist->indicatorCget ( 'b', '-text' ), '+', 'HList indicatorCget reads text' );
    my @indicator_size = $hlist->indicatorSize ('b');
    is ( scalar(@indicator_size), 2, 'HList indicatorSize list returns two values' );
    is ( ref( scalar $hlist->indicatorSize ('b') ),
        'ARRAY', 'HList indicatorSize scalar returns arrayref' );
    is_deeply ( scalar $hlist->indicatorSize ('b'),
        \@indicator_size, 'HList indicatorSize shapes match' );
    my @indicator_rows = $hlist->indicator ( 'configure', 'b' );
    is ( scalar(@indicator_rows), 4, 'HList indicator configure lists text item options' );
    my %indicator_row = map { $_->[0] => $_ } @indicator_rows;
    is ( $indicator_row{'-text'}[4], '+', 'HList indicator configure text value' );
    my $indicator_text_row = $hlist->indicator ( 'configure', 'b', '-text' );
    is ( $indicator_text_row->[3], '',  'HList indicator single row default empty' );
    is ( $indicator_text_row->[4], '+', 'HList indicator single row value' );
    is ( $hlist->indicator ( 'configure', 'b', -text => '-' ),
        undef, 'HList indicator configure setter returns undef' );
    is ( $hlist->indicatorCget ( 'b', '-text' ), '-',   'HList indicatorCget reads updated text' );
    is ( $hlist->indicatorDelete ('b'),          undef, 'HList indicatorDelete returns undef' );
    is ( $hlist->indicatorExists ('b'),          0, 'HList indicatorExists false after delete' );
    my $indicator_missing = eval { $hlist->indicatorSize ('b'); 1 };
    ok   ( !$indicator_missing, 'HList indicatorSize rejects missing indicator' );
    like ( $@, qr/entry "b" does not have an indicator/, 'HList indicatorSize missing error' );
    my $photo = $mw->Photo ( -width => 8, -height => 6 );
    $hlist->indicatorCreate ( 'b', -image => $photo );
    is_deeply ( [ $hlist->indicatorSize ('b') ], [ 8, 6 ], 'HList indicatorSize uses image size' );

    is ( $hlist->columnWidth ( 0, 50 ), undef, 'HList columnWidth setter returns undef' );
    is ( $hlist->columnWidth (0),       50,    'HList columnWidth getter reads width' );
    is ( $hlist->columnWidth ( 0, '-char', 10 ),
        undef, 'HList columnWidth -char setter returns undef' );
    is ( $hlist->columnWidth (0),       80,    'HList columnWidth -char getter reads width' );
    is ( $hlist->columnWidth ( 0, '' ), undef, 'HList columnWidth reset returns undef' );
    is ( $hlist->columnWidth (0),       100,   'HList columnWidth reset restores default' );
    is ( $hlist->dragsiteSet ('a'),     undef, 'HList dragsiteSet returns undef' );
    is ( $hlist->info ('dragsite'),     'a',   'HList dragsiteSet updates info dragsite' );
    is ( $hlist->dragsiteClear,         undef, 'HList dragsiteClear returns undef' );
    ok ( !defined $hlist->info ('dragsite'), 'HList info dragsite undef after clear' );
    is ( $hlist->dropsiteSet ('b'), undef, 'HList dropsiteSet returns undef' );
    is ( $hlist->info ('dropsite'), 'b',   'HList dropsiteSet updates info dropsite' );
    is ( $hlist->dropsiteClear,     undef, 'HList dropsiteClear returns undef' );
    ok ( !defined $hlist->info ('dropsite'), 'HList info dropsite undef after clear' );
    is ( $hlist->delete ( 'entry', 'b' ), undef, 'HList delete returns undef' );
    is ( $hlist->infoExists ('b'),        0,     'HList delete removes entry' );

    my @geometry = $hlist->geometryinfo;
    is ( scalar(@geometry), 4, 'HList geometryinfo list returns four fractions' );
    is ( ref( scalar $hlist->geometryinfo ),
        'ARRAY', 'HList geometryinfo scalar returns arrayref' );
    is ( $hlist->destroy, undef, 'HList destroy returns undef' );
}

# 2. TList insertion, entry, anchor, selection, info, site, and delete contracts.
{
    my $tlist = $mw->TList ( -width => 24, -height => 6 );
    $tlist->pack;
    $mw->update;

    is ( $tlist->insert ( 'end', -text => 'one' ), 0,      'TList insert returns first index' );
    is ( $tlist->insert ( 'end', -text => 'two' ), 1,      'TList insert returns next index' );
    is ( $tlist->insert ( 1, -text => 'mid' ),     1,      'TList insert at index returns index' );
    is ( $tlist->index ('end'),                    2,      'TList index end reports last index' );
    is ( $tlist->entrycget ( 0, '-text' ),         'one',  'TList entrycget text' );
    is ( $tlist->entrycget ( 0, '-itemtype' ),     'text', 'TList entrycget itemtype default' );
    ok ( !defined $tlist->entrycget ( 0, '-state' ), 'TList entrycget state default undef' );
    my $entry_unknown = eval { $tlist->entrycget ( 0, '-nosuch' ); 1 };
    ok   ( !$entry_unknown, 'TList entrycget rejects unknown option' );
    like ( $@, qr/unknown option "-nosuch"/, 'TList entrycget unknown option error' );

    my @entry_rows = $tlist->entryconfigure (0);
    is ( scalar(@entry_rows), 4, 'TList entryconfigure lists text item options' );
    my %entry_row = map { $_->[0] => $_ } @entry_rows;
    is ( $entry_row{'-itemtype'}[3],  'text', 'TList entryconfigure itemtype default' );
    is ( $entry_row{'-itemtype'}[4],  'text', 'TList entryconfigure itemtype value' );
    is ( $entry_row{'-style'}[3],     '',     'TList entryconfigure style default' );
    is ( $entry_row{'-text'}[4],      'one',  'TList entryconfigure text value' );
    is ( $entry_row{'-underline'}[3], -1,     'TList entryconfigure underline default' );
    is ( ref( scalar $tlist->entryconfigure (0) ),
        'ARRAY', 'TList entryconfigure all scalar arrayref' );
    my $entry_text_row = $tlist->entryconfigure ( 0, '-text' );
    is ( $entry_text_row->[3], '',    'TList single option row default field empty' );
    is ( $entry_text_row->[4], 'one', 'TList single option row value' );
    is ( $tlist->entryconfigure ( 0, -text => 'ONE' ),
        undef, 'TList entryconfigure setter returns undef' );
    is ( $tlist->entrycget ( 0, '-text' ), 'ONE', 'TList entryconfigure updates text' );
    is ( $tlist->entryconfigure ( 0, -state => 'disabled' ),
        undef, 'TList entryconfigure state setter returns undef' );
    is ( $tlist->entrycget ( 0, '-state' ), 'disabled', 'TList entryconfigure updates state' );
    $tlist->entryconfigure ( 0, -state => 'normal' );
    is ( $tlist->entrycget ( 0, '-state' ), 'normal', 'TList entryconfigure can restore state' );

    is ( $tlist->anchorSet (0),       undef, 'TList anchorSet returns undef' );
    is ( $tlist->info ('anchor'),     0,     'TList anchorSet updates info anchor' );
    is ( $tlist->anchor ( 'set', 2 ), undef, 'TList anchor set returns undef' );
    is ( $tlist->info ('anchor'),     2,     'TList anchor set updates info anchor' );
    my $anchor_get = eval { $tlist->anchor ('get'); 1 };
    ok   ( !$anchor_get, 'TList anchor get is rejected' );
    like ( $@, qr/wrong option "get", must be clear or set/, 'TList anchor get error' );
    is   ( $tlist->anchorClear, undef, 'TList anchorClear returns undef' );
    ok   ( !defined $tlist->info ('anchor'), 'TList info anchor is undef after clear' );

    is ( $tlist->selectionSet ( 0, 1 ), undef, 'TList selectionSet returns undef' );
    is ( $tlist->selectionIncludes (0), 1,     'TList selectionIncludes selected row' );
    is ( $tlist->selectionIncludes (2), 0,     'TList selectionIncludes unselected row' );
    is_deeply ( [ $tlist->info ('selection') ], [ 0, 1 ], 'TList info selection list' );
    is ( ref( scalar $tlist->info ('selection') ),
        'ARRAY', 'TList info selection scalar arrayref' );
    my $selection_get = eval { $tlist->selection ('get'); 1 };
    ok   ( !$selection_get, 'TList selection get is rejected' );
    like ( $@, qr/unknown option "get"/, 'TList selection get error' );
    is   ( $tlist->selection ( 'clear', 0 ), undef, 'TList selection raw clear returns undef' );
    is   ( $tlist->selectionClear,           undef, 'TList selectionClear returns undef' );
    is_deeply ( [ $tlist->info ('selection') ], [], 'TList selection empty after clear' );

    is ( $tlist->info ('size'), 3, 'TList info size reports entry count' );
    is ( $tlist->info ( 'up',    1 ), 0, 'TList info up' );
    is ( $tlist->info ( 'down',  1 ), 2, 'TList info down' );
    is ( $tlist->info ( 'left',  1 ), 1, 'TList info left' );
    is ( $tlist->info ( 'right', 1 ), 1, 'TList info right' );
    ok ( !defined $tlist->info ('active'), 'TList info active undef without selection' );
    my $info_dragsite = eval { $tlist->info ('dragsite'); 1 };
    ok   ( !$info_dragsite, 'TList info dragsite is rejected' );
    like ( $@, qr/unknown option "dragsite"/, 'TList info dragsite error' );
    my $info_dropsite = eval { $tlist->info ('dropsite'); 1 };
    ok   ( !$info_dropsite, 'TList info dropsite is rejected' );
    like ( $@, qr/unknown option "dropsite"/, 'TList info dropsite error' );
    my $info_unknown = eval { $tlist->info ('bogus'); 1 };
    ok   ( !$info_unknown, 'TList info rejects unknown option' );
    like ( $@, qr/unknown option "bogus"/, 'TList info unknown option error' );

    my $nearest = $tlist->nearest ( 4, 4 );
    ok ( defined $nearest, 'TList nearest accepts x and y coordinates' );
    my $nearest_short = eval { $tlist->nearest (4); 1 };
    ok   ( !$nearest_short, 'TList nearest requires x and y' );
    like ( $@, qr/nearest/, 'TList nearest missing coordinate error' );

    is ( $tlist->see (0),         undef, 'TList see returns undef' );
    is ( $tlist->dragsiteSet (1), undef, 'TList dragsiteSet returns undef' );
    is ( $tlist->_index_of_entry ( $tlist->{_dragsite} ),
        1, 'TList dragsiteSet updates stored site' );
    is ( $tlist->dragsiteClear, undef, 'TList dragsiteClear returns undef' );
    ok ( !$tlist->{_dragsite}, 'TList dragsiteClear clears site' );
    is ( $tlist->dragsite ( 'set', 2 ), undef, 'TList raw dragsite set returns undef' );
    is ( $tlist->_index_of_entry ( $tlist->{_dragsite} ), 2,
        'TList raw dragsite set updates site' );
    is ( $tlist->dropsiteSet (0), undef, 'TList dropsiteSet returns undef' );
    is ( $tlist->_index_of_entry ( $tlist->{_dropsite} ),
        0, 'TList dropsiteSet updates stored site' );
    is ( $tlist->dropsiteClear, undef, 'TList dropsiteClear returns undef' );
    ok ( !$tlist->{_dropsite}, 'TList dropsiteClear clears site' );
    is ( $tlist->dropsite ( 'set', 1 ), undef, 'TList raw dropsite set returns undef' );
    is ( $tlist->_index_of_entry ( $tlist->{_dropsite} ), 1,
        'TList raw dropsite set updates site' );

    is ( $tlist->delete (1),            undef, 'TList delete index returns undef' );
    is ( $tlist->index ('end'),         1,     'TList delete removes single entry' );
    is ( $tlist->delete ( 0, 0 ),       undef, 'TList delete range returns undef' );
    is ( $tlist->index ('end'),         0,     'TList delete range removes requested entries' );
    is ( $tlist->xview ( 'moveto', 0 ), undef, 'TList xview moveto returns undef' );
    is ( $tlist->yview ( 'moveto', 0 ), undef, 'TList yview moveto returns undef' );
    my @xview = $tlist->xview;
    is ( scalar(@xview), 2, 'TList xview list returns two fractions' );
    my @yview = $tlist->yview;
    is ( scalar(@yview),  2,     'TList yview list returns two fractions' );
    is ( $tlist->destroy, undef, 'TList destroy returns undef' );
}

# 3. TixGrid cell, info, size, selection, anchor, site, format, and bdtype contracts.
{
    my $grid = $mw->TixGrid ( -width => 4, -height => 4, -selectunit => 'cell' );
    $grid->pack;
    $mw->update;
    is ( $grid->set ( 0, 0, -text => 'a' ), undef, 'TixGrid set returns undef' );
    is ( $grid->set ( 1, 1, -text => 'b' ), undef, 'TixGrid second set returns undef' );
    is ( $grid->get ( 0, 0 ), 'a', 'TixGrid get extension reads default text option' );
    is ( $grid->entrycget ( 0, 0, '-text' ),      'a',    'TixGrid entrycget reads text' );
    is ( $grid->entrycget ( 0, 0, '-itemtype' ),  'text', 'TixGrid entrycget itemtype default' );
    is ( $grid->entrycget ( 0, 0, '-underline' ), -1,     'TixGrid entrycget underline default' );
    my $cell_missing = eval { $grid->entrycget ( 9, 9, '-text' ); 1 };
    ok   ( !$cell_missing, 'TixGrid entrycget rejects missing cell' );
    like ( $@, qr/entry "9,9" does not exist/, 'TixGrid entrycget missing cell error' );
    my $cell_unknown = eval { $grid->entrycget ( 0, 0, '-nosuch' ); 1 };
    ok   ( !$cell_unknown, 'TixGrid entrycget rejects unknown option' );
    like ( $@, qr/unknown option "-nosuch"/, 'TixGrid entrycget unknown option error' );
    my @cell_rows = $grid->entryconfigure ( 0, 0 );
    is ( scalar(@cell_rows), 4, 'TixGrid entryconfigure lists text item options' );
    my %cell_row = map { $_->[0] => $_ } @cell_rows;
    is ( $cell_row{'-itemtype'}[3],  'text', 'TixGrid entryconfigure itemtype default' );
    is ( $cell_row{'-itemtype'}[4],  'text', 'TixGrid entryconfigure itemtype value' );
    is ( $cell_row{'-style'}[3],     '',     'TixGrid entryconfigure style default' );
    is ( $cell_row{'-text'}[4],      'a',    'TixGrid entryconfigure text value' );
    is ( $cell_row{'-underline'}[3], -1,     'TixGrid entryconfigure underline default' );
    is ( ref( scalar $grid->entryconfigure ( 0, 0 ) ),
        'ARRAY', 'TixGrid entryconfigure all scalar arrayref' );
    my $cell_text_row = $grid->entryconfigure ( 0, 0, '-text' );
    is ( $cell_text_row->[3], '',  'TixGrid single option row default field empty' );
    is ( $cell_text_row->[4], 'a', 'TixGrid single option row value' );
    is ( $grid->entryconfigure ( 0, 0, -text => 'A' ),
        undef, 'TixGrid entryconfigure setter returns undef' );
    is ( $grid->entrycget ( 0, 0, '-text' ), 'A', 'TixGrid entryconfigure updates cell text' );
    my $missing_cell_cfg = eval { $grid->entryconfigure ( 9, 9, '-text' ); 1 };
    ok   ( !$missing_cell_cfg, 'TixGrid entryconfigure rejects missing cell' );
    like ( $@, qr/entry "9,9" does not exist/, 'TixGrid entryconfigure missing cell error' );

    is_deeply ( [ $grid->nearest ( 2, 2 ) ], [ 0, 0 ], 'TixGrid nearest list returns coordinates' );
    is ( ref( scalar $grid->nearest ( 2, 2 ) ),
        'ARRAY', 'TixGrid nearest scalar returns arrayref' );
    is_deeply ( [ $grid->nearest ( -1, 0 ) ], [], 'TixGrid nearest out of range empty' );
    ok ( !defined scalar $grid->nearest ( -1, 0 ), 'TixGrid nearest out of range scalar undef' );
    is_deeply ( [ $grid->index ( 0, 1 ) ], [ 0, 1 ], 'TixGrid index list returns coordinates' );
    is ( ref( scalar $grid->index ( 0, 1 ) ), 'ARRAY', 'TixGrid index scalar returns arrayref' );
    is_deeply ( [ $grid->index ( 'max', 'max' ) ], [ 1, 1 ], 'TixGrid index max resolves bounds' );

    is        ( scalar $grid->info ( 'exists', 0, 0 ), 1, 'TixGrid info exists scalar hit' );
    is_deeply ( [ $grid->info ( 'exists', 0, 0 ) ], [1], 'TixGrid info exists list hit' );
    is        ( scalar $grid->info ( 'exists', 9, 9 ), 0, 'TixGrid info exists scalar miss' );
    my @bbox = $grid->info ( 'bbox', 0, 0 );
    is ( scalar(@bbox), 4, 'TixGrid info bbox list returns four numbers' );
    is ( ref( scalar $grid->info ( 'bbox', 0, 0 ) ),
        'ARRAY', 'TixGrid info bbox scalar returns arrayref' );
    my $info_anchor = eval { $grid->info ( 'anchor', 0, 0 ); 1 };
    ok   ( !$info_anchor, 'TixGrid info anchor is rejected' );
    like ( $@, qr/unknown option "anchor"/, 'TixGrid info anchor error' );
    my $info_unknown = eval { $grid->info ( 'bogus', 0, 0 ); 1 };
    ok   ( !$info_unknown, 'TixGrid info rejects unknown option' );
    like ( $@, qr/unknown option "bogus"/, 'TixGrid info unknown option error' );

    is (
        $grid->size ( 'column', 0 ),
        '-size default -pad0 2 -pad1 2',
        'TixGrid size default column setting'
    );
    my ($row_size) = $grid->size ( 'row', 0 );
    is (
        $row_size,
        '-size default -pad0 2 -pad1 2',
        'TixGrid size list context returns setting string'
    );
    is (
        $grid->size ( 'column', 'default' ),
        '-size 10.000000char -pad0 2 -pad1 2',
        'TixGrid size default query'
    );
    is (
        $grid->size ( 'row', 'default' ),
        '-size 1.200000char -pad0 2 -pad1 2',
        'TixGrid size row default query'
    );
    is ( $grid->size ( 'column', 0, -size => 40, -pad0 => 3 ),
        undef, 'TixGrid size setter returns undef' );
    is (
        $grid->size ( 'column', 0 ),
        '-size 40 -pad0 3 -pad1 2',
        'TixGrid size stores configured settings'
    );
    my $size_no_index = eval { $grid->size ('column'); 1 };
    ok   ( !$size_no_index, 'TixGrid size requires settings index' );
    like ( $@, qr/size column index/, 'TixGrid size missing index error' );
    my $size_bad_dim = eval { $grid->size ( 'bogus', 0 ); 1 };
    ok   ( !$size_bad_dim, 'TixGrid size rejects invalid dimension' );
    like ( $@, qr/unknown TixGrid size unit/, 'TixGrid size invalid dimension error' );

    is ( $grid->selection ( 'set',      0, 0 ), undef, 'TixGrid selection set returns undef' );
    is ( $grid->selection ( 'includes', 0, 0 ), 1,     'TixGrid selection includes selected cell' );
    is ( $grid->selection ( 'toggle',   1, 1 ), undef, 'TixGrid selection toggle returns undef' );
    is ( $grid->selection ( 'includes', 1, 1 ), 1,     'TixGrid selection toggle adds cell' );
    is ( $grid->selection ( 'adjust', 0, 0, 1, 0 ),
        undef, 'TixGrid selection adjust returns undef' );
    is ( $grid->selection ( 'clear',    0, 0 ), undef, 'TixGrid selection clear returns undef' );
    is ( $grid->selection ( 'includes', 0, 0 ), 0,     'TixGrid selection clear removes cell' );
    my $selection_get = eval { $grid->selection ('get'); 1 };
    ok   ( !$selection_get, 'TixGrid selection get is rejected' );
    like ( $@, qr/unknown option "get"/, 'TixGrid selection get error' );
    is   ( $grid->selectionClear, undef, 'TixGrid selectionClear alias returns undef' );
    is   ( $grid->unset ( 1, 1 ), undef, 'TixGrid unset returns undef' );
    is   ( scalar $grid->info ( 'exists', 1, 1 ), 0,     'TixGrid unset removes cell' );
    is   ( $grid->delete ( 'column', 1 ),         undef, 'TixGrid delete column returns undef' );
    is   ( $grid->delete ( 'row', 1 ),            undef, 'TixGrid delete row returns undef' );

    is        ( $grid->anchor ( 'set', 0, 1 ), undef, 'TixGrid anchor set returns undef' );
    is_deeply ( [ $grid->anchor ('get') ], [ 0, 1 ], 'TixGrid anchor get list' );
    is        ( ref( scalar $grid->anchor ('get') ),
        'ARRAY', 'TixGrid anchor get scalar returns arrayref' );
    is_deeply ( [ $grid->anchorGet ], [ 0, 1 ], 'TixGrid anchorGet alias' );
    is        ( $grid->anchor ('clear'), undef, 'TixGrid anchor clear returns undef' );
    is_deeply (
        [ $grid->anchor ('get') ],
        [ -1, -1 ],
        'TixGrid anchor get after clear returns -1 coordinates'
    );
    is ( $grid->anchorSet ( 1, 0 ),       undef, 'TixGrid anchorSet alias returns undef' );
    is ( $grid->dragsite ( 'set', 0, 0 ), undef, 'TixGrid dragsite set returns undef' );
    is_deeply ( [ $grid->dragsite ('get') ], [ 0, 0 ], 'TixGrid dragsite get list' );
    is ( ref( scalar $grid->dragsite ('get') ),
        'ARRAY', 'TixGrid dragsite get scalar returns arrayref' );
    is ( $grid->dragsite ('clear'), undef, 'TixGrid dragsite clear returns undef' );
    is_deeply (
        [ $grid->dragsite ('get') ],
        [ -1, -1 ],
        'TixGrid dragsite get after clear returns -1 coordinates'
    );
    is        ( $grid->dropsite ( 'set', 1, 1 ), undef, 'TixGrid dropsite set returns undef' );
    is_deeply ( [ $grid->dropsite ('get') ], [ 1, 1 ], 'TixGrid dropsite get list' );
    is        ( $grid->dropsite ('clear'), undef, 'TixGrid dropsite clear returns undef' );
    is_deeply (
        [ $grid->dropsite ('get') ],
        [ -1, -1 ],
        'TixGrid dropsite get after clear returns -1 coordinates'
    );
    my $site_bad = eval { $grid->dragsite ( 1, 2 ); 1 };
    ok   ( !$site_bad, 'TixGrid dragsite rejects implicit option' );
    like ( $@, qr/wrong option/, 'TixGrid dragsite implicit option error' );

    my $direct_format = eval { $grid->format ( 'grid', 0, 0, 0, 0 ); 1 };
    ok   ( !$direct_format, 'TixGrid format outside formatcmd is rejected' );
    like ( $@, qr/-formatcmd handler/, 'TixGrid format restriction error' );
    my $format_return;
    $grid->configure (
        -formatcmd => sub {
            $format_return = $grid->format ( 'grid', 0, 0, 0, 0, -background => 'red' );
        }
    );
    $grid->update;
    is ( $format_return, undef, 'TixGrid format inside formatcmd returns undef' );
    ok ( scalar( @{ $grid->{_formats} // [] } ), 'TixGrid format records callback region' );
    $grid->configure ( -formatcmd => undef );

    my $bdtype_args = eval { $grid->bdtype (); 1 };
    ok   ( !$bdtype_args, 'TixGrid bdtype requires x and y' );
    like ( $@, qr/bdtype x y/, 'TixGrid bdtype missing coordinate error' );
    is   ( $grid->bdtype ( 0, 0 ), undef, 'TixGrid bdtype returns undef' );
    my @geometry = $grid->geometryinfo;
    is ( scalar(@geometry), 4, 'TixGrid geometryinfo list returns four fractions' );
    is ( ref( scalar $grid->geometryinfo ),
        'ARRAY', 'TixGrid geometryinfo scalar returns arrayref' );
    is ( $grid->xview ( 'moveto', 0 ), undef, 'TixGrid xview moveto returns undef' );
    is ( $grid->yview ( 'moveto', 0 ), undef, 'TixGrid yview moveto returns undef' );
    is ( $grid->destroy,               undef, 'TixGrid destroy returns undef' );
}

$mw->destroy;
done_testing ();
