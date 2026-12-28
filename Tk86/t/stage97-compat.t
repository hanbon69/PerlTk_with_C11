use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Text            ();
use Tk86::ROText          ();
use Tk86::ReindexedText   ();
use Tk86::ReindexedROText ();
use Tk86::TextList        ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

sub search_labels {
    my ($widget) = @_;
    my $menu = $widget->menu;
    return unless $menu;
    my $index = $menu->index ('Search');
    return unless defined $index && $index =~ /\A\d+\z/;
    my $search = $menu->entrycget ( $index, '-menu' );
    $search = $mw->_find_widget ($search)
        if defined($search) && !ref($search);
    return unless ref($search) && $search->can ('index');
    my @labels;
    my $last = $search->index ('end');
    return unless defined $last && $last =~ /\A\d+\z/;

    for my $item ( 0 .. $last ) {
        my $label = eval { $search->entrycget ( $item, '-label' ) };
        push @labels, $label if defined $label;
    }
    return @labels;
}

# 1. ROText configure/cget return and unknown option contracts.
{
    my $ro = $mw->ROText ( -width => 30, -height => 5 );
    $ro->pack;
    $mw->update;
    isa_ok ( $ro, 'Tk86::ROText', 'ROText class' );
    is     ( $ro->cget ('-nosuch'), undef, 'ROText cget unknown option returns undef' );
    is     ( ref( $ro->configure ( -state => 'disabled' ) ),
        'ARRAY', 'ROText configure setter returns arrayref in scalar' );
    my @cfg = $ro->configure ( -state => 'normal' );
    is ( scalar(@cfg),         0,        'ROText configure setter returns empty list' );
    is ( $ro->cget ('-state'), 'normal', 'ROText configure base setter applies value' );
    my $cfg = $ro->configure ( -background => '#123456' );
    is ( ref($cfg),         'ARRAY', 'ROText background configure setter returns arrayref' );
    is ( scalar( @{$cfg} ), 0,       'ROText background configure setter arrayref is empty' );
    is ( $ro->cget ('-background'), '#123456', 'ROText configure background updates' );
    my $bg_row = $ro->configure ('-background');
    is ( $bg_row->[0], '-background', 'ROText single configure row option' );
    is ( $bg_row->[4], '#123456',     'ROText single configure row current' );
    my @unknown = eval { $ro->configure ('-nosuch') };
    ok ( !@unknown && $@,                              'ROText configure unknown getter errors' );
    ok ( !eval { $ro->configure ( -nosuch => 1 ); 1 }, 'ROText configure unknown setter errors' );
    is        ( $ro->clipEvents, 'Copy', 'ROText clipEvents returns Copy in scalar' );
    is_deeply ( [ $ro->clipEvents ], ['Copy'], 'ROText clipEvents returns Copy list' );
    $ro->destroy;
}

# 2. ROText and ReindexedROText menu prune Replace while Text keeps it.
{
    my $text = $mw->Text;
    $text->pack;
    $mw->update;
    my @text_labels = search_labels ($text);
    ok ( ( grep { $_ eq 'Replace' } @text_labels ), 'Text Search menu retains Replace entry' );

    my $ro = $mw->ROText;
    $ro->pack;
    $mw->update;
    my @ro_labels = search_labels ($ro);
    ok ( ( grep { $_ eq 'Find' } @ro_labels ),     'ROText Search menu retains Find' );
    ok ( !( grep { $_ eq 'Replace' } @ro_labels ), 'ROText Search menu removes Replace entry' );

    my $rro = $mw->ReindexedROText;
    $rro->pack;
    $mw->update;
    my @rro_labels = search_labels ($rro);
    ok ( ( grep { $_ eq 'Find' } @rro_labels ), 'ReindexedROText Search menu retains Find' );
    ok (
        !( grep { $_ eq 'Replace' } @rro_labels ),
        'ReindexedROText Search menu removes Replace entry'
    );
    is        ( $rro->clipEvents, 'Copy', 'ReindexedROText clipEvents returns Copy in scalar' );
    is_deeply ( [ $rro->clipEvents ], ['Copy'], 'ReindexedROText clipEvents returns Copy list' );
    $text->destroy;
    $ro->destroy;
    $rro->destroy;
}

# 3. ReindexedText configure/cget and custom option setter contracts.
{
    my $text = $mw->ReindexedText ( -linestart => 2 );
    $text->pack;
    $mw->update;
    isa_ok ( $text, 'Tk86::ReindexedText', 'ReindexedText class' );
    is     ( $text->cget ('-nosuch'), undef, 'ReindexedText cget unknown option returns undef' );
    is     ( ref( $text->configure ( -state => 'disabled' ) ),
        'ARRAY', 'ReindexedText base configure setter returns arrayref' );
    my @cfg = $text->configure ( -width => 35 );
    is ( scalar(@cfg),           0,  'ReindexedText base configure setter returns empty list' );
    is ( $text->cget ('-width'), 35, 'ReindexedText base configure applies width' );
    is ( $text->cget ('-state'), 'disabled', 'ReindexedText base configure applies state' );

    my $line_cfg = $text->configure ( -linestart => 3 );
    is ( ref($line_cfg),         'ARRAY', 'ReindexedText linestart setter returns arrayref' );
    is ( scalar( @{$line_cfg} ), 0,       'ReindexedText linestart setter arrayref is empty' );
    my @line_list = $text->configure ( -linestart => 2 );
    is ( scalar(@line_list),         0, 'ReindexedText linestart setter returns empty list' );
    is ( $text->cget ('-linestart'), 2, 'ReindexedText linestart setter updates value' );
    my $line_row = $text->configure ('-linestart');
    is ( ref($line_row), 'ARRAY',      'ReindexedText linestart query returns arrayref' );
    is ( $line_row->[0], '-linestart', 'ReindexedText linestart row option' );
    is ( $line_row->[1], 'lineStart',  'ReindexedText linestart row database' );
    is ( $line_row->[2], 'LineStart',  'ReindexedText linestart row class' );
    is ( $line_row->[3], 0,            'ReindexedText linestart row default' );
    is ( $line_row->[4], 2,            'ReindexedText linestart row current' );

    my $to_cb    = sub { return @_ };
    my $from_cb  = sub { return @_ };
    my $to_cfg   = $text->configure ( -toindexcmd   => $to_cb );
    my $from_cfg = $text->configure ( -fromindexcmd => $from_cb );
    is ( ref($to_cfg),           'ARRAY', 'ReindexedText toindexcmd setter returns arrayref' );
    is ( ref($from_cfg),         'ARRAY', 'ReindexedText fromindexcmd setter returns arrayref' );
    is ( scalar( @{$to_cfg} ),   0,       'ReindexedText toindexcmd setter arrayref is empty' );
    is ( scalar( @{$from_cfg} ), 0,       'ReindexedText fromindexcmd setter arrayref is empty' );
    is ( $text->cget ('-toindexcmd'),   $to_cb,   'ReindexedText toindexcmd round-trips' );
    is ( $text->cget ('-fromindexcmd'), $from_cb, 'ReindexedText fromindexcmd round-trips' );
    is ( ref( $text->configure ('-toindexcmd') ),
        'ARRAY', 'ReindexedText toindexcmd query returns arrayref' );
    is ( ref( $text->configure ('-fromindexcmd') ),
        'ARRAY', 'ReindexedText fromindexcmd query returns arrayref' );
    my $cmd_row = $text->configure ('-toindexcmd');
    is ( $cmd_row->[3], undef,  'ReindexedText toindexcmd row default' );
    is ( $cmd_row->[4], $to_cb, 'ReindexedText toindexcmd row current' );

    ok (
        !eval { $text->configure ( -nosuch => 1 ); 1 },
        'ReindexedText configure unknown setter errors'
    );
    ok (
        !eval { $text->configure ('-nosuch'); 1 },
        'ReindexedText configure unknown getter errors'
    );
    $text->destroy;
}

# 4. ReindexedROText configure and read-only option contracts.
{
    my $text = $mw->ReindexedROText ( -linestart => 1 );
    $text->pack;
    $mw->update;
    isa_ok ( $text, 'Tk86::ReindexedROText', 'ReindexedROText class' );
    is     ( $text->cget ('-nosuch'), undef, 'ReindexedROText cget unknown option returns undef' );
    my $cfg = $text->configure ( -state => 'normal' );
    is ( ref($cfg),         'ARRAY', 'ReindexedROText base configure setter returns arrayref' );
    is ( scalar( @{$cfg} ), 0,       'ReindexedROText base configure setter arrayref is empty' );
    is ( $text->cget ('-state'), 'normal', 'ReindexedROText state setter updates value' );
    my @cfg_list = $text->configure ( -state => 'disabled' );
    is ( scalar(@cfg_list),      0, 'ReindexedROText base configure setter returns empty list' );
    is ( $text->cget ('-state'), 'disabled', 'ReindexedROText state disabled restored' );

    my $line_cfg = $text->configure ( -linestart => 4 );
    is ( ref($line_cfg),         'ARRAY', 'ReindexedROText linestart setter returns arrayref' );
    is ( scalar( @{$line_cfg} ), 0,       'ReindexedROText linestart setter arrayref is empty' );
    is ( $text->cget ('-linestart'), 4,   'ReindexedROText linestart setter updates value' );
    my $line_row = $text->configure ('-linestart');
    is ( $line_row->[0],    '-linestart', 'ReindexedROText linestart row option' );
    is ( $line_row->[4],    4,            'ReindexedROText linestart row current' );
    is ( $text->clipEvents, 'Copy',       'ReindexedROText read-only clipEvents' );
    ok (
        !eval { $text->configure ( -nosuch => 1 ); 1 },
        'ReindexedROText configure unknown setter errors'
    );
    $text->destroy;
}

# 5. Inherited TextList read-only helpers after ReindexedROText alignment.
{
    my $list = $mw->TextList;
    is ( $list->clipEvents, 'Copy', 'TextList inherits read-only clipEvents' );
    is ( ref( $list->configure ( -selectmode => 'extended' ) ),
        'ARRAY', 'TextList configure setter still returns arrayref' );
    my @labels = search_labels ($list);
    ok ( !( grep { $_ eq 'Replace' } @labels ), 'TextList inherits Replace-pruned read-only menu' );
    $list->destroy;
}

$mw->destroy;
done_testing ();
