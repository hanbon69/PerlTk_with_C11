use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Scrolled ();
use Tk86::Adjuster ();
use Tk86::IconList ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('640x480+10+10');

# 1. Scrolled and AddScrollbars return/query contracts.
{
    my $scrolled = $mw->Scrolled ( 'Text', -scrollbars => 'se' );
    $scrolled->pack;
    $mw->update;
    isa_ok ( $scrolled->Subwidget ('scrolled'),   'Tk86::Text',      'Scrolled inner text widget' );
    isa_ok ( $scrolled->Subwidget ('text'),       'Tk86::Text',      'Scrolled text alias' );
    isa_ok ( $scrolled->Subwidget ('xscrollbar'), 'Tk86::Scrollbar', 'Scrolled x scrollbar' );
    isa_ok ( $scrolled->Subwidget ('yscrollbar'), 'Tk86::Scrollbar', 'Scrolled y scrollbar' );
    isa_ok ( $scrolled->Subwidget ('corner'),     'Tk86::Frame',     'Scrolled corner' );
    is     ( $scrolled->cget ('-scrollbars'), 'se',  'Scrolled scrollbars cget' );
    is     ( $scrolled->cget ('-nosuch'),     undef, 'Scrolled cget unknown option returns undef' );

    is ( ref( $scrolled->configure ( -background => '#eeeeee' ) ),
        'ARRAY', 'Scrolled configure setter returns arrayref in scalar context' );
    my @configure_result = $scrolled->configure ( -background => '#dddddd' );
    is ( scalar(@configure_result), 0, 'Scrolled configure setter returns empty list' );
    my $background_row = $scrolled->configure ('-background');
    is ( $background_row->[0],         '-background', 'Scrolled background query row option' );
    is ( $background_row->[4],         '#dddddd',     'Scrolled background query row current' );
    is ( $scrolled->scrollbars ('sw'), 'sw', 'Scrolled scrollbars setter returns new placement' );
    is ( $scrolled->scrollbars,        'sw', 'Scrolled scrollbars getter follows setter' );
    is ( $scrolled->cget ('-scrollbars'), 'sw',      'Scrolled cget follows scrollbars setter' );
    is ( $scrolled->pack,                 $scrolled, 'Scrolled pack returns the scrolled wrapper' );
    $scrolled->destroy;

    my $frame = $mw->Frame;
    my $text  = $frame->Text ( -width => 10, -height => 3 );
    is ( ref( $frame->AddScrollbars ($text) ),
        'HASH', 'AddScrollbars returns configuration specs hashref' );
    isa_ok ( $frame->Subwidget ('scrolled'),   'Tk86::Text', 'AddScrollbars advertises widget' );
    isa_ok ( $frame->Subwidget ('xscrollbar'), 'Tk86::Scrollbar', 'AddScrollbars x scrollbar' );
    isa_ok ( $frame->Subwidget ('yscrollbar'), 'Tk86::Scrollbar', 'AddScrollbars y scrollbar' );
    my $plain = $mw->Frame;
    is ( $plain->AddScrollbars ( $plain->Label ( -text => 'plain' ) ),
        0, 'AddScrollbars returns zero for non-scrollable widget' );
    $plain->destroy;
    $frame->destroy;
}

# 2. Adjuster return contracts and packing helpers.
{
    my $frame = $mw->Frame;
    $frame->pack;
    my $slave = $frame->Label ( -text => 'slave' );
    $slave->pack ( -side => 'top', -fill => 'x' );
    my $adjuster = $frame->Adjuster;
    $adjuster->pack ( -fill => 'x' );
    $mw->update;
    isa_ok ( $adjuster, 'Tk86::Adjuster', 'Adjuster class' );
    is     ( $adjuster->side,             'top',  'Adjuster default side' );
    is     ( $adjuster->slave,            $frame, 'Adjuster default slave' );
    is     ( $adjuster->vert,             0,      'Adjuster top side is horizontal' );
    is     ( $adjuster->side ('left'),    'left', 'Adjuster side setter returns new side' );
    is     ( $adjuster->vert,             1,      'Adjuster left side is vertical' );
    is     ( $adjuster->side ('top'),     'top',  'Adjuster side restores top' );
    is     ( $adjuster->cget ('-nosuch'), undef,  'Adjuster cget unknown option returns undef' );
    is     ( ref( $adjuster->configure ( -delay => 0 ) ),
        'ARRAY', 'Adjuster configure setter returns arrayref in scalar context' );
    my @configure_result = $adjuster->configure ( -delay => 1 );
    is ( scalar(@configure_result),  0,         'Adjuster configure setter returns empty list' );
    is ( $adjuster->cget ('-delay'), 1,         'Adjuster configure updates delay' );
    is ( $adjuster->packed ($slave), $adjuster, 'Adjuster packed returns the adjuster' );
    is ( $adjuster->packAfter ( $slave, -side => 'top' ),
        $adjuster, 'Adjuster packAfter returns the adjuster' );
    is ( $adjuster->SizeChange,       '',    'Adjuster SizeChange returns empty string' );
    is ( $adjuster->Mapped,           0,     'Adjuster Mapped returns zero' );
    is ( $adjuster->slave_expand_off, 0,     'Adjuster slave_expand_off returns zero' );
    is ( $adjuster->Restore,          undef, 'Adjuster Restore returns undef' );
    is ( $adjuster->delta_width (0),  undef, 'Adjuster delta_width without drag returns undef' );
    is ( $adjuster->delta_height (0), undef, 'Adjuster delta_height without drag returns undef' );
    is ( $adjuster->packForget,       undef, 'Adjuster packForget returns undef' );
    is ( $adjuster->side,             'top', 'Adjuster packAfter updates side' );
    my $other = $frame->Label    ( -text => 'other' );
    my $after = $frame->Adjuster ( -widget => $other );
    is ( ref( $after->packAdjust ), 'Tk86::Adjuster', 'Adjuster packAdjust returns adjuster' );
    my $grid_frame    = $mw->Frame;
    my $grid_slave    = $grid_frame->Label    ( -text => 'grid slave' );
    my $grid_adjuster = $grid_frame->Adjuster ( -widget => $grid_slave );
    is ( $grid_adjuster->gridded ( $grid_slave, -row => 0, -column => 0 ),
        $grid_adjuster, 'Adjuster gridded returns the adjuster' );
    is ( $grid_slave->manager, 'grid', 'Adjuster gridded manages slave with grid' );
    $grid_adjuster->destroy;
    $grid_slave->destroy;
    $grid_frame->destroy;
    $after->destroy;
    $adjuster->destroy;
    $frame->destroy;
}

# 3. IconList query, mutation and callback return contracts.
{
    my $list = $mw->IconList;
    $list->pack;
    $mw->update;
    isa_ok ( $list->Subwidget ('canvas'), 'Tk86::Canvas',    'IconList canvas subwidget' );
    isa_ok ( $list->Subwidget ('sbar'),   'Tk86::Scrollbar', 'IconList scrollbar subwidget' );
    is     ( $list->cget ('-multiple'), 0,     'IconList multiple default' );
    is     ( $list->cget ('-nosuch'),   undef, 'IconList cget unknown option returns undef' );

    is ( ref( $list->configure ( -multiple => 1 ) ),
        'ARRAY', 'IconList configure setter returns arrayref in scalar context' );
    my @configure_result = $list->configure ( -multiple => 0 );
    is ( scalar(@configure_result), 0, 'IconList configure setter returns empty list' );
    is ( $list->cget ('-multiple'), 0, 'IconList configure updates multiple' );
    my $multiple_row = $list->configure ('-multiple');
    is ( $multiple_row->[0], '-multiple', 'IconList multiple query row option' );
    is ( $multiple_row->[4], 0,           'IconList multiple query row current' );

    my $browse = sub { return };
    is ( $list->browsecmd ($browse), $browse, 'IconList browsecmd setter returns callback' );
    is ( $list->browsecmd,           $browse, 'IconList browsecmd getter returns callback' );
    is ( $list->Add ( undef, 'alpha', 'beta', 'gamma' ), '', 'IconList Add returns empty string' );
    is ( $list->Size,                        3,      'IconList Size extension counts items' );
    is ( $list->Get (1),                     'beta', 'IconList Get returns item text' );
    is ( $list->Index ('end'),               3,      'IconList Index end' );
    is ( $list->Index (-1),                  0,      'IconList negative index clamps to zero' );
    is ( $list->Selection ( 'anchor', 1 ),   1,      'IconList anchor setter returns index' );
    is ( $list->Selection ('anchor'),        1,      'IconList anchor getter' );
    is ( $list->Selection ( 'set', 0, 1 ),   undef,  'IconList selection set returns undef' );
    is ( $list->Selection ( 'includes', 1 ), 1,      'IconList selection includes 1' );
    is ( $list->Selection ( 'includes', 2 ), 0,      'IconList selection excludes 2' );
    is ( scalar $list->Curselection,         2,      'IconList curselection scalar last' );
    is_deeply ( [ $list->Curselection ], [ 0, 1 ], 'IconList curselection list' );
    is        ( $list->See (1),    undef, 'IconList See returns undef' );
    is        ( $list->Invoke (1), undef, 'IconList Invoke without command returns undef' );
    my $command_calls = 0;
    $list->configure ( -command => sub { $command_calls++; return 'invoked' } );
    is ( $list->Invoke (1), 'invoked', 'IconList Invoke returns command callback result' );
    is ( $command_calls,    1,         'IconList Invoke calls command callback' );
    is ( $list->DeleteAll,  undef,     'IconList DeleteAll returns undef' );
    is ( $list->Size,       0,         'IconList DeleteAll clears items' );
    $list->destroy;
}

$mw->destroy;
done_testing ();
