use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 canvas/text high level' );

my $canvas = $mw->Canvas         ( -width => 200, -height => 100 )->pack;
my $line   = $canvas->createLine ( 10, 10, 100, 100, -fill => 'red' );
is ( $canvas->type ($line), 'line', 'Canvas type' );
is_deeply (
    [ Tk::Tk86::splitList ( $canvas->coords ($line) ) ],
    [ '10.0', '10.0', '100.0', '100.0' ],
    'Canvas coords'
);
is ( scalar @{ [ Tk::Tk86::splitList ( $canvas->bbox ($line) ) ] }, 4, 'Canvas bbox' );
$canvas->move ( $line, 5, 5 );
is_deeply (
    [ Tk::Tk86::splitList ( $canvas->coords ($line) ) ],
    [ '15.0', '15.0', '105.0', '105.0' ],
    'Canvas move'
);
$canvas->scale ( $line, 0, 0, 2, 2 );
is_deeply (
    [ Tk::Tk86::splitList ( $canvas->coords ($line) ) ],
    [ '30.0', '30.0', '210.0', '210.0' ],
    'Canvas scale'
);
$canvas->addtag ( 'marked', 'withtag', $line );
is_deeply ( [ Tk::Tk86::splitList ( $canvas->gettags ($line) ) ],
    ['marked'], 'Canvas addtag/gettags' );
is_deeply ( [ Tk::Tk86::splitList ( $canvas->find ( 'withtag', 'marked' ) ) ],
    [$line], 'Canvas find' );
$canvas->dtag ( $line, 'marked' );
is_deeply ( [ Tk::Tk86::splitList ( $canvas->gettags ($line) ) ], [], 'Canvas dtag' );

my $textItem = $canvas->createText ( 5, 5, -text => 'abcd' );
$canvas->insert ( $textItem, 2, 'XY' );
is ( $canvas->itemcget ( $textItem, '-text' ), 'abXYcd', 'Canvas insert' );
$canvas->dchars ( $textItem, 1, 2 );
is ( $canvas->itemcget ( $textItem, '-text' ), 'aYcd', 'Canvas dchars' );
$canvas->focusItem ($textItem);
is ( $canvas->focusItem, $textItem, 'Canvas focus item' );
$canvas->select ('clear');
pass 'Canvas select clear';
ok ( length( $canvas->postscript ), 'Canvas postscript' );

my $text = $mw->Text ( -width => 30, -height => 5 )->pack;
$mw->update;
$text->insert ( 'end', "alpha beta\ngamma" );
is ( $text->get ( '1.0', 'end-1c' ), "alpha beta\ngamma", 'Text get' );
is ( $text->index ('end-1c'),        '2.5',               'Text index' );
my @text_bbox = Tk::Tk86::splitList ( $text->bbox ('1.0') );
ok ( @text_bbox == 0 || @text_bbox == 4, 'Text bbox' );
my @text_line = Tk::Tk86::splitList ( $text->dlineinfo ('1.0') );
ok ( @text_line == 0 || @text_line == 5, 'Text dlineinfo' );
is ( $text->search ( 'beta', '1.0' ), '1.6', 'Text search' );
$text->replace ( '1.0', '1.5', 'ALPHA' );
is ( $text->get ( '1.0', '1.5' ),             'ALPHA', 'Text replace' );
is ( $text->count ( '-chars', '1.0', '1.5' ), 5,       'Text count' );
$text->mark ( 'set', 'here', '1.3' );
is ( $text->index ('here'), '1.3', 'Text mark set/index' );
$text->tagAdd ( 'sel', '1.0', '1.5' );
is_deeply (
    [ Tk::Tk86::splitList ( $text->tag ( 'ranges', 'sel' ) ) ],
    [ '1.0', '1.5' ],
    'Text tag ranges'
);
is ( $text->edit ('modified'), 1, 'Text edit modified' );
$text->edit ( 'modified', 0 );
is ( $text->edit ('modified'), 0, 'Text edit modified clear' );
ok ( scalar @{ [ Tk::Tk86::splitList ( $text->dump ( '1.0', 'end-1c' ) ) ] }, 'Text dump' );
$text->see   ('1.0');
$text->xview ( 'moveto', 0 );
$text->yview ( 'moveto', 0 );
pass 'Text see/xview/yview';

$mw->destroy;
done_testing;
