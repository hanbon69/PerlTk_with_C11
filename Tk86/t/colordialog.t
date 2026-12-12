use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw     = Tk86::MainWindow->new;
my $select = $mw->ColorSelect ( -initialcolor => 'red' );
isa_ok    ( $select, 'Tk86::ColorSelect' );
is        ( $select->cget ('-color'), 'red', 'ColorSelect initializes its color' );
is_deeply ( [ $select->rgb ('red') ], [ 65535, 0, 0 ], 'ColorSelect resolves named RGB values' );
is        ( $select->Hex ( 65535, 0, 0 ), '#ffff00000000', 'ColorSelect formats 16-bit RGB hex' );
$select->color ('blue');
is ( $select->cget ('-color'), 'blue', 'ColorSelect changes its color' );
$select->color_space ('rgb');
is ( $select->cget ('-color_space'), 'rgb', 'ColorSelect changes color space' );
$select->configure ( -color => '#00ff00' );
is_deeply (
    [ $select->rgb ( $select->cget ('-color') ) ],
    [ 0, 65535, 0 ],
    'ColorSelect accepts hexadecimal colors'
);
$select->destroy;

my $dialog = $mw->ColorDialog ( -initialcolor => 'red' );
isa_ok ( $dialog, 'Tk86::ColorDialog' );
is     ( $dialog->cget ('-color'), 'red', 'ColorDialog initializes its selection' );
$dialog->configure ( -color => 'blue' );
my $acceptWatchdog = $mw->after ( 100, sub { return $dialog->Accept } );
$mw->after ( 1, sub { return $dialog->Accept } );
is ( $dialog->Show, 'blue', 'ColorDialog Accept returns the selected color' );
$mw->afterCancel ($acceptWatchdog);
my $cancelWatchdog = $mw->after ( 100, sub { return $dialog->Cancel } );
$mw->after ( 1, sub { return $dialog->Cancel } );
is ( $dialog->Show, 'cancel', 'ColorDialog Cancel returns cancel' );
$mw->afterCancel ($cancelWatchdog);
my $dialog_bg = $dialog->configure ('-background');
is ( ref($dialog_bg), 'ARRAY',       'ColorDialog configure single native option' );
is ( $dialog_bg->[0], '-background', 'ColorDialog option row name' );
$dialog->destroy;
is ( callback_count (), 0, 'ColorSelect and ColorDialog release callbacks' );
$mw->destroy;
done_testing;
