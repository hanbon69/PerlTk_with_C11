use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw   = Tk86::MainWindow->new;
my $anim = $mw->Animation;
isa_ok ( $anim, 'Tk86::Animation' );

is ( $anim->add_gif ('t/data/anim3.gif'), 3,   'add_gif loads every GIF frame' );
is ( $anim->frame_count,                  3,   'add_gif appends three frames' );
is ( scalar @{ $anim->{_frame_info} },    3,   'GIF frame metadata is parsed' );
is ( $anim->{_frame_info}[0]{delay},      100, 'GIF frame delay metadata' );
is ( $anim->{_frame_info}[0]{width},      4,   'GIF frame descriptor width' );
is ( $anim->set_image (1),                1,   'set_image selects the second frame' );
is ( $anim->next_image,                   1,   'next_image advances to the third frame' );
is ( $anim->{_frame_index},               2,   'next_image advances the frame index' );
is ( $anim->next_image,                   1,   'next_image wraps to the first frame' );
is ( $anim->{_frame_index},               0,   'next_image wraps the frame index' );

my $loaded = $mw->Animation;
is ( $loaded->load_gif ('t/data/anim3.gif'), 3, 'load_gif replaces the frame list' );
is ( $loaded->frame_count,                   3, 'load_gif reports the loaded frame count' );
is ( $loaded->load_gif ('t/data/no-such-animation.gif'), 0, 'load_gif rejects a missing file' );
is ( $loaded->frame_count, 3, 'failed load_gif keeps existing frames' );
is ( $loaded->add_gif ('t/data/no-such-animation.gif'), 0, 'add_gif rejects a missing file' );

is ( $loaded->period,  100,       'GIF frame delay sets the animation period' );
is ( $loaded->{_loop}, 'forever', 'GIF loop extension is honored' );
$loaded->set_disposal_method (1);
$loaded->set_image           (1);
is ( $loaded->{_disposal}, 1, 'disposal method remains set after frame changes' );

my $partial = $mw->Animation;
is ( $partial->load_gif ('t/data/partial.gif'), 2, 'load_gif loads partial frames' );
$partial->set_image (1);
is_deeply (
    [ $partial->get ( 0, 0 ) ],
    [ 255, 0, 0 ],
    'partial frame preserves the previous background'
);
is_deeply ( [ $partial->get ( 1, 1 ) ], [ 0, 0, 255 ],
    'partial frame overlays its changed pixels' );

$loaded->set_image (0);
my $first = $loaded->get ( 0, 0 );
$loaded->set_image (1);
my $second = $loaded->get ( 0, 0 );
isnt ( $first, $second, 'GIF frames carry distinct image data' );
is   ( $loaded->set_disposal_method (1), 1, 'disposal method is stored' );

my $manual  = $mw->Animation;
my $frame_a = $mw->Photo ( -width => 4, -height => 4 );
my $frame_b = $mw->Photo ( -width => 4, -height => 4 );
$manual->add_frame ( $frame_a, $frame_b );
is ( $manual->frame_count,    2, 'add_frame adds manual frames' );
is ( $manual->set_image (1),  1, 'set_image selects a manual frame' );
is ( $manual->prev_image,     1, 'prev_image wraps backwards' );
is ( $manual->{_frame_index}, 0, 'prev_image sets the first frame' );
is ( $manual->next_image,     1, 'next_image advances' );
is ( $manual->{_frame_index}, 1, 'next_image sets the second frame' );
$manual->fast_forward (2);
ok ( $manual->{_playing}, 'fast_forward starts playback' );
is ( $manual->{_delta}, 2, 'fast_forward stores the delta' );
$manual->pause_animation;
ok ( !$manual->{_playing}, 'pause_animation stops playback' );
$manual->set_period (50);
is ( $manual->period, 50, 'set_period updates the period' );
$manual->resume_animation (25);
ok ( $manual->{_playing}, 'resume_animation restarts playback' );
is ( $manual->period, 50, 'resume_animation keeps existing period' );
$manual->stop_animation;
ok ( !$manual->{_playing}, 'stop_animation stops playback' );
is ( $manual->{_frame_index}, 0, 'stop_animation resets to the first frame' );
$manual->clear_frames;
is ( $manual->frame_count, 0, 'clear_frames empties the frame list' );

$mw->destroy;
done_testing ();
