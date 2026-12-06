use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $text  = $mw->Text;
my $items = $text->EditMenuItems;
is ( ref($items), 'ARRAY', 'Text EditMenuItems returns an array reference' );
my @labels = map { ref($_) eq 'ARRAY' ? $_->[1] : $_ } @{$items};
ok ( scalar( grep { $_ eq '~Copy' } @labels ),        'Edit menu contains Copy' );
ok ( scalar( grep { $_ eq '~Cut' } @labels ),         'Edit menu contains Cut' );
ok ( scalar( grep { $_ eq '~Paste' } @labels ),       'Edit menu contains Paste' );
ok ( scalar( grep { $_ eq 'Select All' } @labels ),   'Edit menu contains Select All' );
ok ( scalar( grep { $_ eq 'Unselect All' } @labels ), 'Edit menu contains Unselect All' );

my $undo       = $mw->TextUndo;
my $undo_items = $undo->EditMenuItems;
is ( $undo_items->[0][1], 'Undo', 'TextUndo menu starts with Undo' );
is ( $undo_items->[1][1], 'Redo', 'TextUndo menu contains Redo' );

my $file_items  = $undo->FileMenuItems;
my %file_labels = map { ref($_) eq 'ARRAY' ? ( $_->[1] => 1 ) : () } @{$file_items};
for my $label ( '~Open', '~Save', 'Save ~As', '~Include', '~Clear' ) {
    ok ( $file_labels{$label}, "File menu contains $label" );
}
ok ( $undo->ConfirmDiscard, 'ConfirmDiscard accepts an unchanged document' );
$undo->Insert ( '1.0', 'clear me' );
$undo->ResetUndo;
$undo->ConfirmEmptyDocument;
is ( $undo->Get ( '1.0', 'end-1c' ), '', 'ConfirmEmptyDocument clears an unchanged document' );

my $menu = $mw->Menu ( -tearoff => 0 );
$menu->AddItems ( @{$undo_items} );
$undo->Insert   ( '1.0', 'undo me' );
$menu->invoke   (0);
is ( $undo->Get ( '1.0', 'end-1c' ), '', 'Undo menu item invokes TextUndo::undo' );

$mw->destroy;
done_testing ();
