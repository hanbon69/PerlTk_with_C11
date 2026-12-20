use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub bind_script {
    my ( $tag, $sequence ) = @_;
    my $script = eval { Tk86::invoke ( 'bind', $tag, $sequence ) };
    return defined($script) ? $script : '';
}

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

# 1. BrowseEntry Tk 8.4 defaults and option metadata.
{
    my $be = $mw->BrowseEntry;
    is ( $be->cget ('-font'),            'Helvetica -12', 'BrowseEntry font default' );
    is ( $be->cget ('-listwidth'),       undef,           'BrowseEntry listwidth default' );
    is ( $be->cget ('-listheight'),      undef,           'BrowseEntry listheight default' );
    is ( $be->cget ('-listcmd'),         undef,           'BrowseEntry listcmd default' );
    is ( $be->cget ('-autolistwidth'),   undef,           'BrowseEntry autolistwidth default' );
    is ( $be->cget ('-autolimitheight'), 0,               'BrowseEntry autolimitheight default' );
    is ( $be->cget ('-browsecmd'),       undef,           'BrowseEntry browsecmd default' );
    is ( $be->cget ('-browse2cmd'),      undef,           'BrowseEntry browse2cmd default' );
    is ( $be->cget ('-state'),           'normal',        'BrowseEntry state default' );
    is ( $be->cget ('-arrowimage'),      undef,           'BrowseEntry arrowimage default' );
    is ( $be->cget ('-variable'),        undef,           'BrowseEntry variable default' );
    is ( $be->cget ('-colorstate'),      undef,           'BrowseEntry colorstate default' );
    is ( $be->cget ('-label'),           undef,           'BrowseEntry label default' );
    is ( $be->cget ('-labelPack'),       undef,           'BrowseEntry labelPack default' );
    is ( $be->cget ('-buttontakefocus'), 1,               'BrowseEntry buttontakefocus default' );
    is ( $be->cget ('-style'),           'unix',          'BrowseEntry style default' );
    is ( $be->cget ('-labelFont'),       undef,           'BrowseEntry labelFont default' );
    is ( $be->cget ('-labelForeground'), undef,           'BrowseEntry labelForeground default' );
    is ( $be->cget ('-labelBackground'), undef,           'BrowseEntry labelBackground default' );

    my $font_row = $be->configure ('-font');
    is ( $font_row->[1], 'font',          'BrowseEntry font database name' );
    is ( $font_row->[2], 'Font',          'BrowseEntry font class name' );
    is ( $font_row->[3], undef,           'BrowseEntry font row default' );
    is ( $font_row->[4], 'Helvetica -12', 'BrowseEntry font row current' );

    my $listwidth_row = $be->configure ('-listwidth');
    is ( $listwidth_row->[1], 'listWidth', 'BrowseEntry listwidth database name' );
    is ( $listwidth_row->[2], 'ListWidth', 'BrowseEntry listwidth class name' );
    is ( $listwidth_row->[3], undef,       'BrowseEntry listwidth row default' );

    my $listheight_row = $be->configure ('-listheight');
    is ( $listheight_row->[1], 'listHeight', 'BrowseEntry listheight database name' );
    is ( $listheight_row->[2], 'ListHeight', 'BrowseEntry listheight class name' );

    my $listcmd_row = $be->configure ('-listcmd');
    is ( $listcmd_row->[1], 'listCmd', 'BrowseEntry listcmd database name' );
    is ( $listcmd_row->[2], 'ListCmd', 'BrowseEntry listcmd class name' );

    my $autowidth_row = $be->configure ('-autolistwidth');
    is ( $autowidth_row->[1], 'autoListWidth', 'BrowseEntry autolistwidth database name' );
    is ( $autowidth_row->[2], 'AutoListWidth', 'BrowseEntry autolistwidth class name' );

    my $autolimit_row = $be->configure ('-autolimitheight');
    is ( $autolimit_row->[1], 'autoLimitHeight', 'BrowseEntry autolimitheight database name' );
    is ( $autolimit_row->[2], 'AutoLimitHeight', 'BrowseEntry autolimitheight class name' );
    is ( $autolimit_row->[3], 0,                 'BrowseEntry autolimitheight row default' );
    is ( $autolimit_row->[4], 0,                 'BrowseEntry autolimitheight row current' );

    my $browse_row = $be->configure ('-browsecmd');
    is ( $browse_row->[1], 'browseCmd', 'BrowseEntry browsecmd database name' );
    is ( $browse_row->[2], 'BrowseCmd', 'BrowseEntry browsecmd class name' );

    my $browse2_row = $be->configure ('-browse2cmd');
    is ( $browse2_row->[1], 'browse2Cmd', 'BrowseEntry browse2cmd database name' );
    is ( $browse2_row->[2], 'Browse2Cmd', 'BrowseEntry browse2cmd class name' );

    my $choices_row = $be->configure ('-choices');
    is ( $choices_row->[1], 'choices', 'BrowseEntry choices database name' );
    is ( $choices_row->[2], 'Choices', 'BrowseEntry choices class name' );
    is ( $choices_row->[3], undef,     'BrowseEntry choices row default' );

    my $options_row = $be->configure ('-options');
    is ( $options_row->[0], '-options', 'BrowseEntry options alias row option' );
    is ( $options_row->[1], 'choices',  'BrowseEntry options alias database name' );
    is ( $options_row->[2], 'Choices',  'BrowseEntry options alias class name' );

    my $command_row = $be->configure ('-command');
    is ( $command_row->[0], '-command',  'BrowseEntry command alias row option' );
    is ( $command_row->[1], 'browseCmd', 'BrowseEntry command alias database name' );

    my $state_row = $be->configure ('-state');
    is ( $state_row->[1], 'state',  'BrowseEntry state database name' );
    is ( $state_row->[2], 'State',  'BrowseEntry state class name' );
    is ( $state_row->[3], 'normal', 'BrowseEntry state row default' );
    is ( $state_row->[4], 'normal', 'BrowseEntry state row current' );

    my $colorstate_row = $be->configure ('-colorstate');
    is ( $colorstate_row->[1], 'colorState', 'BrowseEntry colorstate database name' );
    is ( $colorstate_row->[2], 'ColorState', 'BrowseEntry colorstate class name' );
    is ( $colorstate_row->[3], undef,        'BrowseEntry colorstate row default' );
    is ( $colorstate_row->[4], undef,        'BrowseEntry colorstate row current' );

    my $buttontakefocus_row = $be->configure ('-buttontakefocus');
    is ( $buttontakefocus_row->[1], 'buttonTakefocus',
        'BrowseEntry buttontakefocus database name' );
    is ( $buttontakefocus_row->[2], 'ButtonTakefocus', 'BrowseEntry buttontakefocus class name' );
    is ( $buttontakefocus_row->[3], 1,                 'BrowseEntry buttontakefocus row default' );

    my $style_row = $be->configure ('-style');
    is ( $style_row->[1], 'style', 'BrowseEntry style database name' );
    is ( $style_row->[2], 'Style', 'BrowseEntry style class name' );
    is ( $style_row->[3], 'unix',  'BrowseEntry style row default' );

    my $label_row = $be->configure ('-label');
    is ( $label_row->[1], 'label', 'BrowseEntry label database name' );
    is ( $label_row->[2], 'Label', 'BrowseEntry label class name' );
    my $labelpack_row = $be->configure ('-labelPack');
    is ( $labelpack_row->[1], 'labelPack', 'BrowseEntry labelPack database name' );
    is ( $labelpack_row->[2], 'LabelPack', 'BrowseEntry labelPack class name' );
    my $labelfont_row = $be->configure ('-labelFont');
    is ( $labelfont_row->[1], 'labelFont', 'BrowseEntry labelFont database name' );
    is ( $labelfont_row->[2], 'LabelFont', 'BrowseEntry labelFont class name' );
    my $labelfg_row = $be->configure ('-labelForeground');
    is ( $labelfg_row->[1], 'labelForeground', 'BrowseEntry labelForeground database name' );
    is ( $labelfg_row->[2], 'LabelForeground', 'BrowseEntry labelForeground class name' );
    my $labelbg_row = $be->configure ('-labelBackground');
    is ( $labelbg_row->[1], 'labelBackground', 'BrowseEntry labelBackground database name' );
    is ( $labelbg_row->[2], 'LabelBackground', 'BrowseEntry labelBackground class name' );

    my $map = row_map ($be);
    for my $option (
        qw(-font -listwidth -listheight -listcmd -autolistwidth -autolimitheight
        -browsecmd -browse2cmd -choices -options -command -state -arrowimage
        -variable -colorstate -label -labelPack -buttontakefocus -style
        -labelFont -labelForeground -labelBackground)
        )
    {
        ok ( exists $map->{$option}, "BrowseEntry configure exposes $option" );
    }
    is ( $map->{'-listwidth'}->[3], undef,    'BrowseEntry configure list listwidth default' );
    is ( $map->{'-state'}->[4],     'normal', 'BrowseEntry configure list state value' );
    is ( $map->{'-buttontakefocus'}->[4], 1,  'BrowseEntry configure list buttontakefocus value' );

    is ( $be->SetBindings, $be, 'BrowseEntry SetBindings returns the widget' );
    my @tags = $be->bindtags;
    is ( scalar @tags, 4,                       'BrowseEntry bindtags have four tags' );
    is ( $tags[0],     $be->PathName,           'BrowseEntry bindtags start with widget path' );
    is ( $tags[1],     'Tk86::BrowseEntry',     'BrowseEntry bindtags include class tag' );
    is ( $tags[2],     $be->toplevel->PathName, 'BrowseEntry bindtags include toplevel path' );
    is ( $tags[3],     'all',                   'BrowseEntry bindtags end with all' );
    ok ( length( bind_script ( $be->PathName, '<1>' ) ),
        'BrowseEntry binds a frame click handler' );
    $be->destroy;
}

# 2. BrowseEntry constructor options and configure propagation.
{
    my $browse_hits = 0;
    my $browse2_index;
    my $browse2_value;
    my $be = $mw->BrowseEntry (
        -choices         => [ 'alpha', 'beta', 'gamma' ],
        -listwidth       => 90,
        -listheight      => 4,
        -listcmd         => sub { return },
        -autolistwidth   => 0,
        -autolimitheight => 0,
        -browsecmd       => sub { $browse_hits++ },
        -browse2cmd      => sub { ( $browse2_index, $browse2_value ) = @_[ 1, 2 ] },
        -state           => 'normal',
        -colorstate      => 1,
        -buttontakefocus => 0,
        -style           => 'unix',
        -label           => 'Pick',
        -labelPack       => [ -side => 'left', -anchor => 'e' ],
        -labelFont       => 'TkFixedFont',
        -labelForeground => 'red',
        -labelBackground => '#eeeeee',
        -font            => 'TkFixedFont',
    );
    is ( $be->cget ('-listwidth'),       90,       'BrowseEntry constructor listwidth' );
    is ( $be->cget ('-listheight'),      4,        'BrowseEntry constructor listheight' );
    is ( $be->cget ('-autolistwidth'),   0,        'BrowseEntry constructor autolistwidth' );
    is ( $be->cget ('-autolimitheight'), 0,        'BrowseEntry constructor autolimitheight' );
    is ( $be->cget ('-state'),           'normal', 'BrowseEntry constructor state' );
    is ( $be->cget ('-colorstate'),      1,        'BrowseEntry constructor colorstate' );
    is ( $be->cget ('-buttontakefocus'), 0,        'BrowseEntry constructor buttontakefocus' );
    is ( $be->cget ('-style'),           'unix',   'BrowseEntry constructor style' );
    is ( $be->cget ('-label'),           'Pick',   'BrowseEntry constructor label' );
    my $label_pack_info = eval {
        Tk86::invoke ( 'pack', 'info', $be->Subwidget ('entry')->Subwidget ('label')->PathName );
    } // '';
    like ( $label_pack_info, qr/-side left/,
        'BrowseEntry constructor labelPack reaches the label packer' );
    is ( $be->cget ('-labelFont'),       'TkFixedFont', 'BrowseEntry constructor labelFont' );
    is ( $be->cget ('-labelForeground'), 'red',         'BrowseEntry constructor labelForeground' );
    is ( $be->cget ('-labelBackground'), '#eeeeee',     'BrowseEntry constructor labelBackground' );
    is ( $be->cget ('-font'),            'TkFixedFont', 'BrowseEntry constructor font' );
    is (
        $be->cget ('-listwidth'),
        $be->configure ('-listwidth')->[4],
        'BrowseEntry configure row reflects listwidth'
    );
    is ( $be->Subwidget ('arrow')->cget ('-takefocus'),
        0, 'BrowseEntry constructor buttontakefocus reaches arrow' );
    my $label_widget = $be->Subwidget ('entry')->Subwidget ('label');
    is ( $label_widget->cget ('-font'), 'TkFixedFont', 'BrowseEntry label font reaches label' );
    is ( $label_widget->cget ('-foreground'), 'red', 'BrowseEntry label foreground reaches label' );
    is ( $label_widget->cget ('-background'),
        '#eeeeee', 'BrowseEntry label background reaches label' );

    $be->configure (
        -listwidth       => 120,
        -listheight      => 6,
        -autolistwidth   => 1,
        -autolimitheight => 1,
        -state           => 'readonly',
        -colorstate      => 0,
        -buttontakefocus => 1,
        -browsecmd       => sub { $browse_hits += 2 },
        -browse2cmd      => sub { ( $browse2_index, $browse2_value ) = @_[ 1, 2 ] },
    );
    is ( $be->cget ('-listwidth'),       120,        'BrowseEntry configure listwidth' );
    is ( $be->cget ('-listheight'),      6,          'BrowseEntry configure listheight' );
    is ( $be->cget ('-autolistwidth'),   1,          'BrowseEntry configure autolistwidth' );
    is ( $be->cget ('-autolimitheight'), 1,          'BrowseEntry configure autolimitheight' );
    is ( $be->cget ('-state'),           'readonly', 'BrowseEntry configure state' );
    is ( $be->cget ('-colorstate'),      0,          'BrowseEntry configure colorstate' );
    is ( $be->cget ('-buttontakefocus'), 1,          'BrowseEntry configure buttontakefocus' );
    is ( $be->Subwidget ('arrow')->cget ('-takefocus'),
        1, 'BrowseEntry configure buttontakefocus reaches arrow' );
    is ( $be->configure ('-listheight')->[4], 6, 'BrowseEntry configure row reflects listheight' );

    $be->configure ( -options => [ 'one', 'two' ] );
    is_deeply (
        $be->cget ('-choices'),
        [ 'one', 'two' ],
        'BrowseEntry options alias replaces choices'
    );
    is ( $be->size, 2, 'BrowseEntry options alias updates listbox' );
    is ( $be->configure ('-choices')->[4]->[0],
        'one', 'BrowseEntry configure row reflects choices' );

    $be->configure (
        -labelFont       => 'TkTextFont',
        -labelForeground => 'blue',
        -labelBackground => '#dddddd',
    );
    is ( $be->cget ('-labelFont'),       'TkTextFont', 'BrowseEntry configure labelFont' );
    is ( $be->cget ('-labelForeground'), 'blue',       'BrowseEntry configure labelForeground' );
    is ( $be->cget ('-labelBackground'), '#dddddd',    'BrowseEntry configure labelBackground' );
    is ( $label_widget->cget ('-font'),
        'TkTextFont', 'BrowseEntry configure label font reaches label' );
    is ( $label_widget->cget ('-foreground'),
        'blue', 'BrowseEntry configure label foreground reaches label' );
    is ( $label_widget->cget ('-background'),
        '#dddddd', 'BrowseEntry configure label background reaches label' );

    $be->configure ( -state => 'normal' );
    $be->choices   ( [ 'one', 'two', 'three' ] );
    is ( $be->LbChoose (1), 'two', 'BrowseEntry LbChoose selects a choice' );
    is ( $browse_hits,      2,     'BrowseEntry configured browsecmd runs' );
    is ( $browse2_index,    1,     'BrowseEntry configured browse2cmd receives index' );
    is ( $browse2_value,    'two', 'BrowseEntry configured browse2cmd receives value' );
    $be->destroy;
}

$mw->destroy;
done_testing ();
