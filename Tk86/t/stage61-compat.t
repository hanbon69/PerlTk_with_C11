use v5.44;
use utf8;
use Test::More;
use File::Temp   qw(tempdir);
use Scalar::Util qw(blessed refaddr);
use Tk86::MainWindow;
use Tk86                ();
use Tk86::ColorDialog   ();
use Tk86::DirTreeDialog ();
use Tk86::FBox          ();
use Tk86::FileSelect    ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

sub child_count ( $parent, $class ) {
    return scalar grep { ref($_) && $_->isa ($class) } $parent->children;
}

sub destroy_cached ( $top, @kinds ) {
    for my $kind (@kinds) {
        my $dialog = delete $top->{$kind};
        next unless defined($dialog);
        $dialog->destroy if eval { $dialog->Exists };
    }
    return;
}

my $dir = tempdir ( CLEANUP => 1 );
mkdir "$dir/sub" or die "mkdir: $!";
for my $name (qw(a.txt b.log c.txt)) {
    open( my $fh, '>', "$dir/$name" ) or die "open $name: $!";
    print {$fh} "test\n";
    close($fh);
}

my $mw       = Tk86::MainWindow->new;
my $top      = $mw->Toplevel;
my $pop1     = $top->Frame;
my $pop2     = $top->Frame;
my $baseline = callback_count ();

# 1. FDialog/FBox wrapper caches per toplevel kind and maps -parent to -popover.
{
    my $opened;
    $mw->after (
        1,
        sub {
            $opened = $top->{'tk_getOpenFile'};
            if   ($opened) { $opened->Accept }
            else           { fail ('scheduled FDialog open callback found cached FBox') }
            return;
        }
    );
    my $first = Tk86::FDialog (
        'tk_getOpenFile',
        -parent      => $pop1,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'a.txt',
        -title       => 'Stage61 Open',
    );
    is     ( $first, "$dir/a.txt", 'FDialog open returns the selected path' );
    isa_ok ( $opened, 'Tk86::FBox' );
    is (
        refaddr ( $top->{'tk_getOpenFile'} ),
        refaddr ($opened),
        'FDialog caches FBox under kind on parent toplevel'
    );
    ok ( $opened->Exists, 'cached FBox remains alive after Show' );
    is ( $opened->Parent->PathName, $top->PathName, 'cached FBox parent is toplevel' );
    my $popover = $opened->cget ('-popover');
    isa_ok ( $popover, 'Tk86::Frame', 'FDialog -parent maps to -popover widget' );
    is ( refaddr ($popover),       refaddr ($pop1), 'FDialog popover points to requested parent' );
    is ( $opened->cget ('-title'), 'Stage61 Open',  'FDialog title reaches cached dialog' );
    is ( $opened->cget ('-type'),  'open',          'FDialog open kind keeps open type' );
    is ( child_count ( $top, 'Tk86::FBox' ), 1,     'FDialog creates one FBox child' );

    my $cached_ref = refaddr ($opened);
    my $reused;
    $mw->after (
        1,
        sub {
            $reused = $top->{'tk_getOpenFile'};
            if ($reused) {
                is ( refaddr ($reused), $cached_ref, 'scheduled reuse observes same cached FBox' );
                is (
                    $reused->cget ('-title'),
                    'Stage61 Open Two',
                    'reuse configures cached dialog before Show'
                );
                $reused->Accept;
            }
            else {
                fail ('scheduled FDialog reuse callback found cached FBox');
            }
            return;
        }
    );
    my $second = Tk86::FBox::FDialog (
        'tk_getOpenFile',
        -parent      => $pop2,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'b.log',
        -title       => 'Stage61 Open Two',
    );
    is ( $second,           "$dir/b.log", 'reused FDialog returns new file selection' );
    is ( refaddr ($reused), $cached_ref,  'FDialog reuse keeps cached object' );
    is ( refaddr ( $top->{'tk_getOpenFile'} ),
        $cached_ref, 'FBox::FDialog reuse keeps toplevel cache entry' );
    is (
        $top->{'tk_getOpenFile'}->cget ('-title'),
        'Stage61 Open Two',
        'cached FBox keeps reconfigured title'
    );
    is (
        refaddr ( $top->{'tk_getOpenFile'}->cget ('-popover') ),
        refaddr ($pop2),
        'reuse updates cached dialog -popover'
    );
    is ( child_count ( $top, 'Tk86::FBox' ), 1, 'reuse does not create another FBox' );

    my $motif;
    $mw->after (
        1,
        sub {
            $motif = $top->{'tk_getOpenFile'};
            $motif->Accept if $motif;
            return;
        }
    );
    my $third = Tk86::MotifFDialog (
        'tk_getOpenFile',
        -parent      => $pop1,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'a.txt',
        -title       => 'Stage61 Motif',
    );
    is ( $third,           "$dir/a.txt",        'MotifFDialog alias returns selection' );
    is ( refaddr ($motif), $cached_ref,         'MotifFDialog alias shares cached FBox' );
    is ( child_count ( $top, 'Tk86::FBox' ), 1, 'MotifFDialog alias does not create new FBox' );

    my $saved;
    $mw->after (
        1,
        sub {
            $saved = $top->{'tk_getSaveFile'};
            $saved->Accept if $saved;
            return;
        }
    );
    my $saved_path = Tk86::FDialog (
        'tk_getSaveFile',
        -parent      => $pop1,
        -directory   => $dir,
        -filter      => '*',
        -initialfile => 'created.txt',
        -title       => 'Stage61 Save',
    );
    is     ( $saved_path, "$dir/created.txt", 'FDialog save wrapper creates new path' );
    isa_ok ( $saved, 'Tk86::FBox' );
    isnt   ( refaddr ($saved), $cached_ref, 'save kind gets separate cached FBox' );
    is (
        refaddr ( $top->{'tk_getSaveFile'} ),
        refaddr ($saved),
        'save kind cache entry points to save FBox'
    );
    is ( $saved->cget ('-title'),            'Stage61 Save', 'save cached dialog title' );
    is ( $saved->cget ('-type'),             'save',         'save cached dialog type' );
    is ( child_count ( $top, 'Tk86::FBox' ), 2, 'different FDialog kind creates second FBox' );

    my $directory_dialog;
    $mw->after (
        1,
        sub {
            $directory_dialog = $top->{'tk_chooseDirectory'};
            $directory_dialog->OkCmd if $directory_dialog;
            return;
        }
    );
    my $directory = Tk86::FDialog (
        'tk_chooseDirectory',
        -parent    => $pop1,
        -directory => $dir,
        -title     => 'Stage61 Directory',
    );
    is     ( $directory, $dir, 'FDialog directory wrapper returns directory' );
    isa_ok ( $directory_dialog, 'Tk86::FBox' );
    is (
        refaddr ( $top->{'tk_chooseDirectory'} ),
        refaddr ($directory_dialog),
        'directory kind cache entry points to directory FBox'
    );
    is ( $directory_dialog->cget ('-title'), 'Stage61 Directory', 'directory dialog title' );
    is ( $directory_dialog->cget ('-type'),  'dir',               'directory dialog type' );
    is ( child_count ( $top, 'Tk86::FBox' ), 3, 'directory kind creates third FBox' );

    my $multiple;
    $mw->after (
        1,
        sub {
            $multiple = $top->{'stage61_multi'};
            if ($multiple) {
                my $list = $multiple->{_file_list}->Subwidget ('scrolled');
                $list->selection ( 'set', 0, 1 );
                $multiple->Accept;
            }
            return;
        }
    );
    my @picked = Tk86::FBox::FDialog (
        'stage61_multi',
        -parent    => $pop1,
        -directory => $dir,
        -filter    => '*.txt',
        -multiple  => 1,
        -title     => 'Stage61 Multiple',
    );
    is_deeply (
        [ sort @picked ],
        [ sort map { "$dir/$_" } qw(a.txt c.txt) ],
        'FDialog wrapper preserves list context for multiple selection'
    );
    isa_ok ( $multiple, 'Tk86::FBox' );
    is     ( child_count ( $top, 'Tk86::FBox' ), 4, 'custom kind creates fourth FBox' );

    destroy_cached ( $top, qw(tk_getOpenFile tk_getSaveFile tk_chooseDirectory stage61_multi) );
    is ( child_count ( $top, 'Tk86::FBox' ), 0, 'destroying cache entries releases FBox children' );
}

# 2. FileSelect wrapper reuses cached dialog and keeps Tk 8.4 save adjustments.
{
    my $kind = 'stage61_fs_open';
    my $fs;
    $mw->after (
        1,
        sub {
            $fs = $top->{$kind};
            if ($fs) {
                isa_ok ( $fs, 'Tk86::FileSelect', 'scheduled FileSelect callback sees FileSelect' );
                ok ( !$fs->isa ('Tk86::FBox'), 'FileSelect wrapper caches FileSelect not FBox' );
                $fs->Accept;
            }
            else {
                fail ('scheduled FileSelect open callback found cached FileSelect');
            }
            return;
        }
    );
    my $first = Tk86::FileSelect::FDialog (
        $kind,
        -parent      => $pop1,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'a.txt',
        -title       => 'Stage61 FileSelect One',
    );
    is     ( $first, "$dir/a.txt", 'FileSelect wrapper returns open selection' );
    isa_ok ( $fs, 'Tk86::FileSelect' );
    my $fs_ref = refaddr ($fs);
    is ( refaddr ( $top->{$kind} ), $fs_ref,        'FileSelect wrapper caches under kind' );
    is ( $fs->Parent->PathName,     $top->PathName, 'cached FileSelect parent is toplevel' );
    is ( refaddr ( $fs->cget ('-popover') ), refaddr ($pop1),
        'FileSelect -parent maps to popover' );
    is ( $fs->cget ('-title'), 'Stage61 FileSelect One', 'FileSelect cached title' );

    my $reused;
    $mw->after (
        1,
        sub {
            $reused = $top->{$kind};
            if ($reused) {
                is ( refaddr ($reused), $fs_ref,
                    'scheduled FileSelect reuse observes same object' );
                is (
                    $reused->cget ('-title'),
                    'Stage61 FileSelect Two',
                    'reused FileSelect configured before Show'
                );
                $reused->Accept;
            }
            else {
                fail ('scheduled FileSelect reuse callback found cached FileSelect');
            }
            return;
        }
    );
    my $second = Tk86::FileSelect::FDialog (
        $kind,
        -parent      => $pop2,
        -directory   => $dir,
        -filter      => '*.txt',
        -initialfile => 'b.log',
        -title       => 'Stage61 FileSelect Two',
    );
    is ( $second,                   "$dir/b.log", 'reused FileSelect returns new selection' );
    is ( refaddr ($reused),         $fs_ref,      'FileSelect reuse keeps object' );
    is ( refaddr ( $top->{$kind} ), $fs_ref,      'FileSelect reuse keeps cache entry' );
    is ( $fs->cget ('-title'),      'Stage61 FileSelect Two', 'FileSelect cached title updated' );
    is (
        refaddr ( $fs->cget ('-popover') ),
        refaddr ($pop2),
        'FileSelect reuse updates cached popover'
    );
    is ( child_count ( $top, 'Tk86::FileSelect' ), 1, 'FileSelect reuse creates one child' );

    my $save_kind = 'stage61_SaveFile';
    my $saved;
    $mw->after (
        1,
        sub {
            $saved = $top->{$save_kind};
            $saved->Accept if $saved;
            return;
        }
    );
    my $saved_path = Tk86::FileSelect::FDialog (
        $save_kind,
        -parent      => $pop1,
        -directory   => $dir,
        -filter      => '*',
        -initialfile => 'fs-created.txt',
        -title       => 'Stage61 FileSelect Save',
    );
    is        ( $saved_path, "$dir/fs-created.txt", 'FileSelect save wrapper creates new path' );
    isa_ok    ( $saved, 'Tk86::FileSelect' );
    isnt      ( refaddr ($saved), $fs_ref, 'FileSelect save kind gets separate cached object' );
    is        ( $saved->cget ('-create'), 1, 'FileSelect save wrapper enables create mode' );
    is_deeply ( $saved->cget ('-verify'), [qw(!-d -w)], 'FileSelect save wrapper sets verify' );
    is        ( child_count ( $top, 'Tk86::FileSelect' ),
        2, 'FileSelect separate kinds create two children' );

    destroy_cached ( $top, $kind, $save_kind );
    is ( child_count ( $top, 'Tk86::FileSelect' ), 0,
        'FileSelect cache cleanup destroys children' );
}

# 3. ColorDialog wrapper reuses cached object and updates popover/title/options.
{
    my $kind = 'stage61_choose_color';
    my $color_dialog;
    $mw->after (
        1,
        sub {
            $color_dialog = $top->{$kind};
            if ($color_dialog) {
                isa_ok ( $color_dialog, 'Tk86::ColorDialog',
                    'scheduled ColorDialog callback sees ColorDialog' );
                $color_dialog->Accept;
            }
            else {
                fail ('scheduled ColorDialog callback found cached ColorDialog');
            }
            return;
        }
    );
    my $first = Tk86::ColorDialog (
        $kind,
        -parent       => $pop1,
        -initialcolor => 'red',
        -title        => 'Stage61 Color One',
    );
    is     ( $first, 'red', 'ColorDialog wrapper returns selected color' );
    isa_ok ( $color_dialog, 'Tk86::ColorDialog' );
    my $color_ref = refaddr ($color_dialog);
    is ( refaddr ( $top->{$kind} ),       $color_ref,     'ColorDialog wrapper caches under kind' );
    is ( $color_dialog->Parent->PathName, $top->PathName, 'cached ColorDialog parent is toplevel' );
    is (
        refaddr ( $color_dialog->cget ('-popover') ),
        refaddr ($pop1),
        'ColorDialog -parent maps to popover'
    );
    is ( $color_dialog->cget ('-title'), 'Stage61 Color One', 'ColorDialog cached title' );

    my $reused;
    $mw->after (
        1,
        sub {
            $reused = $top->{$kind};
            if ($reused) {
                is ( refaddr ($reused),
                    $color_ref, 'scheduled ColorDialog reuse observes same object' );
                is (
                    $reused->cget ('-title'),
                    'Stage61 Color Two',
                    'reused ColorDialog configured before Show'
                );
                $reused->Accept;
            }
            else {
                fail ('scheduled ColorDialog reuse callback found cached ColorDialog');
            }
            return;
        }
    );
    my $second = Tk86::ColorDialog (
        $kind,
        -parent       => $pop2,
        -initialcolor => 'blue',
        -title        => 'Stage61 Color Two',
    );
    is ( $second,                   'blue',     'reused ColorDialog returns new selection' );
    is ( refaddr ($reused),         $color_ref, 'ColorDialog reuse keeps object' );
    is ( refaddr ( $top->{$kind} ), $color_ref, 'ColorDialog reuse keeps cache entry' );
    is ( $color_dialog->cget ('-title'), 'Stage61 Color Two',
        'ColorDialog title updated on reuse' );
    is (
        refaddr ( $color_dialog->cget ('-popover') ),
        refaddr ($pop2),
        'ColorDialog reuse updates cached popover'
    );
    is ( child_count ( $top, 'Tk86::ColorDialog' ), 1, 'ColorDialog reuse creates one child' );

    destroy_cached ( $top, $kind );
    is ( child_count ( $top, 'Tk86::ColorDialog' ), 0, 'ColorDialog cache cleanup destroys child' );
}

# 4. DirDialog wrapper recreates after DirTreeDialog Show destroys itself.
{
    my $kind = 'stage61_pick_dir';
    my $first_dialog;
    my $first_popover;
    $mw->after (
        1,
        sub {
            $first_dialog  = $top->{$kind};
            $first_popover = $first_dialog->cget ('-popover') if $first_dialog;
            if ($first_dialog) {
                isa_ok ( $first_dialog, 'Tk86::DirTreeDialog',
                    'scheduled DirDialog callback sees DirTreeDialog' );
                $first_dialog->{ok}    = 1;
                $first_dialog->{_done} = 1;
            }
            else {
                fail ('scheduled DirDialog callback found cached DirTreeDialog');
            }
            return;
        }
    );
    my $first = Tk86::DirDialog (
        $kind,
        -parent     => $pop1,
        -initialdir => $dir,
    );
    is     ( $first, $dir, 'DirDialog wrapper returns selected directory' );
    isa_ok ( $first_dialog, 'Tk86::DirTreeDialog' );
    is     ( refaddr ($first_popover), refaddr ($pop1), 'DirDialog -parent maps to popover' );
    ok     ( !$first_dialog->Exists, 'DirTreeDialog Show destroys cached dialog' );
    is     ( $top->{$kind}, undef, 'destroyed DirTreeDialog is removed from cache' );

    my $first_ref = refaddr ($first_dialog);
    my $second_dialog;
    $mw->after (
        1,
        sub {
            $second_dialog = $top->{$kind};
            if ($second_dialog) {
                isnt ( refaddr ($second_dialog),
                    $first_ref, 'next DirDialog creates a new object after destruction' );
                $second_dialog->{ok}    = 1;
                $second_dialog->{_done} = 1;
            }
            else {
                fail ('scheduled second DirDialog callback found new DirTreeDialog');
            }
            return;
        }
    );
    my $second = Tk86::DirDialog (
        $kind,
        -parent     => $pop2,
        -initialdir => "$dir/sub",
    );
    is     ( $second, "$dir/sub", 'recreated DirDialog returns new directory' );
    isa_ok ( $second_dialog, 'Tk86::DirTreeDialog' );
    isnt   ( refaddr ($second_dialog), $first_ref, 'recreated DirDialog object differs' );
    ok     ( !$second_dialog->Exists, 'recreated DirTreeDialog destroys itself after Show' );
    is     ( $top->{$kind}, undef, 'recreated destroyed DirTreeDialog cache removed' );
}

is ( callback_count (), $baseline, 'DialogWrapper cache cleanup releases all callbacks' );
$mw->destroy;
done_testing ();
