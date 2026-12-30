use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Toplevel ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new ( -title => 'Tk86 stage102' );
my $top = $mw->Toplevel;

# 1. MainWindow command/CmdLine/apply_command_line and initialization contracts.
{
    my $initial = $mw->command;
    is ( ref($initial), 'ARRAY', 'MainWindow initial command is an arrayref' );
    is ( $initial->[0], $0,      'MainWindow initial command starts with program path' );
    is (
        refaddr ( $mw->CmdLine ),
        refaddr ($initial),
        'MainWindow CmdLine shares the command arrayref'
    );

    is ( $mw->command ( [ 'stage102prog', '-flag', 'value' ] ),
        undef, 'MainWindow command setter returns undef' );
    my $command = $mw->command;
    is ( ref($command), 'ARRAY', 'MainWindow command getter returns arrayref after setter' );
    is_deeply (
        $command,
        [ 'stage102prog', '-flag', 'value' ],
        'MainWindow command setter stores the command list'
    );
    is_deeply ( $mw->CmdLine, $command, 'MainWindow CmdLine mirrors command setter' );

    is        ( $mw->command ( [] ), undef, 'MainWindow empty command setter returns undef' );
    is_deeply ( $mw->command, [], 'MainWindow empty command getter returns empty arrayref' );

    is ( $mw->apply_command_line, undef, 'MainWindow apply_command_line returns undef' );
    my $applied = $mw->command;
    is     ( ref($applied), 'ARRAY', 'apply_command_line creates command arrayref' );
    cmp_ok ( scalar( @{$applied} ), '>=', 1, 'apply_command_line fills command from program argv' );
    is     ( $applied->[0], $0, 'apply_command_line first element is program path' );
    is_deeply ( $mw->CmdLine, $applied, 'CmdLine sees applied command line' );
}

# 2. MainWindow InitBindings, WMSaveYourself, and Existing contracts.
{
    is ( $mw->InitBindings, undef, 'MainWindow InitBindings returns undef' );
    my $tab = Tk86::invoke ( 'bind', 'all', '<Tab>' );
    like ( $tab, qr/::tk86MainWindowAction FocusNext/, 'InitBindings keeps Tab binding' );
    my $lefttab = Tk86::invoke ( 'bind', 'all', '<<LeftTab>>' );
    like ( $lefttab, qr/::tk86MainWindowAction FocusPrev/, 'InitBindings keeps LeftTab binding' );
    is   ( $mw->InitBindings, undef, 'MainWindow repeated InitBindings returns undef' );

    is (
        $mw->command (
            [ $^X, '-geometry', '200x100', '-iconposition', '1,2', '-iconic', '-keep', 'tail' ]
        ),
        undef,
        'WMSaveYourself fixture command setter returns undef'
    );
    is ( $mw->WMSaveYourself, undef, 'MainWindow WMSaveYourself returns undef' );
    my $saved = $mw->command;
    is ( ref($saved), 'ARRAY', 'WMSaveYourself keeps command arrayref' );
    is ( $saved->[0], $^X,     'WMSaveYourself preserves executable argument' );
    ok ( ( grep { $_ eq '-keep' } @{$saved} ),     'WMSaveYourself preserves unrelated option' );
    ok ( ( grep { $_ eq 'tail' } @{$saved} ),      'WMSaveYourself preserves trailing argument' );
    ok ( ( grep { $_ eq '-geometry' } @{$saved} ), 'WMSaveYourself inserts current geometry' );
    ok ( !( grep { $_ eq '200x100' } @{$saved} ),  'WMSaveYourself removes stale geometry value' );
    ok ( !( grep { $_ eq '-iconic' } @{$saved} ),
        'WMSaveYourself removes stale iconic option when not iconic' );
    ok ( !( grep { $_ eq '1,2' } @{$saved} ), 'WMSaveYourself removes stale iconposition value' );

    is ( $mw->command ( [] ), undef, 'WMSaveYourself empty fixture setter returns undef' );
    is ( $mw->WMSaveYourself, undef, 'WMSaveYourself with empty command returns undef' );
    my $empty_saved = $mw->command;
    is ( $empty_saved->[0], $0, 'WMSaveYourself empty command starts from program path' );
    ok (
        ( grep { $_ eq '-geometry' } @{$empty_saved} ),
        'WMSaveYourself empty command records geometry'
    );

    my $existing_scalar = Tk86::MainWindow->Existing;
    cmp_ok ( $existing_scalar, '>=', 1, 'MainWindow Existing scalar returns live count' );
    my @existing = Tk86::MainWindow->Existing;
    ok (
        ( grep { refaddr ($_) == refaddr ($mw) } @existing ),
        'MainWindow Existing list includes current main window'
    );
    is ( scalar(@existing), $existing_scalar, 'Existing scalar matches list count' );
    ok (
        !( grep { refaddr ($_) == refaddr ($top) } @existing ),
        'MainWindow Existing excludes Toplevel windows'
    );
}

# 3. Toplevel menu/Icon/safeGrab return contracts.
{
    $top->withdraw;
    my $menu = $top->menu;
    isa_ok ( $menu, 'Tk86::Menu', 'Toplevel menu returns Menu' );
    is     ( refaddr ( $top->menu ), refaddr ($menu), 'Toplevel menu reuses the menubar' );
    is (
        refaddr ( $top->menu ( -relief => 'raised' ) ),
        refaddr ($menu),
        'Toplevel menu configure returns same Menu'
    );
    is     ( $menu->cget ('-relief'), 'raised', 'Toplevel menu configure updates menu' );
    isa_ok ( $top->Menubar, 'Tk86::Menu', 'Toplevel Menubar returns Menu' );
    is     ( refaddr ( $top->Menubar ), refaddr ($menu), 'Toplevel Menubar matches menu' );

    my $icon = $top->Icon ( -text => 'Stage102 Icon', -background => 'red' );
    isa_ok ( $icon, 'Tk86::Toplevel', 'Toplevel Icon returns icon Toplevel' );
    is     ( $top->iconwindow, $icon->PathName, 'Toplevel Icon sets iconwindow option' );
    is (
        refaddr ( $top->Icon ( -text => 'Stage102 Icon Two' ) ),
        refaddr ($icon),
        'Toplevel Icon reuses existing icon window'
    );
    is ( refaddr ( $top->Icon ), refaddr ($icon), 'Toplevel Icon no-arg returns existing icon' );
    my ($icon_label) = $icon->children;
    ok ( defined($icon_label), 'Toplevel Icon creates icon label child' );
    is ( $icon_label->cget ('-text'), 'Stage102 Icon Two',
        'Toplevel Icon updates icon label text' );

    is (
        refaddr ( $top->safeGrab ),
        refaddr ($top),
        'Toplevel safeGrab returns toplevel for withdrawn window'
    );
    is (
        refaddr ( $top->safeGrabRelease ),
        refaddr ($top),
        'Toplevel safeGrabRelease returns toplevel'
    );

    my $custom_menu = $top->Menu    ( -type => 'menubar' );
    my $custom_top  = $mw->Toplevel ( -menu => $custom_menu );
    $custom_top->withdraw;
    is (
        refaddr ( $custom_top->menu ),
        refaddr ($custom_menu),
        'Toplevel menu returns configured custom menu'
    );
    $custom_top->destroy;
}

# 4. Toplevel focus group return and callback contracts.
{
    my $fg_top = $mw->Toplevel;
    $fg_top->withdraw;
    my $child = $fg_top->Label ( -text => 'focus child' );
    is ( refaddr ( $fg_top->FG_Create ), refaddr ($fg_top), 'Toplevel FG_Create returns toplevel' );
    is (
        refaddr ( $fg_top->FG_Create ),
        refaddr ($fg_top),
        'Toplevel repeated FG_Create returns toplevel'
    );

    my $in_hits  = 0;
    my $out_hits = 0;
    is (
        refaddr ( $fg_top->FG_BindIn ( $child, sub { $in_hits++; return } ) ),
        refaddr ($fg_top),
        'Toplevel FG_BindIn returns toplevel'
    );
    is (
        refaddr ( $fg_top->FG_BindOut ( $child, sub { $out_hits++; return } ) ),
        refaddr ($fg_top),
        'Toplevel FG_BindOut returns toplevel'
    );
    is (
        refaddr ( $fg_top->FG_In ( $child, 'NotifyAncestor' ) ),
        refaddr ($fg_top),
        'Toplevel FG_In returns toplevel'
    );
    is ( $in_hits, 1, 'Toplevel FG_In runs FocusIn callback' );
    is (
        refaddr ( $fg_top->FG_In ( $child, 'NotifyAncestor' ) ),
        refaddr ($fg_top),
        'Toplevel duplicate FG_In returns toplevel'
    );
    is ( $in_hits, 1, 'Toplevel duplicate FG_In does not rerun callback' );
    is (
        refaddr ( $fg_top->FG_Out ( $child, 'NotifyVirtual' ) ),
        refaddr ($fg_top),
        'Toplevel ignored FG_Out returns toplevel'
    );
    is ( $out_hits, 0, 'Toplevel ignored FG_Out does not run callback' );
    is (
        refaddr ( $fg_top->FG_Out ( $child, 'NotifyNonlinear' ) ),
        refaddr ($fg_top),
        'Toplevel nonlinear FG_Out returns toplevel'
    );
    is ( $out_hits, 1, 'Toplevel nonlinear FG_Out runs FocusOut callback' );
    is (
        refaddr ( $fg_top->FG_Destroy ($child) ),
        refaddr ($fg_top),
        'Toplevel FG_Destroy child returns toplevel'
    );
    is (
        refaddr ( $fg_top->FG_Destroy ),
        refaddr ($fg_top),
        'Toplevel FG_Destroy all returns toplevel'
    );
    is (
        refaddr ( $fg_top->FG_Destroy ),
        refaddr ($fg_top),
        'Toplevel FG_Destroy without focus group returns toplevel'
    );
    my $bind_ok = eval {
        $fg_top->FG_BindIn ( $child, sub { return } );
        1;
    };
    ok   ( !$bind_ok, 'Toplevel FG_BindIn requires focus group' );
    like ( $@, qr/focus group does not exist/, 'FG_BindIn reports missing focus group' );
    $fg_top->destroy;
}

$top->destroy;
$mw->destroy;
done_testing ();
