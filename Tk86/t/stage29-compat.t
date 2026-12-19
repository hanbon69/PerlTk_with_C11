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

sub native_cget {
    my ( $widget, $option ) = @_;
    return Tk86::invoke ( $widget->PathName, 'cget', $option );
}

# 1. Adjuster Tk 8.4 defaults, metadata, and ClassInit bindings.
{
    my $frame    = $mw->Frame;
    my $adjuster = $frame->Adjuster;
    is ( $adjuster->cget ('-widget'),     $frame,    'Adjuster widget default is the parent' );
    is ( $adjuster->cget ('-side'),       'top',     'Adjuster side default' );
    is ( $adjuster->cget ('-delay'),      1,         'Adjuster delay default' );
    is ( $adjuster->cget ('-restore'),    1,         'Adjuster restore default' );
    is ( $adjuster->cget ('-background'), '#d9d9d9', 'Adjuster background default' );
    is ( $adjuster->cget ('-foreground'), 'black',   'Adjuster foreground default' );
    is ( $adjuster->slave,                $frame,    'Adjuster slave defaults to parent' );
    is ( native_cget ( $adjuster, '-background' ),
        '#d9d9d9', 'Adjuster background reaches the native frame' );

    my $widget_row = $adjuster->configure ('-widget');
    is ( $widget_row->[0], '-widget', 'Adjuster widget row option' );
    is ( $widget_row->[1], 'widget',  'Adjuster widget database name' );
    is ( $widget_row->[2], 'Widget',  'Adjuster widget class name' );
    is ( $widget_row->[3], $frame,    'Adjuster widget row default' );
    is ( $widget_row->[4], $frame,    'Adjuster widget row current' );

    my $side_row = $adjuster->configure ('-side');
    is ( $side_row->[1], 'side', 'Adjuster side database name' );
    is ( $side_row->[2], 'Side', 'Adjuster side class name' );
    is ( $side_row->[3], 'top',  'Adjuster side row default' );
    is ( $side_row->[4], 'top',  'Adjuster side row current' );

    my $delay_row = $adjuster->configure ('-delay');
    is ( $delay_row->[1], 'delay', 'Adjuster delay database name' );
    is ( $delay_row->[2], 'Delay', 'Adjuster delay class name' );
    is ( $delay_row->[3], 1,       'Adjuster delay row default' );
    is ( $delay_row->[4], 1,       'Adjuster delay row current' );

    my $restore_row = $adjuster->configure ('-restore');
    is ( $restore_row->[1], 'restore', 'Adjuster restore database name' );
    is ( $restore_row->[2], 'Restore', 'Adjuster restore class name' );
    is ( $restore_row->[3], 1,         'Adjuster restore row default' );
    is ( $restore_row->[4], 1,         'Adjuster restore row current' );

    my $background_row = $adjuster->configure ('-background');
    is ( $background_row->[1], 'background', 'Adjuster background database name' );
    is ( $background_row->[2], 'Background', 'Adjuster background class name' );
    is ( $background_row->[3], undef,        'Adjuster background row default' );
    is ( $background_row->[4], '#d9d9d9',    'Adjuster background row current' );

    my $foreground_row = $adjuster->configure ('-foreground');
    is ( $foreground_row->[1], 'foreground', 'Adjuster foreground database name' );
    is ( $foreground_row->[2], 'Foreground', 'Adjuster foreground class name' );
    is ( $foreground_row->[3], 'black',      'Adjuster foreground row default' );
    is ( $foreground_row->[4], 'black',      'Adjuster foreground row current' );

    my @rows      = $adjuster->configure;
    my %by_option = map { $_->[0] => $_ } grep { ref($_) eq 'ARRAY' } @rows;
    ok ( exists $by_option{'-widget'},     'Adjuster configure list exposes widget' );
    ok ( exists $by_option{'-side'},       'Adjuster configure list exposes side' );
    ok ( exists $by_option{'-delay'},      'Adjuster configure list exposes delay' );
    ok ( exists $by_option{'-restore'},    'Adjuster configure list exposes restore' );
    ok ( exists $by_option{'-foreground'}, 'Adjuster configure list exposes foreground' );
    is ( $by_option{'-side'}->[3],    'top', 'Adjuster configure list side default' );
    is ( $by_option{'-delay'}->[4],   1,     'Adjuster configure list delay value' );
    is ( $by_option{'-restore'}->[4], 1,     'Adjuster configure list restore value' );

    is ( Tk86::Adjuster->ClassInit ($mw), 'Tk86::Adjuster',
        'Adjuster ClassInit returns the class' );
    ok ( length( bind_script ( 'Tk86::Adjuster', '<Configure>' ) ),
        'Adjuster ClassInit binds Configure' );
    ok ( length( bind_script ( 'Tk86::Adjuster', '<Unmap>' ) ), 'Adjuster ClassInit binds Unmap' );
    ok ( length( bind_script ( 'Tk86::Adjuster', '<Map>' ) ),   'Adjuster ClassInit binds Map' );
    ok (
        ( grep { $_ eq 'Tk86::Adjuster' } $adjuster->bindtags ),
        'Adjuster bindtags include the Adjuster class tag'
    );
    $adjuster->destroy;
}

# 2. Adjuster constructor options, color propagation, and side configuration.
{
    my $top   = $mw->Toplevel;
    my $slave = $top->Frame ( -width => 80, -height => 60 );
    my $adj   = $top->Adjuster (
        -widget     => $slave,
        -side       => 'left',
        -delay      => 0,
        -restore    => 0,
        -background => '#112233',
        -foreground => '#445566',
    );
    is ( $adj->cget ('-widget'),             $slave,    'Adjuster constructor widget' );
    is ( $adj->cget ('-side'),               'left',    'Adjuster constructor side' );
    is ( $adj->cget ('-delay'),              0,         'Adjuster constructor delay' );
    is ( $adj->cget ('-restore'),            0,         'Adjuster constructor restore' );
    is ( $adj->cget ('-background'),         '#112233', 'Adjuster constructor background' );
    is ( $adj->cget ('-foreground'),         '#445566', 'Adjuster constructor foreground' );
    is ( $adj->slave,                        $slave,    'Adjuster constructor slave' );
    is ( $adj->vert,                         1,         'Adjuster left side is vertical' );
    is ( $adj->{_sep}->cget ('-background'), '#112233', 'Adjuster background reaches separator' );
    is ( $adj->{_button}->cget ('-background'), '#112233', 'Adjuster background reaches button' );
    is ( $adj->{_sep}->cget ('-cursor'),
        'sb_h_double_arrow', 'Adjuster left side sets horizontal resize cursor' );
    is ( $adj->{_button}->cget ('-cursor'),
        'sb_h_double_arrow', 'Adjuster left side sets button resize cursor' );

    $adj->pack     ( -side => 'right', -fill => 'y' );
    $top->geometry ('300x200');
    $top->update;
    ok ( $adj->{_resize_ready}, 'Adjuster Map class binding prepares resize target' );
    $adj->_show_drag_line;
    is ( $adj->{_drag_line}->cget ('-background'),
        '#445566', 'Adjuster drag guide uses configured foreground' );

    $adj->configure (
        -widget     => $slave,
        -side       => 'right',
        -delay      => 1,
        -restore    => 1,
        -background => '#abcdef',
        -foreground => '#123456',
    );
    is ( $adj->cget ('-side'),       'right',   'Adjuster configure side' );
    is ( $adj->cget ('-delay'),      1,         'Adjuster configure delay' );
    is ( $adj->cget ('-restore'),    1,         'Adjuster configure restore' );
    is ( $adj->cget ('-background'), '#abcdef', 'Adjuster configure background' );
    is ( $adj->cget ('-foreground'), '#123456', 'Adjuster configure foreground' );
    is ( $adj->vert,                 -1,        'Adjuster right side is vertical' );
    is ( $adj->{_sep}->cget ('-background'),
        '#abcdef', 'Adjuster configure background reaches separator' );
    is ( $adj->{_button}->cget ('-background'),
        '#abcdef', 'Adjuster configure background reaches button' );
    is ( $adj->{_drag_line}->cget ('-background'),
        '#123456', 'Adjuster configure foreground updates drag guide' );

    $adj->configure ( -fg => '#654321' );
    is ( $adj->cget ('-foreground'), '#654321', 'Adjuster -fg configures foreground' );
    is ( $adj->{_drag_line}->cget ('-background'), '#654321', 'Adjuster -fg updates drag guide' );

    my $other = $top->Frame ( -width => 40, -height => 40 );
    $adj->configure ( -widget => $other );
    is ( $adj->slave,            $other,   'Adjuster configure widget updates slave' );
    is ( $adj->cget ('-widget'), $other,   'Adjuster configure widget updates cget' );
    is ( $adj->side ('bottom'),  'bottom', 'Adjuster side setter returns the new side' );
    is ( $adj->side,             'bottom', 'Adjuster side setter stores bottom' );
    is ( $adj->vert,             0,        'Adjuster bottom side is horizontal' );
    is ( $adj->{_sep}->cget ('-cursor'),
        'sb_v_double_arrow', 'Adjuster bottom side sets vertical resize cursor' );
    $adj->destroy;
    $other->destroy;
    $slave->destroy;
    $top->destroy;
}

$mw->destroy;
done_testing ();
