use v5.44;
use utf8;
use Test::More;
use MIME::Base64 ();
use Tk86::MainWindow;
use Tk86            ();
use Tk86::Animation ();
use Tk86::Photo     ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $gif  = 't/data/anim3.gif';
my $anim = $mw->Animation;
isa_ok ( $anim, 'Tk86::Animation' );

# 1. Animation inherits Photo option metadata and defaults.
{
    my @meta = (
        [ '-data',    undef,     undef,     undef, undef ],
        [ '-format',  undef,     undef,     undef, undef ],
        [ '-file',    undef,     undef,     undef, undef ],
        [ '-gamma',   'gamma',   'Gamma',   1,     1 ],
        [ '-height',  undef,     undef,     0,     0 ],
        [ '-palette', 'palette', 'Palette', '',    '' ],
        [ '-width',   undef,     undef,     0,     0 ],
    );
    my $rows = $anim->configure;
    is ( scalar( @{$rows} ), 7, 'Animation configure inherits seven Image options' );
    my @bad = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, 'Animation configure rows all have five fields' );
    my %map = map { $_->[0] => $_ } @{$rows};
    for my $spec (@meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        is ( $anim->cget ($option), $current, "Animation cget $option" );
        my $row = $anim->configure ($option);
        is ( $row->[0], $option,  "Animation $option row option" );
        is ( $row->[1], $db,      "Animation $option database name" );
        is ( $row->[2], $class,   "Animation $option class name" );
        is ( $row->[3], $default, "Animation $option row default" );
        is ( $row->[4], $current, "Animation $option row current" );
        ok ( exists $map{$option}, "Animation configure exposes $option" );
    }
}

# 2. Empty Animation compatibility fields and Tk 8.4 return values.
{
    is ( $anim->frame_count, -1,        'empty Animation frame_count is -1' );
    is ( $anim->{_frames_},  undef,     'empty Animation has no _frames_ list' );
    is ( $anim->{_period_},  100,       'empty Animation _period_ default' );
    is ( $anim->{_loop_},    'forever', 'empty Animation _loop_ default' );
    is ( $anim->{_blank_},   0,         'empty Animation _blank_ default' );
    is ( $anim->{_delta_},   1,         'empty Animation _delta_ default' );
    is ( $anim->{_playing},  0,         'empty Animation _playing default' );
    ok ( !exists $anim->{_playing_}, 'empty Animation has no _playing_ marker' );
    is ( $anim->set_image (1),           undef, 'empty Animation set_image returns undef' );
    is ( $anim->next_image,              undef, 'empty Animation next_image returns undef' );
    is ( $anim->prev_image,              undef, 'empty Animation prev_image returns undef' );
    is ( $anim->set_disposal_method (1), 1,     'empty Animation set_disposal_method returns 1' );
    is ( $anim->{_blank_},               1, 'empty Animation set_disposal_method sets _blank_' );
    is ( $anim->{_disposal},             1, 'empty Animation set_disposal_method sets _disposal' );
    is ( $anim->set_disposal_method (0), 0, 'empty Animation set_disposal_method returns 0' );
    is ( $anim->{_blank_},               0, 'empty Animation set_disposal_method clears _blank_' );
    is ( $anim->{_disposal}, 0, 'empty Animation set_disposal_method clears _disposal' );
}

# 3. GIF constructor auto loading from file, data, and non-GIF paths.
{
    my $gif_anim = $mw->Animation ( -format => 'gif', -file => $gif );
    isa_ok ( $gif_anim, 'Tk86::Animation' );
    is     ( $gif_anim->frame_count, 3, 'Animation GIF constructor loads every frame' );
    my @frames = $gif_anim->frame_count;
    is ( scalar(@frames),   3, 'Animation frame_count returns frames in list context' );
    is ( ref( $frames[0] ), 'Tk86::Animation', 'Animation frame elements are Animation objects' );
    is ( scalar( @{ $gif_anim->{_frames_} } ), 3, 'Animation GIF constructor fills _frames_' );
    is ( scalar( @{ $gif_anim->{_frames} } ),  3, 'Animation GIF constructor fills _frames' );
    is ( $gif_anim->{_frame_index},            0, 'Animation GIF constructor selects first frame' );
    is ( $gif_anim->{_frame_index_},           0, 'Animation GIF constructor sets _frame_index_' );
    is ( $gif_anim->{_period},                 100,       'Animation GIF constructor period' );
    is ( $gif_anim->{_period_},                100,       'Animation GIF constructor _period_' );
    is ( $gif_anim->{_loop},                   'forever', 'Animation GIF constructor loop' );
    is ( $gif_anim->{_loop_},                  'forever', 'Animation GIF constructor _loop_' );
    is ( $gif_anim->{_blank_},                 0,         'Animation GIF constructor _blank_' );
    is ( $gif_anim->{_delta_},                 1,         'Animation GIF constructor _delta_' );
    is ( scalar( @{ $gif_anim->{_frame_info} } ), 3,
        'Animation GIF constructor parses frame info' );
    my $first_pixel  = $gif_anim->get ( 0, 0 );
    my $first_index  = $gif_anim->set_image (1);
    my $second_pixel = $gif_anim->get ( 0, 0 );
    is   ( $first_index, 1, 'Animation GIF constructor loaded frames can switch' );
    isnt ( $first_pixel, $second_pixel, 'Animation GIF constructor loads distinct frames' );

    my $format_anim = $mw->Animation ( -format => 'gif', -file => $gif );
    is ( $format_anim->cget ('-format'), undef, 'Animation GIF format option current stays undef' );
    is ( $format_anim->cget ('-file'),   undef, 'Animation GIF file option current stays undef' );

    my $plain = $mw->Animation;
    is ( $plain->frame_count, -1, 'Animation without GIF format keeps empty frame list' );
    my $file_only = $mw->Animation ( -file => $gif );
    is ( $file_only->frame_count, -1, 'Animation file without GIF format has no frames' );

    open( my $fh, '<:raw', $gif ) or die "cannot read $gif: $!";
    local $/;
    my $bytes = <$fh>;
    close($fh);
    my $b64       = MIME::Base64::encode_base64 ( $bytes, '' );
    my $data_anim = $mw->Animation ( -format => 'gif', -data => $b64 );
    is ( $data_anim->frame_count, 3,         'Animation GIF constructor loads frames from data' );
    is ( $data_anim->{_period_},  100,       'Animation GIF data constructor period' );
    is ( $data_anim->{_loop_},    'forever', 'Animation GIF data constructor loop' );

    $gif_anim->destroy;
    $format_anim->destroy;
    $plain->destroy;
    $file_only->destroy;
    $data_anim->destroy;
}

# 4. Frame navigation, wrapping, disposal, and compatibility fields.
{
    my $a = $mw->Animation ( -format => 'gif', -file => $gif );
    is ( $a->set_image (1),   1, 'Animation set_image returns selected index' );
    is ( $a->{_frame_index},  1, 'Animation set_image updates _frame_index' );
    is ( $a->{_frame_index_}, 1, 'Animation set_image updates _frame_index_' );
    is ( $a->next_image,      1, 'Animation next_image returns true' );
    is ( $a->{_frame_index},  2, 'Animation next_image advances frame' );
    is ( $a->{_frame_index_}, 2, 'Animation next_image advances _frame_index_' );
    is ( $a->next_image,      1, 'Animation next_image wraps and returns true' );
    is ( $a->{_frame_index},  0, 'Animation next_image wraps frame index' );
    is ( $a->{_frame_index_}, 0, 'Animation next_image wraps _frame_index_' );
    is ( $a->prev_image,      1, 'Animation prev_image wraps and returns true' );
    is ( $a->{_frame_index},  2, 'Animation prev_image wraps frame index' );
    is ( $a->{_frame_index_}, 2, 'Animation prev_image wraps _frame_index_' );
    is ( $a->set_image (5),   0, 'Animation set_image out of range selects first frame' );
    is ( $a->{_frame_index},  0, 'Animation out of range frame index' );
    is ( $a->{_frame_index_}, 0, 'Animation out of range _frame_index_' );

    is ( $a->_next_image ( 1, 1 ),        1,  'Animation _next_image advances in animation' );
    is ( $a->{_frame_index},              1,  'Animation _next_image updates frame index' );
    is ( $a->next_image_in_animation (1), '', 'Animation next_image_in_animation return shape' );
    is ( $a->{_frame_index},              2,  'Animation next_image_in_animation advances frame' );

    $a->{_loop}  = 2;
    $a->{_loop_} = 2;
    $a->set_image (2);
    is ( $a->_next_image ( 2, 1 ), 0, 'Animation finite loop stops beyond last frame' );
    is ( $a->{_frame_index},       2, 'Animation finite loop keeps last frame' );
    $a->{_loop}  = 'forever';
    $a->{_loop_} = 'forever';
    $a->set_image (2);
    is ( $a->_next_image ( 1, 1 ), 1, 'Animation forever loop wraps' );
    is ( $a->{_frame_index},       0, 'Animation forever loop wrapped frame' );

    is ( $a->set_disposal_method (1), 1, 'Animation set_disposal_method true' );
    is ( $a->{_blank_},               1, 'Animation set_disposal_method updates _blank_' );
    is ( $a->{_disposal},             1, 'Animation set_disposal_method updates _disposal' );
    is ( $a->set_image (1),           1, 'Animation set_image with blank mode' );
    is ( $a->set_disposal_method (0), 0, 'Animation set_disposal_method false' );
    is ( $a->{_blank_},               0, 'Animation set_disposal_method clears _blank_' );
    is ( $a->{_disposal},             0, 'Animation set_disposal_method clears _disposal' );

    is ( $a->set_period (250), $a,  'Animation set_period returns self' );
    is ( $a->{_period},        250, 'Animation set_period updates _period' );
    is ( $a->{_period_},       250, 'Animation set_period updates _period_' );
    is ( $a->period,           250, 'Animation period reflects _period_' );
    $a->destroy;
}

# 5. GIF load/append/sequence and frame list lifecycle.
{
    my $a = $mw->Animation;
    is ( $a->load_gif ($gif),           3, 'Animation load_gif loads frames' );
    is ( $a->frame_count,               3, 'Animation load_gif frame count' );
    is ( $a->add_gif ($gif),            3, 'Animation add_gif appends frames' );
    is ( $a->frame_count,               6, 'Animation add_gif frame count' );
    is ( scalar( @{ $a->{_frames_} } ), 6, 'Animation add_gif updates _frames_' );
    is ( $a->load_gif ('t/data/no-such-animation.gif'),
        0, 'Animation load_gif keeps frames on failure' );
    is ( $a->frame_count, 6, 'Animation failed load keeps frame count' );
    is ( $a->add_gif ('t/data/no-such-animation.gif'),
        0, 'Animation add_gif keeps frames on failure' );
    is ( $a->gif_sequence ( -file => $gif ), 3, 'Animation gif_sequence replaces frames' );
    is ( $a->frame_count,                    3, 'Animation gif_sequence frame count' );
    $a->_get_gif_info;
    is ( $a->{_period_}, 100,       'Animation gif_sequence sets _period_' );
    is ( $a->{_loop_},   'forever', 'Animation gif_sequence sets _loop_' );
    $a->clear_frames;
    is ( $a->frame_count,               0, 'Animation clear_frames empties frame list' );
    is ( scalar( @{ $a->{_frames_} } ), 0, 'Animation clear_frames empties _frames_' );
    $a->destroy;
}

# 6. Playback state, compatibility fields, and lifecycle.
{
    my $a     = $mw->Animation ( -format => 'gif', -file => $gif );
    my $timer = $a->start_animation (500);
    isa_ok ( $timer, 'Tk86::After', 'Animation start_animation returns After object' );
    is     ( $a->{_NextId_}, $timer, 'Animation start_animation sets _NextId_' );
    is     ( $a->{_after},   $timer, 'Animation start_animation sets _after' );
    ok     ( $a->{_playing},          'Animation start_animation sets _playing' );
    ok     ( !exists $a->{_playing_}, 'Animation start_animation leaves fast marker unset' );
    is     ( $a->{_period},       500,    'Animation start_animation updates _period' );
    is     ( $a->{_period_},      500,    'Animation start_animation updates _period_' );
    is     ( $a->pause_animation, $timer, 'Animation pause_animation returns cancelled After' );
    ok     ( !$a->{_playing}, 'Animation pause_animation clears _playing' );
    is     ( $a->{_NextId_}, undef, 'Animation pause_animation clears _NextId_' );
    is     ( $a->{_after},   undef, 'Animation pause_animation clears _after' );
    my $resumed = $a->resume_animation (250);
    isa_ok ( $resumed, 'Tk86::After', 'Animation resume_animation returns After object' );
    is     ( $a->{_NextId_}, $resumed, 'Animation resume_animation sets _NextId_' );
    ok     ( $a->{_playing}, 'Animation resume_animation restarts playback' );
    is     ( $a->{_period},      500, 'Animation resume_animation keeps existing _period' );
    is     ( $a->{_period_},     500, 'Animation resume_animation keeps existing _period_' );
    is     ( $a->stop_animation, 0,   'Animation stop_animation returns selected frame index' );
    ok     ( !$a->{_playing}, 'Animation stop_animation stops playback' );
    is     ( $a->{_frame_index},  0, 'Animation stop_animation resets _frame_index' );
    is     ( $a->{_frame_index_}, 0, 'Animation stop_animation resets _frame_index_' );

    my $ff = $a->fast_forward (2);
    isa_ok ( $ff, 'Tk86::After', 'Animation fast_forward starts and returns After object' );
    ok     ( $a->{_playing},         'Animation fast_forward starts playback' );
    ok     ( exists $a->{_playing_}, 'Animation fast_forward creates fast marker' );
    is     ( $a->{_delta},   2,   'Animation fast_forward sets _delta' );
    is     ( $a->{_delta_},  2,   'Animation fast_forward sets _delta_' );
    is     ( $a->{_NextId_}, $ff, 'Animation fast_forward sets _NextId_' );
    my $ff_off = $a->fast_forward (2);
    is ( $ff_off, $ff, 'Animation fast_forward second call pauses timer' );
    ok ( !$a->{_playing},         'Animation fast_forward second call stops playback' );
    ok ( !exists $a->{_playing_}, 'Animation fast_forward second call clears fast marker' );
    is ( $a->{_NextId_}, undef, 'Animation fast_forward second call clears _NextId_' );
    my $rev = $a->fast_reverse (-2);
    isa_ok ( $rev, 'Tk86::After', 'Animation fast_reverse delegates to fast_forward' );
    is     ( $a->{_delta},  -2, 'Animation fast_reverse sets _delta' );
    is     ( $a->{_delta_}, -2, 'Animation fast_reverse sets _delta_' );
    $a->pause_animation;
    $a->destroy;
}

$anim->destroy;
$mw->destroy;
done_testing ();
