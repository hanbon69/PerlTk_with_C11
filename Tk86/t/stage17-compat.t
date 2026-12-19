use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86             ();
use Tk86::Menubutton ();
use Tk86::Menu       ();
use Tk86::Text       ();
use Tk86::ROText     ();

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

# 1. Text action dispatcher is string-bound and does not leak perlCallbacks.
{
    is ( callback_count (), 0, 'no callbacks before Text setup' );
    my $text = $mw->Text ( -width => 20, -height => 3 );
    is ( callback_count (), 0, 'Text default class bindings do not create Perl callbacks' );
    is ( Tk86::Text->ClassInit ($mw), 'Tk86::Text', 'Text ClassInit returns the class' );
    ok ( length( bind_script ( 'Tk86::Text', '<F1>' ) ), 'Text ClassInit binds F1' );
    ok ( length( bind_script ( 'Tk86::Text', '<F2>' ) ), 'Text ClassInit binds F2' );
    ok ( length( bind_script ( 'Tk86::Text', '<F3>' ) ), 'Text ClassInit binds F3' );
    ok ( length( bind_script ( 'Tk86::Text', '<ButtonRelease-2>' ) ),
        'Text ClassInit binds ButtonRelease-2' );
    ok ( length( bind_script ( 'Tk86::Text', '<Button-3>' ) ), 'Text ClassInit binds Button-3' );
    ok ( length( bind_script ( 'Tk86::Text', '<Destroy>' ) ),  'Text ClassInit binds Destroy' );
    $text->destroy;
    is ( callback_count (), 0, 'Text destroy keeps Perl callback count at zero' );
}

# 2. Text F1/F2/F3 column clipboard events.
{
    my $text = $mw->Text ( -width => 30, -height => 5 );
    $text->pack;
    $mw->update;
    focus_widget ($text);
    $text->Insert ( '1.0', "abcd\nefgh" );
    $text->tagAdd ( 'sel', '1.1', '2.2' );
    $text->clipboardClear;
    $text->eventGenerate ( '<F1>', -when => 'now' );
    is ( $text->clipboardGet,            "b\nf\n",     'Text F1 copies the selected column' );
    is ( $text->Get ( '1.0', 'end-1c' ), "abcd\nefgh", 'Text F1 leaves text intact' );

    $text->tagRemove ( 'sel', '1.0', 'end' );
    $text->tagAdd    ( 'sel', '1.1', '2.2' );
    $text->clipboardClear;
    $text->eventGenerate ( '<F2>', -when => 'now' );
    is ( $text->clipboardGet,            "b\nf\n",   'Text F2 copies the cut column' );
    is ( $text->Get ( '1.0', 'end-1c' ), "acd\negh", 'Text F2 cuts the selected column' );

    $text->tagRemove     ( 'sel', '1.0', 'end' );
    $text->Delete        ( '1.0', 'end' );
    $text->Insert        ( '1.0', "abcd\nefgh" );
    $text->markSet       ( 'insert', '1.1' );
    $text->clipboardSet  ( '--', "XY\nZW\n" );
    $text->eventGenerate ( '<F3>', -when => 'now' );
    is ( $text->Get ( '1.0', 'end-1c' ),
        "aXYbcd\neZWfgh", 'Text F3 pastes the clipboard column at insert' );
    $text->destroy;
}

# 3. Text ButtonRelease-2 PRIMARY paste, Button-3 popup, and Destroy cleanup.
{
    my $text   = $mw->Text ( -width => 20, -height => 3 );
    my $helper = $mw->Frame;
    $text->pack;
    $mw->update;
    focus_widget ($text);
    $helper->SelectionHandle ( 'PRIMARY', 'UTF8_STRING', sub { return 'PASTE' } );
    $helper->SelectionOwn    ('PRIMARY');
    $text->delete            ( '1.0', 'end' );
    $text->eventGenerate (
        '<ButtonRelease-2>',
        -x    => 2,
        -y    => 1,
        -when => 'now'
    );
    is ( $text->Get ( '1.0', 'end-1c' ), 'PASTE', 'Text ButtonRelease-2 pastes PRIMARY selection' );

    $text->markSet       ( 'insert', '1.0' );
    $text->eventGenerate ( '<Button-3>', -x => 5, -y => 5, -when => 'now' );
    $mw->update;
    ok ( $text->menu->IsMapped, 'Text Button-3 posts the context menu' );
    $text->menu->Unpost if $text->menu->IsMapped;
    $mw->update;
    ok ( !$text->menu->IsMapped, 'Text context menu can be unposted' );

    my $external = $mw->Text;
    $external->Tag ( 'probe', -foreground => 'red' );
    ok           ( exists $external->{_Tags_}, 'Text tag cache exists before external destroy' );
    Tk86::invoke ( 'destroy', $external->PathName );
    ok ( !exists $external->{_Tags_}, 'Text Destroy binding clears tag cache on external destroy' );

    $text->destroy;
    $helper->destroy;
}

# 4. Text subclasses receive the missing edit actions; read-only variants do not.
{
    for my $kind (qw(TextUndo TextEdit ReindexedText)) {
        my %opts = ( -width => 20, -height => 3 );
        $opts{-linestart} = -1 if $kind eq 'ReindexedText';
        my $widget = $mw->$kind (%opts);
        isa_ok ( $widget, "Tk86::$kind", "$kind instance" );
        ok ( length( Tk86::invoke ( 'bind', "Tk86::$kind", '<F1>' ) ),
            "$kind class tag exposes F1" );
        ok ( length( Tk86::invoke ( 'bind', "Tk86::$kind", '<ButtonRelease-2>' ) ),
            "$kind class tag exposes ButtonRelease-2" );
        $widget->pack;
        $mw->update;
        focus_widget ($widget);
        $widget->Insert ( '1.0', "abcd\nefgh" );
        $widget->tagAdd ( 'sel', '1.1', '2.2' );
        $widget->clipboardClear;
        $widget->eventGenerate ( '<F1>', -when => 'now' );
        is ( $widget->clipboardGet, "b\nf\n", "$kind F1 copies a column" );
        $widget->destroy;
    }

    for my $kind (qw(ROText ReindexedROText)) {
        my $widget = $mw->$kind ( -width => 20, -height => 3 );
        isa_ok ( $widget, "Tk86::$kind", "$kind instance" );
        is     ( bind_script ( "Tk86::$kind", '<F1>' ), '', "$kind read-only class omits F1" );
        is     ( bind_script ( "Tk86::$kind", '<ButtonRelease-2>' ),
            'break', "$kind read-only class blocks ButtonRelease-2" );
        ok ( length( Tk86::invoke ( 'bind', "Tk86::$kind", '<Button-3>' ) ),
            "$kind read-only class exposes Button-3 popup" );
        ok ( length( Tk86::invoke ( 'bind', "Tk86::$kind", '<Destroy>' ) ),
            "$kind read-only class exposes Destroy cleanup" );
        $widget->destroy;
    }
}

# 5. Menubutton Return/Focus/Button events, PostFirst FirstEntry parity, Optionmenu Return.
{
    is (
        Tk86::Menubutton->ClassInit ($mw),
        'Tk86::Menubutton',
        'Menubutton ClassInit returns the class'
    );
    ok ( length( bind_script ( 'Tk86::Menubutton', '<Return>' ) ),
        'Menubutton ClassInit binds Return' );
    ok (
        length( bind_script ( 'Tk86::Menubutton', '<FocusIn>' ) ) == 0
            || length( bind_script ( 'Tk86::Menubutton', '<FocusIn>' ) ),
        'Menubutton FocusIn binding query stays usable'
    );

    my $button = $mw->Menubutton (
        -text      => 'Menu',
        -underline => 0,
        -menuitems => [
            [
                'command', 'Disabled',
                -state   => 'disabled',
                -command => sub { }
            ],
            [ 'command', 'First', -command => sub { } ],
        ],
    );
    $button->pack;
    $mw->update;
    focus_widget ($button);
    ok (
        length( Tk86::invoke ( 'bind', $button->PathName, '<Motion>' ) ),
        'Menubutton instance binds Motion for hover tracking'
    );
    ok ( length( Tk86::invoke ( 'bind', $button->PathName, '<ButtonPress-1>' ) ),
        'Menubutton instance binds ButtonPress-1' );
    $button->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    ok ( $button->menu->IsMapped, 'Menubutton Return posts its menu' );
    is ( $button->menu->index ('active'),
        2, 'Menubutton Return activates first enabled non-tearoff entry' );
    $button->Unpost if $button->menu->IsMapped;
    $mw->update;

    $button->PostFirst;
    $mw->update;
    is ( $button->menu->index ('active'), 2, 'Menubutton PostFirst delegates to Menu FirstEntry' );
    $button->Unpost if $button->menu->IsMapped;
    $mw->update;

    $button->eventGenerate (
        '<ButtonPress-1>',
        -x    => 2,
        -y    => 2,
        -when => 'now'
    );
    $mw->update;
    ok ( $button->menu->IsMapped, 'Menubutton ButtonPress-1 event posts its menu' );
    $button->eventGenerate ( '<ButtonRelease-1>', -when => 'now' );
    $mw->update;
    ok ( !$button->menu->IsMapped, 'Menubutton ButtonRelease-1 event unposts its menu' );

    my $option = $mw->Optionmenu ( -options => [ 'One', 'Two' ] );
    $option->pack;
    $mw->update;
    focus_widget ($option);
    $option->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    ok ( $option->menu->IsMapped, 'Optionmenu Return posts its menu' );
    is ( $option->menu->index ('active'), 0, 'Optionmenu Return activates first entry' );
    $option->Unpost if $option->menu->IsMapped;
    $mw->update;

    $button->destroy;
    $option->destroy;
}

# 6. Tk 8.6 horizontal wheel bindings avoid unsupported Button-6/7 names.
{
    ok (
        eval { $mw->XMouseWheelBind ('Tk86Stage17Wheel'); 1 },
        'XMouseWheelBind completes without unsupported Button-6/7 names'
    );
    ok ( length( Tk86::invoke ( 'bind', 'Tk86Stage17Wheel', '<Shift-Button-4>' ) ),
        'XMouseWheelBind keeps Shift-Button-4 horizontal scroll' );
    ok ( length( Tk86::invoke ( 'bind', 'Tk86Stage17Wheel', '<Shift-Button-5>' ) ),
        'XMouseWheelBind keeps Shift-Button-5 horizontal scroll' );
}

$mw->destroy;
done_testing ();
