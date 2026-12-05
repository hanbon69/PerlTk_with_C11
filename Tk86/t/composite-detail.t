use v5.44;
use Test::More;
use File::Temp qw(tempdir);
use Tk::Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk::Tk86::MainWindow->new ( -title => 'Tk86 composite detail' );

my $pane  = $mw->Pane ( -width => 200, -height => 100 );
my $inner = $pane->Subwidget ('frame');
$inner->Label    ( -text => 'inside' )->pack;
$pane->configure ( -sticky => 'se' );
$pane->_layout;
my $canvas = $pane->Subwidget ('canvas');
is ( $canvas->itemCget ( $pane->{_window}, '-anchor' ), 'se', 'Pane sticky maps to canvas anchor' );
$pane->configure ( -sticky => 'nw' );
$pane->_layout;
is ( $canvas->itemCget ( $pane->{_window}, '-anchor' ), 'nw', 'Pane sticky changes anchor' );
$pane->destroy;

my $nb  = $mw->NBFrame ( -gap => 3, -underline => 1 );
my $one = $nb->add     ( 'one', -label => 'One' );
my $two = $nb->add     ( 'two', -label => 'Two' );
is ( $nb->cget ('-gap'),       3, 'NBFrame gap option' );
is ( $nb->cget ('-underline'), 1, 'NBFrame underline option' );
$nb->pageconfigure ( 'one', -state => 'disabled' );
is ( $nb->pagecget ( 'one', '-state' ), 'disabled', 'NBFrame page state' );
$nb->activate ('two');
$nb->delete   ('two');
ok ( ( grep { $_ eq 'one' } $nb->info ), 'NBFrame keeps the remaining page after delete' );
$nb->configure ( -gap => 5 );
is ( $nb->cget ('-gap'), 5, 'NBFrame configure gap' );
$nb->destroy;

my $dir    = tempdir ( CLEANUP => 1 );
my $dialog = $mw->DirTreeDialog ( -initialdir => $dir, -mustexist => 1 );
is ( $dialog->directory, $dir, 'DirTreeDialog directory accessor' );
ok ( length( Tk::Tk86::invoke ( 'bind', $dialog->PathName, '<Return>' ) ),
    'DirTreeDialog binds Return' );
ok ( length( Tk::Tk86::invoke ( 'bind', $dialog->PathName, '<Escape>' ) ),
    'DirTreeDialog binds Escape' );
$mw->after ( 1, sub { $dialog->{ok} = 1 } );
is ( $dialog->Show, $dir, 'DirTreeDialog mustexist returns an existing directory' );

$mw->destroy;
done_testing;
