use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw    = Tk::Tk86::MainWindow->new;
my $table = $mw->Table (
    -rows         => 10,
    -columns      => 10,
    -scrollbars   => 'se',
    -fixedrows    => 1,
    -fixedcolumns => 1,
);
isa_ok ( $table, 'Tk::Tk86::Table' );
$table->pack ( -fill => 'both', -expand => 1 );

my $label = $table->put ( 0, 0, 'Simple Label' );
isa_ok ( $label, 'Tk::Tk86::Label' );
is     ( $table->get ( 0, 0 )->cget ('-text'), 'Simple Label', 'put/get string cell' );

my $button = $table->Button ( -text => 'Simple Button' );
$table->put ( 1, 1, $button );
is ( $table->get ( 1, 1 ), $button, 'put/get widget cell' );
is ( $table->totalRows,    2,       'totalRows counts occupied rows' );
is ( $table->totalColumns, 2,       'totalColumns counts occupied columns' );
is_deeply ( [ $table->Posn ($button) ], [ 1, 1 ], 'Posn finds a widget cell' );

$table->see ( 0, 0 );
$table->see ($button);
is ( $table->Subwidget ('xscrollbar'), undef, 'scrollbars are lazy' );
$table->update;
isa_ok ( $table->Subwidget ('xscrollbar'), 'Tk::Tk86::Scrollbar', 'x scrollbar created' );
isa_ok ( $table->Subwidget ('yscrollbar'), 'Tk::Tk86::Scrollbar', 'y scrollbar created' );

my $second = $table->Button ( -text => 'Second' );
$table->put ( 0, 1, $second );
ok ( $second->Exists, 'cell widget exists before clear' );
$table->clear;
ok ( !$second->Exists, 'clear destroys cell widgets' );
is ( $table->totalRows, 0, 'clear resets rows' );

$mw->destroy;
done_testing ();
