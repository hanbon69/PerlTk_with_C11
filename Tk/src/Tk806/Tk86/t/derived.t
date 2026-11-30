use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;
use Tk::Tk86::Derived;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::EntryBox;
    use parent 'Tk::Tk86::Derived', 'Tk::Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'entryBox', %args );
    }

    sub Populate ( $self, $args ) {
        my $entry = $self->Component ( Entry => 'entry', -width => 20 );
        $entry->pack       ( -expand => 1, -fill => 'both' );
        $self->ConfigSpecs ( DEFAULT => [$entry] );
        $self->Delegates   ( DEFAULT => $entry );
        return;
    }
}

my $mw  = Tk::Tk86::MainWindow->new;
my $box = Local::EntryBox->new ( $mw, -width => 30 );
isa_ok ( $box, 'Local::EntryBox' );
isa_ok ( $box, 'Tk::Tk86::Derived' );
isa_ok ( $box->Subwidget ('entry'), 'Tk::Tk86::Entry', 'Component advertises a subwidget' );
is     ( $box->cget ('-width'), 30, 'DEFAULT ConfigSpecs cget delegates' );
$box->configure ( -width => 40 );
is ( $box->cget ('-width'), 40, 'DEFAULT ConfigSpecs configure delegates' );
$box->Insert ( 'end', 'derived' );
is ( $box->Get, 'derived', 'Delegates forwards unknown methods' );
my $row = $box->configure ('-width');
is ( $row->[0], '-width', 'configure query is delegated' );

$mw->update;
$mw->destroy;
done_testing ();
