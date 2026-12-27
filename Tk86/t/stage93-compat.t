use v5.44;
use Test::More;
use MIME::Base64 ();
use Tk86::MainWindow;
use Tk86::Animation ();
use Tk86::After     ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $gif = 't/data/anim3.gif';

# 1. GIF frame objects, class, and list-context frame_count contract.
{
    my $a = $mw->Animation ( -format => 'gif', -file => $gif );
    isa_ok ( $a, 'Tk86::Animation', 'Animation GIF instance' );
    is     ( $a->frame_count, 3, 'frame_count scalar' );
    my @frames = $a->frame_count;
    is ( scalar(@frames),    3,                 'frame_count list context returns frames' );
    is ( ref( $frames[0] ),  'Tk86::Animation', 'GIF frame element is Animation object' );
    is ( ref( $frames[1] ),  'Tk86::Animation', 'second GIF frame is Animation object' );
    is ( ref( $frames[2] ),  'Tk86::Animation', 'third GIF frame is Animation object' );
    is ( $frames[0]->width,  4,                 'frame keeps Photo-compatible width' );
    is ( $frames[0]->height, 4,                 'frame keeps Photo-compatible height' );
    ok ( !exists $a->{_playing_}, 'fresh Animation has no fast marker' );
    is ( $a->{_playing}, 0, 'fresh Animation _playing extension is false' );

    $a->destroy;

    open( my $fh, '<:raw', $gif ) or die "cannot read $gif: $!";
    local $/;
    my $bytes = <$fh>;
    close($fh);
    my $from_data = $mw->Animation (
        -format => 'gif',
        -data   => MIME::Base64::encode_base64 ( $bytes, '' ),
    );
    my @data_frames = $from_data->frame_count;
    is ( ref( $data_frames[0] ), 'Tk86::Animation', 'GIF data frame element is Animation object' );
    $from_data->destroy;
}

# 2. set_disposal_method return and blank value preservation.
{
    my $a = $mw->Animation;
    is ( $a->set_disposal_method,      1,  'set_disposal_method default returns 1' );
    is ( $a->{_blank_},                1,  '_blank_ default set to 1' );
    is ( $a->{_disposal},              1,  '_disposal mirrors truthy blank' );
    is ( $a->set_disposal_method (0),  0,  'set_disposal_method 0 returns 0' );
    is ( $a->{_blank_},                0,  '_blank_ set to 0' );
    is ( $a->{_disposal},              0,  '_disposal mirrors false blank' );
    is ( $a->set_disposal_method (2),  2,  'set_disposal_method preserves value 2' );
    is ( $a->{_blank_},                2,  '_blank_ preserves passed value 2' );
    is ( $a->{_disposal},              1,  '_disposal normalizes non-zero value' );
    is ( $a->set_disposal_method (''), '', 'set_disposal_method preserves empty string' );
    is ( $a->{_blank_},                '', '_blank_ preserves empty string' );
    is ( $a->{_disposal},              0,  '_disposal clears for empty string' );
    $a->destroy;
}

# 3. _next_image and next_image_in_animation boundary/return semantics.
{
    my $a = $mw->Animation ( -format => 'gif', -file => $gif );
    $a->{_loop}  = 2;
    $a->{_loop_} = 2;
    $a->set_image (0);
    is ( $a->_next_image ( 3, 1 ), 1, 'finite next equal frame count wraps like Tk 8.4' );
    is ( $a->{_frame_index_},      0, 'equal-count wrap selects first frame' );
    $a->set_image (1);
    is ( $a->_next_image ( 2, 1 ), 1, 'finite overshoot to exact count wraps' );
    is ( $a->{_frame_index_},      0, 'exact-count wrap frame index' );
    $a->set_image (2);
    is ( $a->_next_image ( 2, 1 ), 0, 'finite overshoot beyond frame count stops' );
    is ( $a->{_frame_index_},      2, 'stopped finite animation stays on last frame' );
    $a->set_image (2);
    is ( $a->_next_image ( 1, 1 ), 1, 'finite single-step past last wraps like Tk 8.4' );
    is ( $a->{_frame_index_},      0, 'finite single-step wrap frame index' );

    $a->{_loop}   = 'forever';
    $a->{_loop_}  = 'forever';
    $a->{_delta_} = 1;
    $a->set_image (0);
    is ( $a->_next_image (0), 1, 'zero delta falls back to stored _delta_' );
    is ( $a->{_frame_index_}, 1, 'zero delta uses stored delta for frame index' );
    $a->{_delta_} = 2;
    $a->set_image (0);
    is ( $a->_next_image (0), 1, 'zero delta falls back to updated stored delta' );
    is ( $a->{_frame_index_}, 2, 'updated stored delta advances two frames' );
    $a->set_image (0);
    is ( $a->next_image (-1), 1, 'negative next_image wraps and returns true' );
    is ( $a->{_frame_index_}, 2, 'negative next_image selects previous frame' );

    $a->{_loop}  = 2;
    $a->{_loop_} = 2;
    $a->set_image (1);
    is ( $a->next_image_in_animation (2),
        '', 'next_image_in_animation continuing returns empty string' );
    is ( $a->{_frame_index_}, 0, 'next_image_in_animation continuing wraps frame' );
    $a->set_image (2);
    is ( $a->next_image_in_animation (2), undef, 'next_image_in_animation stopping returns undef' );
    is ( $a->{_frame_index_},             2,     'next_image_in_animation stop keeps last frame' );
    my $timer = $a->start_animation (60000);
    $a->set_image (2);
    is ( $a->next_image_in_animation (2),
        undef, 'next_image_in_animation stop with timer returns undef' );
    is ( $a->{_NextId_}, $timer, 'next_image_in_animation does not cancel timer like Tk 8.4' );
    $a->pause_animation;
    $a->destroy;
}

# 4. start/pause/resume/stop return values and period semantics.
{
    my $a     = $mw->Animation ( -format => 'gif', -file => $gif );
    my $timer = $a->start_animation (500);
    isa_ok ( $timer, 'Tk86::After', 'start_animation returns After object' );
    is     ( $a->{_NextId_}, $timer, 'start_animation stores timer in _NextId_' );
    is     ( $a->{_after},   $timer, 'start_animation stores _after alias' );
    ok     ( $a->{_playing},          'start_animation marks _playing extension' );
    ok     ( !exists $a->{_playing_}, 'start_animation does not create fast marker' );
    is     ( $a->{_period},  500, 'start_animation truthy period updates _period' );
    is     ( $a->{_period_}, 500, 'start_animation truthy period updates _period_' );

    my $resumed = $a->resume_animation (250);
    isa_ok ( $resumed, 'Tk86::After', 'resume_animation returns After object' );
    is     ( $a->{_period},  500,      'resume_animation ignores new period when _period_ set' );
    is     ( $a->{_period_}, 500,      'resume_animation preserves existing _period_' );
    is     ( $a->{_NextId_}, $resumed, 'resume_animation stores new timer' );

    is ( $a->pause_animation, $resumed, 'pause_animation returns cancelled timer' );
    is ( $a->{_NextId_},      undef,    'pause_animation clears _NextId_' );
    is ( $a->{_after},        undef,    'pause_animation clears _after' );
    ok ( !$a->{_playing}, 'pause_animation clears _playing extension' );
    is ( $a->pause_animation, undef, 'second pause_animation returns undef' );

    $a->set_image (1);
    is ( $a->stop_animation,  0, 'stop_animation returns first frame index' );
    is ( $a->{_frame_index},  0, 'stop_animation resets animation to first frame' );
    is ( $a->{_frame_index_}, 0, 'stop_animation resets _frame_index_' );
    ok ( !$a->{_playing}, 'stop_animation clears _playing extension' );

    my $zero = $a->start_animation (0);
    isa_ok ( $zero, 'Tk86::After', 'start_animation falsy period still schedules' );
    is     ( $a->{_period_},      500,   'start_animation ignores falsy period' );
    is     ( $a->pause_animation, $zero, 'pause returns zero-period timer' );

    my $fresh        = $mw->Animation ( -format => 'gif', -file => $gif );
    my $fresh_resume = $fresh->resume_animation (250);
    isa_ok ( $fresh_resume, 'Tk86::After', 'fresh resume_animation returns After object' );
    is     ( $fresh->{_period_},      100, 'fresh resume_animation keeps constructor period' );
    is     ( $fresh->{_period},       100, 'fresh resume_animation keeps _period synced' );
    is     ( $fresh->pause_animation, $fresh_resume, 'fresh resume timer cancel returns timer' );
    $fresh->destroy;

    my $empty = $mw->Animation;
    is ( $empty->stop_animation,       undef, 'empty stop_animation returns undef' );
    is ( $empty->start_animation (50), undef, 'empty start_animation returns undef' );
    $empty->destroy;

    $a->destroy;
}

# 5. fast_forward/fast_reverse Tk 8.4 marker state and return contracts.
{
    my $a     = $mw->Animation ( -format => 'gif', -file => $gif );
    my $first = $a->fast_forward (2);
    isa_ok ( $first, 'Tk86::After', 'fast_forward starts timer and returns After' );
    ok     ( exists $a->{_playing_}, 'fast_forward first call creates marker' );
    is     ( $a->{_playing_}, '', 'fast_forward first call marker is false empty string' );
    ok     ( $a->{_playing}, 'fast_forward first call marks playing extension' );
    is     ( $a->{_delta},   2,      'fast_forward updates _delta' );
    is     ( $a->{_delta_},  2,      'fast_forward updates _delta_' );
    is     ( $a->{_NextId_}, $first, 'fast_forward first call stores timer' );

    my $off = $a->fast_forward (3);
    is ( $off, $first, 'fast_forward second call returns paused timer' );
    ok ( !exists $a->{_playing_}, 'fast_forward second call removes marker' );
    ok ( !$a->{_playing},         'fast_forward second call clears playing extension' );
    is ( $a->{_delta_}, 3, 'fast_forward second call updates delta' );
    ok ( !exists $a->{_NextId_}, 'fast_forward second call cancels timer' );

    my $third = $a->fast_forward (4);
    isa_ok ( $third, 'Tk86::After', 'fast_forward third call starts timer again' );
    ok     ( exists $a->{_playing_}, 'fast_forward third call recreates marker' );
    is     ( $a->{_playing_}, '', 'fast_forward third call marker false' );
    my $paused = $a->pause_animation;
    is ( $paused, $third, 'pause after fast_forward returns timer' );
    ok ( exists $a->{_playing_}, 'pause_animation preserves fast marker like Tk 8.4' );

    my $b      = $mw->Animation ( -format => 'gif', -file => $gif );
    my $btimer = $b->start_animation (500);
    is ( $b->fast_forward (1), '',      'fast_forward while playing returns empty string' );
    is ( $b->{_playing_},      1,       'fast_forward while playing marker is true' );
    is ( $b->{_NextId_},       $btimer, 'fast_forward while playing keeps timer' );
    is ( $b->fast_forward (2), '',      'second fast_forward while playing returns empty' );
    ok ( !exists $b->{_playing_}, 'second fast_forward while playing removes marker' );
    is ( $b->{_NextId_}, $btimer, 'second fast_forward while playing still keeps timer' );
    ok ( $b->{_playing}, 'fast_forward while playing leaves playing extension true' );
    $b->pause_animation;
    $b->destroy;

    my $c       = $mw->Animation ( -format => 'gif', -file => $gif );
    my $reverse = $c->fast_reverse (2);
    isa_ok ( $reverse, 'Tk86::After', 'fast_reverse returns After like fast_forward' );
    is     ( $c->{_delta},  2, 'fast_reverse aliases fast_forward without negating' );
    is     ( $c->{_delta_}, 2, 'fast_reverse stores _delta_ aliased' );
    $c->pause_animation;
    $c->destroy;

    my $d        = $mw->Animation ( -format => 'gif', -file => $gif );
    my $negative = $d->fast_reverse (-2);
    isa_ok ( $negative, 'Tk86::After', 'fast_reverse negative argument returns After' );
    is     ( $d->{_delta},  -2, 'fast_reverse negative argument sets _delta' );
    is     ( $d->{_delta_}, -2, 'fast_reverse negative argument sets _delta_' );
    $d->pause_animation;
    $d->destroy;

    $a->destroy;
}

# 6. Repeat timer integration and period extension contracts.
{
    my $a = $mw->Animation ( -format => 'gif', -file => $gif );
    $a->start_animation (5);
    my $deadline = time + 2;
    my $advanced = 0;
    while ( time < $deadline ) {
        $mw->update;
        if ( $a->{_frame_index} != 0 ) {
            $advanced = 1;
            last;
        }
        select undef, undef, undef, 0.005;
    }
    ok ( $advanced, 'Animation repeat timer advances frame during update loop' );
    is ( $a->stop_animation, 0, 'stop_animation after repeat returns index 0' );
    is ( $a->{_frame_index}, 0, 'stop_animation resets frame after repeat firing' );

    is ( $a->set_period (75), $a, 'set_period extension returns self' );
    is ( $a->{_period},       75, 'set_period updates _period' );
    is ( $a->{_period_},      75, 'set_period updates _period_' );
    is ( $a->period,          75, 'period extension returns stored period' );
    my $timer = $a->resume_animation (300);
    isa_ok ( $timer, 'Tk86::After', 'resume_animation returns After after set_period' );
    is     ( $a->{_period_},      75,     'resume_animation keeps set_period value' );
    is     ( $a->pause_animation, $timer, 'pause returns resumed timer' );
    $a->destroy;
}

$mw->destroy;
done_testing ();
