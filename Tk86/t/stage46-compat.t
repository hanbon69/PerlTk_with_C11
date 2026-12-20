use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86 ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw           = Tk86::MainWindow->new;
my $DEFAULT_FONT = '-*-Times-Medium-R-Normal--*-180-*-*-*-*-*-*';

my @dialog_meta = (
    [ '-activebackground',    'activeBackground',    'Foreground',         '#ececec',  '#ececec' ],
    [ '-activeforeground',    'activeForeground',    'Background',         'Black',    'Black' ],
    [ '-anchor',              'anchor',              'Anchor',             'center',   'center' ],
    [ '-background',          'background',          'Background',         undef,      '#d9d9d9' ],
    [ '-bitmap',              undef,                 undef,                undef,      undef ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth',        2,          2 ],
    [ '-command',             undef,                 undef,                undef,      undef ],
    [ '-compound',            'compound',            'Compound',           'none',     'none' ],
    [ '-cursor',              'cursor',              'Cursor',             '',         undef ],
    [ '-disabledforeground',  'disabledForeground',  'DisabledForeground', '#a3a3a3',  '#a3a3a3' ],
    [ '-focus',               undef,                 undef,                undef,      undef ],
    [ '-font',                'font',                'Font',       $DEFAULT_FONT,      '__FONT__' ],
    [ '-foreground',          'foreground',          'Foreground', 'black',            'black' ],
    [ '-height',              'height',              'Height',     0,                  0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-image',               undef,                 undef,                 undef,     undef ],
    [ '-justify',             'justify',             'Justify',             'center',  'left' ],
    [ '-overanchor',          undef,                 undef,                 undef,     undef ],
    [ '-padx',                'padX',                'Pad',                 1,         1 ],
    [ '-pady',                'padY',                'Pad',                 1,         1 ],
    [ '-popanchor',           undef,                 undef,                 undef,     undef ],
    [ '-popover',             undef,                 undef,                 undef,     undef ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-showcommand',         undef,                 undef,                 undef,     undef ],
    [ '-state',               'state',               'State',               'normal',  'normal' ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,         0 ],
    [ '-text',                'text',                'Text',                '',        '' ],
    [ '-textvariable',        'textVariable',        'Variable',            '',        undef ],
    [ '-title',               undef,                 undef,                 'Dialog',  'Dialog' ],
    [ '-underline',           'underline',           'Underline',           -1,        -1 ],
    [ '-width',               'width',               'Width',                0,         0 ],
    [ '-wraplength',          'wrapLength',          'WrapLength',           0,        '3i' ],
);

sub check_row_values {
    my ( $row, $spec, $label ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,  "$label $option row option" );
    is ( $row->[1], $db,      "$label $option database name" );
    is ( $row->[2], $class,   "$label $option class name" );
    is ( $row->[3], $default, "$label $option row default" );
    if ( defined($current) && $current =~ /\A__FONT__(?::(.*))?\z/ ) {
        my $font_name = defined($1) ? $1 : $default;
        is ( ref( $row->[4] ), 'Tk86::Font', "$label $option row current font object" );
        is ( $row->[4]->Name,  $font_name,   "$label $option row current font name" );
    }
    else {
        is ( $row->[4], $current, "$label $option row current" );
    }
}

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. Dialog Tk 8.4 defaults and option metadata.
{
    my $dialog = $mw->Dialog;
    isa_ok ( $dialog, 'Tk86::Dialog' );
    is ( $dialog->cget ('-activebackground'),   '#ececec',    'Dialog activebackground default' );
    is ( $dialog->cget ('-activeforeground'),   'Black',      'Dialog activeforeground default' );
    is ( $dialog->cget ('-anchor'),             'center',     'Dialog anchor default' );
    is ( $dialog->cget ('-background'),         '#d9d9d9',    'Dialog background default' );
    is ( $dialog->cget ('-bitmap'),             undef,        'Dialog bitmap default' );
    is ( $dialog->cget ('-borderwidth'),        2,            'Dialog borderwidth default' );
    is ( $dialog->cget ('-bd'),                 2,            'Dialog bd default' );
    is ( $dialog->cget ('-command'),            undef,        'Dialog command default' );
    is ( $dialog->cget ('-compound'),           'none',       'Dialog compound default' );
    is ( $dialog->cget ('-cursor'),             undef,        'Dialog cursor default' );
    is ( $dialog->cget ('-disabledforeground'), '#a3a3a3',    'Dialog disabledforeground default' );
    is ( $dialog->cget ('-focus'),              undef,        'Dialog focus default' );
    is ( ref( $dialog->cget ('-font') ),        'Tk86::Font', 'Dialog font default object' );
    is ( scalar( $dialog->cget ('-font') ),     $DEFAULT_FONT, 'Dialog font default pattern' );
    is ( $dialog->cget ('-foreground'),         'black',       'Dialog foreground default' );
    is ( $dialog->cget ('-fg'),                 'black',       'Dialog fg default' );
    is ( $dialog->cget ('-height'),             0,             'Dialog height default' );
    is ( $dialog->cget ('-highlightbackground'), '#d9d9d9', 'Dialog highlightbackground default' );
    is ( $dialog->cget ('-highlightcolor'),      'Black',   'Dialog highlightcolor default' );
    is ( $dialog->cget ('-highlightthickness'),  0,         'Dialog highlightthickness default' );
    is ( $dialog->cget ('-image'),               undef,     'Dialog image default' );
    is ( $dialog->cget ('-justify'),             'left',    'Dialog justify current default' );
    is ( $dialog->cget ('-padx'),                1,         'Dialog padx default' );
    is ( $dialog->cget ('-pady'),                1,         'Dialog pady default' );
    is ( $dialog->cget ('-relief'),              'flat',    'Dialog relief default' );
    is ( $dialog->cget ('-showcommand'),         undef,     'Dialog showcommand default' );
    is ( $dialog->cget ('-state'),               'normal',  'Dialog state default' );
    is ( $dialog->cget ('-takefocus'),           0,         'Dialog takefocus default' );
    is ( $dialog->cget ('-text'),                '',        'Dialog text default' );
    is ( $dialog->cget ('-textvariable'),        undef,     'Dialog textvariable default' );
    is ( $dialog->cget ('-title'),               'Dialog',  'Dialog title default' );
    is ( $dialog->cget ('-underline'),           -1,        'Dialog underline default' );
    is ( $dialog->cget ('-width'),                0,        'Dialog width default' );
    is ( $dialog->cget ('-wraplength'),          '3i',      'Dialog wraplength current default' );
    is_deeply ( $dialog->cget ('-buttons'), ['OK'], 'Dialog buttons default' );
    is        ( $dialog->cget ('-default_button'), 'OK',      'Dialog default_button default' );
    is        ( $dialog->cget ('-cancel_button'),  'OK',      'Dialog cancel_button default' );
    is        ( $dialog->cget ('-bg'),             '#d9d9d9', 'Dialog bg default' );
    is        ( $dialog->cget ('-overanchor'),     undef,     'Dialog overanchor default' );
    is        ( $dialog->cget ('-popanchor'),      undef,     'Dialog popanchor default' );
    is        ( $dialog->cget ('-popover'),        undef,     'Dialog popover default' );

    for my $spec (@dialog_meta) {
        my $row = $dialog->configure ( $spec->[0] );
        check_row_values ( $row, $spec, 'Dialog' );
    }
    my $font_row = $dialog->configure ('-font');
    is ( $font_row->[3],        $DEFAULT_FONT, 'Dialog font row default pattern' );
    is ( ref( $font_row->[4] ), 'Tk86::Font',  'Dialog font row current object' );
    is ( "$font_row->[4]",      $DEFAULT_FONT, 'Dialog font row current pattern' );

    my $bd_row = $dialog->configure ('-bd');
    is ( $bd_row->[0], '-borderwidth', 'Dialog bd query resolves canonical option' );
    is ( $bd_row->[1], 'borderWidth',  'Dialog bd query database name' );
    is ( $bd_row->[2], 'BorderWidth',  'Dialog bd query class name' );
    is ( $bd_row->[3], 2,              'Dialog bd query row default' );
    is ( $bd_row->[4], 2,              'Dialog bd query row current' );
    my $bg_row = $dialog->configure ('-bg');
    is ( $bg_row->[0], '-background', 'Dialog bg query resolves canonical option' );
    is ( $bg_row->[1], 'background',  'Dialog bg query database name' );
    is ( $bg_row->[2], 'Background',  'Dialog bg query class name' );
    is ( $bg_row->[3], undef,         'Dialog bg query row default' );
    is ( $bg_row->[4], '#d9d9d9',     'Dialog bg query row current' );
    my $fg_row = $dialog->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'Dialog fg row option' );
    is ( $fg_row->[1], 'foreground', 'Dialog fg row database name' );
    is ( $fg_row->[2], 'Foreground', 'Dialog fg row class name' );
    is ( $fg_row->[3], 'black',      'Dialog fg row default' );
    is ( $fg_row->[4], 'black',      'Dialog fg row current' );

    my $rows = $dialog->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Dialog configure rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Dialog configure option names are unique' );
    my $map = row_map ($dialog);
    for my $spec (@dialog_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "Dialog configure exposes $option" );
        check_row_values ( $map->{$option}, $spec, 'Dialog list' );
    }
    for my $option (qw(-bd -bg -fg -buttons -default_button -cancel_button)) {
        ok ( exists $map->{$option}, "Dialog configure exposes $option" );
    }
    is ( $map->{'-bd'}->[3], 2,         'Dialog configure list bd default' );
    is ( $map->{'-bd'}->[4], 2,         'Dialog configure list bd current' );
    is ( $map->{'-bg'}->[3], undef,     'Dialog configure list bg default' );
    is ( $map->{'-bg'}->[4], '#d9d9d9', 'Dialog configure list bg current' );
    is ( $map->{'-fg'}->[3], 'black',   'Dialog configure list fg default' );
    is ( $map->{'-fg'}->[4], 'black',   'Dialog configure list fg current' );
    $dialog->destroy;
}

# 2. Dialog constructor overrides and label delegation.
{
    my $font        = $mw->Font ( -family => 'Courier', -size => 10 );
    my $focus_entry = $mw->Entry;
    my $command     = sub { return };
    my $showcommand = sub { return };
    my $dialog      = $mw->Dialog (
        -title               => 'Choose',
        -buttons             => [ 'Yes', 'No' ],
        -default_button      => 'No',
        -cancel_button       => 'Yes',
        -command             => $command,
        -showcommand         => $showcommand,
        -focus               => $focus_entry,
        -foreground          => '#606060',
        -background          => '#707070',
        -borderwidth         => 3,
        -text                => 'Message',
        -bitmap              => 'questhead',
        -font                => $font,
        -justify             => 'center',
        -wraplength          => '2i',
        -anchor              => 'n',
        -activebackground    => '#101010',
        -activeforeground    => '#202020',
        -compound            => 'left',
        -cursor              => 'hand2',
        -disabledforeground  => '#303030',
        -height              => 40,
        -highlightbackground => '#404040',
        -highlightcolor      => '#505050',
        -highlightthickness  => 1,
        -padx                => 5,
        -pady                => 6,
        -relief              => 'ridge',
        -state               => 'disabled',
        -takefocus           => 1,
        -underline           => 2,
        -width               => 120,
    );
    is        ( $dialog->cget ('-title'), 'Choose', 'Dialog constructor title' );
    is_deeply ( $dialog->cget ('-buttons'), [ 'Yes', 'No' ], 'Dialog constructor buttons' );
    is ( $dialog->cget ('-default_button'),   'No',         'Dialog constructor default_button' );
    is ( $dialog->cget ('-cancel_button'),    'Yes',        'Dialog constructor cancel_button' );
    is ( $dialog->cget ('-command'),          $command,     'Dialog constructor command' );
    is ( $dialog->cget ('-showcommand'),      $showcommand, 'Dialog constructor showcommand' );
    is ( $dialog->cget ('-focus'),            $focus_entry, 'Dialog constructor focus' );
    is ( $dialog->cget ('-foreground'),       '#606060',    'Dialog constructor foreground' );
    is ( $dialog->cget ('-background'),       '#707070',    'Dialog constructor background' );
    is ( $dialog->cget ('-borderwidth'),      3,            'Dialog constructor borderwidth' );
    is ( $dialog->cget ('-text'),             'Message',    'Dialog constructor text' );
    is ( $dialog->cget ('-bitmap'),           'questhead',  'Dialog constructor bitmap' );
    is ( $dialog->cget ('-font')->Name,       $font->Name,  'Dialog constructor font' );
    is ( $dialog->cget ('-justify'),          'center',     'Dialog constructor justify' );
    is ( $dialog->cget ('-wraplength'),       '2i',         'Dialog constructor wraplength' );
    is ( $dialog->cget ('-anchor'),           'n',          'Dialog constructor anchor' );
    is ( $dialog->cget ('-activebackground'), '#101010',    'Dialog constructor activebackground' );
    is ( $dialog->cget ('-activeforeground'), '#202020',    'Dialog constructor activeforeground' );
    is ( $dialog->cget ('-compound'),         'left',       'Dialog constructor compound' );
    is ( $dialog->cget ('-cursor'),           'hand2',      'Dialog constructor cursor' );
    is ( $dialog->cget ('-disabledforeground'), '#303030',
        'Dialog constructor disabledforeground' );
    is ( $dialog->cget ('-height'), 40, 'Dialog constructor height' );
    is ( $dialog->cget ('-highlightbackground'),
        '#404040', 'Dialog constructor highlightbackground' );
    is ( $dialog->cget ('-highlightcolor'),     '#505050', 'Dialog constructor highlightcolor' );
    is ( $dialog->cget ('-highlightthickness'), 1,       'Dialog constructor highlightthickness' );
    is ( $dialog->cget ('-padx'),               5,       'Dialog constructor padx' );
    is ( $dialog->cget ('-pady'),               6,       'Dialog constructor pady' );
    is ( $dialog->cget ('-relief'),             'ridge', 'Dialog constructor relief' );
    is ( $dialog->cget ('-state'),              'disabled', 'Dialog constructor state' );
    is ( $dialog->cget ('-takefocus'),          1,          'Dialog constructor takefocus' );
    is ( $dialog->cget ('-underline'),          2,          'Dialog constructor underline' );
    is ( $dialog->cget ('-width'),              120,        'Dialog constructor width' );

    my $message = $dialog->Subwidget ('message');
    my $icon    = $dialog->Subwidget ('bitmap');
    isa_ok ( $message, 'Tk86::Label', 'Dialog constructor message subwidget' );
    isa_ok ( $icon,    'Tk86::Label', 'Dialog constructor icon subwidget' );
    is     ( $message->cget ('-text'),    'Message', 'Dialog constructor text reaches message' );
    is     ( $message->cget ('-justify'), 'center',  'Dialog constructor justify reaches message' );
    is ( $message->cget ('-wraplength'), '2i', 'Dialog constructor wraplength reaches message' );
    is ( $message->cget ('-anchor'),     'n',  'Dialog constructor anchor reaches message' );
    is ( $message->cget ('-activebackground'),
        '#101010', 'Dialog constructor activebackground reaches message' );
    is ( $message->cget ('-activeforeground'),
        '#202020', 'Dialog constructor activeforeground reaches message' );
    is ( $message->cget ('-compound'), 'left',  'Dialog constructor compound reaches message' );
    is ( $message->cget ('-cursor'),   'hand2', 'Dialog constructor cursor reaches message' );
    is ( $message->cget ('-disabledforeground'),
        '#303030', 'Dialog constructor disabledforeground reaches message' );
    is ( $message->cget ('-height'), 40, 'Dialog constructor height reaches message' );
    is ( $message->cget ('-highlightbackground'),
        '#404040', 'Dialog constructor highlightbackground reaches message' );
    is ( $message->cget ('-highlightcolor'),
        '#505050', 'Dialog constructor highlightcolor reaches message' );
    is ( $message->cget ('-highlightthickness'),
        1, 'Dialog constructor highlightthickness reaches message' );
    is ( $message->cget ('-padx'),      5,          'Dialog constructor padx reaches message' );
    is ( $message->cget ('-pady'),      6,          'Dialog constructor pady reaches message' );
    is ( $message->cget ('-relief'),    'ridge',    'Dialog constructor relief reaches message' );
    is ( $message->cget ('-state'),     'disabled', 'Dialog constructor state reaches message' );
    is ( $message->cget ('-takefocus'), 1,   'Dialog constructor takefocus reaches message' );
    is ( $message->cget ('-underline'), 2,   'Dialog constructor underline reaches message' );
    is ( $message->cget ('-width'),     120, 'Dialog constructor width reaches message' );
    is ( $message->cget ('-foreground'),
        '#606060', 'Dialog constructor foreground reaches message' );
    is ( $message->cget ('-background'),
        '#707070', 'Dialog constructor background reaches message' );
    is ( $icon->cget ('-bitmap'),     'questhead', 'Dialog constructor bitmap reaches icon' );
    is ( $icon->cget ('-background'), '#707070',   'Dialog constructor background reaches icon' );

    my %expected = (
        '-activebackground'    => '#101010',
        '-activeforeground'    => '#202020',
        '-anchor'              => 'n',
        '-background'          => '#707070',
        '-bitmap'              => 'questhead',
        '-borderwidth'         => 3,
        '-command'             => $command,
        '-compound'            => 'left',
        '-cursor'              => 'hand2',
        '-disabledforeground'  => '#303030',
        '-focus'               => $focus_entry,
        '-font'                => '__FONT__:' . $font->Name,
        '-foreground'          => '#606060',
        '-height'              => 40,
        '-highlightbackground' => '#404040',
        '-highlightcolor'      => '#505050',
        '-highlightthickness'  => 1,
        '-image'               => undef,
        '-justify'             => 'center',
        '-overanchor'          => undef,
        '-padx'                => 5,
        '-pady'                => 6,
        '-popanchor'           => undef,
        '-popover'             => undef,
        '-relief'              => 'ridge',
        '-showcommand'         => $showcommand,
        '-state'               => 'disabled',
        '-takefocus'           => 1,
        '-text'                => 'Message',
        '-textvariable'        => undef,
        '-title'               => 'Choose',
        '-underline'           => 2,
        '-width'               => 120,
        '-wraplength'          => '2i',
    );

    for my $spec (@dialog_meta) {
        my $option = $spec->[0];
        my $row    = $dialog->configure ($option);
        check_row_values (
            $row,
            [ $option, $spec->[1], $spec->[2], $spec->[3], $expected{$option} ],
            'Dialog constructor'
        );
    }
    is ( $dialog->configure ('-font')->[4]->Name,
        $font->Name, 'Dialog constructor font row current' );
    my $rows = $dialog->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Dialog constructor rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Dialog constructor option names are unique' );
    my $map = row_map ($dialog);
    is ( $map->{'-bd'}->[4], 3,         'Dialog constructor list bd current' );
    is ( $map->{'-bg'}->[4], '#707070', 'Dialog constructor list bg current' );
    is ( $map->{'-fg'}->[4], '#606060', 'Dialog constructor list fg current' );
    $dialog->destroy;
    $focus_entry->destroy;
}

# 3. Dialog configure updates, aliases, and icon changes.
{
    my $font    = $mw->Font  ( -family => 'Helvetica', -size => 14 );
    my $photo   = $mw->Photo ( -width => 16, -height => 16 );
    my $focus   = $mw->Entry;
    my $dialog  = $mw->Dialog ( -text => 'Start' );
    my $message = $dialog->Subwidget ('message');
    my $icon    = $dialog->Subwidget ('bitmap');

    $dialog->configure (
        -activebackground    => '#111111',
        -activeforeground    => '#222222',
        -anchor              => 's',
        -compound            => 'right',
        -cursor              => 'watch',
        -disabledforeground  => '#333333',
        -font                => $font,
        -justify             => 'right',
        -padx                => 7,
        -pady                => 8,
        -relief              => 'groove',
        -state               => 'normal',
        -takefocus           => 0,
        -text                => 'Updated',
        -underline           => 1,
        -width               => 140,
        -wraplength          => '4i',
        -highlightbackground => '#444444',
        -highlightcolor      => '#555555',
        -highlightthickness  => 2,
        -height              => 50,
        -title               => 'Renamed',
        -focus               => $focus,
    );
    is ( $dialog->cget ('-activebackground'),   '#111111', 'Dialog configure activebackground' );
    is ( $dialog->cget ('-activeforeground'),   '#222222', 'Dialog configure activeforeground' );
    is ( $dialog->cget ('-anchor'),             's',       'Dialog configure anchor' );
    is ( $dialog->cget ('-compound'),           'right',   'Dialog configure compound' );
    is ( $dialog->cget ('-cursor'),             'watch',   'Dialog configure cursor' );
    is ( $dialog->cget ('-disabledforeground'), '#333333', 'Dialog configure disabledforeground' );
    is ( $dialog->cget ('-font')->Name,         $font->Name, 'Dialog configure font' );
    is ( $dialog->cget ('-justify'),            'right',     'Dialog configure justify' );
    is ( $dialog->cget ('-padx'),               7,           'Dialog configure padx' );
    is ( $dialog->cget ('-pady'),               8,           'Dialog configure pady' );
    is ( $dialog->cget ('-relief'),             'groove',    'Dialog configure relief' );
    is ( $dialog->cget ('-state'),              'normal',    'Dialog configure state' );
    is ( $dialog->cget ('-takefocus'),          0,           'Dialog configure takefocus' );
    is ( $dialog->cget ('-text'),               'Updated',   'Dialog configure text' );
    is ( $dialog->cget ('-underline'),          1,           'Dialog configure underline' );
    is ( $dialog->cget ('-width'),              140,         'Dialog configure width' );
    is ( $dialog->cget ('-wraplength'),         '4i',        'Dialog configure wraplength' );
    is ( $dialog->cget ('-highlightbackground'), '#444444',
        'Dialog configure highlightbackground' );
    is ( $dialog->cget ('-highlightcolor'),     '#555555', 'Dialog configure highlightcolor' );
    is ( $dialog->cget ('-highlightthickness'), 2,         'Dialog configure highlightthickness' );
    is ( $dialog->cget ('-height'),             50,        'Dialog configure height' );
    is ( $dialog->cget ('-title'),              'Renamed', 'Dialog configure title' );
    is ( $dialog->cget ('-focus'),              $focus,    'Dialog configure focus' );
    is ( $message->cget ('-text'),       'Updated', 'Dialog configure text reaches message' );
    is ( $message->cget ('-justify'),    'right',   'Dialog configure justify reaches message' );
    is ( $message->cget ('-wraplength'), '4i',      'Dialog configure wraplength reaches message' );
    is ( $message->cget ('-anchor'),     's',       'Dialog configure anchor reaches message' );
    is ( $message->cget ('-font')->Name, $font->Name, 'Dialog configure font reaches message' );
    is ( $message->cget ('-state'),      'normal',    'Dialog configure state reaches message' );

    my %configured = (
        '-activebackground'    => '#111111',
        '-activeforeground'    => '#222222',
        '-anchor'              => 's',
        '-compound'            => 'right',
        '-cursor'              => 'watch',
        '-disabledforeground'  => '#333333',
        '-justify'             => 'right',
        '-padx'                => 7,
        '-pady'                => 8,
        '-relief'              => 'groove',
        '-state'               => 'normal',
        '-takefocus'           => 0,
        '-text'                => 'Updated',
        '-underline'           => 1,
        '-width'               => 140,
        '-wraplength'          => '4i',
        '-height'              => 50,
        '-highlightbackground' => '#444444',
        '-highlightcolor'      => '#555555',
        '-highlightthickness'  => 2,
        '-title'               => 'Renamed',
        '-focus'               => $focus,
    );

    for my $spec (@dialog_meta) {
        my $option = $spec->[0];
        next unless exists $configured{$option};
        my $row = $dialog->configure ($option);
        check_row_values (
            $row,
            [ $option, $spec->[1], $spec->[2], $spec->[3], $configured{$option} ],
            'Dialog configured'
        );
    }
    is ( $dialog->configure ('-font')->[4]->Name,
        $font->Name, 'Dialog configured font row current' );
    my $rows = $dialog->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Dialog configured rows all have five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Dialog configured option names are unique' );

    $dialog->configure ( -bitmap => undef );
    is ( $dialog->cget ('-bitmap'), undef, 'Dialog configure bitmap undef clears bitmap' );
    is ( $icon->cget ('-bitmap'),   undef, 'Dialog bitmap undef clears icon label' );
    $dialog->configure ( -image => $photo );
    is ( $dialog->cget ('-image'),           $photo->Name, 'Dialog configure image' );
    is ( $icon->cget ('-image'),             $photo->Name, 'Dialog configure image reaches icon' );
    is ( $dialog->configure ('-image')->[3], undef,        'Dialog image row default stays undef' );
    is ( $dialog->configure ('-image')->[4], $photo->Name, 'Dialog image row current' );
    $dialog->configure ( -image => undef );
    is ( $dialog->cget ('-image'),           undef, 'Dialog configure image undef clears image' );
    is ( $dialog->configure ('-image')->[4], undef, 'Dialog image row current undef after clear' );

    $dialog->configure ( -bd => 4, -bg => '#888888', -fg => '#999999' );
    is ( $dialog->cget ('-borderwidth'), 4, 'Dialog configure bd alias updates borderwidth' );
    is ( $dialog->cget ('-bd'),          4, 'Dialog configure bd alias cget' );
    is ( $dialog->cget ('-background'), '#888888', 'Dialog configure bg alias updates background' );
    is ( $dialog->cget ('-bg'),         '#888888', 'Dialog configure bg alias cget' );
    is ( $dialog->cget ('-foreground'), '#999999', 'Dialog configure fg alias updates foreground' );
    is ( $dialog->cget ('-fg'),         '#999999', 'Dialog configure fg alias cget' );
    is ( $message->cget ('-background'), '#888888', 'Dialog bg alias reaches message background' );
    is ( $message->cget ('-foreground'), '#999999', 'Dialog fg alias reaches message foreground' );
    is ( $icon->cget ('-background'),    '#888888', 'Dialog bg alias reaches icon background' );
    is ( $icon->cget ('-foreground'),    '#999999', 'Dialog fg alias reaches icon foreground' );
    my $map = row_map ($dialog);
    is ( $map->{'-borderwidth'}->[4], 4, 'Dialog alias-configured list borderwidth current' );
    is ( $map->{'-bd'}->[4],          4, 'Dialog alias-configured list bd current' );
    is ( $map->{'-background'}->[4], '#888888', 'Dialog alias-configured list background current' );
    is ( $map->{'-bg'}->[4],         '#888888', 'Dialog alias-configured list bg current' );
    is ( $map->{'-foreground'}->[4], '#999999', 'Dialog alias-configured list foreground current' );
    is ( $map->{'-fg'}->[4],         '#999999', 'Dialog alias-configured list fg current' );
    $rows = $dialog->configure;
    @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Dialog alias-configured rows all have five fields' );
    %seen = ();
    @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, 'Dialog alias-configured option names are unique' );

    ok ( !eval { $dialog->configure ( -text => 'x', -bogus => 1 ); 1 },
        'Dialog configure rejects unknown option' );
    like ( $@, qr/unknown option/, 'Dialog configure unknown option error' );
    ok ( !eval { $dialog->configure ( -text => 'x', -padx ); 1 },
        'Dialog configure rejects odd arguments' );
    like ( $@, qr/odd number of arguments/, 'Dialog configure odd argument error' );

    $dialog->destroy;
    $focus->destroy;
}

# 4. Dialog constructor icon variants.
{
    my $photo  = $mw->Photo  ( -width => 8, -height => 8 );
    my $dialog = $mw->Dialog ( -image => $photo );
    is ( $dialog->cget ('-image'), $photo->Name, 'Dialog constructor image cget' );
    is ( $dialog->Subwidget ('bitmap')->cget ('-image'),
        $photo->Name, 'Dialog constructor image reaches icon' );
    is ( $dialog->configure ('-image')->[4], $photo->Name, 'Dialog constructor image row current' );
    $dialog->destroy;

    my $bitmap_dialog = $mw->Dialog ( -bitmap => 'info' );
    is ( $bitmap_dialog->cget ('-bitmap'), 'info', 'Dialog constructor bitmap cget' );
    is ( $bitmap_dialog->Subwidget ('bitmap')->cget ('-bitmap'),
        'info', 'Dialog constructor bitmap reaches icon' );
    is ( $bitmap_dialog->configure ('-bitmap')->[4],
        'info', 'Dialog constructor bitmap row current' );
    $bitmap_dialog->destroy;
}

$mw->destroy;
done_testing ();
