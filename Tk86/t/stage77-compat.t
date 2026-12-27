use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Tk ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw        = Tk86::MainWindow->new;
my $primary   = $mw->Button( -text => 'selection one' )->pack;
my $secondary = $mw->Button( -text => 'selection two' )->pack;
my $entry     = $mw->Entry->pack;
$mw->update;

# 1. Selection owner, clear, exists, and exact return contracts.
{
    is( $primary->SelectionOwn( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionOwn option form returns undef' );
    is( $primary->SelectionOwner( '-selection', 'CLIPBOARD' ),
        $primary, 'SelectionOwner returns the owning widget' );
    is( $primary->SelectionExists( '-selection', 'CLIPBOARD' ),
        $primary, 'SelectionExists returns the owning widget' );
    is( $primary->SelectionOwner('CLIPBOARD'),
        $primary, 'SelectionOwner positional selection form returns widget' );
    is( $primary->SelectionExists('CLIPBOARD'),
        $primary, 'SelectionExists positional selection form returns widget' );
    is( Tk86::SelectionOwner( $primary, '-selection', 'CLIPBOARD' ),
        $primary, 'Tk SelectionOwner delegates to the widget contract' );
    is( Tk86::SelectionExists( $primary, '-selection', 'CLIPBOARD' ),
        $primary, 'Tk SelectionExists delegates to the widget contract' );
    is( $primary->SelectionClear( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionClear option form returns undef' );
    is( $primary->SelectionOwner( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionOwner reports undef after clear' );
    is( $primary->SelectionExists( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionExists reports undef after clear' );
    is( $primary->SelectionOwn('CLIPBOARD'),
        undef, 'SelectionOwn positional selection form returns undef' );
    is( $primary->SelectionClear('CLIPBOARD'),
        undef, 'SelectionClear positional selection form returns undef' );
}

# 2. SelectionOwn -command callback and ownership transfer.
{
    my $lost = 0;
    is(
        $primary->SelectionOwn(
            '-selection', 'CLIPBOARD', '-command', sub { $lost++ }
        ),
        undef,
        'SelectionOwn with command callback returns undef'
    );
    is( $secondary->SelectionOwn( '-selection', 'CLIPBOARD' ),
        undef, 'second widget SelectionOwn returns undef' );
    $mw->update;
    is( $lost, 1, 'SelectionOwn -command callback fires on ownership loss' );
    is( $secondary->SelectionOwner( '-selection', 'CLIPBOARD' ),
        $secondary, 'SelectionOwner follows the new owner' );
    is( $secondary->SelectionExists( '-selection', 'CLIPBOARD' ),
        $secondary, 'SelectionExists follows the new owner' );
    is( $secondary->SelectionClear( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionClear releases ownership' );
    is( $primary->SelectionOwner( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionOwner is empty after release' );
}

# 3. SelectionHandle options, formats, removal, Get fallback, and positional form.
{
    is(
        $primary->SelectionHandle(
            '-selection', 'CLIPBOARD', '-type', 'UTF8_STRING',
            '-format',    'STRING',    sub { return 'option payload' }
        ),
        undef,
        'SelectionHandle option form returns undef'
    );
    is( $primary->SelectionOwn( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionOwn before option payload' );
    is(
        $primary->SelectionGet(
            '-selection', 'CLIPBOARD', '-type', 'UTF8_STRING'
        ),
        'option payload',
        'SelectionGet returns option handler payload'
    );
    is(
        $primary->SelectionGet( '-selection', 'CLIPBOARD' ),
        'option payload',
        'SelectionGet falls back from UTF8_STRING to STRING'
    );
    is(
        $primary->SelectionHandle(
            '-selection', 'CLIPBOARD', '-type', 'UTF8_STRING',
            '-format',    'STRING',    ''
        ),
        undef,
        'SelectionHandle empty callback returns undef'
    );
    my $removed =
      eval { $primary->SelectionGet( '-selection', 'CLIPBOARD' ); 1 };
    ok( !$removed, 'SelectionGet fails after handler removal' );
    is( $primary->SelectionClear( '-selection', 'CLIPBOARD' ),
        undef, 'SelectionClear after handler removal' );

    is(
        $primary->SelectionHandle(
            'PRIMARY', 'UTF8_STRING', sub { return 'positional payload' }
        ),
        undef,
        'SelectionHandle positional form returns undef'
    );
    is( $primary->SelectionOwn('PRIMARY'),
        undef, 'SelectionOwn positional before payload' );
    is(
        $primary->SelectionGet( '-selection', 'PRIMARY' ),
        'positional payload',
        'SelectionGet reads positional handler payload'
    );
    is( $primary->SelectionClear('PRIMARY'),
        undef, 'SelectionClear positional clears PRIMARY' );
    is( $primary->SelectionOwner('PRIMARY'),  undef, 'PRIMARY owner cleared' );
    is( $primary->SelectionExists('PRIMARY'), undef, 'PRIMARY exists cleared' );
}

# 4. Clipboard options and return contracts.
{
    is( $entry->clipboardClear, undef, 'clipboardClear returns undef' );
    is( $entry->clipboardAppend( '-type', 'UTF8_STRING', '--', 'alpha' ),
        undef, 'clipboardAppend option form returns undef' );
    is( $entry->clipboardAppend( '-type', 'UTF8_STRING', 'beta' ),
        undef, 'clipboardAppend second chunk returns undef' );
    is( $entry->clipboardGet( '-type', 'UTF8_STRING' ),
        'alphabeta', 'clipboardAppend stores typed data' );
    is( $entry->clipboardSet( '--', 'clip text' ),
        undef, 'clipboardSet returns undef' );
    is( $entry->clipboardGet,     'clip text', 'clipboardSet stores text' );
    is( Tk86::Tk->clipboardClear, undef, 'Tk clipboardClear returns undef' );
    is( Tk86::Tk->clipboardAppend( '--', 'class clip' ),
        undef, 'Tk clipboardAppend returns undef' );
    is( Tk86::Tk->clipboardGet, 'class clip', 'Tk clipboardGet returns text' );
    is( $entry->clipboardClear, undef,        'clipboardClear final return' );
}

# 5. bell and Busy/Busy helper return contracts.
{
    is( $primary->bell,          undef, 'bell returns undef' );
    is( $primary->bell('-nice'), undef, 'bell -nice returns undef' );

    is( $primary->Busy,          undef, 'Busy returns undef' );
    is( $primary->Unbusy,        undef, 'Unbusy returns undef' );
    is( $primary->busyHold,      undef, 'busyHold returns undef' );
    is( $primary->busyIsPresent, 1,     'busyIsPresent reports held busy' );
    is( $primary->busyForget,    undef, 'busyForget returns undef' );
    is( $primary->busyIsPresent, 0,     'busyIsPresent reports released busy' );

    my $busy_callback = 0;
    is( $primary->Busy( -cursor => 'watch', sub { $busy_callback++ } ),
        undef, 'Busy callback form returns undef' );
    is( $busy_callback,            1,     'Busy callback runs before Unbusy' );
    is( $primary->cget('-cursor'), undef, 'Busy callback restores cursor' );
}

# 6. Common Tk convenience method query/setter contracts.
{
    my $old_scaling = $mw->scaling;
    cmp_ok( $old_scaling, '>', 0, 'scaling query returns a positive value' );
    is( $mw->scaling(1.25), undef, 'MainWindow scaling setter returns undef' );
    cmp_ok( abs( $mw->scaling - 1.25 ),
        '<', 0.01, 'MainWindow scaling query reflects setter' );
    is( $primary->scaling(1.5), undef, 'Widget scaling setter returns undef' );
    cmp_ok( abs( $primary->scaling - 1.5 ),
        '<', 0.01, 'Widget scaling query reflects setter' );
    is( Tk86::Tk->scaling(1.25),
        undef, 'Tk class scaling setter returns undef' );
    cmp_ok( abs( $mw->scaling - 1.25 ),
        '<', 0.01, 'Tk class scaling setter updates query' );
    $mw->scaling($old_scaling);

    my $old_input = $mw->useinputmethods;
    ok( defined($old_input), 'useinputmethods query returns a state' );
    my $set_input = $mw->useinputmethods(0);
    is( $set_input, $mw->useinputmethods,
        'useinputmethods setter returns resulting state' );
    is( $mw->useinputmethods, 0, 'useinputmethods setter updates query' );
    my $widget_input = $primary->useinputmethods($old_input);
    is( $widget_input, $primary->useinputmethods,
        'Widget useinputmethods setter returns resulting state' );
    is( $primary->useinputmethods, $old_input,
        'Widget useinputmethods restores query' );

    ok( defined( $mw->inactive ), 'inactive query returns a value' );
    my $mw_inactive     = $mw->inactive;
    my $widget_inactive = $primary->inactive;
    cmp_ok( abs( $widget_inactive - $mw_inactive ),
        '<=', 5, 'Widget inactive query matches MainWindow' );
    ok( defined( $mw->inactive('reset') ),
        'inactive reset option is accepted' );
    ok(
        defined( $primary->inactive('reset') ),
        'Widget inactive reset option is accepted'
    );
}

$mw->destroy;
done_testing();
