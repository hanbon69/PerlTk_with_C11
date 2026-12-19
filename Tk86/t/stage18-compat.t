use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86          ();
use Tk86::Canvas  ();
use Tk86::Entry   ();
use Tk86::Spinbox ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

sub bind_script {
    my ( $tag, $sequence ) = @_;
    my $script = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    return defined($script) ? $script : '';
}

sub focus_widget {
    my ($widget) = @_;
    Tk86::invoke ( 'focus', '-force', $widget->PathName );
    $mw->update;
    return;
}

sub view_pair {
    my ( $widget, $method ) = @_;
    my @values = Tk86::splitList ( $widget->$method );
    return @values;
}

# 1. Canvas ClassInit and keyboard/wheel scrolling behavior.
{
    is ( callback_count (),             0, 'no Perl callbacks before core widget setup' );
    is ( Tk86::Canvas->ClassInit ($mw), 'Tk86::Canvas', 'Canvas ClassInit returns the class' );
    for my $sequence (qw(<Up> <Down> <Left> <Right> <Prior> <Next> <Home> <End> <4> <5>)) {
        ok ( length( bind_script ( 'Tk86::Canvas', $sequence ) ),
            "Canvas ClassInit binds $sequence" );
    }
    ok ( length( bind_script ( 'Tk86::Canvas', '<Shift-Button-4>' ) ),
        'Canvas ClassInit binds Shift-Button-4' );
    ok ( length( bind_script ( 'Tk86::Canvas', '<Shift-Button-5>' ) ),
        'Canvas ClassInit binds Shift-Button-5' );

    my $canvas = $mw->Canvas (
        -width        => 100,
        -height       => 80,
        -scrollregion => [ 0, 0, 500, 500 ],
    );
    $canvas->pack;
    my $inner = $canvas->Frame ( -width => 500, -height => 500 );
    $canvas->createWindow ( 0, 0, -window => $inner, -anchor => 'nw' );
    $mw->update;
    is ( callback_count (), 0, 'Canvas creation keeps callback count at zero' );

    my $reset_view = sub {
        $canvas->xview ( 'moveto', 0 );
        $canvas->yview ( 'moveto', 0 );
        $mw->update;
        return;
    };

    $reset_view-> ();
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<Down>', -when => 'now' );
    $mw->update;
    my ($ytop_down) = view_pair ( $canvas, 'yview' );
    cmp_ok ( $ytop_down, '>', 0, 'Canvas Down scrolls vertically' );

    $canvas->eventGenerate ( '<Up>', -when => 'now' );
    $mw->update;
    my ($ytop_up) = view_pair ( $canvas, 'yview' );
    cmp_ok ( $ytop_up, '<', $ytop_down, 'Canvas Up scrolls back vertically' );

    $reset_view-> ();
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<Next>', -when => 'now' );
    $mw->update;
    my ($ypage_down) = view_pair ( $canvas, 'yview' );
    cmp_ok ( $ypage_down, '>', 0, 'Canvas Next scrolls a page down' );
    $canvas->eventGenerate ( '<Prior>', -when => 'now' );
    $mw->update;
    my ($ypage_up) = view_pair ( $canvas, 'yview' );
    cmp_ok ( $ypage_up, '<', $ypage_down, 'Canvas Prior scrolls a page up' );

    $reset_view-> ();
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<Right>', -when => 'now' );
    $mw->update;
    my ($xtop_right) = view_pair ( $canvas, 'xview' );
    cmp_ok ( $xtop_right, '>', 0, 'Canvas Right scrolls horizontally' );
    $canvas->eventGenerate ( '<Left>', -when => 'now' );
    $mw->update;
    my ($xtop_left) = view_pair ( $canvas, 'xview' );
    cmp_ok ( $xtop_left, '<', $xtop_right, 'Canvas Left scrolls back horizontally' );

    $reset_view-> ();
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<End>', -when => 'now' );
    $mw->update;
    my ($xtop_end) = view_pair ( $canvas, 'xview' );
    cmp_ok ( $xtop_end, '>', 0, 'Canvas End moves horizontal view' );
    $canvas->eventGenerate ( '<Home>', -when => 'now' );
    $mw->update;
    my ($xtop_home) = view_pair ( $canvas, 'xview' );
    cmp_ok ( $xtop_home, '<', $xtop_end, 'Canvas Home returns horizontal view' );

    $reset_view-> ();
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<4>', -when => 'now' );
    $mw->update;
    my ($ytop_wheel_up) = view_pair ( $canvas, 'yview' );
    cmp_ok ( $ytop_wheel_up, '<', 0.01, 'Canvas Button-4 scrolls up' );
    $canvas->eventGenerate ( '<5>', -when => 'now' );
    $mw->update;
    my ($ytop_wheel_down) = view_pair ( $canvas, 'yview' );
    cmp_ok ( $ytop_wheel_down, '>', $ytop_wheel_up, 'Canvas Button-5 scrolls down' );

    $reset_view-> ();
    focus_widget ($canvas);
    $canvas->eventGenerate ( '<Shift-Button-4>', -when => 'now' );
    $mw->update;
    my ($xtop_shift4) = view_pair ( $canvas, 'xview' );
    cmp_ok ( $xtop_shift4, '<', 0.01, 'Canvas Shift-Button-4 scrolls left' );
    $canvas->eventGenerate ( '<Shift-Button-5>', -when => 'now' );
    $mw->update;
    my ($xtop_shift5) = view_pair ( $canvas, 'xview' );
    cmp_ok ( $xtop_shift5, '>', $xtop_shift4, 'Canvas Shift-Button-5 scrolls right' );

    $canvas->destroy;
    is ( callback_count (), 0, 'Canvas destroy keeps callback count at zero' );
}

# 2. Entry ClassInit Escape selection clearing and existing class behavior.
{
    is ( Tk86::Entry->ClassInit ($mw), 'Tk86::Entry', 'Entry ClassInit returns the class' );
    ok ( length( bind_script ( 'Tk86::Entry', '<Escape>' ) ), 'Entry ClassInit binds Escape' );
    my $entry = $mw->Entry ( -width => 20 );
    $entry->pack;
    $mw->update;
    is ( callback_count (), 0, 'Entry creation keeps callback count at zero' );
    focus_widget ($entry);
    $entry->insert         ( 0, 'hello world' );
    $entry->selectionRange ( 0, 5 );
    $entry->eventGenerate  ( '<Escape>', -when => 'now' );
    $mw->update;
    ok ( !$entry->selectionPresent, 'Entry Escape clears the selection' );
    is ( $entry->get, 'hello world', 'Entry Escape preserves text' );

    $entry->delete        ( 0, 'end' );
    $entry->insert        ( 0, 'hello world' );
    $entry->eventGenerate ( '<Control-slash>', -when => 'now' );
    ok ( $entry->selectionPresent, 'Entry Control-slash selects all' );
    is ( $entry->getSelected, 'hello world', 'Entry Control-slash selection text' );
    $entry->eventGenerate ( '<Control-backslash>', -when => 'now' );
    ok ( !$entry->selectionPresent, 'Entry Control-backslash clears selection' );

    my $helper = $mw->Frame;
    $helper->SelectionHandle ( 'PRIMARY', 'UTF8_STRING', sub { return 'INSERTED' } );
    $helper->SelectionOwn    ('PRIMARY');
    $entry->delete           ( 0, 'end' );
    $entry->insert           ( 0, 'abcdef' );
    $entry->icursor          (2);
    $entry->eventGenerate    ( '<Insert>', -when => 'now' );
    $mw->update;
    is ( $entry->get, 'abINSERTEDcdef', 'Entry Insert pastes PRIMARY selection' );
    $entry->destroy;
    $helper->destroy;
    is ( callback_count (), 0, 'Entry destroy releases its callbacks' );
}

# 3. Spinbox ClassInit inherits Entry Escape and restores wheel/arrow invoke bindings.
{
    is ( Tk86::Spinbox->ClassInit ($mw), 'Tk86::Spinbox', 'Spinbox ClassInit returns the class' );
    for my $sequence (qw(<Escape> <4> <5>)) {
        ok ( length( bind_script ( 'Tk86::Spinbox', $sequence ) ),
            "Spinbox ClassInit binds $sequence" );
    }
    my $spin = $mw->Spinbox ( -from => 0, -to => 10, -increment => 1 );
    $spin->pack;
    $mw->update;
    focus_widget ($spin);
    $spin->insert         ( 0, 'abc' );
    $spin->selectionRange ( 0, 2 );
    $spin->eventGenerate  ( '<Escape>', -when => 'now' );
    $mw->update;
    ok ( !$spin->selectionPresent, 'Spinbox Escape clears selection' );

    $spin->set           (5);
    $spin->eventGenerate ( '<4>', -when => 'now' );
    $mw->update;
    is ( $spin->get, 6, 'Spinbox Button-4 invokes buttonup' );
    $spin->set           (5);
    $spin->eventGenerate ( '<5>', -when => 'now' );
    $mw->update;
    is ( $spin->get, 4, 'Spinbox Button-5 invokes buttondown' );

    $spin->set           (5);
    $spin->eventGenerate ( '<Up>', -when => 'now' );
    $mw->update;
    is ( $spin->get, 6, 'Spinbox Up key still increments once' );
    $spin->set           (5);
    $spin->eventGenerate ( '<Down>', -when => 'now' );
    $mw->update;
    is ( $spin->get, 4, 'Spinbox Down key still decrements once' );
    $spin->destroy;
    is ( callback_count (), 0, 'Spinbox destroy keeps callback count at zero' );
}

$mw->destroy;
done_testing ();
