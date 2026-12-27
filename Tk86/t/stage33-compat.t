use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. DialogBox Tk 8.4 defaults and option metadata.
{
    my $dialog = $mw->DialogBox ( -buttons => ['OK'] );
    is        ( $dialog->cget ('-title'), 'DialogBox', 'DialogBox title default' );
    is_deeply ( $dialog->cget ('-buttons'), ['OK'], 'DialogBox buttons default' );
    is ( $dialog->cget ('-default_button'), 'OK',      'DialogBox default_button default' );
    is ( $dialog->cget ('-cancel_button'),  'OK',      'DialogBox single cancel_button default' );
    is ( $dialog->cget ('-command'),        undef,     'DialogBox command default' );
    is ( $dialog->cget ('-showcommand'),    undef,     'DialogBox showcommand default' );
    is ( $dialog->cget ('-focus'),          undef,     'DialogBox focus default' );
    is ( $dialog->cget ('-foreground'),     'black',   'DialogBox foreground default' );
    is ( $dialog->cget ('-background'),     '#d9d9d9', 'DialogBox background default' );

    my $title_row = $dialog->configure ('-title');
    is ( $title_row->[1], undef,       'DialogBox title database name' );
    is ( $title_row->[2], undef,       'DialogBox title class name' );
    is ( $title_row->[3], 'DialogBox', 'DialogBox title row default' );
    is ( $title_row->[4], 'DialogBox', 'DialogBox title row current' );

    my $buttons_row = $dialog->configure ('-buttons');
    is ( $buttons_row->[1],        'buttons', 'DialogBox buttons database name' );
    is ( $buttons_row->[2],        'Buttons', 'DialogBox buttons class name' );
    is ( ref( $buttons_row->[3] ), 'ARRAY',   'DialogBox buttons row default is arrayref' );
    is_deeply ( $buttons_row->[4], ['OK'], 'DialogBox buttons row current' );

    my $default_row = $dialog->configure ('-default_button');
    is ( $default_row->[1], 'default_button', 'DialogBox default_button database name' );
    is ( $default_row->[2], 'Default_button', 'DialogBox default_button class name' );
    is ( $default_row->[3], 'OK',             'DialogBox default_button row default' );
    is ( $default_row->[4], 'OK',             'DialogBox default_button row current' );

    my $cancel_row = $dialog->configure ('-cancel_button');
    is ( $cancel_row->[1], 'cancel_button', 'DialogBox cancel_button database name' );
    is ( $cancel_row->[2], 'Cancel_button', 'DialogBox cancel_button class name' );
    is ( $cancel_row->[3], undef,           'DialogBox cancel_button row default' );
    is ( $cancel_row->[4], 'OK',            'DialogBox single cancel_button row current' );

    my $command_row = $dialog->configure ('-command');
    is ( $command_row->[1], 'command', 'DialogBox command database name' );
    is ( $command_row->[2], 'Command', 'DialogBox command class name' );
    is ( $command_row->[3], undef,     'DialogBox command row default' );

    my $show_row = $dialog->configure ('-showcommand');
    is ( $show_row->[1], 'showCommand', 'DialogBox showcommand database name' );
    is ( $show_row->[2], 'ShowCommand', 'DialogBox showcommand class name' );

    my $focus_row = $dialog->configure ('-focus');
    is ( $focus_row->[1], 'focus', 'DialogBox focus database name' );
    is ( $focus_row->[2], 'Focus', 'DialogBox focus class name' );

    my $foreground_row = $dialog->configure ('-foreground');
    is ( $foreground_row->[1], 'foreground', 'DialogBox foreground database name' );
    is ( $foreground_row->[2], 'Foreground', 'DialogBox foreground class name' );
    is ( $foreground_row->[3], 'black',      'DialogBox foreground row default' );
    is ( $foreground_row->[4], 'black',      'DialogBox foreground row current' );

    my $background_row = $dialog->configure ('-background');
    is ( $background_row->[1], 'background', 'DialogBox background database name' );
    is ( $background_row->[2], 'Background', 'DialogBox background class name' );
    is ( $background_row->[3], undef,        'DialogBox background row default' );
    is ( $background_row->[4], '#d9d9d9',    'DialogBox background row current' );

    my $map = row_map ($dialog);
    for my $option (
        qw(-title -buttons -default_button -cancel_button -command
        -showcommand -focus -foreground -background)
        )
    {
        ok ( exists $map->{$option}, "DialogBox configure exposes $option" );
    }
    is ( $map->{'-foreground'}->[4], 'black', 'DialogBox configure list foreground value' );
    $dialog->destroy;
}

# 2. DialogBox constructor options and configure propagation.
{
    my $focus_entry  = $mw->Entry;
    my $command_hits = 0;
    my $show_hits    = 0;
    my $dialog       = $mw->DialogBox (
        -title          => 'Choose',
        -buttons        => [ 'Yes', 'No' ],
        -default_button => 'No',
        -cancel_button  => 'Yes',
        -command        => sub { $command_hits++ },
        -showcommand    => sub { $show_hits++ },
        -focus          => $focus_entry,
        -foreground     => '#112233',
        -background     => '#abcdef',
    );
    is        ( $dialog->cget ('-title'), 'Choose', 'DialogBox constructor title' );
    is_deeply ( $dialog->cget ('-buttons'), [ 'Yes', 'No' ], 'DialogBox constructor buttons' );
    is ( $dialog->cget ('-default_button'),     'No',   'DialogBox constructor default_button' );
    is ( $dialog->cget ('-cancel_button'),      'Yes',  'DialogBox constructor cancel_button' );
    is ( ref( $dialog->cget ('-command') ),     'CODE', 'DialogBox constructor command' );
    is ( ref( $dialog->cget ('-showcommand') ), 'CODE', 'DialogBox constructor showcommand' );
    is ( $dialog->cget ('-focus'),              $focus_entry, 'DialogBox constructor focus' );
    is ( $dialog->cget ('-foreground'),         '#112233',    'DialogBox constructor foreground' );
    is ( $dialog->cget ('-background'),         '#abcdef',    'DialogBox constructor background' );
    is ( $dialog->configure ('-title')->[4],    'Choose',     'DialogBox row reflects title' );
    is ( $dialog->configure ('-default_button')->[4],
        'No', 'DialogBox row reflects default_button' );
    is ( $dialog->configure ('-foreground')->[4], '#112233', 'DialogBox row reflects foreground' );
    is ( $dialog->configure ('-background')->[4], '#abcdef', 'DialogBox row reflects background' );

    my $new_focus = $mw->Entry;
    $dialog->configure (
        -title       => 'Renamed',
        -command     => sub { $command_hits += 2 },
        -showcommand => sub { $show_hits    += 2 },
        -focus       => $new_focus,
        -foreground  => '#445566',
        -background  => '#654321',
    );
    is ( $dialog->cget ('-title'),           'Renamed',  'DialogBox configure title' );
    is ( $dialog->title,                     'Renamed',  'DialogBox configure title reaches wm' );
    is ( $dialog->cget ('-focus'),           $new_focus, 'DialogBox configure focus' );
    is ( $dialog->cget ('-foreground'),      '#445566',  'DialogBox configure foreground' );
    is ( $dialog->cget ('-background'),      '#654321',  'DialogBox configure background' );
    is ( $dialog->configure ('-title')->[4], 'Renamed',  'DialogBox row reflects renamed title' );
    is ( $dialog->configure ('-focus')->[4], $new_focus, 'DialogBox row reflects new focus' );
    $dialog->destroy;
    $new_focus->destroy;
    $focus_entry->destroy;
}

# 3. MsgBox Tk 8.4 defaults and option metadata.
{
    my $box = $mw->MsgBox;
    is ( $box->cget ('-message'),    '',        'MsgBox message default' );
    is ( $box->cget ('-detail'),     '',        'MsgBox detail default' );
    is ( $box->cget ('-title'),      ' ',       'MsgBox title default' );
    is ( $box->cget ('-default'),    'ok',      'MsgBox default button default' );
    is ( $box->cget ('-icon'),       'info',    'MsgBox icon default' );
    is ( $box->cget ('-type'),       'ok',      'MsgBox type default' );
    is ( $box->cget ('-separator'),  1,         'MsgBox separator default' );
    is ( $box->cget ('-justify'),    'left',    'MsgBox justify default' );
    is ( $box->cget ('-wraplength'), '3i',      'MsgBox wraplength default' );
    is ( $box->cget ('-background'), '#d9d9d9', 'MsgBox background default' );
    is ( $box->cget ('-foreground'), '#000000', 'MsgBox foreground default' );

    my $message_row = $box->configure ('-message');
    is ( $message_row->[1], 'message', 'MsgBox message database name' );
    is ( $message_row->[2], 'Message', 'MsgBox message class name' );
    is ( $message_row->[3], '',        'MsgBox message row default' );
    is ( $message_row->[4], '',        'MsgBox message row current' );

    my $detail_row = $box->configure ('-detail');
    is ( $detail_row->[1], 'detail', 'MsgBox detail database name' );
    is ( $detail_row->[2], 'Detail', 'MsgBox detail class name' );
    is ( $detail_row->[3], '',       'MsgBox detail row default' );

    my $title_row = $box->configure ('-title');
    is ( $title_row->[1], 'title', 'MsgBox title database name' );
    is ( $title_row->[2], 'Title', 'MsgBox title class name' );
    is ( $title_row->[3], ' ',     'MsgBox title row default' );
    is ( $title_row->[4], ' ',     'MsgBox title row current' );

    my $default_row = $box->configure ('-default');
    is ( $default_row->[1], 'default', 'MsgBox default database name' );
    is ( $default_row->[2], 'Default', 'MsgBox default class name' );
    is ( $default_row->[3], '',        'MsgBox default row default' );
    is ( $default_row->[4], 'ok',      'MsgBox default row current' );

    my $icon_row = $box->configure ('-icon');
    is ( $icon_row->[1], 'icon', 'MsgBox icon database name' );
    is ( $icon_row->[2], 'Icon', 'MsgBox icon class name' );
    is ( $icon_row->[3], 'info', 'MsgBox icon row default' );
    is ( $icon_row->[4], 'info', 'MsgBox icon row current' );

    my $type_row = $box->configure ('-type');
    is ( $type_row->[1], 'type', 'MsgBox type database name' );
    is ( $type_row->[2], 'Type', 'MsgBox type class name' );
    is ( $type_row->[3], 'ok',   'MsgBox type row default' );
    is ( $type_row->[4], 'ok',   'MsgBox type row current' );

    my $separator_row = $box->configure ('-separator');
    is ( $separator_row->[1], 'separator', 'MsgBox separator database name' );
    is ( $separator_row->[2], 'Separator', 'MsgBox separator class name' );
    is ( $separator_row->[3], 1,           'MsgBox separator row default' );
    is ( $separator_row->[4], 1,           'MsgBox separator row current' );

    my $justify_row = $box->configure ('-justify');
    is ( $justify_row->[1], 'justify', 'MsgBox justify database name' );
    is ( $justify_row->[2], 'Justify', 'MsgBox justify class name' );
    is ( $justify_row->[3], 'left',    'MsgBox justify row default' );
    is ( $justify_row->[4], 'left',    'MsgBox justify row current' );

    my $wrap_row = $box->configure ('-wraplength');
    is ( $wrap_row->[1], 'wraplength', 'MsgBox wraplength database name' );
    is ( $wrap_row->[2], 'Wraplength', 'MsgBox wraplength class name' );
    is ( $wrap_row->[3], '3i',         'MsgBox wraplength row default' );
    is ( $wrap_row->[4], '3i',         'MsgBox wraplength row current' );

    my $map = row_map ($box);
    for my $option (
        qw(-message -detail -title -default -icon -type -separator
        -justify -wraplength -background -foreground)
        )
    {
        ok ( exists $map->{$option}, "MsgBox configure exposes $option" );
    }
    is ( $map->{'-message'}->[4], '',   'MsgBox configure list message value' );
    is ( $map->{'-type'}->[4],    'ok', 'MsgBox configure list type value' );
    $box->destroy;
}

# 4. MsgBox constructor options and configure propagation.
{
    my $box = $mw->MsgBox (
        -type       => 'yesno',
        -icon       => 'warning',
        -message    => 'Continue?',
        -detail     => 'More details',
        -title      => 'Confirm',
        -default    => 'no',
        -separator  => 0,
        -justify    => 'center',
        -wraplength => '4i',
        -background => '#abcdef',
        -foreground => '#123456',
    );
    is ( $box->cget ('-type'),       'yesno',        'MsgBox constructor type' );
    is ( $box->cget ('-icon'),       'warning',      'MsgBox constructor icon' );
    is ( $box->cget ('-message'),    'Continue?',    'MsgBox constructor message' );
    is ( $box->cget ('-detail'),     'More details', 'MsgBox constructor detail' );
    is ( $box->cget ('-title'),      'Confirm',      'MsgBox constructor title' );
    is ( $box->cget ('-default'),    'no',           'MsgBox constructor default' );
    is ( $box->cget ('-separator'),  0,              'MsgBox constructor separator' );
    is ( $box->cget ('-justify'),    'center',       'MsgBox constructor justify' );
    is ( $box->cget ('-wraplength'), '4i',           'MsgBox constructor wraplength' );
    is ( $box->cget ('-background'), '#abcdef',      'MsgBox constructor background' );
    is ( $box->cget ('-foreground'), '#123456',      'MsgBox constructor foreground' );
    is ( $box->configure ('-message')->[4], 'Continue?',
        'MsgBox row reflects constructor message' );
    is ( $box->configure ('-default')->[4],    'no', 'MsgBox row reflects constructor default' );
    is ( $box->configure ('-wraplength')->[4], '4i', 'MsgBox row reflects constructor wraplength' );

    $box->configure (
        -type       => 'okcancel',
        -icon       => 'error',
        -message    => 'Proceed?',
        -detail     => 'New details',
        -title      => 'Renamed',
        -default    => 'cancel',
        -separator  => 1,
        -justify    => 'right',
        -wraplength => '5i',
        -background => '#654321',
        -foreground => '#778899',
    );
    is ( $box->cget ('-type'),              'okcancel',    'MsgBox configure type' );
    is ( $box->cget ('-icon'),              'error',       'MsgBox configure icon' );
    is ( $box->cget ('-message'),           'Proceed?',    'MsgBox configure message' );
    is ( $box->cget ('-detail'),            'New details', 'MsgBox configure detail' );
    is ( $box->cget ('-title'),             'Renamed',     'MsgBox configure title' );
    is ( $box->cget ('-default'),           'cancel',      'MsgBox configure default' );
    is ( $box->cget ('-separator'),         1,             'MsgBox configure separator' );
    is ( $box->cget ('-justify'),           'right',       'MsgBox configure justify' );
    is ( $box->cget ('-wraplength'),        '5i',          'MsgBox configure wraplength' );
    is ( $box->cget ('-background'),        '#654321',     'MsgBox configure background' );
    is ( $box->cget ('-foreground'),        '#778899',     'MsgBox configure foreground' );
    is ( $box->configure ('-message')->[4], 'Proceed?', 'MsgBox row reflects configured message' );
    is ( $box->configure ('-default')->[4], 'cancel',   'MsgBox row reflects configured default' );
    $box->destroy;
}

# 5. ErrorDialog Tk 8.4 defaults, metadata, and configure propagation.
{
    my $dialog = $mw->ErrorDialog;
    is ( $dialog->cget ('-cleanupcode'),     undef, 'ErrorDialog cleanupcode default' );
    is ( $dialog->cget ('-appendtraceback'), 1,     'ErrorDialog appendtraceback default' );
    is ( $dialog->cget ('-title'),      'Stack Trace for Error', 'ErrorDialog title default' );
    is ( $dialog->cget ('-foreground'), '#000000',               'ErrorDialog foreground default' );
    is ( $dialog->cget ('-background'), '#d9d9d9',               'ErrorDialog background default' );

    my $cleanup_row = $dialog->configure ('-cleanupcode');
    is ( $cleanup_row->[1], 'cleanupcode', 'ErrorDialog cleanupcode database name' );
    is ( $cleanup_row->[2], 'Cleanupcode', 'ErrorDialog cleanupcode class name' );
    is ( $cleanup_row->[3], undef,         'ErrorDialog cleanupcode row default' );
    is ( $cleanup_row->[4], undef,         'ErrorDialog cleanupcode row current' );

    my $append_row = $dialog->configure ('-appendtraceback');
    is ( $append_row->[1], 'appendtraceback', 'ErrorDialog appendtraceback database name' );
    is ( $append_row->[2], 'Appendtraceback', 'ErrorDialog appendtraceback class name' );
    is ( $append_row->[3], 1,                 'ErrorDialog appendtraceback row default' );
    is ( $append_row->[4], 1,                 'ErrorDialog appendtraceback row current' );

    my $title_row = $dialog->configure ('-title');
    is ( $title_row->[1], 'title',                 'ErrorDialog title database name' );
    is ( $title_row->[2], 'Title',                 'ErrorDialog title class name' );
    is ( $title_row->[3], 'Stack Trace for Error', 'ErrorDialog title row default' );
    is ( $title_row->[4], 'Stack Trace for Error', 'ErrorDialog title row current' );

    my $map = row_map ($dialog);
    for my $option (qw(-cleanupcode -appendtraceback -title -foreground -background)) {
        ok ( exists $map->{$option}, "ErrorDialog configure exposes $option" );
    }
    is ( $map->{'-appendtraceback'}->[4], 1, 'ErrorDialog configure list appendtraceback value' );
    $dialog->destroy;

    my $cleanup_hits = 0;
    my $configured   = $mw->ErrorDialog (
        -cleanupcode     => sub { $cleanup_hits++ },
        -appendtraceback => 0,
        -title           => 'Custom Error',
        -foreground      => '#112233',
        -background      => '#abcdef',
    );
    is ( ref( $configured->cget ('-cleanupcode') ), 'CODE', 'ErrorDialog constructor cleanupcode' );
    is ( $configured->cget ('-appendtraceback'),    0, 'ErrorDialog constructor appendtraceback' );
    is ( $configured->cget ('-title'),      'Custom Error', 'ErrorDialog constructor title' );
    is ( $configured->cget ('-foreground'), '#112233',      'ErrorDialog constructor foreground' );
    is ( $configured->cget ('-background'), '#abcdef',      'ErrorDialog constructor background' );
    is (
        $configured->configure ('-cleanupcode')->[4],
        $configured->cget ('-cleanupcode'),
        'ErrorDialog row reflects cleanupcode'
    );
    is ( $configured->configure ('-appendtraceback')->[4],
        0, 'ErrorDialog row reflects appendtraceback' );
    is ( $configured->configure ('-title')->[4], 'Custom Error', 'ErrorDialog row reflects title' );

    $configured->configure (
        -cleanupcode     => undef,
        -appendtraceback => 1,
        -title           => 'Renamed Error',
        -foreground      => '#445566',
        -background      => '#654321',
    );
    is ( $configured->cget ('-cleanupcode'), undef, 'ErrorDialog configure clears cleanupcode' );
    is ( $configured->cget ('-appendtraceback'), 1, 'ErrorDialog configure appendtraceback' );
    is ( $configured->cget ('-title'),      'Renamed Error', 'ErrorDialog configure title' );
    is ( $configured->cget ('-foreground'), '#445566',       'ErrorDialog configure foreground' );
    is ( $configured->cget ('-background'), '#654321',       'ErrorDialog configure background' );
    is ( $configured->configure ('-cleanupcode')->[4],
        undef, 'ErrorDialog row reflects cleared cleanupcode' );
    is (
        $configured->configure ('-title')->[4],
        'Renamed Error',
        'ErrorDialog row reflects configured title'
    );
    $configured->destroy;
}

$mw->destroy;
done_testing ();
