use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $button_hits = 0;
my $button      = $mw->Button (
    -text    => 'Invoke',
    -command => sub { $button_hits++ },
);
$button->Invoke;
is ( $button_hits, 1, 'Button Invoke calls the command' );
$button->invoke;
is ( $button_hits, 2, 'Button invoke remains available' );

my $checked = 0;
my $check   = $mw->Checkbutton ( -variable => \$checked );
$check->Invoke;
is ( $checked, 1, 'Checkbutton Invoke toggles its variable' );
$check->Invoke;
is ( $checked, 0, 'Checkbutton Invoke toggles back' );

my $radio_value = 'a';
my $radio_a     = $mw->Radiobutton ( -variable => \$radio_value, -value => 'a' );
my $radio_b     = $mw->Radiobutton ( -variable => \$radio_value, -value => 'b' );
$radio_b->Invoke;
is ( $radio_value, 'b', 'Radiobutton Invoke selects its value' );
$radio_a->Invoke;
is ( $radio_value, 'a', 'Radiobutton Invoke can select another value' );

my $entry = $mw->Entry;
ok ( $entry->can ('Insert'), 'Entry exposes its Insert method' );
$entry->Insert ( 0, 'entry text' );
is ( $entry->Get, 'entry text', 'Entry camel-case aliases dispatch' );

my $text = $mw->Text;
ok ( $text->can ('tagAdd'), 'Text exposes tagAdd' );
$text->Insert ( '1.0', 'text body' );
is ( $text->Get ( '1.0', 'end-1c' ), 'text body', 'Text camel-case aliases dispatch' );
$text->tagAdd ( 'body', '1.0', '1.4' );
is_deeply (
    [ Tk86::splitList ( $text->tagRanges ('body') ) ],
    [ '1.0', '1.4' ],
    'Text tag aliases dispatch'
);

my $listbox = $mw->Listbox;
ok ( $listbox->can ('Insert'), 'Listbox exposes Insert' );
$listbox->Insert ( 'end', 'one', 'two' );
is_deeply (
    [ $listbox->Get ( 0, 'end' ) ],
    [ 'one', 'two' ],
    'Listbox camel-case aliases dispatch'
);

my $canvas = $mw->Canvas;
ok ( $canvas->can ('createLine'), 'Canvas exposes createLine' );
my $line = $canvas->createLine ( 0, 0, 10, 10 );
is ( $canvas->type ($line), 'line', 'Canvas alias creates a line item' );

my $class_button = $mw->Button ( -text => 'class' );
my $other_button = $mw->Button ( -text => 'other' );
$class_button->pack;
$other_button->pack;
$mw->update;
my $class_hits = 0;
$class_button->bindClass     ( 'Button', '<<ClassPing>>', sub { $class_hits++ } );
$other_button->eventGenerate ('<<ClassPing>>');
$mw->update;
is ( $class_hits, 1, 'bindClass binding reaches another Button' );
$other_button->eventGenerate ('<<ClassPing>>');
$mw->update;
is ( $class_hits, 2, 'bindClass binding fires repeatedly' );
$class_button->unbindClass   ( 'Button', '<<ClassPing>>' );
$other_button->eventGenerate ('<<ClassPing>>');
$mw->update;
is ( $class_hits, 2, 'unbindClass removes the class binding' );

my $all_hits = 0;
$class_button->bindAll       ( '<<AllPing>>', sub { $all_hits++ } );
$other_button->eventGenerate ('<<AllPing>>');
$mw->update;
is ( $all_hits, 1, 'bindAll reaches any widget' );
$class_button->unbindAll     ('<<AllPing>>');
$other_button->eventGenerate ('<<AllPing>>');
$mw->update;
is ( $all_hits, 1, 'unbindAll removes the global binding' );

my $widget_hits = 0;
$class_button->bind          ( '<<WidgetPing>>', sub { $widget_hits++ } );
$class_button->eventGenerate ('<<WidgetPing>>');
$mw->update;
is ( $widget_hits, 1, 'widget bind fires' );
$class_button->unbind        ('<<WidgetPing>>');
$class_button->eventGenerate ('<<WidgetPing>>');
$mw->update;
is ( $widget_hits, 1, 'unbind removes the widget binding' );

my $destroy_hits = 0;
$class_button->bindClass ( 'Button', '<<DestroyPing>>', sub { $destroy_hits++ } );
$class_button->destroy;
my $destroy_ok = eval {
    $other_button->eventGenerate ('<<DestroyPing>>');
    $mw->update;
    1;
};
ok ( $destroy_ok, 'class binding survives owner destroy without callback errors' );
is ( $destroy_hits, 0, 'destroy clears class binding callbacks' );

my $recolor_root  = $mw->Frame->pack;
my $recolor_child = $recolor_root->Label ( -text => 'color' );
$recolor_child->pack;
$recolor_root->RecolorTree ( { background => '#123456' } );
is ( $recolor_root->cget ('-background'),  '#123456', 'RecolorTree recolors the root' );
is ( $recolor_child->cget ('-background'), '#123456', 'RecolorTree recolors descendants' );

my $destroy_hook_hits   = 0;
my $destroy_hook_widget = $mw->Frame;
$destroy_hook_widget->OnDestroy ( sub { $destroy_hook_hits++ } );
$destroy_hook_widget->destroy;
is ( $destroy_hook_hits, 1, 'OnDestroy callback runs once' );
$destroy_hook_widget->destroy;
is ( $destroy_hook_hits, 1, 'OnDestroy callback is cleared after destroy' );
my $parent_hook_hits = 0;
my $child_hook_hits  = 0;
my $hook_parent      = $mw->Frame;
my $hook_child       = $hook_parent->Frame;
$hook_parent->OnDestroy ( sub { $parent_hook_hits++ } );
$hook_child->OnDestroy  ( sub { $child_hook_hits++ } );
$hook_parent->destroy;
is ( $parent_hook_hits, 1, 'parent OnDestroy callback runs' );
is ( $child_hook_hits,  1, 'child OnDestroy callback runs with its parent' );

my $scrolled_hlist = $mw->ScrlHList;
isa_ok ( $scrolled_hlist, 'Tk86::Scrolled', 'ScrlHList creates a Scrolled widget' );
isa_ok ( $scrolled_hlist->Subwidget ('scrolled'), 'Tk86::HList', 'ScrlHList wraps an HList' );
my $scrolled_tree = $mw->ScrlTree;
isa_ok ( $scrolled_tree, 'Tk86::Scrolled', 'ScrlTree creates a Scrolled widget' );
isa_ok ( $scrolled_tree->Subwidget ('scrolled'), 'Tk86::Tree', 'ScrlTree wraps a Tree' );

my %specs = $other_button->ConfigSpecs;
is ( ref( $specs{-background} ), 'ARRAY',   'ConfigSpecs returns option specs' );
is ( $specs{-background}[0], $other_button, 'ConfigSpecs stores the widget as the first target' );

is ( Tk86::Widget->ClassInit ($mw), 'Tk86::Widget', 'ClassInit returns the class' );
is ( Tk86::Widget->Install ($mw),   'Tk86::Widget', 'Install returns the class' );
is_deeply ( [ Tk86::Widget->CreateOptions ], [], 'CreateOptions defaults to empty' );
my %create_args   = ( -class => 'Probe', -background => 'red' );
my @create_result = Tk86::Widget->CreateArgs ( $mw, \%create_args );
is ( $create_result[0], '-class', 'CreateArgs extracts the class option' );
is ( $create_result[1], 'Probe',  'CreateArgs keeps the requested class' );
ok ( !exists $create_args{-class}, 'CreateArgs removes the class option' );

my $delete_atom = $mw->atom ('WM_DELETE_WINDOW');
cmp_ok ( $delete_atom, '>', 0, 'atom returns an X atom id' );
is     ( $mw->atomname ($delete_atom), 'WM_DELETE_WINDOW', 'atomname returns the atom name' );
my $contain_frame = $mw->Frame ( -width => 20, -height => 20 )->pack;
$mw->update;
is ( $mw->containing ( $contain_frame->rootx + 2, $contain_frame->rooty + 2 ),
    $contain_frame->PathName, 'containing resolves root coordinates to a widget' );
is ( $mw->Containing ( $contain_frame->rootx + 2, $contain_frame->rooty + 2 ),
    $contain_frame, 'Containing returns the widget object' );
is ( $mw->Widget ( $contain_frame->PathName ),
    $contain_frame, 'Widget resolves a pathname to the widget' );

my $callback_hits   = 0;
my $callback_button = $mw->Button ( -command => sub { $callback_hits++ } );
$callback_button->Callback ('-command');
is ( $callback_hits, 1, 'Callback invokes a stored command option' );
ok ( !defined( $callback_button->Callback ('-missing') ), 'Callback ignores missing options' );
my $config_output = '';
{
    local *STDOUT;
    open STDOUT, '>', \$config_output or die "cannot capture STDOUT: $!";
    $callback_button->PrintConfig;
}
like ( $config_output, qr/-background/, 'PrintConfig prints configure rows' );

ok ( $callback_button->IS ($callback_button), 'IS matches the same widget' );
my $other_callback_button = $mw->Button;
ok ( !$callback_button->IS ($other_callback_button), 'IS rejects another widget' );
my $tk_hash = $callback_button->TkHash ('sample');
$tk_hash->{value} = 7;
is ( $callback_button->TkHash ('sample')->{value}, 7, 'TkHash stores per-widget values' );
my $private = $callback_button->privateData;
$private->{value} = 42;
is ( $callback_button->privateData->{value}, 42, 'privateData returns a stable hash' );

ok ( $other_button->True,                   'True returns true' );
ok ( !$other_button->False,                 'False returns false' );
ok ( !defined( $other_button->FindMenu ),   'FindMenu defaults to undef' );
ok ( !defined( $other_button->MasterMenu ), 'MasterMenu defaults to empty' );
my $event_value = { x => 1, y => 2 };
$other_button->{_XEvent_} = $event_value;
is ( $other_button->XEvent, $event_value, 'XEvent returns stored event data' );
my $forward_target = $mw->Frame;
is ( $other_button->ForwardEvent ($forward_target),
    $other_button, 'ForwardEvent returns the source widget' );
is ( $forward_target->XEvent, $event_value, 'ForwardEvent forwards the source event' );
my $passed_event = { x => 5, y => 6 };
is ( $forward_target->PassEvent ($passed_event),
    $forward_target, 'PassEvent returns the target widget' );
is ( $forward_target->XEvent, $passed_event, 'PassEvent stores the event' );
my $tab_frame = $mw->Frame->pack;
$mw->update;
is ( $tab_frame->tabFocus, $tab_frame, 'Widget tabFocus returns the widget' );
my @dump = $other_button->bindDump;
ok ( ( grep { /Binding information for/ } @dump ), 'bindDump reports the widget' );
ok ( ( grep { /Binding tag/ } @dump ),             'bindDump reports binding tags' );

{
    my $text   = 'initial';
    my %config = ( -textvariable => \$text, -plain => 'value' );
    Tk86::Widget::ASkludge ( \%config, 1 );
    ok                     ( tied($text), 'ASkludge ties variable scalars' );
    is                     ( $text, 'initial', 'ASkludge preserves the variable value' );
    ${ $config{-textvariable} } = 'changed';
    is                     ( $text, 'changed', 'tied scalar updates the variable' );
    Tk86::Widget::ASkludge ( \%config, 0 );
    ok                     ( !tied($text), 'ASkludge unties variable scalars' );
}

my $lifecycle = $mw->Frame;
is ( $lifecycle->InitObject, $lifecycle, 'Widget InitObject returns the widget' );
is ( $lifecycle->Populate,   $lifecycle, 'Widget Populate returns the widget' );
my $destroy_hits = 0;
is ( $lifecycle->_OnDestroy ( sub { $destroy_hits++ } ),
    $lifecycle, 'Widget _OnDestroy returns the widget' );
$lifecycle->_Destroyed;
is ( $destroy_hits, 1, 'Widget _Destroyed runs destruction callbacks' );
$lifecycle->destroy;

my $edge_button = $mw->Button->pack;
$mw->update;
my $edge_payload = "bound\x{1F600}";
my $edge_seen;
Tk86::invoke ( 'event', 'add', '<<PerlEdgePayload>>', '<Control-Key-y>' );
$edge_button->bind ( '<<PerlEdgePayload>>',
    [ sub { $edge_seen = $_[1]; return }, Tk86::Ev->new ('d') ] );
$edge_button->eventGenerate ( '<<PerlEdgePayload>>', -data => $edge_payload );
$mw->update;
is ( $edge_seen, $edge_payload, 'bind callback receives non-BMP virtual event payload' );
my $invalid_payload = "edge\xFF\x80";
$edge_button->eventGenerate ( '<<PerlEdgePayload>>', -data => $invalid_payload );
$mw->update;
is ( unpack( 'H*', $edge_seen ),
    '65646765ff80', 'bind callback receives invalid UTF-8 virtual event payload as raw bytes' );
Tk86::invoke ( 'event', 'delete', '<<PerlEdgePayload>>' );
$edge_button->destroy;

$mw->destroy;
done_testing ();
