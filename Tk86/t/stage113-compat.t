use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Frame ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage113' );

sub row_map {
    my ($widget) = @_;
    my $rows = scalar $widget->configure;
    my %map;
    for my $row ( ref($rows) eq 'ARRAY' ? @{$rows} : () ) {
        next unless ref($row) eq 'ARRAY' && @{$row} >= 5;
        $map{ $row->[0] } = $row;
    }
    return \%map;
}

# 1. Frame Default advertises, packs, and delegates arbitrary widget methods.
{
    my $frame = $mw->Frame->pack;
    my $entry = $frame->Entry ( -width => 20 )->pack;
    is ( $frame->Default ( 'entry', $entry ), $frame, 'Frame Default returns frame' );
    is ( $frame->Subwidget ('entry'),         $entry, 'Frame Default advertises default widget' );
    is ( $entry->manager, 'pack', 'Frame Default packs unmanaged default widget' );
    is (
        refaddr ( $frame->DelegateFor ('insert') ),
        refaddr ($entry),
        'Frame Default Delegates DEFAULT to default widget'
    );

    $mw->update;
    Tk86::invoke ( 'focus', '-force', $mw->PathName );
    is           ( $frame->focus, undef, 'Frame Default focus returns undef' );
    $mw->update;
    is ( $entry->focusCurrent, $entry, 'Frame Default focus reaches default widget' );

    is ( $frame->insert ( 0, 'abc' ), undef, 'Frame Default delegates Insert-like insert' );
    is ( $frame->get,                 'abc', 'Frame Default delegated get reads default widget' );
    is ( $frame->delete ( 0, 1 ),     undef, 'Frame Default delegates delete' );
    is ( $frame->get,              'bc',  'Frame Default delegated delete updates default widget' );
    is ( $frame->icursor (1),      undef, 'Frame Default delegates icursor' );
    is ( $frame->index ('insert'), 1,     'Frame Default delegated index reads cursor' );

    my $hit = 0;
    $frame->bind ( '<Button-1>', sub { $hit++; return } );
    ok ( length( Tk86::invoke ( 'bind', $entry->PathName, '<Button-1>' ) ),
        'Frame Default bind delegates to default widget' );
    ok ( !length( Tk86::invoke ( 'bind', $frame->PathName, '<Button-1>' ) ),
        'Frame Default bind leaves container unbound' );
    my $menu = $frame->menu;
    is ( ref($menu), 'Tk86::Menu', 'Frame Default menu delegates to default widget' );
    is ( $frame->selection ('clear'), undef,
        'Frame Default selection delegates to default widget' );

    my $second = $frame->Label ( -text => 'second' );
    is ( $frame->Default ( 'second', $second ), $frame,
        'Frame Default can replace default widget' );
    is ( $frame->Subwidget ('second'), $second, 'Frame Default advertises replacement' );
    is (
        refaddr ( $frame->DelegateFor ('configure') ),
        refaddr ($second),
        'Frame Default replacement updates Delegates DEFAULT'
    );

    $second->destroy;
    $entry->destroy;
    $frame->destroy;
}

# 2. Frame Default option cget/configure delegation to default widget.
{
    my $frame = $mw->Frame    ( -background => 'blue', -width => 150 )->pack;
    my $entry = $frame->Entry ( -width => 20, -background => 'yellow' )->pack;
    $entry->insert  ( 0, 'abcdef' );
    $frame->Default ( 'entry', $entry );
    $mw->update;

    is ( $frame->cget ('-width'), 20, 'Frame Default cget delegates width to default widget' );
    is ( $frame->cget ('-background'), 'blue',
        'Frame Default keeps frame background option local' );
    is ( $entry->cget ('-background'),
        'yellow', 'Frame Default frame background did not overwrite default widget' );
    is ( $frame->cget ('-foreground'),
        'Black', 'Frame Default keeps frame foreground option local' );
    is ( $frame->cget ('-state'),
        'normal', 'Frame Default cget delegates default-widget-only state option' );
    is ( $frame->cget ('-xscrollcommand'),
        undef, 'Frame Default cget delegates xscrollcommand option' );

    my $width_row = scalar $frame->configure ('-width');
    is ( ref($width_row), 'ARRAY',  'Frame Default configure width row arrayref' );
    is ( $width_row->[0], '-width', 'Frame Default configure width row option' );
    is ( $width_row->[4], 20,
        'Frame Default configure width row uses default widget current value' );
    my @width_list = $frame->configure ('-width');
    is ( scalar(@width_list), 5,  'Frame Default configure width list row five fields' );
    is ( $width_list[4],      20, 'Frame Default configure width list current value' );

    my $state_row = scalar $frame->configure ('-state');
    is ( ref($state_row), 'ARRAY',  'Frame Default configure state row arrayref' );
    is ( $state_row->[0], '-state', 'Frame Default configure state row option' );
    is ( $state_row->[4], 'normal', 'Frame Default configure state row current value' );

    my $ret = $frame->configure ( -width => 30 );
    is ( $ret,                    $frame, 'Frame Default configure width setter returns frame' );
    is ( $entry->cget ('-width'), 30,     'Frame Default configure width updates default widget' );
    is ( $frame->cget ('-width'), 30, 'Frame Default cget width follows updated default widget' );

    $frame->configure ( -state => 'disabled' );
    is ( $entry->cget ('-state'),
        'disabled', 'Frame Default configure state updates default widget' );
    is ( $frame->cget ('-state'),
        'disabled', 'Frame Default cget state follows updated default widget' );
    $frame->configure ( -state => 'normal' );

    $frame->configure ( -xscrollcommand => 'puts scrolled' );
    is (
        $frame->cget ('-xscrollcommand'),
        'puts scrolled',
        'Frame Default configure xscrollcommand updates default widget'
    );

    $frame->configure ( -background => 'green' );
    is ( $frame->cget ('-background'),
        'green', 'Frame Default configure background updates frame locally' );
    is ( $entry->cget ('-background'),
        'yellow', 'Frame Default configure background keeps default widget background' );
    is ( $frame->configure ( -background => 'red' ),
        $frame, 'Frame Default local background setter returns frame' );

    $entry->destroy;
    $frame->destroy;
}

# 3. Frame direct ConfigDelegate exposes subwidget option aliases.
{
    my $frame = $mw->Frame->pack;
    my $label = $frame->Label ( -text => 'original' );
    $frame->Advertise ( 'lab', $label );
    is ( scalar $frame->ConfigDelegate ('lab'), undef,
        'Frame ConfigDelegate returns undef scalar' );
    my @ret = $frame->ConfigDelegate ('lab');
    is ( scalar(@ret), 0, 'Frame ConfigDelegate returns empty list' );

    is ( $frame->cget ('-labText'), 'original',
        'Frame ConfigDelegate cget reads subwidget option' );
    is ( $frame->cget ('-labForeground'),
        'Black', 'Frame ConfigDelegate cget reads another subwidget option' );

    my $row = scalar $frame->configure ('-labText');
    is ( ref($row), 'ARRAY',    'Frame ConfigDelegate configure row arrayref' );
    is ( $row->[0], '-labText', 'Frame ConfigDelegate row option alias' );
    is ( $row->[1], 'text',     'Frame ConfigDelegate row database name' );
    is ( $row->[2], 'Text',     'Frame ConfigDelegate row class name' );
    is ( $row->[4], 'original', 'Frame ConfigDelegate row current value' );
    my @row_list = $frame->configure ('-labText');
    is ( scalar(@row_list), 5,          'Frame ConfigDelegate row list five fields' );
    is ( $row_list[4],      'original', 'Frame ConfigDelegate row list current value' );

    my $result = $frame->configure ( -labText => 'changed' );
    is ( $result, $frame, 'Frame ConfigDelegate configure setter returns frame' );
    is ( $label->cget ('-text'),
        'changed', 'Frame ConfigDelegate configure updates subwidget option' );
    is ( $frame->cget ('-labText'), 'changed', 'Frame ConfigDelegate cget follows update' );
    is ( scalar $frame->configure ('-labText')->[4],
        'changed', 'Frame ConfigDelegate configure row follows update' );

    $frame->configure ( -labForeground => 'red' );
    is ( $label->cget ('-foreground'),
        'red', 'Frame ConfigDelegate updates second delegated option' );
    is ( $frame->cget ('-labForeground'),
        'red', 'Frame ConfigDelegate cget second option follows update' );

    my $map = row_map ($frame);
    ok ( exists $map->{'-labText'}, 'Frame ConfigDelegate option appears in configure all rows' );
    ok ( exists $map->{'-labForeground'},
        'Frame ConfigDelegate second option appears in configure all rows' );
    is ( $map->{'-labText'}->[4],
        'changed', 'Frame ConfigDelegate all-row current value follows update' );
    my $count = grep { ref($_) eq 'ARRAY' && ( $_->[0] // '' ) eq '-labText' }
        @{ scalar $frame->configure };
    is ( $count, 1, 'Frame ConfigDelegate option appears once in configure all rows' );

    my $skipped    = $mw->Frame;
    my $skip_label = $skipped->Label ( -text => 'skip' );
    $skipped->Advertise ( 'skip', $skip_label );
    is ( scalar $skipped->ConfigDelegate ( 'skip', '-text' ),
        undef, 'Frame ConfigDelegate with skip returns undef' );
    my $skip_map = row_map ($skipped);
    ok ( !exists $skip_map->{'-skipText'}, 'Frame ConfigDelegate skip option is not exposed' );
    ok ( exists $skip_map->{'-skipForeground'},
        'Frame ConfigDelegate non-skipped option is still exposed' );

    my $missing = $mw->Frame;
    is ( scalar $missing->ConfigDelegate ('missing'),
        undef, 'Frame ConfigDelegate missing subwidget returns undef' );

    $skipped->destroy;
    $missing->destroy;
    $label->destroy;
    $frame->destroy;
}

# 4. Frame label and labelPack helper contracts remain stable with delegation.
{
    my $frame = $mw->Frame ( -label => 'Start' );
    is ( $frame->label,             'Start',   'Frame label getter' );
    is ( $frame->label ('Changed'), 'Changed', 'Frame label setter returns value' );
    is ( $frame->label,             'Changed', 'Frame label setter updates value' );
    is ( $frame->cget ('-label'),   'Changed', 'Frame cget label follows setter' );

    my $text = 'Variable';
    my $var  = $frame->labelVariable ( \$text );
    is ( ref($var),      'SCALAR',           'Frame labelVariable setter returns reference' );
    is ( refaddr ($var), refaddr ( \$text ), 'Frame labelVariable stores exact reference' );
    $frame->label ('FromVariable');
    is ( $text, 'FromVariable', 'Frame label writes through variable' );
    is ( $frame->configure ('-labelVariable')->[4],
        \$text, 'Frame configure labelVariable row current reference' );

    my @pack = $frame->labelPack ( [ -side => 'top' ] );
    ok ( scalar(@pack), 'Frame labelPack setter returns pack information list' );
    my $pack_ref = scalar $frame->labelPack;
    is        ( ref($pack_ref), 'ARRAY', 'Frame labelPack getter scalar arrayref' );
    is_deeply ( $pack_ref, [ $frame->labelPack ], 'Frame labelPack scalar matches list' );
    $frame->labelPack ( [] );
    my $label_widget = $frame->Subwidget ('label');
    ok ( !$label_widget->IsMapped, 'Frame empty labelPack unpacks label' );
    $frame->destroy;
}

$mw->destroy;
done_testing ();
