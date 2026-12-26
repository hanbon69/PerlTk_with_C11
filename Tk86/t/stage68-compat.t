use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage68 canvas text' );

sub callback_count {
    my @commands = Tk86::splitList ( Tk86::invoke ( 'info', 'commands', '::perlCallback*' ) );
    return scalar @commands;
}

sub find_row {
    my ( $rows, $option ) = @_;
    return unless ref($rows) eq 'ARRAY';
    for my $row ( @{$rows} ) {
        return $row if ref($row) eq 'ARRAY' && defined( $row->[0] ) && $row->[0] eq $option;
    }
    return;
}

# 1. Canvas Tk 8.4 CanvasBind/CanvasFocus aliases and widget bind lifecycle.
{
    my $canvas = $mw->Canvas ( -width => 120, -height => 80 )->pack;
    $mw->update;

    is ( $canvas->CanvasBind ('<Button-1>'), undef, 'CanvasBind query empty before binding' );
    my $hits             = 0;
    my $before_callbacks = callback_count ();
    $canvas->CanvasBind ( '<Button-1>', sub { $hits++; return } );
    is ( callback_count (), $before_callbacks + 1, 'CanvasBind registers one callback' );
    my $bound = $canvas->CanvasBind ('<Button-1>');
    isa_ok ( $bound, 'Tk86::Callback', 'CanvasBind query returns Callback object' );
    $canvas->eventGenerate ( '<Button-1>', -x => 5, -y => 5 );
    $mw->update;
    is ( $hits, 1, 'CanvasBind callback runs on widget event' );
    $canvas->unbind ('<Button-1>');
    is ( $canvas->CanvasBind ('<Button-1>'), undef, 'CanvasBind query empty after unbind' );
    is ( callback_count (), $before_callbacks,      'CanvasBind unbind releases callback token' );

    ok ( $canvas->can ('CanvasFocus'), 'CanvasFocus alias exists' );
    is ( $canvas->CanvasFocus, $canvas, 'CanvasFocus returns widget' );

    my $shape = $canvas->createRectangle ( 0, 0, 20, 20, -tags => 'stage68shape' );
    is ( $canvas->type ($shape), 'rectangle', 'Canvas item type' );
    is_deeply (
        [ $canvas->coords ($shape) ],
        [ '0.0', '0.0', '20.0', '20.0' ],
        'Canvas coords list context'
    );
    is_deeply ( [ $canvas->gettags ($shape) ], ['stage68shape'], 'Canvas gettags list context' );
    is_deeply ( [ $canvas->find ( 'withtag', 'stage68shape' ) ], [$shape], 'Canvas find with tag' );

    my $tag_hits = 0;
    $canvas->tagBind ( 'stage68shape', '<Button-2>', sub { $tag_hits++; return } );
    is ( scalar( @{ [ $canvas->tagBind ('stage68shape') ] } ), 1, 'Canvas tagBind sequence list' );
    $canvas->destroy;
}

# 2. Text generic tag, mark, image, window, peer query contracts.
{
    my $text = $mw->Text ( -width => 30, -height => 6 )->pack;
    $text->insert ( '1.0', "abcdef\nghijkl" );
    $mw->update;

    $text->tagAdd       ( 'alpha', '1.0', '1.3' );
    $text->tagAdd       ( 'alpha', '2.0', '2.2' );
    $text->tagConfigure ( 'alpha', -foreground => 'red' );
    $text->tagConfigure ( 'empty', -background => 'blue' );

    my @tag_names = $text->tag ('names');
    ok ( ( grep { $_ eq 'alpha' } @tag_names ), 'Text tag names list includes alpha' );
    my $tag_names_ref = $text->tag ('names');
    is ( ref($tag_names_ref), 'ARRAY', 'Text tag names scalar returns arrayref' );
    ok ( ( grep { $_ eq 'alpha' } @{$tag_names_ref} ), 'Text tag names scalar contents' );

    my @ranges = $text->tag ( 'ranges', 'alpha' );
    is_deeply ( [@ranges], [ '1.0', '1.3', '2.0', '2.2' ], 'Text tag ranges list context' );
    my $ranges_ref = $text->tag ( 'ranges', 'alpha' );
    is_deeply ( $ranges_ref, [ '1.0', '1.3', '2.0', '2.2' ], 'Text tag ranges scalar arrayref' );
    my $empty_ranges = $text->tag ( 'ranges', 'empty' );
    ok ( !defined($empty_ranges), 'Text tag ranges empty scalar undef' );
    my @empty_ranges_list = $text->tag ( 'ranges', 'empty' );
    is_deeply ( \@empty_ranges_list, [], 'Text tag ranges empty list' );

    my @next = $text->tag ( 'nextrange', 'alpha', '1.4' );
    is_deeply ( [@next], [ '2.0', '2.2' ], 'Text tag nextrange list context' );
    my $next_ref = $text->tag ( 'nextrange', 'alpha', '1.4' );
    is_deeply ( $next_ref, [ '2.0', '2.2' ], 'Text tag nextrange scalar arrayref' );
    my @prev = $text->tag ( 'prevrange', 'alpha', '2.3' );
    is_deeply ( [@prev], [ '2.0', '2.2' ], 'Text tag prevrange list context' );
    my $prev_ref = $text->tag ( 'prevrange', 'alpha', '2.3' );
    is_deeply ( $prev_ref, [ '2.0', '2.2' ], 'Text tag prevrange scalar arrayref' );

    my $configure = $text->tag ( 'configure', 'alpha' );
    is ( ref($configure), 'ARRAY', 'Text tag configure all scalar arrayref' );
    my $foreground_row = find_row ( $configure, '-foreground' );
    ok ( defined($foreground_row), 'Text tag configure all includes foreground row' );
    is ( $foreground_row->[4], 'red', 'Text tag configure foreground row value' );
    my @configure_list = $text->tag ( 'configure', 'alpha' );
    is_deeply ( $configure_list[0], $configure->[0],
        'Text tag configure all list context starts with same row' );
    my @configure_option = $text->tag ( 'configure', 'alpha', '-foreground' );
    is ( scalar(@configure_option), 5,             'Text tag configure single option row' );
    is ( $configure_option[0],      '-foreground', 'Text tag configure single option name' );
    is ( $configure_option[4],      'red',         'Text tag configure single option value' );
    is ( $text->tag ( 'cget', 'alpha', '-foreground' ),
        'red', 'Text tag cget returns scalar value' );

    my $tag_hits = 0;
    $text->tagBind ( 'alpha', '<Button-1>', sub { $tag_hits++; return } );
    my @tag_sequences = $text->tag ( 'bind', 'alpha' );
    is_deeply ( \@tag_sequences, ['<Button-1>'], 'Text tag bind sequence list' );
    my $tag_sequences_ref = $text->tag ( 'bind', 'alpha' );
    is_deeply ( $tag_sequences_ref, ['<Button-1>'], 'Text tag bind sequence scalar arrayref' );

    my @marks = $text->mark ('names');
    ok ( ( grep { $_ eq 'insert' } @marks ),  'Text mark names list includes insert' );
    ok ( ( grep { $_ eq 'current' } @marks ), 'Text mark names list includes current' );
    my $marks_ref = $text->mark ('names');
    is ( ref($marks_ref), 'ARRAY', 'Text mark names scalar arrayref' );
    $text->markSet ( 'here', '1.1' );
    is ( $text->mark ( 'gravity', 'here' ), 'right', 'Text mark gravity default right' );
    is ( $text->mark ( 'gravity', 'here', 'left' ), '', 'Text mark gravity setter' );
    is ( $text->mark ( 'gravity', 'here' ), 'left', 'Text mark gravity updated' );
    my $next_mark = $text->mark ( 'next', 'here' );
    ok ( defined($next_mark) && length($next_mark), 'Text mark next query' );
    my $prev_mark = $text->mark ( 'previous', 'end' );
    ok ( defined($prev_mark) && length($prev_mark), 'Text mark previous query' );
    $text->markUnset ('here');
    ok ( !( grep { $_ eq 'here' } @{ [ $text->mark ('names') ] } ),
        'Text mark unset removes mark' );

    my $empty_images = $text->image ('names');
    ok ( !defined($empty_images), 'Text image names empty scalar undef' );
    my @empty_images_list = $text->image ('names');
    is_deeply ( \@empty_images_list, [], 'Text image names empty list' );
    my $photo      = $mw->Photo         ( -width => 2, -height => 2 );
    my $image_name = $text->imageCreate ( '2.0', -image => $photo->Name );
    my @images     = $text->image ('names');
    is_deeply ( [@images], [$image_name], 'Text image names list after create' );
    my $images_ref = $text->image ('names');
    is_deeply ( $images_ref, [$image_name], 'Text image names scalar arrayref' );
    $text->imageConfigure ( $image_name, -align => 'baseline' );
    my $image_configure = $text->image ( 'configure', $image_name );
    is ( ref($image_configure), 'ARRAY', 'Text image configure all scalar arrayref' );
    my $image_align_row = find_row ( $image_configure, '-align' );
    ok ( defined($image_align_row), 'Text image configure includes align row' );
    is ( $image_align_row->[4], 'baseline', 'Text image configure align value' );
    is ( $text->image ( 'cget', $image_name, '-align' ),
        'baseline', 'Text image cget returns value' );

    my $empty_windows = $text->window ('names');
    ok ( !defined($empty_windows), 'Text window names empty scalar undef' );
    my @empty_windows_list = $text->window ('names');
    is_deeply ( \@empty_windows_list, [], 'Text window names empty list' );
    my $window_widget = $mw->Label ( -text => 'window' );
    $text->windowCreate ( '3.0', -window => $window_widget->PathName );
    my ($window_name) = $text->window ('names');
    is ( $window_name, $window_widget->PathName, 'Text window create registers window path' );
    my @windows = $text->window ('names');
    is_deeply ( [@windows], [$window_name], 'Text window names list after create' );
    my $windows_ref = $text->window ('names');
    is_deeply ( $windows_ref, [$window_name], 'Text window names scalar arrayref' );
    $text->windowConfigure ( $window_name, -align => 'baseline' );
    my $window_configure = $text->window ( 'configure', $window_name );
    is ( ref($window_configure), 'ARRAY', 'Text window configure all scalar arrayref' );
    my $window_align_row = find_row ( $window_configure, '-align' );
    ok ( defined($window_align_row), 'Text window configure includes align row' );
    is ( $window_align_row->[4], 'baseline', 'Text window configure align value' );
    is ( $text->window ( 'cget', $window_name, '-align' ),
        'baseline', 'Text window cget returns value' );

    my $empty_peers = $text->peer ('names');
    ok ( !defined($empty_peers), 'Text peer names empty scalar undef' );
    my @empty_peers_list = $text->peer ('names');
    is_deeply ( \@empty_peers_list, [], 'Text peer names empty list' );
    my $peer_path    = $text->PathName . '.stage68peer';
    my $peer_created = $text->peerCreate ($peer_path);
    is ( $peer_created, $peer_path, 'Text peer create returns peer path' );
    my @peers = $text->peer ('names');
    is_deeply ( [@peers], [$peer_path], 'Text peer names list after create' );
    my $peers_ref = $text->peer ('names');
    is_deeply    ( $peers_ref, [$peer_path], 'Text peer names scalar arrayref' );
    Tk86::invoke ( 'destroy', $peer_created );

    my $xview_ref = $text->xview;
    is ( ref($xview_ref),         'ARRAY', 'Text xview query scalar arrayref' );
    is ( scalar( @{$xview_ref} ), 2,       'Text xview query two fractions' );
    my @xview_list = $text->xview;
    is ( scalar(@xview_list),          2,  'Text xview query list context' );
    is ( $text->xview ( 'moveto', 0 ), '', 'Text xview setter returns empty string' );
    is ( $text->yview ( 'moveto', 0 ), '', 'Text yview setter returns empty string' );
    my $yview_ref = $text->yview;
    is ( ref($yview_ref), 'ARRAY', 'Text yview query after setter scalar arrayref' );

    $window_widget->destroy;
    $photo->destroy;
    $text->destroy;
}

$mw->destroy;
done_testing ();
