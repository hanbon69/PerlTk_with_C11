use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk86::MainWindow->new;

my $top = $mw->Toplevel ( -title => 'Tk86 child', -geometry => '320x240+0+0' );
isa_ok ( $top, 'Tk86::Toplevel' );
is     ( $top->PathName, '.toplevel',  'Toplevel receives a Tk-style path' );
is     ( $top->title,    'Tk86 child', 'Toplevel title option' );
$top->update;
like ( $top->geometry, qr/^320x240/, 'Toplevel geometry option' );
my $childLabel = $top->Label ( -text => 'child' )->pack;
ok ( $childLabel->Exists, 'Toplevel owns child widgets' );

my $protocolHits     = 0;
my $protocolCallback = sub { $protocolHits++ };
$top->protocol ( 'WM_DELETE_WINDOW', $protocolCallback );
is ( ref( $top->protocol ('WM_DELETE_WINDOW') ), 'CODE', 'Toplevel protocol returns its callback' );
$top->protocol ('WM_DELETE_WINDOW')-> ();
is ( $protocolHits, 1, 'Toplevel protocol callback is callable' );
$top->destroy;
ok ( !$top->Exists, 'Toplevel destroy removes the window' );
is ( callback_count (), 0, 'Toplevel destroy releases its protocol callback' );

my $menu              = $mw->Menu;
my $menuHits          = 0;
my $firstMenuCallback = sub { $menuHits += 1 };
my $firstItem         = $menu->command ( -label => 'First', -command => $firstMenuCallback );
isa_ok ( $firstItem, 'Tk86::Menu::Button', 'Menu command returns a Menu::Item wrapper' );
isa_ok ( $firstItem, 'Tk86::Menu::Item',   'Menu wrapper inherits Menu::Item' );
is     ( $firstItem->kind, 'command', 'Menu command wrapper kind' );
my $firstIndex = $firstItem->index;
like ( $firstIndex, qr/^\d+\z/, 'Menu wrapper exposes a numeric entry index' );
is ( $menu->entrycget ( $firstIndex, '-command' ),
    $firstMenuCallback, 'Menu entrycget returns the original callback' );
my @menu_rows = $menu->entryconfigure ($firstIndex);
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-label' } @menu_rows ),
    'Menu entryconfigure returns option rows' );
my $menu_label_row = $menu->entryconfigure ( $firstIndex, '-label' );
is ( $menu_label_row->[4], 'First', 'Menu entryconfigure queries the label' );
my $menu_command_row = $menu->entryconfigure ( $firstIndex, '-command' );
is ( $menu_command_row->[4],
    $firstMenuCallback, 'Menu entryconfigure preserves the original command' );
$menu->invoke ($firstIndex);
is ( $menuHits, 1, 'Menu invoke calls its Perl command' );

my $replacementHits     = 0;
my $replacementCallback = sub { $replacementHits++ };
$menu->entryconfigure ( $firstIndex, '-command', $replacementCallback );
$menu->invoke         ($firstIndex);
is ( $replacementHits, 1, 'Menu entryconfigure replaces the callback' );
is ( $menuHits,        1, 'replaced Menu callback is not called' );

my $insertHits     = 0;
my $insertCallback = sub { $insertHits++ };
$menu->insert ( $firstIndex, 'command', -label => 'Inserted', -command => $insertCallback );
$menu->invoke ($firstIndex);
is ( $insertHits, 1, 'Menu insert callback is callable' );
is ( $menu->entrycget ( $firstIndex + 1, '-command' ),
    $replacementCallback, 'Menu insert shifts tracked callbacks' );
$menu->delete ($firstIndex);
is ( $menu->entrycget ( $firstIndex, '-command' ),
    $replacementCallback, 'Menu delete shifts tracked callbacks back' );
$menu->destroy;
is ( callback_count (), 0, 'Menu destroy releases entry callbacks' );

my $itemMenu = $mw->Menu ( -tearoff => 0 );
my $itemHits = 0;
my $menuItem = $itemMenu->Command (
    -label   => '~First',
    -command => sub { $itemHits++ }
);
isa_ok ( $menuItem, 'Tk86::Menu::Item' );
isa_ok ( $menuItem, 'Tk86::Menu::Button' );
is     ( $menuItem->cget ('-label'),     'First', 'Menu::Item supports tilde labels' );
is     ( $menuItem->cget ('-underline'), 0,       'Menu::Item sets underline from tilde' );
$itemMenu->invoke ( $menuItem->index );
is ( $itemHits, 1, 'Menu::Item index can be invoked' );
$menuItem->configure ( -label => 'Renamed' );
is ( $menuItem->cget ('-label'), 'Renamed', 'Menu::Item configure updates its entry' );
is ( $menuItem->parentMenu,      $itemMenu, 'Menu::Item retains its parent menu' );
$itemMenu->insert ( 0, 'command', -label => 'Before' );
is ( $menuItem->index, 1, 'Menu::Item follows index shifts after insert' );
$menuItem->configure ( -label => 'Still first' );
is ( $menuItem->cget ('-label'), 'Still first', 'Menu::Item configures the shifted entry' );
my $cascade = $itemMenu->Cascade (
    -label     => 'Child',
    -menuitems => [ [ 'Command', 'Leaf', -command => sub { $itemHits++ } ] ]
);
isa_ok ( $cascade->menu, 'Tk86::Menu', 'Menu::Cascade creates a submenu' );
$cascade->menu->invoke ('end');
is ( $itemHits, 2, 'Cascade submenu command is callable' );
$itemMenu->destroy;
is ( callback_count (), 0, 'Menu::Item destroy releases item and submenu callbacks' );

my $menubuttonHits = 0;
my $menubutton     = $mw->Menubutton (
    -text      => 'Menu',
    -menuitems => [ [ 'Command', 'One', -command => sub { $menubuttonHits++ } ] ]
);
isa_ok ( $menubutton, 'Tk86::Menubutton' );
isa_ok ( $menubutton->menu, 'Tk86::Menu', 'Menubutton creates its menu' );
$menubutton->menu->invoke ('end');
is ( $menubuttonHits, 1, 'Menubutton menu command is callable' );

my $selected = '';
my $optionCommand;
my $optionmenu = $mw->Optionmenu (
    -variable => \$selected,
    -command  => sub { $optionCommand = shift },
    -options  => [ [ 'One', 1 ], [ 'Two', 2 ] ]
);
isa_ok ( $optionmenu, 'Tk86::Optionmenu' );
is     ( $selected,                   1,     'Optionmenu selects its first value' );
is     ( $optionmenu->cget ('-text'), 'One', 'Optionmenu displays its first label' );
is_deeply (
    $optionmenu->cget ('-options'),
    [ [ 'One', 1 ], [ 'Two', 2 ] ],
    'Optionmenu returns its options'
);
$optionmenu->setOption ( 'Two', 2 );
is ( $selected,      2, 'Optionmenu setOption updates its variable' );
is ( $optionCommand, 2, 'Optionmenu setOption invokes its command' );
$optionmenu->options ( [ [ 'Three', 3 ] ] );
is ( $selected, 3, 'Optionmenu options replaces entries and selection' );
$optionmenu->menu->invoke ('end');
is ( $selected, 3, 'Optionmenu replacement entry is callable' );
$menubutton->destroy;
$optionmenu->destroy;
is ( callback_count (), 0, 'Menubutton and Optionmenu destroy release menu callbacks' );

my $readOnly = $mw->ROText ( -width => 20, -height => 3 );
isa_ok    ( $readOnly, 'Tk86::ROText' );
is_deeply ( [ $readOnly->clipEvents ], ['Copy'], 'ROText allows clipboard copy' );
$readOnly->Insert ( 'end', 'read only' );
is ( $readOnly->Get ( '1.0', 'end-1c' ), 'read only', 'ROText supports programmatic insert' );
is ( Tk86::invoke ( 'bind', $readOnly->PathName, '<BackSpace>' ),
    'break', 'ROText blocks editing key bindings' );
is ( Tk86::ROText->ClassInit ($mw), 'Tk86::ROText', 'ROText ClassInit returns the class' );
is (
    Tk86::invoke ( 'bind', 'Tk86::ROText', '<BackSpace>' ),
    Tk86::invoke ( 'bind', 'Tk86::ROText', '<Prior>' ),
    'ROText ClassInit remaps BackSpace to Prior on the class tag'
);
is (
    Tk86::invoke ( 'bind', 'Tk86::ROText', '<space>' ),
    Tk86::invoke ( 'bind', 'Tk86::ROText', '<Next>' ),
    'ROText ClassInit remaps space to Next on the class tag'
);
ok ( length( Tk86::invoke ( 'bind', 'Tk86::ROText', '<Escape>' ) ),
    'ROText ClassInit binds Escape' );
$readOnly->pack;
$mw->update;
$readOnly->tagAdd ( 'sel', '1.0', '1.4' );
Tk86::invoke ( 'focus', '-force', $readOnly->PathName );
$mw->update;
$readOnly->eventGenerate ( '<Escape>', -when => 'now' );
is_deeply ( [ Tk86::splitList ( $readOnly->tagRanges ('sel') ) ],
    [], 'ROText Escape clears the selection' );

my $undoText = $mw->TextUndo ( -width => 20, -height => 3 );
isa_ok ( $undoText, 'Tk86::TextUndo' );
$undoText->Insert ( 'end', 'one' );
$undoText->Insert ( 'end', ' two' );
is ( $undoText->Get ( '1.0', 'end-1c' ), 'one two', 'TextUndo records inserts' );
is ( $undoText->numberChanges,           2,         'TextUndo counts changes' );
$undoText->undo;
is ( $undoText->Get ( '1.0', 'end-1c' ), 'one', 'TextUndo undo restores previous text' );
is ( $undoText->SizeRedo,                1,     'TextUndo tracks redo changes' );
$undoText->redo;
is ( $undoText->Get ( '1.0', 'end-1c' ), 'one two', 'TextUndo redo restores text' );
$undoText->Delete ( '1.0', '1.1' );
is ( $undoText->Get ( '1.0', 'end-1c' ), 'ne two', 'TextUndo records deletes' );
$undoText->eventGenerate ('<<Tk86TextUndo>>');
is ( $undoText->Get ( '1.0', 'end-1c' ), 'one two', 'TextUndo virtual event invokes undo' );
$undoText->ResetUndo;
is ( $undoText->numberChanges, 0, 'TextUndo ResetUndo clears history' );
$readOnly->destroy;
$undoText->destroy;
is ( callback_count (), 0, 'ROText and TextUndo destroy release bind callbacks' );

my $scrolled = $mw->Scrolled (
    'Text',
    -scrollbars => 'se',
    -width      => 20,
    -height     => 3
);
isa_ok ( $scrolled, 'Tk86::Scrolled' );
isa_ok ( $scrolled->Subwidget ('scrolled'), 'Tk86::Text', 'Scrolled exposes its inner widget' );
isa_ok ( $scrolled->Subwidget ('xscrollbar'),
    'Tk86::Scrollbar', 'Scrolled creates a horizontal scrollbar' );
isa_ok ( $scrolled->Subwidget ('yscrollbar'),
    'Tk86::Scrollbar', 'Scrolled creates a vertical scrollbar' );
$scrolled->Insert ( 'end', 'scrolled text' );
is ( $scrolled->Get ( '1.0', 'end-1c' ), 'scrolled text', 'Scrolled delegates text methods' );
is ( $scrolled->cget ('-width'),         20,              'Scrolled delegates widget options' );
$scrolled->scrollbars ('nw');
is ( $scrolled->cget ('-scrollbars'), 'nw', 'Scrolled changes scrollbar placement' );
$scrolled->configure ( -scrollbars => '' );
is ( $scrolled->scrollbars, '', 'Scrolled can hide both scrollbars' );
$scrolled->pack;
$scrolled->destroy;

my $dialogSelection;
my $dialogCommand;
my $dialog = $mw->Dialog (
    -title         => 'Tk86 question',
    -text          => 'Proceed?',
    -buttons       => [ 'OK', 'Cancel' ],
    -cancel_button => 'Cancel',
    -command       => sub { $dialogSelection = shift }
);
isa_ok ( $dialog, 'Tk86::Dialog' );
is     ( $dialog->cget ('-text'), 'Proceed?', 'Dialog exposes its message' );
isa_ok ( $dialog->Subwidget ('message'), 'Tk86::Label', 'Dialog advertises its message label' );
$mw->after ( 1, sub { return $dialog->SelectButton ('OK') } );
is ( $dialog->Show,    'OK', 'Dialog Show waits for a button selection' );
is ( $dialogSelection, 'OK', 'Dialog command receives the selected button' );
$dialog->destroy;

my $font = $mw->Font ( -family => 'fixed', -size => 10 );
isa_ok ( $font, 'Tk86::Font' );
like   ( "$font", qr/^font\d+\z/, 'Font stringifies to its Tcl name' );
$font->configure ( -weight => 'bold' );
is     ( $font->cget ('-weight'), 'bold', 'Font configure updates attributes' );
cmp_ok ( $font->measure ('Tk86'), '>', 0, 'Font measure returns a pixel width' );
my @fontActual = $font->actual;
ok ( scalar grep { $_ eq '-family' } @fontActual, 'Font actual returns option/value pairs' );
my $fontLabel = $mw->Label ( -text => 'font', -font => $font );
is ( $fontLabel->cget ('-font'), scalar $font->Name, 'Font is accepted as a widget option' );
$font->delete;

my $entry = $mw->Entry;
$entry->clipboardSet ( '--', 'clipboard text' );
is ( $entry->clipboardGet, 'clipboard text', 'Clipboard set and get round-trip' );
$entry->clipboardPaste;
is ( $entry->get, 'clipboard text', 'Clipboard paste inserts into Entry' );

my $afterHits  = 0;
my $afterId    = $mw->after ( 1, sub { $afterHits++ } );
my $afterFlags = Tk86::WINDOW_EVENTS | Tk86::FILE_EVENTS | Tk86::TIMER_EVENTS | Tk86::IDLE_EVENTS |
    Tk86::DONT_WAIT;
for ( 1 .. 100 ) {
    $mw->doOneEvent ($afterFlags);
    last if $afterHits;
    select undef, undef, undef, 0.005;
}
is ( $afterHits, 1, 'Widget after invokes its callback' );
is ( $mw->afterInfo ($afterId), 'once',
    'Widget afterInfo reports once mode for a completed timer' );
my $cancelledAfter = $mw->after ( 60000, sub { return } );
$mw->afterCancel ($cancelledAfter);
is ( $mw->afterInfo ($cancelledAfter), 'once', 'Widget afterCancel keeps the After once mode' );
$entry->destroy;
$fontLabel->destroy;
is ( callback_count (), 0, 'Dialog, Font, Clipboard and After release callbacks' );

my $bitmapData = <<'XBM';
#define im_width 2
#define im_height 2
static char im_bits[] = {
  0x01, 0x02
};
XBM
my $bitmap = $mw->Bitmap ( -data => $bitmapData );
isa_ok ( $bitmap, 'Tk86::Image' );
isa_ok ( $bitmap, 'Tk86::Bitmap' );
is     ( $bitmap->type,   'bitmap', 'Bitmap image type' );
is     ( $bitmap->width,  2,        'Bitmap XBM width' );
is     ( $bitmap->height, 2,        'Bitmap XBM height' );
my $bitmapButton = $mw->Button ( -image => $bitmap );
is ( $bitmapButton->cget ('-image'), $bitmap->Name, 'Bitmap is accepted as a widget image' );
ok ( scalar grep { $_ eq $bitmap->Name } $mw->imageNames, 'imageNames lists Bitmap' );
$bitmap->delete;
ok ( !scalar( grep { $_ eq $bitmap->Name } $mw->imageNames ), 'Bitmap delete removes the image' );

my $canvas    = $mw->Canvas         ( -width => 200, -height => 100 )->pack;
my $lowerItem = $canvas->createLine ( 0, 0, 50, 50 );
my $upperItem = $canvas->createLine ( 0, 0, 50, 50 );
$canvas->raise ($upperItem);
$canvas->lower ($upperItem);
is ( $canvas->type ($upperItem), 'line', 'Canvas raise and lower preserve item type' );
$canvas->scanMark ( 1, 1 );
$canvas->scanDrag ( 2, 2 );
my $selectText = $canvas->createText ( 20, 20, -text => 'select me' );
$canvas->selectFrom ( $selectText, 0 );
$canvas->selectTo   ( $selectText, 3 );
$canvas->selectClear;
pass ('Canvas scan and select submethods dispatch correctly');

$mw->destroy;
done_testing;
