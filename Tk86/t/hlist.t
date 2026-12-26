use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::HList;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw                = Tk86::MainWindow->new;
my %hlist_create_args = ( -columns => 3, -class => 'Probe', -width => 200 );
my @hlist_create      = Tk86::HList->CreateArgs ( $mw, \%hlist_create_args );
is_deeply (
    \@hlist_create,
    [ -class => 'Probe', -columns => 3 ],
    'HList CreateArgs extracts class and columns'
);
ok (
    !exists $hlist_create_args{-columns}
        && !exists $hlist_create_args{-class}
        && exists $hlist_create_args{-width},
    'HList CreateArgs removes extracted options'
);
my $list = $mw->HList ( -header => 1 );
isa_ok ( $list, 'Tk86::HList' );
isa_ok ( $list->Subwidget ('canvas'), 'Tk86::Canvas', 'canvas subwidget' );

$list->add ( 'top',       -text => 'top' );
$list->add ( 'top.item1', -text => 'item1' );
$list->add ( 'top.item2', -text => 'item2' );
my @bbox = $list->info ( 'bbox', 'top.item1' );
is ( scalar(@bbox),                                4,           'info bbox returns four values' );
is ( ( $list->info ( 'item', @bbox[ 0, 1 ] ) )[0], 'top.item1', 'info item finds entry' );
is ( $list->entrycget ( 'top.item1', '-text' ),    'item1',     'entrycget text' );
my @entry_option_rows = $list->entryconfigure ('top.item1');
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-text' } @entry_option_rows ),
    'entryconfigure returns entry option rows' );
my $entry_text_row = $list->entryconfigure ( 'top.item1', '-text' );
is ( $entry_text_row->[4], 'item1', 'entryconfigure queries one entry option' );

$list->hide ( 'entry', 'top.item1' );
is ( $list->info ( 'hidden', 'top.item1' ), 1, 'hide entry' );
$list->show ( 'entry', 'top.item1' );
is ( $list->info ( 'hidden', 'top.item1' ), 0, 'show entry' );

$list->selection ( 'set', 'top.item2' );
is ( ( $list->info ('selection') )[0],             'top.item2', 'selection set' );
is ( $list->selection ( 'includes', 'top.item2' ), 1,           'selection includes' );
is ( $list->anchor ( 'set', 'top.item1' ),         undef,       'anchor set returns undef' );
is ( $list->info ('anchor'),                       'top.item1', 'anchor set updates info anchor' );

$list->headerCreate ( 0, -text => 'heading' );
my @header_size = $list->headerSize (0);
is ( scalar(@header_size), 2, 'headerSize returns two values' );
my $header_error = eval { $list->header ( 'size', 1 ); 1 };
ok ( !$header_error, 'missing header is rejected' );

is ( $list->nearest (5),            'top',       'nearest clamps above the list' );
is ( $list->nearest (25),           'top',       'nearest accounts for the header' );
is ( $list->nearest (45),           'top.item1', 'nearest maps a row below the header' );
is ( $list->nearest (1000),         'top.item2', 'nearest clamps past the end' );
is ( $list->GetNearest (45),        'top.item1', 'GetNearest returns the entry under y' );
is ( $list->GetNearest ( 1000, 1 ), undef,       'GetNearest rejects y past the end' );
$list->entryconfigure ( 'top.item1', -state => 'disabled' );
is ( $list->GetNearest (45), undef, 'GetNearest skips disabled entries' );
$list->entryconfigure ( 'top.item1', -state => 'normal' );

is ( $list->info ('anchor'),        'top.item1', 'info anchor reports the anchor' );
is ( $list->infoNext ('top'),       'top.item1', 'info next descends into the first child' );
is ( $list->infoNext ('top.item1'), 'top.item2', 'info next moves to the next sibling' );
is ( $list->infoNext ('top.item2'), undef,       'info next stops at the last entry' );
is ( $list->infoPrev ('top.item2'), 'top.item1', 'info prev moves to the previous sibling' );
is ( $list->infoPrev ('top.item1'), 'top',       'info prev returns the parent' );
is ( $list->infoPrev ('top'),       undef,       'info prev stops at the first entry' );
$list->entryconfigure ( 'top.item1', -data => 'payload' );
is ( $list->infoData ('top.item1'), 'payload', 'info data returns the stored value' );

$list->delete ( 'entry', 'top.item2' );
my @selection = $list->info ('selection');
is ( scalar(@selection), 0, 'delete clears selection' );

my $multi = $mw->HList (
    -columns => 3,
    -header  => 1,
    -width   => 300,
);
$multi->headerCreate ( 0, -text => 'Name', -width => 120 );
$multi->headerCreate ( 1, -text => 'Size', -width => 80 );
$multi->headerCreate ( 2, -text => 'Type', -width => 100 );
my ( $header_width, $header_height ) = $multi->header ( 'size', 0 );
is ( $header_width,                         120,    'header size reports the width' );
is ( $header_height,                        20,     'header size reports the height' );
is ( $multi->header ( 'exists', 1 ),        1,      'header exists' );
is ( $multi->header ( 'cget', 0, '-text' ), 'Name', 'header cget' );
$multi->header ( 'configure', 1, -text => 'Bytes' );
is ( $multi->header ( 'cget', 1, '-text' ), 'Bytes', 'header configure' );
my $header_rows = $multi->header ( 'configure', 0 );
is ( ref($header_rows), 'ARRAY', 'header configure returns option rows' );
my ($header_text_row) = grep { $_->[0] eq '-text' } @{$header_rows};
is ( $header_text_row->[4], 'Name', 'header configure lists the text value' );
my $header_width_row = $multi->header ( 'configure', 0, '-width' );
is ( $header_width_row->[0], '-width', 'header configure queries one option' );
is ( $header_width_row->[4], 120,      'header option query returns its value' );

$multi->add        ( 'file', -text => 'file.txt' );
$multi->itemCreate ( 'file', 1, -text => '12K' );
$multi->itemCreate ( 'file', 2, -text => 'text' );
ok ( $multi->itemExists ( 'file', 2 ), 'itemExists sees a column item' );
is ( $multi->itemCget ( 'file', 1, '-text' ), '12K', 'itemCget text' );
my @item_option_rows = $multi->itemConfigure ( 'file', 1 );
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-text' } @item_option_rows ),
    'itemConfigure returns item option rows' );
my $item_text_row = $multi->itemConfigure ( 'file', 1, '-text' );
is        ( $item_text_row->[4], '12K', 'itemConfigure queries one item option' );
is_deeply ( [ $multi->itemNames ('file') ], [ 0, 1, 2 ], 'itemNames lists columns' );
my @multi_bbox = $multi->info ( 'bbox', 'file' );
cmp_ok ( $multi_bbox[1], '>=', 20, 'header offsets the first row' );
is ( $multi->info ( 'item', $multi_bbox[0], $multi_bbox[1] ),
    'file', 'info item accounts for the header row' );
$multi->itemConfigure ( 'file', 1, -text => '13K' );
is ( $multi->itemCget ( 'file', 1, '-text' ), '13K', 'itemConfigure updates a column' );
$multi->itemDelete ( 'file', 2 );
ok ( !$multi->itemExists ( 'file', 2 ), 'itemDelete removes a column item' );

my $indicator_image = $mw->Photo ( -width => 8, -height => 6 );
$multi->indicator ( 'create', 'file', -image => $indicator_image );
ok ( $multi->indicator ( 'exists', 'file' ), 'indicator create makes an indicator' );
is ( $multi->indicator ( 'cget', 'file', '-image' )->Name,
    $indicator_image->Name, 'indicator cget reads an option' );
my @indicator_size = $multi->indicator ( 'size', 'file' );
is_deeply ( [@indicator_size], [ 8, 6 ], 'indicator size reports image dimensions' );
my $indicator_rows = $multi->indicator ( 'configure', 'file' );
is ( ref($indicator_rows), 'ARRAY', 'indicator configure returns option rows' );
my ($indicator_image_row) = grep { $_->[0] eq '-image' } @{$indicator_rows};
is ( $indicator_image_row->[4]->Name,
    $indicator_image->Name, 'indicator configure lists the image value' );
my $indicator_image_query = $multi->indicator ( 'configure', 'file', '-image' );
is ( $indicator_image_query->[0], '-image', 'indicator configure queries one option' );
$multi->indicator ( 'configure', 'file', -text => '+' );
is ( $multi->indicator ( 'cget', 'file', '-text' ), '+', 'indicator configure updates an option' );
$multi->indicator ( 'delete', 'file' );
ok ( !$multi->indicator ( 'exists', 'file' ), 'indicator delete removes the indicator' );

$multi->dragsiteSet ('file');
is ( $multi->info ('dragsite'), 'file', 'dragsite is stored' );
$multi->dropsiteSet ('file');
is ( $multi->info ('dropsite'), 'file', 'dropsite is stored' );
$multi->dragsiteClear;
$multi->dropsiteClear;
is ( $multi->info ('dragsite'), undef, 'dragsite clears' );
is ( $multi->info ('dropsite'), undef, 'dropsite clears' );

$multi->_button1 (25);
is_deeply ( [ $multi->info ('selection') ],
    ['file'], 'clicking below the header selects the first row' );

my $canvas = $multi->Subwidget ('canvas');
my @items  = Tk86::splitList ( $canvas->find ('all') );
my @texts  = grep { $canvas->type ($_) eq 'text' } @items;
cmp_ok ( scalar @texts, '>=', 5, 'headers and multi-column items are drawn' );

my $keyboard = $mw->HList ( -width => 200, -height => 80 );
$keyboard->pack;
$keyboard->add ( 'first',  -text => 'first' );
$keyboard->add ( 'second', -text => 'second' );
$keyboard->add ( 'third',  -text => 'third' );
$mw->update;
my $key_canvas = $keyboard->Subwidget ('canvas');
$keyboard->anchor    ( 'set', 'first' );
$keyboard->selection ( 'set', 'first' );
$key_canvas->focusForce;
$mw->update;
$key_canvas->eventGenerate ('<Down>');
is        ( $keyboard->info ('anchor'), 'second', 'Down moves the active HList entry' );
is_deeply ( [ $keyboard->info ('selection') ], ['second'], 'Down updates the HList selection' );
$key_canvas->eventGenerate ('<Control-End>');
is ( $keyboard->info ('anchor'), 'third', 'Control-End moves to the last HList entry' );
$key_canvas->eventGenerate ('<Control-Home>');
is ( $keyboard->info ('anchor'), 'first', 'Control-Home moves to the first HList entry' );
my $hlist_command = 0;
$keyboard->configure       ( -command => sub { $hlist_command++ } );
$key_canvas->eventGenerate ('<Return>');
is ( $hlist_command, 1, 'Return invokes the HList command' );
$key_canvas->eventGenerate ('<space>');
ok ( $keyboard->selection ( 'includes', 'first' ), 'space selects the active HList entry' );

$keyboard->configure ( -selectmode => 'extended' );
$keyboard->_button1  ( 10, 10, 0 );
is_deeply ( [ $keyboard->info ('selection') ], ['first'], 'plain HList click selects one entry' );
$keyboard->_button1 ( 10, 30, 1 );
is_deeply (
    [ $keyboard->info ('selection') ],
    [ 'first', 'second' ],
    'Shift-click selects a range of HList entries'
);
$keyboard->_button1 ( 10, 50, 4 );
is_deeply (
    [ $keyboard->info ('selection') ],
    [ 'first', 'second', 'third' ],
    'Control-click adds an HList entry'
);
$keyboard->_button1 ( 10, 30, 4 );
is_deeply (
    [ $keyboard->info ('selection') ],
    [ 'first', 'third' ],
    'Control-click removes an HList entry'
);

$keyboard->selection ('clear');
$keyboard->Button1   ( 10, 10 );
is_deeply ( [ $keyboard->info ('selection') ], ['first'],
    'public HList Button1 selects one entry' );
$keyboard->ShiftButton1 ( 10, 30 );
is_deeply (
    [ $keyboard->info ('selection') ],
    [ 'first', 'second' ],
    'public HList ShiftButton1 extends the range'
);
$keyboard->CtrlButton1 ( 10, 50 );
is_deeply (
    [ $keyboard->info ('selection') ],
    [ 'first', 'second', 'third' ],
    'public HList CtrlButton1 adds an entry'
);
$keyboard->CtrlButton1 ( 10, 30 );
is_deeply (
    [ $keyboard->info ('selection') ],
    [ 'first', 'third' ],
    'public HList CtrlButton1 removes an entry'
);
$keyboard->Button1       ( 10, 10 );
$keyboard->Button1Motion ( 10, 30 );
is ( $keyboard->info ('dragsite'), 'first',  'public HList Button1Motion starts a drag' );
is ( $keyboard->info ('dropsite'), 'second', 'public HList Button1Motion tracks the target' );
$keyboard->ButtonRelease1  ( 10, 30 );
$keyboard->ButtonRelease_1 ( 10, 30 );
pass ('public HList ButtonRelease1 and ButtonRelease_1 complete');
my ( $public_command, $public_browse ) = ( 0, 0 );
$keyboard->configure (
    -command   => sub { $public_command++ },
    -browsecmd => sub { $public_browse++ },
);
$keyboard->anchor    ( 'set', 'second' );
$keyboard->selection ( 'set', 'second' );
$keyboard->Double1   ( 10, 30 );
is ( $public_command, 1, 'public HList Double1 invokes the command' );
$keyboard->KeyboardActivate;
is ( $public_command, 2, 'HList KeyboardActivate invokes the command' );
$keyboard->KeyboardBrowse;
is ( $public_browse, 1, 'HList KeyboardBrowse invokes browsecmd' );

my @before_offsets = @{ $multi->{_column_offsets} };
$multi->_button1 ( $before_offsets[1], 5 );
ok ( $multi->{_resize}, 'header divider starts a column resize' );
$multi->_motion1 ( $before_offsets[1] + 30, 5 );
is ( $multi->header ( 'cget', 0, '-width' ), 150, 'drag resizes the header column' );
$multi->_release1;
ok ( !$multi->{_resize}, 'release ends the column resize' );
$multi->_button1 ( $multi->{_column_offsets}[2] - 2, 5 );
$multi->_motion1 ( 0, 5 );
is ( $multi->header ( 'cget', 1, '-width' ), 20, 'column width is clamped to 20' );
$multi->_release1;

$multi->header ( 'delete', 1 );
ok ( !$multi->header ( 'exists', 1 ), 'header delete removes a header' );

my $batch = $mw->HList;
$batch->add ( 'a', -text => 'a' );
my $draw_before = $batch->drawCount;
$batch->suspendDraw;
$batch->add ( 'b', -text => 'b' );
$batch->add ( 'c', -text => 'c' );
is ( $batch->drawCount, $draw_before, 'adds are suppressed while drawing is suspended' );
$batch->resumeDraw;
is ( $batch->drawCount, $draw_before + 1, 'resume draws once for all suspended adds' );
my @batch_names = $batch->AddMany ( [ 'd', -text => 'd' ], [ 'e', -text => 'e' ], );
is        ( $batch->drawCount, $draw_before + 2, 'AddMany draws once for the whole batch' );
is_deeply ( \@batch_names, [ 'd', 'e' ], 'AddMany returns added entry names' );
is        ( scalar @{ $batch->{_entries} }, 5, 'AddMany preserves all entries' );

my $xdnd_tl = $mw->Toplevel;
$xdnd_tl->overrideredirect (1);
$xdnd_tl->geometry         ('320x140+220+220');
my $xdnd_list = $xdnd_tl->HList;
$xdnd_list->pack;
$xdnd_list->add ( 'row0', -text => 'zero' );
$xdnd_list->add ( 'row1', -text => 'one' );
$xdnd_tl->update;
my ( $xdnd_text, $xdnd_entry );
$xdnd_list->configure (
    -xdndcommand => sub {
        my ( $widget, $text, $entry ) = @_;
        $xdnd_text  = $text;
        $xdnd_entry = $entry;
        return;
    }
);
is ( ref( $xdnd_list->cget ('-xdndcommand') ), 'CODE', 'HList exposes -xdndcommand' );
my $xdnd_canvas = $xdnd_list->Subwidget ('canvas');
$xdnd_canvas->SelectionOwn    ('XdndSelection');
$xdnd_canvas->SelectionHandle ( 'XdndSelection', 'UTF8_STRING', sub { return 'hlist payload' } );
my $xdnd_x = $xdnd_canvas->rootx + 10;
my $xdnd_y = $xdnd_canvas->rooty + 25;
Tk86::xdnd_send_test ( $xdnd_canvas->PathName, 'XdndEnter',
    $xdnd_canvas->PathName, 0, $xdnd_x, $xdnd_y );
Tk86::xdnd_send_test ( $xdnd_canvas->PathName, 'XdndPosition',
    $xdnd_canvas->PathName, 0, $xdnd_x, $xdnd_y );
Tk86::xdnd_send_test ( $xdnd_canvas->PathName, 'XdndDrop',
    $xdnd_canvas->PathName, 0, $xdnd_x, $xdnd_y );

for ( 1 .. 200 ) {
    last if defined $xdnd_text;
    Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
    select undef, undef, undef, 0.005;
}
is ( $xdnd_text,  'hlist payload', 'HList receives an XDND drop' );
is ( $xdnd_entry, 'row1',          'HList XDND drop reports the target entry' );

my $export_tl = $mw->Toplevel;
$export_tl->overrideredirect (1);
$export_tl->geometry         ('320x140+700+200');
my $export_list = $export_tl->HList;
$export_list->pack;
$export_list->add ( 'row0', -text => 'export zero' );
$export_list->add ( 'row1', -text => 'export one' );
$export_tl->update;
my $sink_tl = $mw->Toplevel;
$sink_tl->overrideredirect (1);
$sink_tl->geometry         ('200x80+1000+200');
my $sink = $sink_tl->Frame ( -width => 160, -height => 60 );
$sink->pack;
$sink_tl->update;
my $exported;
Tk86::xdnd_register ( $sink->PathName, sub { $exported = $_[0] } );
$export_list->configure ( -xdndexport => 1 );
my $export_canvas = $export_list->Subwidget ('canvas');
$export_list->_button1 ( 10, 10 );
my $export_x = $sink->rootx + 10 - $export_canvas->rootx;
my $export_y = $sink->rooty + 10 - $export_canvas->rooty;
$export_list->_motion1 ( $export_x, $export_y );
ok ( $export_list->{_xdnd_active}, 'HList starts an XDND export drag' );
$export_list->_release1 ( $export_x, $export_y );

for ( 1 .. 200 ) {
    last if defined $exported;
    Tk86::doOneEvent ( Tk86::ALL_EVENTS | Tk86::DONT_WAIT );
    select undef, undef, undef, 0.005;
}
is ( $exported, 'export zero', 'HList exports the dragged entry text' );

my $tall = $mw->HList ( -height => 40 );
$tall->add ( "item$_", -text => "item$_" ) for 0 .. 19;
$tall->pack;
$mw->updateIdletasks;
my @top_view = $tall->yview;
is ( scalar(@top_view), 2, 'yview reports start and end fractions' );
$tall->yview ( 'moveto', 1 );
my @bottom_view = $tall->yview;
cmp_ok ( $bottom_view[0], '>', $top_view[0], 'yview moveto scrolls the canvas' );
$tall->KeyboardHome;
my @home_view = $tall->yview;
cmp_ok ( $home_view[0], '==', 0, 'KeyboardHome returns to the top' );
$tall->KeyboardEnd;
my @end_view = $tall->yview;
cmp_ok ( $end_view[1], '>=', 0.99, 'KeyboardEnd reaches the bottom' );
is     ( $tall->xview ( 'moveto', 0 ), undef, 'xview delegates to the canvas and returns undef' );
$tall->KeyboardHome;
my $tall_canvas       = $tall->Subwidget ('canvas');
my @hlist_scan_before = $tall->yview;
$tall->AutoScan ( 10, $tall_canvas->Height + 20 );
my @hlist_scan_after = $tall->yview;
cmp_ok ( $hlist_scan_after[0], '>', $hlist_scan_before[0],
    'HList AutoScan scrolls outside the viewport' );
ok ( $tall->{_autoscan}, 'HList AutoScan schedules a repeat' );
$tall->B1_Enter;
ok ( !$tall->{_autoscan}, 'HList B1_Enter cancels AutoScan' );
$tall->destroy;

my $nav = $mw->HList ( -height => 120 );
$nav->add    ('a');
$nav->add    ('b');
$nav->add    ('c');
$nav->anchor ( 'set', 'a' );
is ( $nav->UpDown ('next'), 'b', 'UpDown next moves to the next entry' );
$nav->anchor ( 'set', 'a' );
$nav->hide   ( 'entry', 'b' );
is ( $nav->UpDown ('next'), 'c', 'UpDown skips hidden entries' );
$nav->show           ( 'entry', 'b' );
$nav->entryconfigure ( 'b', -state => 'disabled' );
$nav->anchor         ( 'set', 'a' );
is ( $nav->UpDown ('next'), 'c', 'UpDown skips disabled entries' );
$nav->entryconfigure ( 'b', -state => 'normal' );
$nav->destroy;

my $shift = $mw->HList ( -selectmode => 'extended' );
$shift->add         ('a');
$shift->add         ('b');
$shift->add         ('c');
$shift->anchor      ( 'set', 'a' );
$shift->ShiftUpDown ('next');
is_deeply ( [ $shift->selection ('get') ], [ 'a', 'b' ], 'ShiftUpDown extends the range' );
$shift->ShiftUpDown ('next');
is_deeply ( [ $shift->selection ('get') ], [ 'a', 'b', 'c' ],
    'ShiftUpDown extends across entries' );
$shift->ShiftUpDown ('prev');
is_deeply ( [ $shift->selection ('get') ], [ 'a', 'b' ], 'ShiftUpDown shrinks the range' );
$shift->destroy;

my $tree = $mw->HList ( -height => 120 );
$tree->add    ('root');
$tree->add    ('root.x');
$tree->add    ('other');
$tree->anchor ( 'set', 'root' );
is ( $tree->LeftRight ('right'), 'root.x', 'LeftRight right descends into the first child' );
is ( $tree->LeftRight ('left'),  'root',   'LeftRight left returns to the parent' );
$tree->LeftRight ('left');
is ( $tree->info ('anchor'), 'root', 'LeftRight left at the top keeps the anchor' );
$tree->anchor    ( 'set', 'other' );
$tree->LeftRight ('right');
is ( $tree->info ('anchor'), 'other', 'LeftRight right at a leaf keeps the anchor' );
$tree->destroy;

my $hint_list = $mw->HList ( -height => 120 );
$hint_list->add ('first');
$hint_list->add ('second');
my $hint_balloon = $mw->Balloon;
$hint_balloon->attach ( $hint_list, -balloonmsg => { second => 'second hint' } );
my @hint_bbox = $hint_list->info ( 'bbox', 'second' );
is ( $hint_list->BalloonInfo ( $hint_balloon, 0, $hint_bbox[1] + 2, '-balloonmsg' ),
    'second hint', 'HList BalloonInfo returns the entry balloon message' );
is ( $hint_list->BalloonInfo ( $hint_balloon, 0, 5, '-balloonmsg' ),
    '', 'HList BalloonInfo returns empty for an unmapped key' );
is ( $hint_list->BalloonInfo ( $hint_balloon, 0, 5, '-missing' ),
    '', 'HList BalloonInfo ignores unknown options' );

$mw->destroy;
done_testing ();
