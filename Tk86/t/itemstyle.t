use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk86::MainWindow->new;
my $style = $mw->ItemStyle ( 'text', -anchor => 'nw', -foreground => 'red' );
isa_ok ( $style, 'Tk86::ItemStyle' );
is     ( $style->type,             'text', 'ItemStyle type' );
is     ( $style->cget ('-anchor'), 'nw',   'ItemStyle cget' );
$style->configure ( -foreground => 'blue' );
is ( $style->configure ('-foreground')->[4], 'blue', 'ItemStyle configure query' );

my $list = $mw->HList;
$list->add          ( 'one', -text => 'one' );
$list->headerCreate ( 0, -style => $style );
my $error = eval { $list->headerCreate ( 1, -style => 'missing' ); 1 };
ok   ( !$error, 'invalid style string is rejected' );
like ( $@, qr{Display style "missing" not found}, 'invalid style message' );

my $font        = $mw->Font ( -family => 'Courier', -size => 10 );
my $entry_style = $mw->ItemStyle (
    'text',
    -anchor     => 'e',
    -foreground => '#123456',
    -font       => $font,
    -justify    => 'right',
);
my $list2 = $mw->HList;
$list2->pack;
$list2->add           ( 'one', -text => 'one' );
$list2->itemConfigure ( 'one', 0, -style => $entry_style );
$mw->update;
my $canvas = $list2->Subwidget ('canvas');
my $item   = $list2->_entry ('one')->{item};
is ( $canvas->itemCget ( $item, '-anchor' ),  'e',       'style anchor reaches the text item' );
is ( $canvas->itemCget ( $item, '-fill' ),    '#123456', 'style foreground reaches the text item' );
is ( $canvas->itemCget ( $item, '-justify' ), 'right',   'style justify reaches the text item' );
is ( $canvas->itemCget ( $item, '-font' ), scalar $font->Name, 'style font reaches the text item' );

$list2->itemConfigure ( 'one', 0, -foreground => 'green', -anchor => 'w' );
$mw->update;
$item = $list2->_entry ('one')->{item};
is ( $canvas->itemCget ( $item, '-fill' ),   'green', 'item foreground overrides the style' );
is ( $canvas->itemCget ( $item, '-anchor' ), 'w',     'item anchor overrides the style' );

my $header_style = $mw->ItemStyle (
    'text',
    -anchor     => 'w',
    -foreground => '#654321',
    -justify    => 'left',
);
$list2->headerCreate ( 0, -text => 'Head', -style => $header_style, -width => 200 );
$mw->update;
my @canvas_items = Tk86::splitList ( $canvas->find ('all') );
my ($head) = grep { $canvas->type ($_) eq 'text' && $canvas->itemCget ( $_, '-text' ) eq 'Head' }
    @canvas_items;
ok ( defined($head), 'header text item is drawn' );
is ( $canvas->itemCget ( $head, '-fill' ),   '#654321', 'header style foreground is applied' );
is ( $canvas->itemCget ( $head, '-anchor' ), 'w',       'header style anchor is applied' );

my $bad_style = eval { $list2->itemConfigure ( 'one', 0, -style => 'missing' ); 1 };
ok   ( !$bad_style, 'itemConfigure rejects an unknown style' );
like ( $@, qr{Display style "missing" not found}, 'item style error message' );

$mw->destroy;
done_testing ();
