use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw      = Tk86::MainWindow->new;
my $frame   = $mw->Frame->pack;
my $entry_a = $frame->Entry  ( -takefocus => 1 )->pack;
my $entry_b = $frame->Entry  ( -takefocus => 1 )->pack;
my $button  = $frame->Button ( -text => 'Go', -takefocus => 1 )->pack;
$mw->update;

# 1. Focus traversal and focus return contracts.
{
    is ( $entry_a->focusForce, undef, 'focusForce returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_a, 'focusCurrent returns focused widget object' );
    is ( $entry_a->focusLastfor, $entry_a, 'focusLastfor returns focused widget object' );

    $entry_a->insert ( 0, 'alpha' );
    is ( $entry_a->tabFocus, undef, 'Entry tabFocus returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_a, 'Entry tabFocus keeps focus on entry' );
    is ( $entry_a->getSelected,  'alpha',  'Entry tabFocus selects contents' );

    is ( $entry_a->focus, undef, 'focus setter returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_a, 'focus setter focuses widget' );

    is ( $entry_a->getNextFocus, $entry_b, 'getNextFocus returns next widget object' );
    is ( $entry_a->getPrevFocus, $button,  'getPrevFocus wraps to previous widget' );

    is ( $entry_a->focusNext, undef, 'focusNext returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_b, 'focusNext moves focus to next widget' );

    is ( $entry_b->focusNext, undef, 'focusNext from middle returns undef' );
    $mw->update;
    is ( $entry_b->focusCurrent, $button, 'focusNext moves focus to button' );

    is ( $button->focusPrev, undef, 'focusPrev returns undef' );
    $mw->update;
    is ( $button->focusCurrent, $entry_b, 'focusPrev moves focus to previous widget' );

    is ( $entry_b->focusPrev, undef, 'focusPrev to first entry returns undef' );
    $mw->update;
    is ( $entry_b->focusCurrent, $entry_a, 'focusPrev moves focus to first entry' );

    $entry_a->focusForce;
    $mw->update;
    is ( Tk86::focusNext ($entry_a), undef, 'Tk86::focusNext returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent,     $entry_b, 'Tk86::focusNext moves focus' );
    is ( Tk86::focusPrev ($entry_b), undef,    'Tk86::focusPrev returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_a, 'Tk86::focusPrev moves focus back' );

    my $restore_focus = $entry_a->focusSave;
    $entry_b->focusForce;
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_b, 'focusSave setup moves focus' );
    is ( $restore_focus-> (),    undef,    'focusSave restore returns undef' );
    $mw->update;
    is ( $entry_a->focusCurrent, $entry_a, 'focusSave restores original focus' );
}

# 2. Grab return values, object results, and save/restore.
{
    is ( $entry_a->grabCurrent, undef,  'grabCurrent is undef with no grab' );
    is ( $entry_a->grabStatus,  'none', 'grabStatus none with no grab' );

    is ( $entry_a->grabSet, undef, 'grabSet returns undef' );
    $mw->update;
    is ( $entry_a->grabCurrent, $entry_a, 'grabCurrent returns grabbed widget object' );
    is ( $entry_a->grabStatus,  'local',  'grabStatus reports local' );
    is ( $entry_a->grabRelease, undef,    'grabRelease returns undef' );
    $mw->update;
    is ( $entry_a->grabCurrent, undef, 'grabCurrent clears after release' );

    is ( $entry_a->grab, undef, 'grab returns undef' );
    $mw->update;
    is ( $entry_a->grabStatus, 'local', 'grab takes local grab' );
    is ( $entry_a->grabGlobal, undef,   'grabGlobal returns undef' );
    $mw->update;
    is ( $entry_a->grabStatus,  'global', 'grabGlobal takes global grab' );
    is ( $entry_a->grabRelease, undef,    'grabRelease releases global grab' );
    $mw->update;
    is ( $entry_a->grabCurrent, undef, 'grabCurrent empty after global release' );

    is ( $entry_a->grabSet, undef, 'local grab setup for grabSave' );
    my $restore_local = $entry_a->grabSave;
    is ( $entry_b->grabSet, undef, 'new local grab setup for grabSave' );
    $mw->update;
    is ( $entry_b->grabCurrent, $entry_b, 'grabSave setup grabs second widget' );
    is ( $restore_local-> (),   undef,    'grabSave local restore returns undef' );
    $mw->update;
    is ( $entry_b->grabCurrent, $entry_a, 'grabSave restores earlier local grab' );
    $entry_a->grabRelease;
    $mw->update;

    is ( $entry_a->grabGlobal, undef, 'global grab setup for grabSave' );
    my $restore_global = $entry_a->grabSave;
    is ( $entry_b->grabSet, undef, 'local grab over global grab setup' );
    $mw->update;
    is ( $entry_b->grabStatus, 'local', 'local grab overrides global before restore' );
    is ( $restore_global-> (), undef,   'grabSave global restore returns undef' );
    $mw->update;
    is ( $entry_b->grabCurrent, $entry_a, 'grabSave restores earlier global grab' );
    is ( $entry_a->grabStatus,  'global', 'grabSave preserves global status' );
    $entry_a->grabRelease;
    $mw->update;
}

# 3. SaveGrabInfo return and status synchronization.
{
    is ( $entry_a->SaveGrabInfo, '', 'SaveGrabInfo returns empty without grab' );
    ok ( !defined $mw->{_saved_grab},        'SaveGrabInfo clears saved grab object' );
    ok ( !defined $mw->{_saved_grab_status}, 'SaveGrabInfo clears saved grab status' );

    $entry_a->grabSet;
    $mw->update;
    is ( $entry_b->SaveGrabInfo, 'local', 'SaveGrabInfo returns local status' );
    ok ( defined $mw->{_saved_grab} && $mw->{_saved_grab} == $entry_a,
        'SaveGrabInfo stores grabbed widget object' );
    is ( $mw->{_saved_grab_status}, 'local', 'SaveGrabInfo stores local status' );
    $entry_a->grabRelease;
    $mw->update;

    $entry_b->grabGlobal;
    $mw->update;
    is ( $entry_a->SaveGrabInfo, 'global', 'SaveGrabInfo returns global status' );
    ok (
        defined $mw->{_saved_grab} && $mw->{_saved_grab} == $entry_b,
        'SaveGrabInfo stores global grabbed widget object'
    );
    is ( $mw->{_saved_grab_status}, 'global', 'SaveGrabInfo stores global status' );
    $entry_b->grabRelease;
    $mw->update;
}

# 4. SetFocusGrab/RestoreFocusGrab keep the object-based grab contract.
{
    my $dialog = $mw->Toplevel;
    my $dentry = $dialog->Entry->pack;
    $dialog->update;
    $entry_a->grabSet;
    $entry_a->focusForce;
    $mw->update;

    $dialog->SetFocusGrab ( $dialog, $dentry );
    $dialog->update;
    ok ( defined $dialog->grabCurrent && $dialog->grabCurrent == $dialog,
        'SetFocusGrab grabs dialog object' );
    $dialog->RestoreFocusGrab ( $dialog, $dentry, 'withdraw' );
    $mw->update;
    is ( $dialog->state, 'withdrawn', 'RestoreFocusGrab withdraws dialog' );
    ok ( defined $entry_a->grabCurrent && $entry_a->grabCurrent == $entry_a,
        'RestoreFocusGrab restores previous grab object' );
    $entry_a->grabRelease;
    $mw->update;
}

# 5. focusFollowsMouse return and global binding.
{
    my $follow = $mw->Frame->pack;
    $mw->update;
    is ( $follow->focusFollowsMouse, undef, 'focusFollowsMouse returns undef' );
    ok (
        length( Tk86::invoke ( 'bind', 'all', '<Enter>' ) ),
        'focusFollowsMouse installs all <Enter> binding'
    );
}

$mw->destroy;
done_testing ();
