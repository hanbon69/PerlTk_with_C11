use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. Pack manager subcommand dispatch and return contracts.
{
    my $master = $mw->Frame->pack;
    my $child  = $master->Label ( -text => 'pack child' )->pack ( -side => 'top' );
    $mw->update;

    is ( $child->pack ( 'configure', -side => 'left' ),
        undef, 'pack configure subcommand returns undef' );
    my %info = $child->packInfo;
    is ( $info{-side}, 'left', 'pack configure updates side' );

    my $pack_info = $child->pack ('info');
    is ( ref($pack_info), 'ARRAY', 'pack info scalar returns arrayref' );
    my %pack_hash = @{$pack_info};
    is ( $pack_hash{-in},   $master, 'pack info maps -in to master widget' );
    is ( $pack_hash{-side}, 'left',  'pack info reports side option' );
    my @pack_list = $child->pack ('info');
    is ( scalar(@pack_list), scalar( @{$pack_info} ), 'pack info list returns option list' );

    my $slaves = $master->pack ('slaves');
    is        ( ref($slaves), 'ARRAY', 'pack slaves scalar returns arrayref' );
    is_deeply ( $slaves,                      [$child], 'pack slaves returns widget objects' );
    is_deeply ( [ $master->pack ('slaves') ], [$child], 'pack slaves list context' );

    is ( $master->pack ( 'propagate', 0 ), undef, 'pack propagate setter returns undef' );
    is ( $master->pack ('propagate'),      0,     'pack propagate query reflects setter' );
    is ( $master->pack ( 'propagate', 1 ), undef, 'pack propagate re-enable returns undef' );
    is ( $master->pack ('propagate'),      1,     'pack propagate query reflects re-enable' );

    is ( $child->packConfigure,      undef, 'packConfigure no-arg query returns undef' );
    is ( $master->packPropagate (0), undef, 'packPropagate setter returns undef' );
    is ( $master->packPropagate,     0,     'packPropagate query value' );
    $master->packPropagate (1);

    is ( $child->pack ('forget'), undef,  'pack forget subcommand returns undef' );
    is ( $child->manager,         '',     'pack forget removes pack manager' );
    is ( $child->pack,            $child, 'pack placement returns widget' );
    is ( $child->manager,         'pack', 'pack placement restores pack manager' );
    is ( $child->packForget,      undef,  'packForget method returns undef' );
    is ( $child->manager,         '',     'packForget removes pack manager' );
}

# 2. Grid manager subcommand dispatch and return contracts.
{
    my $master = $mw->Frame->pack;
    my $child  = $master->Label ( -text => 'grid child' )->grid ( -row => 0, -column => 0 );
    $mw->update;

    is ( $child->grid ( 'configure', -row => 1, -column => 2 ),
        undef, 'grid configure subcommand returns undef' );
    my %info = $child->gridInfo;
    is ( $info{-row},    1, 'grid configure updates row' );
    is ( $info{-column}, 2, 'grid configure updates column' );

    my $grid_info = $child->grid ('info');
    is ( ref($grid_info), 'ARRAY', 'grid info scalar returns arrayref' );
    my %grid_hash = @{$grid_info};
    is ( $grid_hash{-in},     $master, 'grid info maps -in to master widget' );
    is ( $grid_hash{-row},    1,       'grid info reports row' );
    is ( $grid_hash{-column}, 2,       'grid info reports column' );

    my $grid_slaves = $master->grid ('slaves');
    is        ( ref($grid_slaves), 'ARRAY', 'grid slaves scalar returns arrayref' );
    is_deeply ( $grid_slaves, [$child], 'grid slaves returns widget objects' );

    my $bbox = $master->grid ('bbox');
    is ( ref($bbox),         'ARRAY', 'grid bbox scalar returns arrayref' );
    is ( scalar( @{$bbox} ), 4,       'grid bbox has four coordinates' );
    is_deeply ( $bbox, [ $master->gridBbox ], 'grid bbox matches gridBbox method' );
    my @bbox_list = $master->grid ('bbox');
    is ( scalar(@bbox_list), 4, 'grid bbox list context returns four values' );

    my $size = $master->grid ('size');
    is        ( ref($size), 'ARRAY', 'grid size scalar returns arrayref' );
    is_deeply ( $size, [ $master->gridSize ], 'grid size matches gridSize method' );
    my @size_list = $master->grid ('size');
    is ( scalar(@size_list), 2, 'grid size list context returns two values' );

    my $location = $master->grid ( 'location', 10, 10 );
    is ( ref($location), 'ARRAY', 'grid location scalar returns arrayref' );
    is_deeply (
        $location,
        [ $master->gridLocation ( 10, 10 ) ],
        'grid location matches gridLocation method'
    );
    my @location_list = $master->grid ( 'location', 10, 10 );
    is ( scalar(@location_list), 2, 'grid location list context returns two values' );

    is ( $master->grid ( 'rowconfigure', 0, -weight => 1 ),
        undef, 'grid rowconfigure setter returns undef' );
    is ( $master->grid ( 'rowconfigure', 0, '-weight' ), 1, 'grid rowconfigure option query' );
    my $row_query = $master->grid ( 'rowconfigure', 0 );
    is ( ref($row_query), 'ARRAY', 'grid rowconfigure full query returns arrayref' );
    my %row_config = @{$row_query};
    is ( $row_config{-weight}, 1, 'grid rowconfigure full query contains weight' );

    is ( $master->grid ( 'columnconfigure', 2, -weight => 2 ),
        undef, 'grid columnconfigure setter returns undef' );
    is ( $master->grid ( 'columnconfigure', 2, '-weight' ), 2,
        'grid columnconfigure option query' );
    my $column_query = $master->grid ( 'columnconfigure', 2 );
    is ( ref($column_query), 'ARRAY', 'grid columnconfigure full query returns arrayref' );
    my %column_config = @{$column_query};
    is ( $column_config{-weight}, 2, 'grid columnconfigure full query contains weight' );

    is ( $master->grid ( 'propagate', 0 ), undef, 'grid propagate setter returns undef' );
    is ( $master->grid ('propagate'),      0,     'grid propagate query reflects setter' );
    $master->grid ( 'propagate', 1 );

    is ( $child->gridConfigure,   undef, 'gridConfigure no-arg query returns undef' );
    is ( $child->grid ('remove'), undef, 'grid remove subcommand returns undef' );
    is ( $child->manager,         '',    'grid remove clears grid manager' );
    $child->grid ( -row => 0, -column => 0 );
    is ( $child->gridForget, undef, 'gridForget method returns undef' );
    is ( $child->manager,    '',    'gridForget removes grid manager' );
}

# 3. Place manager subcommand dispatch, rows, and return contracts.
{
    my $master = $mw->Frame->pack;
    my $child  = $master->Label ( -text => 'place child' )->place ( -x => 5, -y => 7 );
    $mw->update;

    is ( $child->place ( 'configure', -x => 20 ),
        undef, 'place configure subcommand returns undef' );
    my %info = $child->placeInfo;
    is ( $info{-x}, 20, 'place configure updates x' );

    my $place_info = $child->place ('info');
    is ( ref($place_info), 'ARRAY', 'place info scalar returns arrayref' );
    my %place_hash = @{$place_info};
    is ( $place_hash{-in}, $master, 'place info maps -in to master widget' );
    is ( $place_hash{-x},  20,      'place info reports x option' );

    my $place_slaves = $master->place ('slaves');
    is        ( ref($place_slaves), 'ARRAY', 'place slaves scalar returns arrayref' );
    is_deeply ( $place_slaves, [$child], 'place slaves returns widget objects' );

    my $rows = $child->placeConfigure;
    is ( ref($rows),         'ARRAY', 'placeConfigure no-arg returns row arrayref' );
    is ( scalar( @{$rows} ), 11,      'placeConfigure has eleven option rows' );
    my %row = map { $_->[0] => $_ } @{$rows};
    is_deeply (
        $row{-anchor},
        [ '-anchor', undef, undef, 'nw', 'nw' ],
        'placeConfigure anchor row'
    );
    is_deeply (
        $row{-height},
        [ '-height', undef, undef, '', undef ],
        'placeConfigure empty height row'
    );
    is_deeply (
        $row{-in},
        [ '-in', undef, undef, '', $master ],
        'placeConfigure in row maps master widget'
    );
    is ( $row{-x}->[3], '0', 'placeConfigure x default' );
    is ( $row{-x}->[4], 20,  'placeConfigure x current value' );
    my @row_list = $child->placeConfigure;
    is ( scalar(@row_list), 11, 'placeConfigure list context returns rows' );

    is ( $child->placeConfigure ( -x => 30 ), undef, 'placeConfigure setter returns undef' );
    my %updated_place = @{ $child->place ('info') };
    is ( $updated_place{-x}, 30, 'placeConfigure setter updates x' );

    is ( $child->place ('forget'), undef, 'place forget subcommand returns undef' );
    is ( $child->manager,          '',    'place forget clears place manager' );
    $child->place ( -x => 5 );
    is ( $child->placeForget, undef, 'placeForget method returns undef' );
    is ( $child->manager,     '',    'placeForget removes place manager' );
}

$mw->destroy;
done_testing ();
