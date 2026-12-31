use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Ev;
use Tk86::XEvent;
use Tk86::Text::Tag ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage107' );

# 1. Tk86::Ev format and callback object return/query contracts.
{
    my $field = Tk86::Ev->new ('x');
    is ( $field->kind,   'format', 'Ev single field kind' );
    is ( $field->name,   'x',      'Ev single field name' );
    is ( $field->format, 'x',      'Ev single field format' );
    is ( $field->parts,  undef,    'Ev format object parts is undef' );
    is ( "$field",       '%x',     'Ev single field stringifies with percent' );

    my $composite = Tk86::Ev->new ('%x,%y');
    is ( $composite->kind,   'format', 'Ev composite kind' );
    is ( $composite->name,   '%x,%y',  'Ev composite name stores format' );
    is ( $composite->format, '%x,%y',  'Ev composite format accessor' );
    is ( "$composite",       '%x,%y',  'Ev composite stringifies raw' );

    my $at = Tk86::Ev->new ('@');
    is ( "$at", '%@', 'Ev @ format stringifies' );
    my $wfield = Tk86::Ev->new ('W');
    is ( "$wfield", '%W', 'Ev W format stringifies' );

    my $array_cb = Tk86::Ev->new ( ['get'] );
    is        ( $array_cb->kind,   'callback', 'Ev arrayref creates callback' );
    is        ( $array_cb->name,   'get',      'Ev arrayref callback name' );
    is        ( $array_cb->format, undef,      'Ev callback format is undef' );
    is_deeply ( $array_cb->parts, ['get'], 'Ev arrayref callback parts' );
    is        ( "$array_cb", 'get', 'Ev arrayref callback stringifies parts' );

    my $multi = Tk86::Ev->new ( 'validate', 'arg1', 'arg2' );
    is        ( $multi->kind, 'callback', 'Ev multi-argument creates callback' );
    is_deeply ( $multi->parts, [ 'validate', 'arg1', 'arg2' ], 'Ev multi-argument callback parts' );
    is        ( "$multi", 'validate arg1 arg2', 'Ev multi-argument callback stringifies' );

    my $widget_cb = Tk86::Ev->new ( 'method', $mw );
    is ( $widget_cb->parts->[0], 'method', 'Ev widget callback method part' );
    is (
        refaddr ( $widget_cb->parts->[1] ),
        refaddr ($mw),
        'Ev widget callback preserves widget object'
    );
    is ( "$widget_cb", 'method .', 'Ev widget callback stringifies widget path' );

    my $no_arg_ok = eval { Tk86::Ev->new (); 1 };
    ok   ( !$no_arg_ok, 'Ev new rejects no arguments' );
    like ( $@, qr/Ev requires an event field/, 'Ev no-argument error' );
    my $empty_array_ok = eval { Tk86::Ev->new ( [] ); 1 };
    ok   ( !$empty_array_ok, 'Ev new rejects empty arrayref' );
    like ( $@, qr/Ev callback requires an element/, 'Ev empty arrayref error' );

    is ( Tk86::Ev (), 'Tk86::Ev', 'Tk86::Ev with no args returns class name' );
    my $functional = Tk86::Ev ('x');
    isa_ok ( $functional, 'Tk86::Ev', 'Tk86::Ev functional form returns Ev' );
    is     ( $functional->format, 'x', 'Tk86::Ev functional form keeps format' );
}

# 2. Tk86::XEvent field, format, widget, and AUTOLOAD contracts.
{
    my $event = Tk86::XEvent->new (
        {
            x => 8,
            y => 9,
            T => 5,
            K => 13,
            W => $mw->PathName,
            d => 'virtual-payload',
            X => 100,
            Y => 120,
        },
        $mw
    );
    isa_ok ( $event, 'Tk86::XEvent', 'XEvent constructor' );
    my $fields = $event->fields;
    is ( ref($fields), 'HASH',            'XEvent fields returns hashref' );
    is ( $fields->{x}, 8,                 'XEvent fields preserves x' );
    is ( $fields->{d}, 'virtual-payload', 'XEvent fields preserves detail' );

    is ( $event->Info ('x'),         8,                 'XEvent Info single field' );
    is ( $event->Info ('%x'),        8,                 'XEvent Info accepts percent prefix' );
    is ( $event->Info ('xy'),        '@8,9',            'XEvent Info xy composite' );
    is ( $event->Info ('@'),         '@8,9',            'XEvent Info @ composite' );
    is ( $event->xy,                 '@8,9',            'XEvent xy method' );
    is ( $event->x,                  8,                 'XEvent AUTOLOAD x' );
    is ( $event->y,                  9,                 'XEvent AUTOLOAD y' );
    is ( $event->T,                  5,                 'XEvent AUTOLOAD T' );
    is ( $event->K,                  13,                'XEvent AUTOLOAD K' );
    is ( $event->d,                  'virtual-payload', 'XEvent AUTOLOAD d' );
    is ( $event->X,                  100,               'XEvent AUTOLOAD X' );
    is ( $event->Y,                  120,               'XEvent AUTOLOAD Y' );
    is ( $event->missing_field,      undef,             'XEvent AUTOLOAD missing field undef' );
    is ( $event->Info ('z'),         undef,             'XEvent Info missing field undef' );
    is ( $event->Info (undef),       undef,             'XEvent Info undef returns undef' );
    is ( $event->Info (''),          undef,             'XEvent Info empty returns undef' );
    is ( $event->Info ('abc'),       undef,             'XEvent Info long code returns undef' );
    is ( refaddr ( $event->W ),      refaddr ($mw),     'XEvent W resolves main window widget' );
    is ( refaddr ( $event->widget ), refaddr ($mw),     'XEvent widget method resolves W' );
    is ( $event->as_string,          '.',               'XEvent as_string returns W path' );
    is ( "$event",                   '.',               'XEvent stringifies W path' );

    my $root_event = Tk86::XEvent->new ( { W => '.frame', x => 1, y => 2 }, $mw );
    is ( $root_event->W,         '.frame', 'XEvent W keeps unresolved path string' );
    is ( $root_event->as_string, '.frame', 'XEvent as_string unresolved W path' );

    my $no_widget_event = Tk86::XEvent->new ( { W => '.frame', x => 2, y => 3 } );
    is ( $no_widget_event->W,         '.frame', 'XEvent W without mainwindow stays path string' );
    is ( $no_widget_event->as_string, '.frame', 'XEvent as_string without mainwindow' );

    my $no_xy_event = Tk86::XEvent->new ( { x => 3 } );
    is ( $no_xy_event->Info ('xy'),            undef, 'XEvent xy requires both x and y' );
    is ( $no_xy_event->xy,                     undef, 'XEvent xy method requires both fields' );
    is ( Tk86::XEvent::DESTROY ($no_xy_event), undef, 'XEvent DESTROY returns undef' );

    my $bad_ok = eval { Tk86::XEvent->new ( [] ); 1 };
    ok   ( !$bad_ok, 'XEvent new rejects non-hash fields' );
    like ( $@, qr/XEvent requires an event field hash/, 'XEvent non-hash error' );
}

# 3. Tk86::Text::Tag proxy contracts.
{
    my $text = $mw->Text ( -width => 20, -height => 3 )->pack;
    $mw->update;
    $text->insert ( '1.0', 'hello world' );

    my $tag = $text->Tag ( 'stage107', -background => 'yellow', -foreground => 'blue' );
    isa_ok ( $tag, 'Tk86::Text::Tag', 'Text Tag creates proxy' );
    is     ( $tag->name,               'stage107',      'Text Tag name accessor' );
    is     ( refaddr ( $tag->widget ), refaddr ($text), 'Text Tag widget accessor' );
    is     ( "$tag",                   'stage107',      'Text Tag stringifies to name' );
    is (
        refaddr ( $text->Tag ('stage107') ),
        refaddr ($tag),
        'Text Tag caches proxy for same name'
    );

    is ( $tag->cget ('-background'),          'yellow', 'Text Tag cget background' );
    is ( $tag->cget ('-foreground'),          'blue',   'Text Tag cget foreground' );
    is ( $tag->configure ( -underline => 1 ), undef,    'Text Tag configure setter returns undef' );
    is ( $tag->cget ('-underline'),           1,        'Text Tag configure updates option' );
    my $configure_row = $tag->configure ('-background');
    is ( ref($configure_row), 'ARRAY',       'Text Tag single configure query returns arrayref' );
    is ( $configure_row->[0], '-background', 'Text Tag configure row option' );
    is ( $configure_row->[4], 'yellow',      'Text Tag configure row current value' );

    is ( $tag->add ( '1.0', '1.5' ), undef, 'Text Tag add returns undef' );
    is_deeply ( [ $text->tagRanges ('stage107') ], [ '1.0', '1.5' ],
        'Text Tag add applies ranges' );
    is ( $tag->_apply ( 'add', '1.6', '1.11' ), undef, 'Text Tag _apply add returns undef' );
    is_deeply (
        [ $text->tagRanges ('stage107') ],
        [ '1.0', '1.5', '1.6', '1.11' ],
        'Text Tag _apply updates ranges'
    );

    my $bind_hits = 0;
    my $bind_code = sub { $bind_hits++; return };
    is ( $tag->bind ( '<Button-1>', $bind_code ), undef, 'Text Tag bind setter returns undef' );
    my $bound = $tag->bind ('<Button-1>');
    is ( refaddr ($bound), refaddr ($bind_code), 'Text Tag bind query returns original callback' );
    is ( $tag->bind ( '<Button-1>', '' ), undef, 'Text Tag bind clear returns undef' );
    my $cleared_bind = $tag->bind ('<Button-1>');
    is ( $cleared_bind, undef, 'Text Tag bind query after clear returns undef' );
    ok ( !$cleared_bind, 'Text Tag bind cleared callback is false' );

    my $direct = Tk86::Text::Tag->new ( $text, 'direct107', -foreground => 'green' );
    is ( $direct->name,   'direct107', 'Text Tag constructor name' );
    is ( $direct->widget, $text,       'Text Tag constructor widget' );
    is ( $direct->cget ('-foreground'),
        'green', 'Text Tag constructor applies configure arguments' );
    my @tags = $text->Tags;
    ok ( ( grep { refaddr ($_) == refaddr ($tag) } @tags ), 'Text Tags list includes cached tag' );

    my $missing_name_ok = eval { $text->Tag (undef); 1 };
    ok   ( !$missing_name_ok, 'Text Tag rejects undef name' );
    like ( $@, qr/Text Tag requires a tag name/, 'Text Tag missing name error' );
    my $empty_name_ok = eval { $text->Tag (''); 1 };
    ok   ( !$empty_name_ok, 'Text Tag rejects empty name' );
    like ( $@, qr/Text Tag requires a tag name/, 'Text Tag empty name error' );

    $text->destroy;
}

$mw->destroy;
done_testing ();
