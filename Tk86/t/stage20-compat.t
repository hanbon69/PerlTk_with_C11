use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86           ();
use Tk86::Button   ();
use Tk86::TextEdit ();
use Tk86::TextUndo ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

my $mw = Tk86::MainWindow->new;

# 0. MainWindow installs Tk 8.4 virtual events and global bindings automatically.
{
    is ( callback_count (), 0, 'MainWindow creation does not leak perlCallbacks' );
    like (
        Tk86::invoke ( 'bind', 'all', '<Tab>' ),
        qr/^::tk86MainWindowAction FocusNext %W/,
        'MainWindow automatically binds Tab focus traversal'
    );
    like (
        Tk86::invoke ( 'bind', 'all', '<<LeftTab>>' ),
        qr/^::tk86MainWindowAction FocusPrev %W/,
        'MainWindow automatically binds LeftTab focus traversal'
    );
    like (
        Tk86::invoke ( 'bind', 'all', '<Alt-KeyPress>' ),
        qr/^::tk86MainWindowAction TraverseToMenu %W %K/,
        'MainWindow automatically binds Alt-KeyPress menu traversal'
    );
    like (
        Tk86::invoke ( 'bind', 'all', '<F10>' ),
        qr/^::tk86MainWindowAction FirstMenu %W/,
        'MainWindow automatically binds F10 first-menu traversal'
    );
    is ( $mw->InitBindings, $mw, 'InitBindings returns the main window' );
    is ( callback_count (), 0,   'InitBindings remains string-bound on repeated calls' );
    my @cut = Tk86::splitList ( Tk86::invoke ( 'event', 'info', '<<Cut>>' ) );
    ok ( ( grep { $_ eq '<Shift-Key-Delete>' } @cut ), 'MainWindow adds Shift-Delete to <<Cut>>' );
    my @copy = Tk86::splitList ( Tk86::invoke ( 'event', 'info', '<<Copy>>' ) );
    ok (
        ( grep { $_ eq '<Control-Key-Insert>' } @copy ),
        'MainWindow adds Control-Insert to <<Copy>>'
    );
    my @paste = Tk86::splitList ( Tk86::invoke ( 'event', 'info', '<<Paste>>' ) );
    ok (
        ( grep { $_ eq '<Shift-Key-Insert>' } @paste ),
        'MainWindow adds Shift-Insert to <<Paste>>'
    );
}

# 1. Button <Return> class binding parity.
{
    is ( Tk86::Button->ClassInit ($mw), 'Tk86::Button', 'Button ClassInit returns the class' );
    my $count  = 0;
    my $button = $mw->Button ( -text => 'Run', -command => sub { $count++; return } );
    $button->pack;
    $mw->update;

    is (
        Tk86::invoke ( 'bind', $button->PathName, '<Return>' ),
        '',
        'Button Return is not an instance binding'
    );
    like (
        Tk86::invoke ( 'bind', 'Tk86::Button', '<Return>' ),
        qr/\S/,
        'Button ClassInit binds Return on the class tag'
    );
    my @tags = $button->bindtags;
    ok ( ( grep { $_ eq 'Tk86::Button' } @tags ),
        'Button bindtags include the Tk86::Button class tag' );

    Tk86::invoke ( 'focus', '-force', $button->PathName );
    $mw->update;
    $button->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is ( $count, 1, 'Button Return invokes the command' );

    $button->configure     ( -state => 'disabled' );
    $button->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is ( $count, 1, 'disabled Button Return does not invoke the command' );

    $button->configure     ( -state => 'normal' );
    $button->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is ( $count, 2, 'Button Return invokes again after re-enabling' );

    my $other = $mw->Button ( -text => 'Other', -command => sub { $count += 10; return } );
    $other->pack;
    $mw->update;
    Tk86::invoke ( 'focus', '-force', $other->PathName );
    $mw->update;
    $other->eventGenerate ( '<Return>', -when => 'now' );
    $mw->update;
    is ( $count, 12, 'second Button shares the class Return binding' );

    $button->destroy;
    $other->destroy;
}

# 2. TextUndo <<Undo>>/<<Redo>> class bindings and virtual event mappings.
{
    is ( Tk86::TextUndo->ClassInit ($mw), 'Tk86::TextUndo',
        'TextUndo ClassInit returns the class' );
    my $undo = $mw->TextUndo ( -width => 20, -height => 3 );
    $undo->pack;
    $mw->update;

    like (
        Tk86::invoke ( 'bind', 'Tk86::TextUndo', '<<Undo>>' ),
        qr/::tk86TextAction Undo %W/,
        'TextUndo binds <<Undo>> to the shared text dispatcher on the class tag'
    );
    like (
        Tk86::invoke ( 'bind', 'Tk86::TextUndo', '<<Redo>>' ),
        qr/::tk86TextAction Redo %W/,
        'TextUndo binds <<Redo>> to the shared text dispatcher on the class tag'
    );
    is (
        Tk86::invoke ( 'bind', $undo->PathName, '<<Undo>>' ),
        '',
        'TextUndo does not install an instance <<Undo>> binding'
    );
    is (
        Tk86::invoke ( 'bind', $undo->PathName, '<<Redo>>' ),
        '',
        'TextUndo does not install an instance <<Redo>> binding'
    );
    like (
        Tk86::invoke ( 'bind', $undo->PathName, '<<Tk86TextUndo>>' ),
        qr/\S/,
        'TextUndo keeps the instance <<Tk86TextUndo>> binding'
    );
    like (
        Tk86::invoke ( 'bind', $undo->PathName, '<<Tk86TextRedo>>' ),
        qr/\S/,
        'TextUndo keeps the instance <<Tk86TextRedo>> binding'
    );

    my @undo_map = Tk86::splitList ( Tk86::invoke ( 'event', 'info', '<<Undo>>' ) );
    ok ( ( grep { $_ eq '<Control-Key-z>' } @undo_map ), 'MainWindow maps Control-z to <<Undo>>' );
    ok (
        ( grep { $_ eq '<Control-Key-underscore>' } @undo_map ),
        'MainWindow maps Control-underscore to <<Undo>>'
    );
    my @redo_map = Tk86::splitList ( Tk86::invoke ( 'event', 'info', '<<Redo>>' ) );
    ok ( ( grep { $_ eq '<Control-Key-y>' } @redo_map ), 'MainWindow maps Control-y to <<Redo>>' );
    ok ( ( grep { $_ eq '<Key-F12>' } @redo_map ),       'MainWindow maps F12 to <<Redo>>' );

    $undo->Insert ( 'end', 'base' );
    $undo->Insert ( 'end', ' more' );
    is ( $undo->_text,         'base more', 'TextUndo records inserted text' );
    is ( $undo->numberChanges, 2,           'TextUndo records two insert changes' );
    $undo->eventGenerate ('<<Undo>>');
    $mw->update;
    is ( $undo->_text,    'base', 'TextUndo <<Undo>> class binding invokes undo' );
    is ( $undo->SizeRedo, 1,      'TextUndo <<Undo>> moves the change to the redo stack' );
    $undo->eventGenerate ('<<Redo>>');
    $mw->update;
    is ( $undo->_text,    'base more', 'TextUndo <<Redo>> class binding invokes redo' );
    is ( $undo->SizeRedo, 0,           'TextUndo <<Redo>> clears the redo stack' );

    my $second = $mw->TextUndo ( -width => 20, -height => 3 );
    $second->pack;
    $mw->update;
    $second->Insert        ( 'end', 'second' );
    $second->eventGenerate ('<<Undo>>');
    $mw->update;
    is ( $second->_text, '', 'second TextUndo shares the class <<Undo>> binding' );
    $second->eventGenerate ('<<Redo>>');
    $mw->update;
    is ( $second->_text, 'second', 'second TextUndo shares the class <<Redo>> binding' );
    $second->eventGenerate ('<<Tk86TextUndo>>');
    $mw->update;
    is ( $second->_text, '', 'instance <<Tk86TextUndo>> binding still invokes undo' );

    $undo->destroy;
    $second->destroy;
}

# 3. TextEdit inherits undo/redo class bindings and dispatches F5-F8 edits.
{
    is ( Tk86::TextEdit->ClassInit ($mw), 'Tk86::TextEdit',
        'TextEdit ClassInit returns the class' );
    my $edit = $mw->TextEdit ( -width => 30, -height => 5 );
    $edit->pack;
    $mw->update;

    for my $sequence (qw(<<Undo>> <<Redo>>)) {
        like (
            Tk86::invoke ( 'bind', 'Tk86::TextEdit', $sequence ),
            qr/\S/,
            "TextEdit binds $sequence on the class tag"
        );
        is (
            Tk86::invoke ( 'bind', $edit->PathName, $sequence ),
            '',
            "TextEdit does not install an instance $sequence binding"
        );
    }
    for my $spec (
        [ '<F5>', 'IndentSelectedLines' ],
        [ '<F6>', 'UnindentSelectedLines' ],
        [ '<F7>', 'CommentSelectedLines' ],
        [ '<F8>', 'UncommentSelectedLines' ],
        )
    {
        my ( $sequence, $method ) = @{$spec};
        like (
            Tk86::invoke ( 'bind', 'Tk86::TextEdit', $sequence ),
            qr/::tk86TextAction \Q$method\E %W/,
            "TextEdit binds $sequence to $method through the text dispatcher"
        );
        is (
            Tk86::invoke ( 'bind', $edit->PathName, $sequence ),
            '',
            "TextEdit $sequence is a class binding"
        );
    }

    $edit->Insert ( '1.0', "alpha\nbeta" );
    $edit->tagAdd ( 'sel', '1.0', '2.0' );
    Tk86::invoke ( 'focus', '-force', $edit->PathName );
    $mw->update;
    $edit->eventGenerate ( '<F5>', -when => 'now' );
    $mw->update;
    is ( $edit->Get ( '1.0', 'end-1c' ),
        "\talpha\n\tbeta", 'TextEdit F5 class binding indents selected lines' );
    $edit->eventGenerate ( '<F6>', -when => 'now' );
    $mw->update;
    is ( $edit->Get ( '1.0', 'end-1c' ),
        "alpha\nbeta", 'TextEdit F6 class binding unindents selected lines' );
    $edit->eventGenerate ( '<F7>', -when => 'now' );
    $mw->update;
    is (
        $edit->Get ( '1.0', 'end-1c' ),
        "# alpha\n# beta",
        'TextEdit F7 class binding comments selected lines'
    );
    $edit->eventGenerate ( '<F8>', -when => 'now' );
    $mw->update;
    is ( $edit->Get ( '1.0', 'end-1c' ),
        "alpha\nbeta", 'TextEdit F8 class binding uncomments selected lines' );

    $edit->Delete ( '1.0', 'end' );
    $edit->ResetUndo;
    $edit->Insert ( '1.0', 'undo me' );
    is ( $edit->Get ( '1.0', 'end-1c' ), 'undo me', 'TextEdit records inserted text' );
    $edit->eventGenerate ('<<Undo>>');
    $mw->update;
    is ( $edit->Get ( '1.0', 'end-1c' ), '', 'TextEdit <<Undo>> class binding invokes undo' );
    $edit->eventGenerate ('<<Redo>>');
    $mw->update;
    is ( $edit->Get ( '1.0', 'end-1c' ), 'undo me',
        'TextEdit <<Redo>> class binding invokes redo' );

    $edit->destroy;
}

is ( callback_count (), 0, 'Stage 20 class bindings and widgets release Perl callbacks' );

$mw->destroy;
done_testing ();
