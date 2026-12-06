use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $button_hits = 0;
my $button      = $mw->Button (
    -text    => 'Invoke',
    -command => sub { $button_hits++ },
);
$button->Invoke;
is ( $button_hits, 1, 'Button Invoke calls the command' );
$button->invoke;
is ( $button_hits, 2, 'Button invoke remains available' );

my $checked = 0;
my $check   = $mw->Checkbutton ( -variable => \$checked );
$check->Invoke;
is ( $checked, 1, 'Checkbutton Invoke toggles its variable' );
$check->Invoke;
is ( $checked, 0, 'Checkbutton Invoke toggles back' );

my $radio_value = 'a';
my $radio_a     = $mw->Radiobutton ( -variable => \$radio_value, -value => 'a' );
my $radio_b     = $mw->Radiobutton ( -variable => \$radio_value, -value => 'b' );
$radio_b->Invoke;
is ( $radio_value, 'b', 'Radiobutton Invoke selects its value' );
$radio_a->Invoke;
is ( $radio_value, 'a', 'Radiobutton Invoke can select another value' );

my $entry = $mw->Entry;
ok ( $entry->can ('Insert'), 'Entry exposes its Insert method' );
$entry->Insert ( 0, 'entry text' );
is ( $entry->Get, 'entry text', 'Entry camel-case aliases dispatch' );

my $text = $mw->Text;
ok ( $text->can ('tagAdd'), 'Text exposes tagAdd' );
$text->Insert ( '1.0', 'text body' );
is ( $text->Get ( '1.0', 'end-1c' ), 'text body', 'Text camel-case aliases dispatch' );
$text->tagAdd ( 'body', '1.0', '1.4' );
is_deeply (
    [ Tk86::splitList ( $text->tagRanges ('body') ) ],
    [ '1.0', '1.4' ],
    'Text tag aliases dispatch'
);

my $listbox = $mw->Listbox;
ok ( $listbox->can ('Insert'), 'Listbox exposes Insert' );
$listbox->Insert ( 'end', 'one', 'two' );
is_deeply (
    [ $listbox->Get ( 0, 'end' ) ],
    [ 'one', 'two' ],
    'Listbox camel-case aliases dispatch'
);

my $canvas = $mw->Canvas;
ok ( $canvas->can ('createLine'), 'Canvas exposes createLine' );
my $line = $canvas->createLine ( 0, 0, 10, 10 );
is ( $canvas->type ($line), 'line', 'Canvas alias creates a line item' );

$mw->destroy;
done_testing ();
