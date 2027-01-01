use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Canvas ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage110' );

sub item_row {
    my ( $canvas, $id, $option ) = @_;
    my $row = scalar $canvas->itemconfigure ( $id, $option );
    return $row if ref($row) eq 'ARRAY';
    return;
}

sub row_map {
    my ( $canvas, $id ) = @_;
    my $rows = scalar $canvas->itemconfigure ($id);
    my %map;
    for my $row ( ref($rows) eq 'ARRAY' ? @{$rows} : () ) {
        next unless ref($row) eq 'ARRAY' && @{$row} >= 5;
        $map{ $row->[0] } = $row;
    }
    return \%map;
}

# 1. Canvas item focus/focusItem contracts and keyboard focus separation.
{
    my $canvas = $mw->Canvas ( -width => 200, -height => 150 )->pack;
    $mw->update;
    my $rect  = $canvas->createRectangle ( 5, 5, 25, 25 );
    my $text1 = $canvas->createText ( 30, 30, -text => 'one' );
    my $text2 = $canvas->createText ( 60, 30, -text => 'two' );
    $mw->update;

    is        ( $canvas->focus, undef, 'Canvas focus empty scalar query undef' );
    is_deeply ( [ $canvas->focus ], [], 'Canvas focus empty list query' );
    is        ( $canvas->focusItem, undef, 'Canvas focusItem empty scalar query undef' );
    is_deeply ( [ $canvas->focusItem ], [], 'Canvas focusItem empty list query' );

    is ( $canvas->focus ($text1), undef,  'Canvas focus setter returns undef' );
    is ( $canvas->focus,          $text1, 'Canvas focus query returns focused item' );
    is ( $canvas->focusItem,      $text1, 'Canvas focusItem mirrors focus query' );

    is ( $canvas->focus ($text2), undef,  'Canvas focus setter switches focused item' );
    is ( $canvas->focus,          $text2, 'Canvas focus query returns new item' );

    is ( $canvas->focusItem ($text1), undef,  'Canvas focusItem setter returns undef' );
    is ( $canvas->focus,              $text1, 'Canvas focusItem setter updates focus item' );

    is ( $canvas->focus (''), undef, 'Canvas focus clear returns undef' );
    is ( $canvas->focus,      undef, 'Canvas focus clear empties focus item' );
    is_deeply ( [ $canvas->focus ], [], 'Canvas focus clear list query empty' );
}

# 2. Canvas focus, CanvasFocus, type, and get_corners return contracts.
{
    my $canvas = $mw->Canvas ( -width => 200, -height => 150 )->pack;
    $mw->update;
    my $rect  = $canvas->createRectangle ( 5, 5, 25, 25 );
    my $text  = $canvas->createText      ( 30, 30, -text => 'focus' );
    my $grid  = $canvas->createGrid      ( 50, 50, 100, 100, -color => 'blue' );
    my $group = $canvas->createGroup     ( 0, 0, -members => [$rect] );
    $mw->update;

    $canvas->focus ($text);
    is ( $canvas->CanvasFocus, $canvas, 'CanvasFocus returns canvas widget' );
    is ( $canvas->focus,       $text,   'CanvasFocus leaves canvas item focus unchanged' );

    is ( $canvas->type ($rect),            'rectangle', 'Canvas type standard item' );
    is ( $canvas->type ($grid),            'grid',      'Canvas type grid item' );
    is ( $canvas->type ($group),           'group',     'Canvas type group item' );
    is ( scalar $canvas->type ('missing'), undef,       'Canvas type missing scalar undef' );
    is_deeply ( [ $canvas->type ('missing') ], [], 'Canvas type missing list empty' );
    is        ( $canvas->type ($rect), 'rectangle', 'Canvas type existing item list compatible' );

    my $empty_canvas = $mw->Canvas ( -width => 80, -height => 60 )->pack;
    $mw->update;
    is_deeply (
        [ $empty_canvas->get_corners ],
        [ 0, 0, 0, 0 ],
        'Canvas get_corners empty scrollregion returns zeros'
    );
    is ( scalar $empty_canvas->get_corners,
        0, 'Canvas get_corners empty scrollregion scalar last value' );

    $empty_canvas->configure ( -scrollregion => [ 0, 0, 400, 200 ] );
    $empty_canvas->xview     ( 'moveto', 0 );
    $empty_canvas->yview     ( 'moveto', 0 );
    $mw->update;
    my @corners = $empty_canvas->get_corners;
    is     ( scalar(@corners), 4, 'Canvas get_corners with scrollregion returns four values' );
    is     ( $corners[0],      0, 'Canvas get_corners left edge' );
    is     ( $corners[1],      0, 'Canvas get_corners top edge' );
    cmp_ok ( $corners[2], '>', 0, 'Canvas get_corners right edge positive' );
    cmp_ok ( $corners[3], '>', 0, 'Canvas get_corners bottom edge positive' );

    $empty_canvas->destroy;
    $canvas->destroy;
}

# 3. Canvas itemcget list/scalar contracts for standard item options.
{
    my $canvas = $mw->Canvas ( -width => 200, -height => 150 )->pack;
    $mw->update;
    my $tagged = $canvas->createRectangle (
        0, 0, 10, 10,
        -tags => [ 'alpha', 'beta' ],
        -dash => [ 4,       2 ],
        -fill => 'red',
    );
    my $plain = $canvas->createRectangle ( 20, 20, 30, 30 );
    $mw->update;

    my $tags_scalar = scalar $canvas->itemcget ( $tagged, '-tags' );
    is        ( ref($tags_scalar), 'ARRAY', 'Canvas itemcget tags scalar arrayref' );
    is_deeply ( $tags_scalar, [ 'alpha', 'beta' ], 'Canvas itemcget tags scalar contents' );
    is_deeply (
        [ $canvas->itemcget ( $tagged, '-tags' ) ],
        [ 'alpha', 'beta' ],
        'Canvas itemcget tags list contents'
    );

    my $dash_scalar = scalar $canvas->itemcget ( $tagged, '-dash' );
    is ( ref($dash_scalar), 'ARRAY', 'Canvas itemcget dash scalar arrayref' );
    is_deeply (
        [ map { 0 + $_ } @{$dash_scalar} ],
        [ 4, 2 ],
        'Canvas itemcget dash scalar contents'
    );
    is_deeply (
        [ map { 0 + $_ } $canvas->itemcget ( $tagged, '-dash' ) ],
        [ 4, 2 ],
        'Canvas itemcget dash list contents'
    );

    my $offset_scalar = scalar $canvas->itemcget ( $tagged, '-offset' );
    is ( ref($offset_scalar), 'ARRAY', 'Canvas itemcget offset scalar arrayref' );
    is_deeply (
        [ map { 0 + $_ } @{$offset_scalar} ],
        [ 0, 0 ],
        'Canvas itemcget offset scalar contents'
    );
    is_deeply (
        [ map { 0 + $_ } $canvas->itemcget ( $tagged, '-offset' ) ],
        [ 0, 0 ],
        'Canvas itemcget offset list contents'
    );

    my $outline_scalar = scalar $canvas->itemcget ( $tagged, '-outlineoffset' );
    is ( ref($outline_scalar), 'ARRAY', 'Canvas itemcget outlineoffset scalar arrayref' );
    is_deeply (
        [ map { 0 + $_ } @{$outline_scalar} ],
        [ 0, 0 ],
        'Canvas itemcget outlineoffset scalar contents'
    );
    is_deeply (
        [ map { 0 + $_ } $canvas->itemcget ( $tagged, '-outlineoffset' ) ],
        [ 0, 0 ],
        'Canvas itemcget outlineoffset list contents'
    );

    my $empty_tags = scalar $canvas->itemcget ( $plain, '-tags' );
    is        ( ref($empty_tags), 'ARRAY', 'Canvas itemcget empty tags scalar arrayref' );
    is_deeply ( $empty_tags, [], 'Canvas itemcget empty tags scalar empty' );
    is_deeply ( [ $canvas->itemcget ( $plain, '-tags' ) ],
        [], 'Canvas itemcget empty tags list empty' );
    is ( scalar $canvas->itemcget ( $plain, '-dash' ),
        undef, 'Canvas itemcget default dash scalar undef' );
    is_deeply ( [ $canvas->itemcget ( $plain, '-dash' ) ],
        [], 'Canvas itemcget default dash list empty' );
    is ( scalar $canvas->itemcget ( $plain, '-state' ),
        '', 'Canvas itemcget default state scalar empty string' );
    is_deeply ( [ $canvas->itemcget ( $plain, '-state' ) ],
        [''], 'Canvas itemcget default state list empty string' );

    $canvas->itemconfigure ( $plain, -state => 'disabled' );
    is ( $canvas->itemcget ( $plain, '-state' ),
        'disabled', 'Canvas itemcget state reads configured state' );
    $canvas->itemconfigure ( $plain, -state => '' );
    is ( $canvas->itemcget ( $plain, '-state' ),
        '', 'Canvas itemcget cleared state still empty string' );

    $canvas->itemconfigure ( $plain, -fill => 'blue' );
    is ( $canvas->itemcget ( $plain, '-fill' ),
        'blue', 'Canvas itemcget scalar option remains scalar string' );
    $canvas->itemconfigure ( $plain, -fill => '' );
    is ( $canvas->itemcget ( $plain, '-fill' ),
        undef, 'Canvas itemcget cleared scalar option remains undef' );

    $canvas->itemconfigure (
        $plain,
        -tags => [ 'one', 'two' ],
        -dash => [ 3,     1 ],
    );
    is_deeply (
        [ $canvas->itemcget ( $plain, '-tags' ) ],
        [ 'one', 'two' ],
        'Canvas itemcget tags follows itemconfigure update'
    );
    is_deeply (
        [ map { 0 + $_ } $canvas->itemcget ( $plain, '-dash' ) ],
        [ 3, 1 ],
        'Canvas itemcget dash follows itemconfigure update'
    );

    $canvas->destroy;
}

# 4. Canvas standard itemconfigure row metadata and list option current values.
{
    my $canvas = $mw->Canvas->pack;
    $mw->update;
    my $item = $canvas->createRectangle (
        0, 0, 20, 20,
        -tags => [ 'rowone', 'rowtwo' ],
        -dash => [ 5,        2 ],
        -fill => 'green',
    );
    my $plain = $canvas->createRectangle ( 30, 30, 40, 40 );

    my $tags_row = item_row ( $canvas, $item, '-tags' );
    is ( ref($tags_row),         'ARRAY', 'Canvas itemconfigure tags row arrayref' );
    is ( scalar( @{$tags_row} ), 5,       'Canvas itemconfigure tags row five fields' );
    is ( $tags_row->[0],         '-tags', 'Canvas itemconfigure tags row option' );
    is ( $tags_row->[1],         undef,   'Canvas itemconfigure tags row database undef' );
    is ( $tags_row->[2],         undef,   'Canvas itemconfigure tags row class undef' );
    is ( $tags_row->[3],         undef,   'Canvas itemconfigure tags row default undef' );
    is ( ref( $tags_row->[4] ),  'ARRAY', 'Canvas itemconfigure tags current arrayref' );
    is_deeply (
        $tags_row->[4],
        [ 'rowone', 'rowtwo' ],
        'Canvas itemconfigure tags current contents'
    );

    my @tags_list_row = $canvas->itemconfigure ( $item, '-tags' );
    is ( scalar(@tags_list_row), 5, 'Canvas itemconfigure tags list row five fields' );
    is_deeply (
        $tags_list_row[4],
        [ 'rowone', 'rowtwo' ],
        'Canvas itemconfigure tags list row current'
    );

    my $dash_row = item_row ( $canvas, $item, '-dash' );
    is ( $dash_row->[1],        undef,   'Canvas itemconfigure dash row database undef' );
    is ( $dash_row->[2],        undef,   'Canvas itemconfigure dash row class undef' );
    is ( $dash_row->[3],        undef,   'Canvas itemconfigure dash row default undef' );
    is ( ref( $dash_row->[4] ), 'ARRAY', 'Canvas itemconfigure dash current arrayref' );
    is_deeply (
        [ map { 0 + $_ } @{ $dash_row->[4] } ],
        [ 5, 2 ],
        'Canvas itemconfigure dash current contents'
    );

    my $fill_row = item_row ( $canvas, $item, '-fill' );
    is ( $fill_row->[1], undef,   'Canvas itemconfigure fill row database undef' );
    is ( $fill_row->[2], undef,   'Canvas itemconfigure fill row class undef' );
    is ( $fill_row->[3], undef,   'Canvas itemconfigure fill row default undef' );
    is ( $fill_row->[4], 'green', 'Canvas itemconfigure fill current value' );

    my $default_fill_row = item_row ( $canvas, $plain, '-fill' );
    is ( $default_fill_row->[1], undef, 'Canvas itemconfigure default fill database undef' );
    is ( $default_fill_row->[4], undef, 'Canvas itemconfigure default fill current undef' );

    my $default_dash_row = item_row ( $canvas, $plain, '-dash' );
    is ( $default_dash_row->[4], undef, 'Canvas itemconfigure default dash current undef' );

    my $state_row = item_row ( $canvas, $plain, '-state' );
    is ( $state_row->[1], undef, 'Canvas itemconfigure state row database undef' );
    is ( $state_row->[4], '',    'Canvas itemconfigure default state current empty string' );

    my $rows = row_map ( $canvas, $item );
    ok ( exists $rows->{'-tags'}, 'Canvas itemconfigure all includes tags row' );
    ok ( exists $rows->{'-dash'}, 'Canvas itemconfigure all includes dash row' );
    ok ( exists $rows->{'-fill'}, 'Canvas itemconfigure all includes fill row' );
    is ( ref( $rows->{'-tags'}[4] ), 'ARRAY', 'Canvas itemconfigure all tags current arrayref' );
    is_deeply (
        $rows->{'-tags'}[4],
        [ 'rowone', 'rowtwo' ],
        'Canvas itemconfigure all tags current contents'
    );
    is ( ref( $rows->{'-dash'}[4] ), 'ARRAY', 'Canvas itemconfigure all dash current arrayref' );

    my $ordered = scalar $canvas->itemconfigure ($item);
    is ( ref($ordered), 'ARRAY', 'Canvas itemconfigure all rows arrayref' );
    ok ( scalar( @{$ordered} ) >= 10, 'Canvas itemconfigure all rows returns multiple options' );
    is (
        scalar( grep { ref($_) eq 'ARRAY' && scalar( @{$_} ) == 5 } @{$ordered} ),
        scalar( @{$ordered} ),
        'Canvas itemconfigure all rows have five fields'
    );
}

# 5. Canvas custom grid/group list option contracts.
{
    my $canvas = $mw->Canvas ( -width => 240, -height => 160 )->pack;
    $mw->update;
    my $grid = $canvas->createGrid (
        0, 0, 40, 40,
        -color => 'blue',
        -lines => 1,
        -tags  => [ 'gridone', 'gridtwo' ],
    );
    my $grid_tags = scalar $canvas->itemcget ( $grid, '-tags' );
    is        ( ref($grid_tags), 'ARRAY', 'Canvas grid itemcget tags scalar arrayref' );
    is_deeply ( $grid_tags, [ 'gridone', 'gridtwo' ], 'Canvas grid itemcget tags scalar contents' );
    is_deeply (
        [ $canvas->itemcget ( $grid, '-tags' ) ],
        [ 'gridone', 'gridtwo' ],
        'Canvas grid itemcget tags list contents'
    );

    my $grid_row = item_row ( $canvas, $grid, '-tags' );
    is ( $grid_row->[0],        '-tags', 'Canvas grid itemconfigure tags row option' );
    is ( ref( $grid_row->[4] ), 'ARRAY', 'Canvas grid itemconfigure tags current arrayref' );
    is_deeply (
        $grid_row->[4],
        [ 'gridone', 'gridtwo' ],
        'Canvas grid itemconfigure tags current contents'
    );
    my $grid_color_row = item_row ( $canvas, $grid, '-color' );
    is ( $grid_color_row->[0], '-color', 'Canvas grid itemconfigure color row option' );
    is ( $grid_color_row->[4], 'blue',   'Canvas grid itemconfigure color current value' );
    my $grid_fill_row = item_row ( $canvas, $grid, '-fill' );
    is ( $grid_fill_row->[0], '-color', 'Canvas grid itemconfigure fill alias maps color option' );

    my $member1 = $canvas->createRectangle ( 60, 10, 70, 20 );
    my $member2 = $canvas->createRectangle ( 80, 10, 90, 20 );
    my $group   = $canvas->createGroup (
        0, 0,
        -members => [ $member1,   $member2 ],
        -tags    => [ 'groupone', 'grouptwo' ],
    );
    my $members_scalar = scalar $canvas->itemcget ( $group, '-members' );
    is ( ref($members_scalar), 'ARRAY', 'Canvas group itemcget members scalar arrayref' );
    is_deeply (
        [ map { 0 + $_ } @{$members_scalar} ],
        [ $member1, $member2 ],
        'Canvas group itemcget members scalar contents'
    );
    is_deeply (
        [ map { 0 + $_ } $canvas->itemcget ( $group, '-members' ) ],
        [ $member1, $member2 ],
        'Canvas group itemcget members list contents'
    );
    my $group_tags = scalar $canvas->itemcget ( $group, '-tags' );
    is ( ref($group_tags), 'ARRAY', 'Canvas group itemcget tags scalar arrayref' );
    is_deeply (
        $group_tags,
        [ 'groupone', 'grouptwo' ],
        'Canvas group itemcget tags scalar contents'
    );
    is_deeply (
        [ $canvas->itemcget ( $group, '-tags' ) ],
        [ 'groupone', 'grouptwo' ],
        'Canvas group itemcget tags list contents'
    );

    my $members_row = item_row ( $canvas, $group, '-members' );
    is ( $members_row->[0],        '-members', 'Canvas group itemconfigure members row option' );
    is ( ref( $members_row->[4] ), 'ARRAY', 'Canvas group itemconfigure members current arrayref' );
    is_deeply (
        [ map { 0 + $_ } @{ $members_row->[4] } ],
        [ $member1, $member2 ],
        'Canvas group itemconfigure members current contents'
    );
    my $group_tags_row = item_row ( $canvas, $group, '-tags' );
    is ( ref( $group_tags_row->[4] ), 'ARRAY', 'Canvas group itemconfigure tags current arrayref' );
    is_deeply (
        $group_tags_row->[4],
        [ 'groupone', 'grouptwo' ],
        'Canvas group itemconfigure tags current contents'
    );

    $canvas->itemconfigure ( $group, -members => [$member2] );
    is_deeply ( [ map { 0 + $_ } $canvas->itemcget ( $group, '-members' ) ],
        [$member2], 'Canvas group itemcget members reflects replacement' );
    my $updated_members_row = item_row ( $canvas, $group, '-members' );
    is_deeply ( [ map { 0 + $_ } @{ $updated_members_row->[4] } ],
        [$member2], 'Canvas group itemconfigure members row reflects replacement' );

    my $empty_group = $canvas->createGroup ( 0, 0 );
    is_deeply ( scalar $canvas->itemcget ( $empty_group, '-members' ),
        [], 'Canvas empty group members scalar empty arrayref' );
    is_deeply ( [ $canvas->itemcget ( $empty_group, '-members' ) ],
        [], 'Canvas empty group members list empty' );
    is_deeply ( scalar $canvas->itemcget ( $empty_group, '-tags' ),
        [], 'Canvas empty group tags scalar empty arrayref' );

    $canvas->destroy;
}

$mw->destroy;
done_testing ();
