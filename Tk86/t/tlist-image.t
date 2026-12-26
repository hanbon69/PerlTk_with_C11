use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $list = $mw->TList (
    -itemtype => 'image',
    -width    => 200,
    -height   => 80,
);
$list->pack;
isa_ok ( $list->Subwidget ('hlist'), 'Tk86::HList', 'image TList uses an HList backend' );
ok     ( $list->{_image_mode}, 'image mode is active' );

my $red = $mw->Photo ( -width => 16, -height => 16 );
$red->put ( 'red', -to => 0, 0, 16, 16 );
my $blue = $mw->Photo ( -width => 16, -height => 16 );
$blue->put ( 'blue', -to => 0, 0, 16, 16 );

$list->insert ( 'end', [ 'alpha', 'Alpha', $red ], [ 'beta', 'Beta', $blue ], );
$mw->update;
is ( $list->size,                            2,          'image TList inserts entries' );
is ( $list->get (0),                         'Alpha',    'image TList keeps entry text' );
is ( $list->entrycget ( 0, '-image' )->Name, $red->Name, 'image entry stores the first image' );
my @entry_option_rows = $list->entryconfigure (0);
ok ( ( grep { ref($_) eq 'ARRAY' && $_->[0] eq '-text' } @entry_option_rows ),
    'image TList entryconfigure returns option rows' );
my $entry_text_row = $list->entryconfigure ( 0, '-text' );
is ( $entry_text_row->[4],                   'Alpha', 'image TList entryconfigure queries text' );
is ( $list->entrycget ( 1, '-image' )->Name, $blue->Name, 'image entry stores the second image' );

my $canvas = $list->Subwidget ('hlist')->Subwidget ('canvas');
my @items  = Tk86::splitList ( $canvas->find ('all') );
my @images = grep { $canvas->type ($_) eq 'image' } @items;
my @texts  = grep { $canvas->type ($_) eq 'text' } @items;
cmp_ok ( scalar @images, '>=', 2, 'image entries draw images' );
cmp_ok ( scalar @texts,  '>=', 2, 'image entries draw text' );

my ( $browse_index, $browse_text, $command_index, $drag_pair, $drop_pair );
$list->configure (
    -browsecmd   => sub { $browse_index  = $_[1]; $browse_text = $_[2] },
    -command     => sub { $command_index = $_[1] },
    -dragcommand => sub { $drag_pair     = [ $_[1], $_[2] ] },
    -dropcommand => sub { $drop_pair     = [ $_[1], $_[2] ] },
);
my $hlist = $list->Subwidget ('hlist');
$hlist->_button1 ( 10, 10 );
is ( $browse_index, 0,       'image TList browsecmd receives the entry index' );
is ( $browse_text,  'Alpha', 'image TList browsecmd receives the text' );
$hlist->_double1 (10);
is ( $command_index, 0, 'image TList command receives the entry index' );
$hlist->_call_callback ( $hlist->_option ('-dragcommand'), 'row0', 'row1' );
is_deeply ( $drag_pair, [ 0, 1 ], 'image TList dragcommand maps names to indexes' );
$hlist->_call_callback ( $hlist->_option ('-dropcommand'), 'row0', 'row1' );
is_deeply ( $drop_pair, [ 0, 1 ], 'image TList dropcommand maps names to indexes' );
$list->selection ( 'set', 0 );
is_deeply ( [ $list->info ('selection') ], [0], 'image TList selection maps to entry index' );
is        ( $list->nearest ( 0, 10 ), 0, 'image TList nearest maps a row to an entry' );

$list->entryconfigure ( 0, -image => $blue );
$mw->update;
is ( $list->entrycget ( 0, '-image' )->Name, $blue->Name, 'entryconfigure updates the image' );

$list->itemconfigure ( 1, -image => $red );
is ( $list->itemcget ( 1, '-image' )->Name,
    $red->Name, 'itemconfigure/itemcget aliases update image entries' );

$list->selection ( 'set', 0, 1 );
is ( scalar( @{ [ $list->info ('selection') ] } ),
    2, 'image TList supports multiple selected rows' );
$list->deleteSelected;
is ( $list->size, 0, 'deleteSelected removes image entries' );

$list->insert ( 'end', [ 'alpha', 'Alpha', $red ], [ 'beta', 'Beta', $blue ] );
my ( $xdnd_text, $xdnd_index );
$list->configure (
    -xdndcommand => sub {
        my ( $widget, $text, $index ) = @_;
        $xdnd_text  = $text;
        $xdnd_index = $index;
        return;
    },
    -xdndexport => 1,
);
my $xdnd_hlist = $list->Subwidget ('hlist');
is ( $xdnd_hlist->cget ('-xdndexport'), 1, 'image TList forwards xdndexport to HList' );
my $xdnd_callback = $xdnd_hlist->{_options}{-xdndcommand};
$xdnd_hlist->_call_callback ( $xdnd_callback, 'dropped text', $list->{_list}->_name (1) );
is ( $xdnd_text,  'dropped text', 'image TList xdndcommand receives text' );
is ( $xdnd_index, 1,              'image TList xdndcommand maps the entry index' );

$mw->destroy;
done_testing ();
