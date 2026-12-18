use v5.44;
use Test::More;
use Scalar::Util qw(refaddr looks_like_number);
use Tk86::MainWindow;
use Tk86 ();
use Tk86::Ev;
use Tk86::Callback;
use Tk86::XEvent;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::Stage13Target;
    sub new ( $class, $name ) { return bless { name => $name, calls => [] }, $class }

    sub run ( $self, @args ) {
        push @{ $self->{calls} }, [ 'run', @args ];
        return 'R-' . $self->{name};
    }

    sub record ( $self, @args ) {
        push @{ $self->{calls} }, [ 'record', @args ];
        return 'REC';
    }
}

my $mw = Tk86::MainWindow->new;

# Tk86::Ev represents scalar field/format and nested callback forms
{
    my $field = Tk86::Ev->new ('x');
    is ( $field->kind,   'format', 'Ev single field kind is format' );
    is ( "$field",       '%x',     'Ev single field stringifies to a Tcl % field' );
    is ( $field->format, 'x',      'Ev format accessor returns the field' );

    my $composite = Tk86::Ev->new ('%x,%y');
    is ( "$composite", '%x,%y', 'Ev composite format stringifies without double percent' );

    my $array_cb = Tk86::Ev->new ( ['get'] );
    is        ( $array_cb->kind, 'callback', 'Ev array reference creates a nested callback' );
    is_deeply ( $array_cb->parts, ['get'], 'Ev array callback keeps its parts' );

    my $multi_cb = Tk86::Ev->new ( 'validate', 'arg' );
    is ( $multi_cb->kind, 'callback', 'Ev multiple arguments create a nested callback' );
    is_deeply (
        $multi_cb->parts,
        [ 'validate', 'arg' ],
        'Ev multi-argument callback keeps method and arguments'
    );
}

# Option callback invocation semantics and callback option values
{
    my $button = $mw->Button ( -text => 'option callback' )->pack;
    my @seen;
    $button->configure ( -command => sub { @seen = @_; } );
    $button->invoke;
    is_deeply ( \@seen, [], 'Button -command callback receives no command name' );

    $button->configure ( -command => [ sub { @seen = @_ }, 'extra' ] );
    $button->invoke;
    is_deeply ( \@seen, ['extra'], 'code array option callback receives extra arguments' );

    my $first  = Local::Stage13Target->new ('first');
    my $second = Local::Stage13Target->new ('second');
    $button->configure ( -command => [ $first, 'run', 'one' ] );
    $button->invoke;
    is_deeply (
        $first->{calls},
        [ [ 'run', 'one' ] ],
        'object-first option callback invokes the object method'
    );

    $button->configure ( -command => [ 'run', $second, 'two' ] );
    $button->invoke;
    is_deeply (
        $second->{calls},
        [ [ 'run', 'two' ] ],
        'method-first option callback invokes the object method'
    );

    my @object_calls;
    my $wrapped = Tk86::Callback->new ( sub { @object_calls = @_ }, 'prefix' );
    $button->configure ( -command => $wrapped );
    $button->invoke;
    is_deeply ( \@object_calls, ['prefix'],
        'Tk86::Callback option callback runs with stored arguments' );

    my $command_value = $button->cget ('-command');
    isa_ok ( $command_value, 'Tk86::Callback', 'cget -command returns a Callback object' );
    my $result = $command_value->Call ('suffix');
    ok ( defined $result, 'cget -command Callback can be invoked' );
    is_deeply (
        \@object_calls,
        [ 'prefix', 'suffix' ],
        'cget -command Callback preserves the original callback arguments'
    );

    my $rows = $button->configure;
    my ($row) = grep { ref($_) eq 'ARRAY' && $_->[0] eq '-command' } @{$rows};
    isa_ok ( $row->[4], 'Tk86::Callback', 'configure row contains a Callback object for -command' );
    $button->destroy;
}

# validatecommand/invalidcommand arguments and type mapping
{
    my $entry = $mw->Entry ( -validate => 'key' )->pack;
    my @calls;
    $entry->configure (
        -validatecommand => sub {
            push @calls, [ 'validate', @_ ];
            return 1;
        },
    );
    $entry->insert ( 0, 'a' );
    is ( $calls[0][0], 'validate', 'validatecommand callback runs' );
    is_deeply (
        [ @{ $calls[0] }[ 1 .. 5 ] ],
        [ 'a', 'a', '', 0, 8 ],
        'validatecommand receives new, change, current, index, and Tk 8.4 insert type'
    );
    my $validate_value = $entry->cget ('-validatecommand');
    isa_ok ( $validate_value, 'Tk86::Callback', 'cget -validatecommand returns a Callback object' );
    $entry->delete ( 0, 'end' );

    my @invalid_calls;
    $entry->configure (
        -validatecommand => sub {
            push @invalid_calls, [ 'validate', @_ ];
            return 0;
        },
        -invalidcommand => sub {
            push @invalid_calls, [ 'invalid', @_ ];
            return;
        },
    );
    $entry->insert ( 0, 'b' );
    is ( $invalid_calls[0][0], 'validate', 'rejecting validatecommand runs first' );
    is ( $invalid_calls[1][0], 'invalid',  'invalidcommand runs after a rejected validation' );
    is_deeply (
        [ @{ $invalid_calls[1] }[ 1 .. 5 ] ],
        [ 'b', 'b', '', 0, 8 ],
        'invalidcommand receives the same five arguments'
    );
    $entry->destroy;
}

# Spinbox -command uses Tk value/direction arguments
{
    my $spin = $mw->Spinbox ( -from => 0, -to => 10, -increment => 1 )->pack;
    my @spin_calls;
    $spin->configure ( -command => sub { push @spin_calls, [@_] } );
    $spin->invoke    ('buttonup');
    $spin->invoke    ('buttondown');
    is        ( scalar @spin_calls, 2, 'Spinbox -command runs for each invoke' );
    is_deeply ( $spin_calls[0], [ 1, 'up' ], 'Spinbox buttonup callback gets value and up' );
    is_deeply ( $spin_calls[1], [ 0, 'down' ], 'Spinbox buttondown callback gets value and down' );
    $spin->destroy;
}

# Text dump -command passes segment key/value/index without a command name
{
    my $text = $mw->Text->pack;
    $text->insert ( '1.0', "abc\ndef" );
    $mw->update;
    my @dump_calls;
    $text->dump (
        '-command' => sub { push @dump_calls, [@_]; return },
        '1.0', 'end',
    );
    ok ( scalar(@dump_calls) >= 2, 'Text dump invokes the Perl command per segment' );
    is ( scalar( @{ $dump_calls[0] } ), 3, 'Text dump callback receives three arguments' );
    ok (
        ( grep { $_->[0] eq 'text' && $_->[1] =~ /abc/ } @dump_calls ),
        'Text dump callback receives text segment value and index'
    );
    ok ( ( grep { $_->[0] eq 'mark' && $_->[1] eq 'current' } @dump_calls ),
        'Text dump callback receives mark segment details' );
    $text->destroy;
}

# Native callback options pass Tcl-supplied arguments without leaking command names
{
    my $listbox = $mw->Listbox ( -height => 2 )->pack;
    my @scroll_args;
    $listbox->configure ( -yscrollcommand => sub { @scroll_args = @_ } );
    $listbox->insert    ( 'end', map { "row $_" } 1 .. 20 );
    $mw->update;
    is ( scalar @scroll_args, 2, 'Listbox -yscrollcommand receives two fraction arguments' );
    ok ( looks_like_number ( $scroll_args[0] ), 'Listbox scroll fraction is numeric' );
    ok ( looks_like_number ( $scroll_args[1] ), 'Listbox last fraction is numeric' );
    $listbox->destroy;

    my $scale = $mw->Scale ( -from => 0, -to => 10 )->pack;
    my @scale_args;
    $scale->configure ( -command => sub { @scale_args = @_ } );
    $mw->update;
    $scale->set (5);
    $mw->update;
    is_deeply ( \@scale_args, [5], 'Scale -command receives only the scale value' );
    $scale->destroy;

    my $menu = $mw->Menu ( -tearoff => 0 );
    my @menu_args;
    my $menu_cb = sub { @menu_args = @_ };
    $menu->add    ( 'command', -label => 'Run', -command => $menu_cb );
    $menu->invoke (0);
    is_deeply ( \@menu_args, [], 'Menu -command callback receives no command name' );
    is ( $menu->entrycget ( 0, '-command' ),
        $menu_cb, 'Menu entrycget keeps the original callback' );
    $menu->destroy;
}

# Bind callbacks receive widget, extras, Ev values, and nested callbacks
{
    my $frame = $mw->Frame ( -width => 100, -height => 100 )->pack;
    $mw->update;
    my @plain;
    $frame->bind          ( '<Button-1>', sub { @plain = @_ } );
    $frame->eventGenerate ( '<Button-1>', -x => 7, -y => 9, -when => 'now' );
    $mw->update;
    is ( scalar @plain, 1, 'bound code callback receives one argument' );
    is (
        refaddr ( $plain[0] ),
        refaddr ($frame),
        'bound code callback receives the event widget first'
    );

    my @array_args;
    $frame->bind ( '<Button-2>',
        [ sub { @array_args = @_ }, 'pre', Tk86::Ev->new ('x'), Tk86::Ev->new ('y') ] );
    $frame->eventGenerate ( '<Button-2>', -x => 11, -y => 12, -when => 'now' );
    $mw->update;
    is ( scalar @array_args, 4, 'bound array callback receives widget, extra, and Ev fields' );
    is ( refaddr ( $array_args[0] ), refaddr ($frame), 'array bind starts with widget' );
    is ( $array_args[1],             'pre',            'array bind keeps its extra argument' );
    is ( $array_args[2],             11,               'Ev x argument reaches the bound callback' );
    is ( $array_args[3],             12,               'Ev y argument reaches the bound callback' );

    my @format_args;
    $frame->bind          ( '<Motion>', [ sub { @format_args = @_ }, Tk86::Ev->new ('%x,%y') ] );
    $frame->eventGenerate ( '<Motion>', -x => 3, -y => 4, -when => 'now' );
    $mw->update;
    is ( scalar @format_args, 2,     'bound format Ev callback receives widget plus format value' );
    is ( $format_args[1],     '3,4', 'Ev composite format substitutes event fields' );

    my @widget_args;
    $frame->bind          ( '<Button-3>', [ sub { @widget_args = @_ }, Tk86::Ev->new ('W') ] );
    $frame->eventGenerate ( '<Button-3>', -x => 5, -y => 6, -when => 'now' );
    $mw->update;
    is ( scalar @widget_args,         2,                'Ev W gives widget plus event widget' );
    is ( refaddr ( $widget_args[0] ), refaddr ($frame), 'Ev W callback first arg is event widget' );
    is ( refaddr ( $widget_args[1] ), refaddr ($frame), 'Ev W returns the event widget object' );

    my $entry = $mw->Entry->pack;
    $entry->insert ( 0, 'hello' );
    $mw->update;
    my ( @nested_args, @nested_side );
    no warnings 'redefine';
    no warnings 'once';
    local *Tk86::Entry::stage13_check = sub {
        my ( $self, @args ) = @_;
        push @nested_side, @args;
        return 'V' . join( ',', @args );
    };
    $entry->bind ( '<Button-1>', [ sub { @nested_args = @_ }, Tk86::Ev->new ( ['get'] ) ] );
    $entry->eventGenerate ( '<Button-1>', -x => 2, -y => 2, -when => 'now' );
    $mw->update;
    is_deeply (
        \@nested_args,
        [ $entry, 'hello' ],
        'Ev array callback invokes the widget method and passes its result'
    );

    $entry->bind (
        '<Button-2>',
        [
            sub { @nested_args = @_ }, Tk86::Ev->new ( 'stage13_check', 'arg', Tk86::Ev->new ('x') )
        ]
    );
    $entry->eventGenerate ( '<Button-2>', -x => 5, -y => 6, -when => 'now' );
    $mw->update;
    is_deeply ( \@nested_side, [ 'arg', 5 ], 'nested Ev expands inner event fields' );
    is_deeply (
        \@nested_args,
        [ $entry, 'Varg,5' ],
        'nested Ev callback result is passed to the outer callback'
    );

    @nested_args = ();
    $entry->bind          ( '<Button-3>', [ $entry, 'stage13_check', Tk86::Ev->new ( ['get'] ) ] );
    $entry->eventGenerate ( '<Button-3>', -x => 2, -y => 2, -when => 'now' );
    $mw->update;
    is_deeply ( \@nested_args, [], 'object-first nested Ev callback does not add an outer arg' );
    is_deeply ( [ $nested_side[-1] ],
        ['hello'], 'object-first nested Ev passes widget method result to the object method' );

    my $target = Local::Stage13Target->new ('bind');
    $frame->bind          ( '<ButtonRelease-1>', [ $target, 'record', Tk86::Ev->new ('x') ] );
    $frame->eventGenerate ( '<ButtonRelease-1>', -x => 8, -y => 9, -when => 'now' );
    $mw->update;
    is_deeply (
        $target->{calls},
        [ [ 'record', 8 ] ],
        'object bind callback receives event arguments without a widget prepended'
    );
    $entry->destroy;
    $frame->destroy;
}

# XEvent object and event field access inside callbacks
{
    my $frame = $mw->Frame ( -width => 100, -height => 100 )->pack;
    $mw->update;
    my ( $event, $widget );
    $frame->bind (
        '<ButtonRelease-1>',
        sub {
            $widget = $_[0];
            $event  = $_[0]->XEvent;
        }
    );
    $frame->eventGenerate ( '<ButtonRelease-1>', -x => 8, -y => 9, -when => 'now' );
    $mw->update;
    isa_ok ( $event, 'Tk86::XEvent', 'XEvent returns a Tk86::XEvent object' );
    is ( $event->x,             8,                'XEvent x accessor reports event coordinate' );
    is ( $event->y,             9,                'XEvent y accessor reports event coordinate' );
    is ( $event->Info ('x'),    8,                'XEvent Info reports x coordinate' );
    is ( $event->xy,            '@8,9',           'XEvent xy formats pointer coordinates' );
    is ( $event->T,             5,                'XEvent T reports ButtonRelease type' );
    is ( refaddr ( $event->W ), refaddr ($frame), 'XEvent W returns event widget' );
    is ( refaddr ($widget),     refaddr ($frame), 'callback widget matches XEvent W' );
    ok ( defined $event->X,  'XEvent X root coordinate is defined' );
    ok ( defined $event->Y,  'XEvent Y root coordinate is defined' );
    ok ( !defined $event->d, 'XEvent d is undef for a button event' );
    $frame->destroy;
}

# Virtual event data and bindDump callback argument detail
{
    $mw->eventAdd ( '<<Stage13Payload>>', '<Control-Key-y>' );
    my $frame = $mw->Frame->pack;
    $mw->update;
    my @virtual_args;
    $frame->bind ( '<<Stage13Payload>>', [ sub { @virtual_args = @_ }, Tk86::Ev->new ('d') ] );
    $frame->eventGenerate ( '<<Stage13Payload>>', -data => 'payload-data' );
    $mw->update;
    is ( $virtual_args[1], 'payload-data', 'Ev d passes virtual event payload' );
    my $virtual_event = $frame->XEvent;
    isa_ok ( $virtual_event, 'Tk86::XEvent', 'virtual event exposes XEvent' );
    is     ( $virtual_event->d, 'payload-data', 'XEvent d keeps virtual event payload' );

    my $noop = sub { };
    $frame->bind ( '<F2>', [ $noop, 'pre', Tk86::Ev->new ('x'), Tk86::Ev->new ( ['get'] ) ] );
    my @dump = $frame->bindDump;
    my $text = join '', @dump;
    like ( $text, qr/Binding information for/, 'bindDump includes widget header' );
    my $tag_pattern = quotemeta( $frame->PathName );
    like (
        $text,
        qr/Binding tag '$tag_pattern' has these bindings:/,
        'bindDump includes widget binding tag'
    );
    like ( $text, qr/CODE\(0x[0-9a-f]+\)/, 'bindDump prints code callback arguments' );
    like ( $text, qr/:\s*'x'/,             'bindDump expands scalar Ev field arguments' );
    like ( $text, qr/:\s*'get'/,           'bindDump expands nested Ev callback arguments' );
    $mw->destroy;
}

done_testing ();
