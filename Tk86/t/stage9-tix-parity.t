use v5.44;
use Test::More;
use File::Spec;
use File::Temp qw(tempdir);
use Tk86::MainWindow;
use Tk86::HList;
use Tk86::Tree;
use Tk86::TList;
use Tk86::NBFrame;
use Tk86::Balloon;
use Tk86::BrowseEntry;
use Tk86::DirTree;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

{
    my $hlist = $mw->HList ( -width => 200, -height => 100, -indicator => 1 );
    $hlist->pack;
    $mw->update;

    for my $option (
        qw(-drawbranch -gap -padx -pady -selectborderwidth -sizecmd
        -wideselection -font -foreground -dragcmd -dropcmd)
        )
    {
        my $row = $hlist->configure ($option);
        is ( $row->[0], $option, "HList exposes $option" );
    }
    my $drag_hits = 0;
    $hlist->configure ( -dragcmd => sub { $drag_hits++ } );
    is (
        $hlist->cget ('-dragcmd'),
        $hlist->cget ('-dragcommand'),
        'HList -dragcmd aliases -dragcommand'
    );
    is ( ref( $hlist->cget ('-dragcmd') ), 'CODE', 'HList drag alias stores callback' );
    $hlist->configure ( -dropcommand => sub { } );
    is ( ref( $hlist->cget ('-dropcmd') ), 'CODE', 'HList dropcmd follows dropcommand' );
    $hlist->configure ( -drawbranch => 0, -gap => 4, -padx => 3, -pady => 2 );
    is ( $hlist->cget ('-drawbranch'), 0, 'HList drawbranch configures' );
    is ( $hlist->cget ('-gap'),        4, 'HList gap configures' );
    is ( $hlist->cget ('-padx'),       3, 'HList padx configures' );
    is ( $hlist->cget ('-pady'),       2, 'HList pady configures' );

    $hlist->add ( 'top',       -text => 'top' );
    $hlist->add ( 'top.item1', -text => 'item1' );
    $hlist->indicator ( 'create', 'top', -text => '+' );
    $mw->update;
    my @indicator_info = $hlist->info ( 'item', 6, 2 );
    is ( $indicator_info[0], 'top',       'HList info item finds entry in indicator area' );
    is ( $indicator_info[1], 'indicator', 'HList info item reports indicator component' );
    my @text_info = $hlist->info ( 'item', 60, 2 );
    is ( $text_info[0],                 'top', 'HList info item finds entry in text area' );
    is ( $text_info[1],                 '0',   'HList info item reports column component' );
    is ( $hlist->info ( 'item', 6, 2 ), 'top', 'HList scalar info item returns entry name' );

    my @events;
    $hlist->configure       ( -indicatorcmd => sub { push @events, [ @_[ 1, 2 ] ] } );
    $hlist->Button1         ( 6, 2 );
    $hlist->Button1Motion   ( 6, 2 );
    $hlist->ButtonRelease_1 ( 6, 2 );
    is_deeply (
        [ map { $_->[0] } @events ],
        [ 'top', 'top', 'top' ],
        'HList indicatorcmd receives entry for each event'
    );
    is_deeply (
        [ map { $_->[1] } @events ],
        [ '<Arm>', '<Arm>', '<Activate>' ],
        'HList indicatorcmd receives Arm/Activate events'
    );
    @events = ();
    $hlist->Button1       ( 6, 2 );
    $hlist->Button1Motion ( 60, 2 );
    is_deeply (
        [ map { $_->[1] } @events ],
        [ '<Arm>', '<Disarm>' ],
        'HList indicator motion off indicator disarms'
    );
    $hlist->ButtonRelease_1 ( 60, 2 );

    my $size_hits = 0;
    $hlist->configure ( -sizecmd => sub { $size_hits++ } );
    $hlist->configure ( -width   => 240, -height => 120 );
    $mw->update;
    ok ( $size_hits > 0, 'HList sizecmd runs when the canvas changes size' );
}

{
    my $tree = $mw->Tree;
    $tree->add     ( 'root',   -text => 'root' );
    $tree->add     ( 'root.a', -text => 'a' );
    $tree->setmode ( 'root', 'close' );
    $tree->pack;
    $mw->update;
    my $browse_hits = 0;
    $tree->configure       ( -browsecmd => sub { $browse_hits++ } );
    $tree->Button1         ( 6, 2 );
    $tree->ButtonRelease_1 ( 6, 2 );
    is ( $tree->getmode ('root'),      'open', 'Tree indicator activation closes the entry' );
    is ( $tree->infoHidden ('root.a'), 1,      'Tree indicator activation hides children' );
    is ( $browse_hits,                 1,      'Tree indicator activation invokes browsecmd' );
    $tree->Button1         ( 6, 2 );
    $tree->ButtonRelease_1 ( 6, 2 );
    is ( $tree->getmode ('root'),      'close', 'Tree indicator activation opens the entry again' );
    is ( $tree->infoHidden ('root.a'), 0,       'Tree indicator activation shows children' );
    $tree->IndicatorCmd ( 'root', '<Arm>' );
    is ( $tree->getmode ('root'), 'close', 'Tree IndicatorCmd Arm keeps the logical mode' );
    $tree->IndicatorCmd ( 'root', '<Disarm>' );
    is ( $tree->getmode ('root'), 'close', 'Tree IndicatorCmd Disarm restores the mode' );
}

{
    my $tlist = $mw->TList ( -width => 20, -height => 5 );
    $tlist->pack;
    $mw->update;
    for my $option (
        qw(-orient -state -selectborderwidth -padx -pady -sizecmd -data
        -xscrollcommand -yscrollcommand -dragcmd -dropcmd)
        )
    {
        my $row = $tlist->configure ($option);
        is ( $row->[0], $option, "TList exposes $option" );
    }
    $tlist->configure ( -orient => 'horizontal', -state => 'disabled', -data => 'payload' );
    is ( $tlist->cget ('-orient'), 'horizontal', 'TList orient configures' );
    is ( $tlist->cget ('-state'),  'disabled',   'TList state configures' );
    is ( $tlist->cget ('-data'),   'payload',    'TList data configures' );
    $tlist->insert ( 'end', 'one', 'two' );
    is ( $tlist->size, 2, 'TList insert works while disabled' );
    my $command_hits = 0;
    $tlist->configure ( -command => sub { $command_hits++ } );
    $tlist->Button1   ( 0, 10 );
    $tlist->Double1   ( 0, 10 );
    $tlist->KeyboardActivate;
    is ( $command_hits, 0, 'TList disabled state blocks activation callbacks' );
    $tlist->configure ( -state => 'normal' );
    $tlist->Double1   ( 0, 10 );
    is ( $command_hits, 1, 'TList normal state allows activation callbacks' );
    $tlist->configure ( -dragcmd => sub { } );
    is ( ref( $tlist->cget ('-dragcommand') ), 'CODE', 'TList dragcmd aliases dragcommand' );

    my $image_tlist = $mw->TList ( -itemtype => 'imagetext', -width => 20, -height => 5 );
    $image_tlist->pack;
    $mw->update;
    $image_tlist->configure ( -padx => 5, -pady => 4, -selectborderwidth => 1 );
    is ( $image_tlist->cget ('-padx'), 5, 'TList image mode exposes padx' );
    is ( $image_tlist->cget ('-pady'), 4, 'TList image mode exposes pady' );
    is ( $image_tlist->cget ('-selectborderwidth'),
        1, 'TList image mode exposes selectborderwidth' );
}

{
    my $nb = $mw->NBFrame ( -backpagecolor => '#dddddd', -tabpadx => 8, -tabpady => 6 );
    $nb->pack;
    $mw->update;
    for my $option (
        qw(-backpagecolor -disabledforeground -focuscolor -foreground
        -inactivebackground -slave -tabpadx -tabpady)
        )
    {
        my $row = $nb->configure ($option);
        is ( $row->[0], $option, "NBFrame exposes $option" );
    }
    my $photo = $mw->Photo ( -width => 8, -height => 8 );
    my $page  = $nb->add (
        'one',
        -label      => 'One',
        -state      => 'disabled',
        -anchor     => 'w',
        -image      => $photo,
        -justify    => 'left',
        -wraplength => 60,
    );
    isa_ok ( $page, 'Tk86::Frame', 'NBFrame add returns page frame' );
    my $tab = $nb->{_pages}{one}{tab};
    is ( $tab->cget ('-state'),      'disabled',   'NBFrame page state disables the tab' );
    is ( $tab->cget ('-anchor'),     'w',          'NBFrame page anchor reaches the tab' );
    is ( $tab->cget ('-image'),      $photo->Name, 'NBFrame page image reaches the tab' );
    is ( $tab->cget ('-justify'),    'left',       'NBFrame page justify reaches the tab' );
    is ( $tab->cget ('-wraplength'), 60,           'NBFrame page wraplength reaches the tab' );
    is ( $nb->pagecget ( 'one', '-state' ),  'disabled', 'NBFrame pagecget state' );
    is ( $nb->pagecget ( 'one', '-anchor' ), 'w',        'NBFrame pagecget anchor' );
    is ( $nb->pageconfigure ( 'one', '-image' )->[4],
        $photo->Name, 'NBFrame pageconfigure image row' );
    $nb->pageconfigure ( 'one', -state => 'normal', -underline => 2 );
    is ( $nb->pagecget ( 'one', '-state' ), 'normal', 'NBFrame pageconfigure enables page' );
    is ( $tab->cget ('-underline'),         2, 'NBFrame pageconfigure underline reaches tab' );

    $nb->configure (
        -foreground         => 'blue',
        -inactivebackground => '#eeeeee',
        -disabledforeground => 'gray',
        -focuscolor         => 'red',
        -tabpadx            => 9,
        -tabpady            => 7,
        -font               => '-family Courier',
    );
    is ( $tab->cget ('-foreground'),         'blue',    'NBFrame foreground reaches tab' );
    is ( $tab->cget ('-background'),         '#eeeeee', 'NBFrame inactivebackground reaches tab' );
    is ( $tab->cget ('-disabledforeground'), 'gray',    'NBFrame disabledforeground reaches tab' );
    is ( $tab->cget ('-highlightcolor'),     'red',     'NBFrame focuscolor reaches tab' );
    is ( $tab->cget ('-padx'),               9,         'NBFrame tabpadx reaches tab' );
    is ( $tab->cget ('-pady'),               7,         'NBFrame tabpady reaches tab' );
    is ( $nb->{_body}->cget ('-background'), '#dddddd', 'NBFrame backpagecolor reaches body' );
}

{
    my $balloon = $mw->Balloon ( -numscreens => 2, -installcolormap => 1 );
    is     ( $balloon->cget ('-numscreens'),      2, 'Balloon numscreens option exposed' );
    is     ( $balloon->cget ('-installcolormap'), 1, 'Balloon installcolormap option exposed' );
    isa_ok ( $balloon->Subwidget ('message'), 'Tk86::Label', 'Balloon message subwidget' );
    isa_ok ( $balloon->Subwidget ('pointer'), 'Tk86::Label', 'Balloon pointer subwidget' );
    for my $key (qw(img_tl img_tr img_bl img_br img_no)) {
        ok ( ref( $balloon->{$key} ) && $balloon->{$key}->isa ('Tk86::Photo'),
            "Balloon creates arrow image $key" );
        cmp_ok ( $balloon->{$key}->width, '>=', 1, "Balloon arrow $key has width" );
    }

    my $client = $mw->Label ( -text => 'balloon client' );
    $client->pack;
    $mw->update;
    my $post = 0;
    $balloon->attach (
        $client,
        -msg         => 'positioned hint',
        -postcommand => sub { $post++; return '10,20' },
    );
    $balloon->{_client} = $client;
    $balloon->show;
    $mw->updateIdletasks;
    is ( $post, 1, 'Balloon show calls postcommand once' );
    my $geometry = $balloon->geometry;
    like ( $geometry, qr/^(\d+)x(\d+)\+10\+20$/, 'Balloon postcommand position is honored' );
    ok   ( $balloon->Subwidget ('pointer')->manager, 'Balloon show places the pointer arrow' );
    my $shown_image = $balloon->Subwidget ('pointer')->cget ('-image');
    ok (
        $shown_image eq $balloon->{img_tl}->Name
            || $shown_image eq $balloon->{img_tr}->Name
            || $shown_image eq $balloon->{img_bl}->Name
            || $shown_image eq $balloon->{img_br}->Name,
        'Balloon pointer uses one of the arrow images'
    );

    my $abort_balloon = $mw->Balloon;
    my $abort_client  = $mw->Label ( -text => 'abort client' );
    $abort_client->pack;
    $mw->update;
    $abort_balloon->attach (
        $abort_client,
        -msg         => 'should not show',
        -postcommand => sub { return 0 },
    );
    $abort_balloon->{_client} = $abort_client;
    $abort_balloon->show;
    is ( $abort_balloon->state, 'withdrawn', 'Balloon postcommand false aborts popup' );
    $abort_balloon->destroy;

    my $status_text   = '';
    my $statusbar     = $mw->Label ( -textvariable => \$status_text );
    my $status_client = $mw->Label ( -text         => 'status variable client' );
    $status_client->pack;
    $mw->update;
    $balloon->attach (
        $status_client,
        -msg       => 'variable status',
        -statusbar => $statusbar,
    );
    $balloon->_enter ($status_client);
    is ( $status_text, 'variable status', 'Balloon updates statusbar textvariable on enter' );
    $balloon->ClearStatus;
    is ( $status_text, '', 'Balloon ClearStatus clears statusbar textvariable' );
    $balloon->SetStatus;
    is ( $status_text, 'variable status', 'Balloon SetStatus restores statusbar textvariable' );

    is ( $balloon->Subclient ('sample'), 'sample', 'Balloon Subclient stores a value' );
    ok ( !defined $balloon->Subclient, 'Balloon Subclient getter clears and returns undef' );
    $balloon->Deactivate;
    ok ( !defined $balloon->Subclient, 'Balloon Deactivate clears subclient' );

    my $detach_client = $mw->Label ( -text => 'detach client' );
    $detach_client->pack;
    $mw->update;
    $balloon->attach ( $detach_client, -msg => 'detach hint' );
    ok ( exists $balloon->{_clients}{$detach_client}, 'Balloon attach records client' );
    $detach_client->destroy;
    ok (
        !exists $balloon->{_clients}{$detach_client},
        'Balloon detaches a client when it is destroyed'
    );
}

{
    my $text = '';
    my $be   = $mw->BrowseEntry (
        -choices         => [ 'alpha', 'beta' ],
        -textvariable    => \$text,
        -colorstate      => 1,
        -buttontakefocus => 0,
    );
    $be->pack;
    $mw->update;
    is ( $be->cget ('-colorstate'),      1, 'BrowseEntry colorstate exposed' );
    is ( $be->cget ('-buttontakefocus'), 0, 'BrowseEntry buttontakefocus exposed' );
    is ( $be->Subwidget ('arrow')->cget ('-takefocus'),
        0, 'BrowseEntry buttontakefocus reaches the arrow button' );
    my $inner = $be->Subwidget ('entry')->Subwidget ('entry');
    $be->configure ( -state => 'normal' );
    is ( $inner->cget ('-background'), 'gray95', 'BrowseEntry colorstate colors normal entry' );
    $be->configure ( -state => 'disabled' );
    isnt ( $inner->cget ('-background'),
        'gray95', 'BrowseEntry colorstate colors non-normal entry' );
    $be->configure ( -state   => 'normal', -colorstate => 0 );
    $be->configure ( -choices => [ 'one', 'two' ] );
    is ( $text, 'one', 'BrowseEntry choices resets an invalid current value' );
    $text = 'two';
    $be->configure ( -choices => [ 'two', 'three' ] );
    is ( $text, 'two', 'BrowseEntry choices keeps a still-valid current value' );
    $be->configure ( -listheight => 3 );
    is ( $be->{_listbox}->cget ('-height'),
        3, 'BrowseEntry listheight configures the listbox rows' );
    $be->configure ( -buttontakefocus => 1 );
    is ( $be->Subwidget ('arrow')->cget ('-takefocus'),
        1, 'BrowseEntry buttontakefocus configures the arrow button' );
    ok ( length( Tk86::invoke ( 'bind', $be->PathName, '<1>' ) ),
        'BrowseEntry binds a frame click handler' );
}

{
    my $dir = tempdir ( CLEANUP => 1 );
    mkdir File::Spec->catdir ( $dir, 'alpha' );
    mkdir File::Spec->catdir ( $dir, 'beta' );
    my $tree = $mw->DirTree ( -directory => $dir );
    isa_ok ( $tree, 'Tk86::DirTree' );
    my $full = $tree->fullpath ($dir);
    is ( $tree->cget ('-value'), $full, 'DirTree -value aliases -directory' );
    ok ( $tree->infoExists ($full), 'DirTree target directory entry exists' );
    my @parts  = grep { length } split m{/}, $full;
    my $parent = '';

    for my $part (@parts) {
        $parent .= "/$part";
        ok ( $tree->infoExists ($parent), "DirTree path component $parent exists" );
    }
    my $target_image = $tree->entrycget ( $full, '-image' );
    ok ( defined($target_image), 'DirTree entries receive an image' );
    is ( $tree->cget ('-image'),     'folder', 'DirTree default image is folder' );
    is ( $tree->cget ('-separator'), '/',      'DirTree uses slash separator' );
    ok (
        $tree->infoExists ( File::Spec->catdir ( $full, 'alpha' ) ),
        'DirTree lists child directories under target'
    );
    is ( $tree->chdir ($dir), $full, 'DirTree chdir aliases set_dir' );
    $tree->opencmd ($full);
    pass ('DirTree opencmd alias completes');

    my $custom_hits = 0;
    my $filtered    = $mw->DirTree (
        -directory => $dir,
        -dircmd    => sub {
            my ( $widget, $requested, $showhidden ) = @_;
            $custom_hits++;
            return ('alpha');
        },
    );
    cmp_ok ( $custom_hits, '>', 0, 'DirTree dircmd callback runs' );
    is_deeply ( [ $filtered->dirnames ($dir) ],
        ['alpha'], 'DirTree dircmd callback filters directory entries' );

    my $new_photo = $mw->Photo ( -width => 8, -height => 8 );
    $filtered->configure ( -image => $new_photo );
    is ( $filtered->cget ('-image')->Name,
        $new_photo->Name, 'DirTree image option accepts an image object' );
    my $updated_image = $filtered->entrycget ( $filtered->fullpath ($dir), '-image' );
    my $updated_name  = ref($updated_image) ? $updated_image->Name : $updated_image;
    is ( $updated_name, $new_photo->Name, 'DirTree image configure updates existing entries' );

    my $aliased = $mw->DirTree ( -value => $dir );
    is ( $aliased->cget ('-directory'), $full, 'DirTree constructor accepts -value alias' );
    $aliased->configure ( -value => $dir );
    is ( $aliased->cget ('-directory'), $full, 'DirTree configure accepts -value alias' );
}

$mw->destroy;
done_testing ();
