use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::NBFrame   ();
use Tk86::NoteBook  ();
use Tk86::LabFrame  ();
use Tk86::DialogBox ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('640x480+10+10');

sub option_map {
    my ($widget) = @_;
    my @rows = $widget->configure;
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @rows };
}

# 1. NBFrame page query, focus/active, geometry and identify contracts.
{
    my $nb = $mw->NBFrame ( -font => 'TkDefaultFont' );
    $nb->pack;
    $mw->update;

    is ( $nb->configure ( -tabpadx => 4 ), undef, 'NBFrame configure setter returns undef' );
    is ( $nb->cget ('-tabpadx'),           4,     'NBFrame configure setter updates option' );
    is ( $nb->info ('pages'),              undef, 'NBFrame empty info pages returns undef' );
    is ( $nb->info ('active'),             undef, 'NBFrame active initially undef' );
    is ( $nb->info ('focus'),              undef, 'NBFrame focus initially undef' );
    is ( $nb->info ('focusnext'),          undef, 'NBFrame focusnext initially undef' );
    is ( $nb->info ('focusprev'),          undef, 'NBFrame focusprev initially undef' );

    my $page_one = $nb->add ( 'one', -label => 'One' );
    isa_ok ( $page_one, 'Tk86::Frame', 'NBFrame add returns page frame extension' );
    my $page_two = $nb->add (
        'two',
        -label      => 'Two',
        -underline  => 1,
        -anchor     => 'w',
        -justify    => 'left',
        -wraplength => 60,
    );
    isa_ok ( $page_two, 'Tk86::Frame', 'NBFrame second page frame' );

    is ( $nb->info ('active'), undef, 'NBFrame add leaves active undef' );
    is ( $nb->info ('focus'),  undef, 'NBFrame add leaves focus undef' );
    is_deeply ( [ $nb->info ('pages') ], [ 'one', 'two' ], 'NBFrame info pages list' );
    my $pages_scalar = $nb->info ('pages');
    is        ( ref($pages_scalar), 'ARRAY', 'NBFrame info pages scalar returns arrayref' );
    is_deeply ( $pages_scalar, [ 'one', 'two' ], 'NBFrame info pages scalar values' );

    is ( $nb->pagecget ( 'one', '-label' ),     'One',    'NBFrame pagecget label' );
    is ( $nb->pagecget ( 'one', '-state' ),     'normal', 'NBFrame pagecget state default' );
    is ( $nb->pagecget ( 'one', '-underline' ), -1,       'NBFrame pagecget underline default -1' );
    is ( $nb->pagecget ( 'one', '-anchor' ),    'center', 'NBFrame pagecget anchor default' );
    is ( $nb->pagecget ( 'one', '-justify' ),   'center', 'NBFrame pagecget justify default' );
    is ( $nb->pagecget ( 'one', '-wraplength' ), 0,      'NBFrame pagecget wraplength default' );
    is ( $nb->pagecget ( 'one', '-bitmap' ),     undef,  'NBFrame pagecget bitmap default undef' );
    is ( $nb->pagecget ( 'one', '-image' ),      '',     'NBFrame pagecget image default empty' );
    is ( $nb->pagecget ( 'two', '-underline' ),  1,      'NBFrame pagecget configured underline' );
    is ( $nb->pagecget ( 'two', '-anchor' ),     'w',    'NBFrame pagecget configured anchor' );
    is ( $nb->pagecget ( 'two', '-justify' ),    'left', 'NBFrame pagecget configured justify' );
    is ( $nb->pagecget ( 'two', '-wraplength' ), 60,     'NBFrame pagecget configured wraplength' );

    ok ( !eval { $nb->pagecget ( 'one', '-nosuch' ); 1 },
        'NBFrame pagecget unknown option errors' );
    like ( $@, qr/unknown option "-nosuch"/, 'NBFrame pagecget unknown error text' );
    ok ( !eval { $nb->pagecget ( 'nope', '-label' ); 1 }, 'NBFrame pagecget missing page errors' );
    like ( $@, qr/Unknown tab "nope"/, 'NBFrame pagecget missing error text' );

    my @rows = $nb->pageconfigure ('one');
    is ( scalar(@rows), 8, 'NBFrame pageconfigure returns eight tab option rows' );
    my @expected_options = qw(
        -anchor -bitmap -image -justify -label -state -underline -wraplength
    );
    is_deeply ( [ map { $_->[0] } @rows ],
        \@expected_options, 'NBFrame pageconfigure rows follow Tk 8.4 tab option order' );
    my %by_option = map { $_->[0] => $_ } @rows;
    is ( $by_option{'-anchor'}[1],     undef,    'NBFrame anchor row db name undef' );
    is ( $by_option{'-anchor'}[2],     undef,    'NBFrame anchor row class name undef' );
    is ( $by_option{'-anchor'}[3],     'c',      'NBFrame anchor row default c' );
    is ( $by_option{'-anchor'}[4],     'center', 'NBFrame anchor row value center' );
    is ( $by_option{'-bitmap'}[3],     undef,    'NBFrame bitmap row default undef' );
    is ( $by_option{'-bitmap'}[4],     undef,    'NBFrame bitmap row value undef' );
    is ( $by_option{'-image'}[3],      '',       'NBFrame image row default empty' );
    is ( $by_option{'-justify'}[3],    'center', 'NBFrame justify row default center' );
    is ( $by_option{'-label'}[3],      undef,    'NBFrame label row default undef' );
    is ( $by_option{'-label'}[4],      'One',    'NBFrame label row current value' );
    is ( $by_option{'-state'}[3],      'normal', 'NBFrame state row default normal' );
    is ( $by_option{'-underline'}[3],  -1,       'NBFrame underline row default -1' );
    is ( $by_option{'-underline'}[4],  -1,       'NBFrame underline row current -1' );
    is ( $by_option{'-wraplength'}[3],  0,       'NBFrame wraplength row default 0' );

    my @single = $nb->pageconfigure ( 'one', '-label' );
    is_deeply (
        \@single,
        [ '-label', undef, undef, undef, 'One' ],
        'NBFrame pageconfigure single option row'
    );
    my $single_scalar = $nb->pageconfigure ( 'one', '-label' );
    is_deeply ( $single_scalar, \@single, 'NBFrame pageconfigure single scalar row' );

    is ( $nb->pageconfigure ( 'one', -label => 'Uno' ),
        undef, 'NBFrame pageconfigure setter returns undef' );
    is ( $nb->pagecget ( 'one', '-label' ), 'Uno', 'NBFrame pageconfigure updates label' );
    is ( $nb->pageconfigure ( 'one', -state => 'disabled' ),
        undef, 'NBFrame pageconfigure state setter returns undef' );
    is ( $nb->pagecget ( 'one', '-state' ), 'disabled', 'NBFrame pageconfigure updates state' );
    is ( $nb->pageconfigure ( 'one', -state => 'normal', -underline => 2 ),
        undef, 'NBFrame pageconfigure multi setter returns undef' );
    is ( $nb->pagecget ( 'one', '-underline' ), 2, 'NBFrame pageconfigure updates underline' );
    is ( $nb->{_pages}{one}{tab}->cget ('-underline'),
        2, 'NBFrame pageconfigure underline reaches tab' );
    ok (
        !eval { $nb->pageconfigure ( 'one', -nosuch => 1 ); 1 },
        'NBFrame pageconfigure unknown option errors'
    );
    like ( $@, qr/Bad option `-nosuch'/, 'NBFrame pageconfigure unknown error text' );
    ok ( !eval { $nb->pageconfigure ( 'nope', -label => 'x' ); 1 },
        'NBFrame pageconfigure missing page errors' );
    like ( $@, qr/Unknown tab "nope"/, 'NBFrame pageconfigure missing error text' );

    is   ( $nb->activate ('one'),   undef, 'NBFrame activate returns undef' );
    is   ( $nb->info ('active'),    'one', 'NBFrame activate updates active' );
    is   ( $nb->info ('focus'),     'one', 'NBFrame activate updates focus' );
    is   ( $nb->info ('focusnext'), 'two', 'NBFrame info focusnext wraps to next tab' );
    is   ( $nb->info ('focusprev'), 'two', 'NBFrame info focusprev from head wraps to tail' );
    is   ( $nb->focus ('two'),      undef, 'NBFrame focus setter returns undef' );
    is   ( $nb->info ('focus'),     'two', 'NBFrame focus updates focus only' );
    is   ( $nb->info ('active'),    'one', 'NBFrame focus does not change active' );
    is   ( $nb->info ('focusnext'), 'one', 'NBFrame info focusnext wraps tail to head' );
    is   ( $nb->info ('focusprev'), 'one', 'NBFrame info focusprev moves to head' );
    is   ( $nb->focus (''),         undef, 'NBFrame focus clear returns undef' );
    is   ( $nb->info ('focus'),     undef, 'NBFrame focus clear updates focus' );
    is   ( $nb->activate (''),      undef, 'NBFrame activate clear returns undef' );
    is   ( $nb->info ('active'),    undef, 'NBFrame activate clear updates active' );
    is   ( $nb->info ('focus'),     undef, 'NBFrame activate clear updates focus' );
    ok   ( !eval { $nb->activate ('nope'); 1 }, 'NBFrame activate missing tab errors' );
    like ( $@, qr/unknown tab "\.nbFrame"/, 'NBFrame activate missing error text' );
    ok   ( !eval { $nb->focus ('nope'); 1 }, 'NBFrame focus missing tab errors' );
    like ( $@, qr/unknown tab "\.nbFrame"/, 'NBFrame focus missing error text' );

    is        ( $nb->move ( 'two', 'one' ), undef, 'NBFrame move returns undef' );
    is_deeply ( [ $nb->info ('pages') ], [ 'two', 'one' ], 'NBFrame move reorders tabs' );
    is        ( $nb->move ('one'), undef, 'NBFrame move without before returns undef' );
    is_deeply ( [ $nb->info ('pages') ], [ 'one', 'two' ], 'NBFrame move reorders to front' );

    $mw->update;
    my @geometry = $nb->geometryinfo;
    is ( scalar(@geometry), 2, 'NBFrame geometryinfo returns width and height' );
    ok ( $geometry[0] > 0, 'NBFrame geometryinfo width is positive' );
    ok ( $geometry[1] > 0, 'NBFrame geometryinfo height is positive' );
    my $geometry_scalar = $nb->geometryinfo;
    is_deeply ( $geometry_scalar, \@geometry, 'NBFrame geometryinfo scalar returns arrayref' );
    my $tab_one = $nb->{_pages}{one}{tab};
    my $tab_two = $nb->{_pages}{two}{tab};
    is ( $nb->identify ( $tab_one->x + 1, $tab_one->y + 1 ),
        'one', 'NBFrame identify finds normal tab' );
    is ( $nb->identify ( -100, -100 ), undef, 'NBFrame identify outside tabs returns undef' );
    is ( $nb->identify ( $tab_two->x + 1, $tab_two->y + 1 ),
        'two', 'NBFrame identify locates second tab' );

    $nb->activate      ('one');
    $nb->pageconfigure ( 'two', -state => 'disabled' );
    is ( $nb->identify ( $tab_two->x + 1, $tab_two->y + 1 ),
        undef, 'NBFrame identify ignores disabled tab' );
    ok        ( !eval { $nb->delete ('missing'); 1 }, 'NBFrame delete missing tab errors' );
    like      ( $@, qr/Unknown tab "missing"/, 'NBFrame delete missing error text' );
    is        ( $nb->delete ('one'),  undef, 'NBFrame delete returns undef' );
    is        ( $nb->info ('active'), undef, 'NBFrame delete clears active page' );
    is        ( $nb->info ('focus'),  undef, 'NBFrame delete clears focus page' );
    is        ( $nb->delete ('two'),  undef, 'NBFrame delete final tab returns undef' );
    is_deeply ( [ $nb->info ('pages') ], [], 'NBFrame info pages empty list' );
    $nb->destroy;
}

# 2. NoteBook public method return/query and page_widget contracts.
{
    my $nb = $mw->NoteBook;
    $nb->pack;
    $mw->update;

    is ( ref( $nb->configure ( -tabpadx => 4 ) ),
        'ARRAY', 'NoteBook configure setter returns arrayref in scalar context' );
    my @configure_result = $nb->configure ( -tabpadx => 4 );
    is ( scalar(@configure_result), 0, 'NoteBook configure setter returns empty list' );

    my $page_one = $nb->add ( 'one', -label => 'One' );
    my $page_two = $nb->add (
        'two',
        -label      => 'Two',
        -underline  => 1,
        -anchor     => 'w',
        -justify    => 'left',
        -wraplength => 60,
    );
    is ( $nb->raised,          undef, 'NoteBook raised is undef before raise' );
    is ( $nb->info ('active'), undef, 'NoteBook info active undef before activate' );
    is ( $nb->info ('focus'),  undef, 'NoteBook info focus undef before focus' );
    is_deeply ( [ $nb->info ('pages') ], [ 'one', 'two' ], 'NoteBook info pages list' );
    my $pages_scalar = $nb->info ('pages');
    is_deeply ( $pages_scalar, [ 'one', 'two' ], 'NoteBook info pages scalar arrayref' );

    is ( $nb->pagecget ( 'one', '-label' ),      'One',    'NoteBook pagecget label' );
    is ( $nb->pagecget ( 'one', '-state' ),      'normal', 'NoteBook pagecget state' );
    is ( $nb->pagecget ( 'one', '-underline' ),  -1,       'NoteBook pagecget underline default' );
    is ( $nb->pagecget ( 'one', '-anchor' ),     'center', 'NoteBook pagecget anchor default' );
    is ( $nb->pagecget ( 'one', '-justify' ),    'center', 'NoteBook pagecget justify default' );
    is ( $nb->pagecget ( 'one', '-wraplength' ), 0,        'NoteBook pagecget wraplength default' );
    is ( $nb->pagecget ( 'one', '-bitmap' ),     undef,    'NoteBook pagecget bitmap default' );
    is ( $nb->pagecget ( 'one', '-image' ),      '',       'NoteBook pagecget image default' );
    is ( $nb->pagecget ( 'two', '-underline' ),  1,   'NoteBook pagecget configured underline' );
    is ( $nb->pagecget ( 'two', '-anchor' ),     'w', 'NoteBook pagecget configured anchor' );
    ok (
        !eval { $nb->pagecget ( 'one', '-nosuch' ); 1 },
        'NoteBook pagecget unknown option errors'
    );
    like ( $@, qr/unknown option "-nosuch"/, 'NoteBook pagecget unknown error text' );

    is ( $nb->pageconfigure ( 'one', '-label' ),
        undef, 'NoteBook pageconfigure single option returns undef' );
    is ( $nb->pageconfigure ('one'), 0, 'NoteBook pageconfigure without options returns false' );
    is ( $nb->pageconfigure ('missing'), '', 'NoteBook pageconfigure missing returns empty' );
    is ( $nb->pageconfigure ( 'one', -label => 'Uno' ),
        undef, 'NoteBook pageconfigure setter returns undef' );
    is ( $nb->pagecget ( 'one', '-label' ), 'Uno', 'NoteBook pageconfigure updates label' );
    $nb->pageconfigure ( 'one', -state => 'disabled', -underline => 2 );
    is ( $nb->pagecget ( 'one', '-state' ), 'disabled', 'NoteBook pageconfigure updates state' );
    is ( $nb->pagecget ( 'one', '-underline' ), 2, 'NoteBook pageconfigure updates underline' );
    is ( $nb->pageconfigure ( 'one', -state => 'normal' ),
        undef, 'NoteBook pageconfigure state restore returns undef' );

    my $create_hits = 0;
    my $raise_hits  = 0;
    $nb->pageconfigure ( 'two', -createcmd => sub { $create_hits++ } );
    $nb->pageconfigure ( 'two', -raisecmd  => sub { $raise_hits++ } );
    my $create_cb = $nb->pagecget ( 'two', '-createcmd' );
    is ( ref($create_cb), 'Tk86::Callback', 'NoteBook pagecget createcmd wraps Callback' );
    my $raise_cb = $nb->pagecget ( 'two', '-raisecmd' );
    is ( ref($raise_cb), 'Tk86::Callback', 'NoteBook pagecget raisecmd wraps Callback' );

    is ( $nb->focus ('two'),      undef, 'NoteBook focus setter returns undef' );
    is ( $nb->info ('focus'),     'two', 'NoteBook focus updates focus' );
    is ( $nb->raised,             undef, 'NoteBook focus does not raise a page' );
    is ( $nb->activate ('two'),   undef, 'NoteBook activate returns undef' );
    is ( $nb->info ('active'),    'two', 'NoteBook activate updates active' );
    is ( $nb->info ('focus'),     'two', 'NoteBook activate updates focus' );
    is ( $nb->raised,             undef, 'NoteBook activate does not change raised' );
    is ( $nb->info ('focusnext'), 'one', 'NoteBook info focusnext wraps' );
    is ( $nb->info ('focusprev'), 'one', 'NoteBook info focusprev wraps' );
    is ( $nb->focus (''),         undef, 'NoteBook focus clear returns undef' );
    is ( $nb->info ('focus'),     undef, 'NoteBook focus clear updates focus' );
    is ( $nb->activate (''),      undef, 'NoteBook activate clear returns undef' );
    is ( $nb->info ('active'),    undef, 'NoteBook activate clear updates active' );

    my $raise_result = $nb->raise ('two');
    is ( $raise_result,        0,     'NoteBook raise returns last callback result' );
    is ( $nb->raised,          'two', 'NoteBook raise sets raised page' );
    is ( $nb->info ('active'), 'two', 'NoteBook raise sets info active' );
    is ( $nb->info ('focus'),  'two', 'NoteBook raise sets info focus' );
    is ( $create_hits,         1,     'NoteBook createcmd runs once' );
    is ( $raise_hits,          1,     'NoteBook raisecmd runs on raise' );
    $nb->raise ('two');
    is ( $create_hits, 1, 'NoteBook createcmd does not run twice' );
    is ( $raise_hits,  2, 'NoteBook raisecmd runs again' );
    is ( $nb->pagecget ( 'two', '-createcmd' ),
        undef, 'NoteBook createcmd is cleared after first raise' );
    is ( $nb->raise ('two'), 2, 'NoteBook raise returns callback result again' );

    is ( $nb->page_widget ('one'), $page_one, 'NoteBook page_widget getter' );
    is ( scalar $nb->page_widget,  2,         'NoteBook page_widget scalar count' );
    my @widgets = $nb->page_widget;
    is ( scalar(@widgets), 2, 'NoteBook page_widget list count' );
    is ( $nb->page_widget ( 'alias', $page_one ),
        $page_one, 'NoteBook page_widget setter returns widget' );
    is ( $nb->page_widget ('alias'), $page_one, 'NoteBook page_widget alias getter' );
    is ( $nb->page_widget ( 'alias', undef ),
        $page_one, 'NoteBook page_widget delete returns old widget' );
    is ( $nb->page_widget ('alias'), undef, 'NoteBook page_widget alias removed' );
    is_deeply (
        [ $nb->pages ],
        [ 'one', 'two' ],
        'NoteBook page_widget alias does not alter pages'
    );

    is ( $nb->delete ('one'), '',    'NoteBook delete returns empty string' );
    is ( $nb->raised,         'two', 'NoteBook delete non-active keeps raised page' );
    my $destroyed = $page_two;
    is ( $nb->delete ( 'two', 1 ), '',    'NoteBook delete destroy returns empty string' );
    is ( $nb->raised,              undef, 'NoteBook delete active clears raised page' );
    is_deeply ( [ $nb->pages ], [], 'NoteBook pages empty after deleting all' );
    my @warnings;
    {
        local $SIG{__WARN__} = sub { push @warnings, @_ };
        is ( $nb->delete ('missing'), 1, 'NoteBook delete missing returns true after warning' );
    }
    like ( join( '', @warnings ), qr/page missing does not exist/,
        'NoteBook delete missing warns' );
    $nb->destroy;
}

# 3. LabFrame labelside/style return contracts and default label subwidget.
{
    my $frame = $mw->LabFrame;
    $frame->pack;
    $mw->update;
    isa_ok ( $frame->Subwidget ('label'),
        'Tk86::Label', 'LabFrame creates label subwidget by default' );
    is ( $frame->cget ('-label'), '',          'LabFrame default label is empty' );
    is ( $frame->labelside,       'acrosstop', 'LabFrame labelside default' );
    my $label_row = $frame->configure ('-label');
    is ( $label_row->[0], '-label', 'LabFrame label row option' );
    is ( $label_row->[1], 'label',  'LabFrame label row db name' );
    is ( $label_row->[2], 'Label',  'LabFrame label row class name' );
    is ( $label_row->[4], '',       'LabFrame label row current empty' );

    is ( ref( $frame->configure ( -label => 'Group' ) ),
        'ARRAY', 'LabFrame configure setter returns arrayref in scalar context' );
    my @configure_result = $frame->configure ( -label => 'Group2' );
    is ( scalar(@configure_result), 0,        'LabFrame configure setter returns empty list' );
    is ( $frame->cget ('-label'),   'Group2', 'LabFrame configure updates label' );
    is ( $frame->labelside ('top'), 'pack',   'LabFrame labelside top returns pack' );
    is ( $frame->labelside, 'acrosstop',
        'LabFrame direct labelside setter leaves configured getter' );
    is ( $frame->cget ('-labelside'),
        'acrosstop', 'LabFrame direct labelside setter leaves cget value' );
    is ( ref( $frame->configure ( -labelside => 'top' ) ),
        'ARRAY', 'LabFrame configure labelside setter returns arrayref' );
    is ( $frame->labelside,               'top',  'LabFrame configure updates labelside getter' );
    is ( $frame->cget ('-labelside'),     'top',  'LabFrame configure updates labelside cget' );
    is ( $frame->labelside ('acrosstop'), 'form', 'LabFrame labelside acrosstop returns form' );
    is ( $frame->labelside ('bottom'),    'pack', 'LabFrame labelside bottom returns pack' );
    is ( $frame->labelside ('left'),      'pack', 'LabFrame labelside left returns pack' );
    is ( $frame->labelside ('right'),     'pack', 'LabFrame labelside right returns pack' );
    ok ( !eval { $frame->labelside ('bogus'); 1 }, 'LabFrame labelside invalid side errors' );
    like (
        $@,
        qr/bad side "bogus": must be top, bottom, left, or right/,
        'LabFrame labelside invalid side error text'
    );
    is ( $frame->cget ('-nosuch'), undef,   'LabFrame cget unknown returns undef' );
    is ( $frame->label ('Again'),  'Again', 'LabFrame label extension setter' );
    is ( $frame->label,            'Again', 'LabFrame label extension getter' );
    is ( $frame->label ('Final'),  'Final', 'LabFrame label extension updates' );
    is ( $frame->cget ('-label'),  'Final', 'LabFrame label extension updates option' );
    $frame->labelside ('acrosstop');
    is ( $frame->Subwidget ('label')->manager,
        'place', 'LabFrame direct labelside restores placement' );
    $frame->destroy;
}

# 4. DialogBox Tk 8.4 title/background, SelectButton/Exit and compatibility fields.
{
    my $dialog = $mw->DialogBox;
    is ( $dialog->cget ('-title'),      'DialogBox', 'DialogBox default title is class name' );
    is ( $dialog->title,                'DialogBox', 'DialogBox default wm title is class name' );
    is ( $dialog->cget ('-background'), '#d9d9d9',   'DialogBox default background' );
    is ( $dialog->cget ('-foreground'), 'black',     'DialogBox default foreground' );
    my $title_row = $dialog->configure ('-title');
    is_deeply (
        $title_row,
        [ '-title', undef, undef, 'DialogBox', 'DialogBox' ],
        'DialogBox title configure row matches Tk 8.4'
    );
    my $background_row = $dialog->configure ('-background');
    is ( $background_row->[1],      'background', 'DialogBox background row db name' );
    is ( $background_row->[2],      'Background', 'DialogBox background row class name' );
    is ( $background_row->[3],      undef,        'DialogBox background row default undef' );
    is ( $background_row->[4],      '#d9d9d9',    'DialogBox background row current default' );
    is ( $dialog->cget ('-nosuch'), undef,        'DialogBox cget unknown returns undef' );
    is_deeply ( $dialog->cget ('-buttons'), ['OK'], 'DialogBox exposed buttons option' );
    is        ( $dialog->cget ('-default_button'), 'OK', 'DialogBox exposed default button' );
    is        ( $dialog->cget ('-cancel_button'),  'OK', 'DialogBox exposed single cancel button' );
    $dialog->destroy;

    my $custom = $mw->DialogBox (
        -title          => 'Choose',
        -buttons        => [ 'Yes', 'No' ],
        -default_button => 'Yes',
        -cancel_button  => 'No',
    );
    is ( $custom->cget ('-title'), 'Choose', 'DialogBox constructor title' );
    is ( $custom->configure ('-title')->[3],
        'DialogBox', 'DialogBox title row default stays class name' );
    is ( $custom->configure ('-title')->[4],
        'Choose', 'DialogBox title row current reflects title' );
    is ( ref( $custom->configure ( -title => 'Renamed' ) ),
        'ARRAY', 'DialogBox configure setter returns arrayref in scalar context' );
    my @configure_result = $custom->configure ( -title => 'Renamed2' );
    is ( scalar(@configure_result), 0,          'DialogBox configure setter returns empty list' );
    is ( $custom->cget ('-title'),  'Renamed2', 'DialogBox configure updates title' );
    is ( $custom->title,            'Renamed2', 'DialogBox configure updates wm title' );

    is ( ref( $custom->{default_button} ),
        'Tk86::Button', 'DialogBox default_button compatibility key' );
    is ( ref( $custom->{cancel_button} ),
        'Tk86::Button', 'DialogBox cancel_button compatibility key' );
    is ( $custom->{selected_button},    '',    'DialogBox selected_button initial empty' );
    is ( $custom->SelectButton ('Yes'), 'Yes', 'DialogBox SelectButton returns label' );
    is ( $custom->{selected_button},    'Yes', 'DialogBox selected_button compatibility field' );
    is ( $custom->SelectButton ('No'),  'No',  'DialogBox SelectButton updates choice' );
    is ( $custom->{selected_button},    'No',  'DialogBox selected_button updated' );
    $custom->{selected_button} = 'No';
    is ( $custom->Exit,              'Yes', 'DialogBox Exit returns default button label' );
    is ( $custom->{selected_button}, 'Yes', 'DialogBox Exit updates selected_button' );
    my $added = $custom->add ( 'Label', -text => 'body' );
    isa_ok ( $added, 'Tk86::Label', 'DialogBox add returns widget' );
    is     ( $custom->Subwidget ('label'), $added, 'DialogBox advertises added widget' );
    $custom->destroy;
}

$mw->destroy;
done_testing ();
