use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use File::Copy qw(copy);
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 high level' );

require Tk86::Tk;
ok ( Tk86::Tk->can ('messageBox'),  'Tk utility exposes messageBox' );
ok ( Tk86::Tk->can ('getOpenFile'), 'Tk utility exposes getOpenFile' );
ok ( Tk86::Tk->can ('chooseColor'), 'Tk utility exposes chooseColor' );

my $system = $mw->windowingsystem;
ok ( defined($system) && length($system), 'tk windowingsystem' );

my $oldScaling = $mw->scaling;
cmp_ok ( $oldScaling, '>', 0, 'tk scaling returns a number' );
$mw->scaling (1.5);
cmp_ok ( abs( $mw->scaling - 1.5 ), '<', 0.01, 'tk scaling can be changed' );
$mw->scaling ($oldScaling);

my $oldApp = $mw->appname;
is ( $mw->appname ('PerlTk86HighLevel'), 'PerlTk86HighLevel', 'tk appname can be changed' );
$mw->appname ($oldApp);

ok ( defined( $mw->useinputmethods ), 'tk useinputmethods query' );

my ( $option_fh, $option_file ) = tempfile ( SUFFIX => '.tk', UNLINK => 1 );
print {$option_fh} "*background: #123456\n";
close($option_fh);
$mw->optionReadfile ( $option_file, 60 );
is ( $mw->optionGet ( 'background', 'Tk86OptionProbe' ),
    '#123456', 'option readfile loads resource settings' );
$mw->optionClear;

$mw->optionAdd ( '*background', '#123456', 60 );
is ( $mw->optionGet ( 'background', 'Tk86HighLevel' ), '#123456', 'option add/get' );
$mw->optionClear ('*Tk86HighLevel.background');

Tk86::invoke ( 'event', 'add', '<<Tk86HighLevel>>', '<Control-Key-h>' );
like         ( $mw->event ( 'info', '<<Tk86HighLevel>>' ), qr/Control-Key-h/, 'event add/info' );
Tk86::invoke ( 'event', 'delete', '<<Tk86HighLevel>>' );

my $frame = $mw->Frame ( -width => 40, -height => 30 )->pack;
$mw->updateIdletasks;
ok ( !defined( $frame->grabCurrent ), 'grab current starts empty' );
$frame->grabSet;
is ( $frame->grabStatus, 'local', 'grab set/status' );
$frame->grabRelease;
is ( $frame->grabStatus, 'none', 'grab release' );

my $busy_frame = $mw->Frame         ( -width => 60, -height => 40, -background => '#111111' )->pack;
my $busy_child = $busy_frame->Label ( -text => 'busy child' )->pack;
$mw->update;
$busy_frame->Busy (
    -cursor     => 'watch',
    -recurse    => 1,
    -background => '#222222',
);
$mw->update;
is ( $busy_frame->cget ('-cursor'),     'watch',   'Busy sets the cursor' );
is ( $busy_frame->cget ('-background'), '#222222', 'Busy applies widget options' );
ok ( grep { $_ eq 'Busy' } $busy_frame->bindtags, 'Busy adds the Busy bindtag' );
ok ( grep { $_ eq 'Busy' } $busy_child->bindtags, 'Busy recurses into children' );
is ( $busy_frame->grabCurrent->PathName, $busy_frame->PathName, 'Busy holds a local grab' );
$busy_frame->Unbusy;
$mw->update;
is ( $busy_frame->cget ('-cursor'),     undef,     'Unbusy restores the cursor' );
is ( $busy_frame->cget ('-background'), '#111111', 'Unbusy restores widget options' );
ok ( !grep { $_ eq 'Busy' } $busy_frame->bindtags, 'Unbusy removes the Busy bindtag' );
ok ( !grep { $_ eq 'Busy' } $busy_child->bindtags,
    'Unbusy removes the Busy bindtag from children' );
ok ( !defined( $busy_frame->grabCurrent ), 'Unbusy releases the grab' );
my $busy_calls = 0;
$busy_frame->Busy (
    -cursor => 'watch',
    sub {
        $busy_calls++;
        is ( $busy_frame->cget ('-cursor'), 'watch', 'Busy callback runs while busy' );
    }
);
is ( $busy_calls,                   1,     'Busy invokes its callback once' );
is ( $busy_frame->cget ('-cursor'), undef, 'Busy callback restores the cursor' );

my $busy_error_frame = $mw->Frame ( -width => 20, -height => 10 )->pack;
$mw->update;
my $busy_ok = eval {
    $busy_error_frame->Busy ( -cursor => 'watch', sub { die "busy failure\n" } );
    1;
};
ok   ( !$busy_ok, 'Busy propagates callback errors' );
like ( $@, qr/busy failure/, 'Busy reports the callback error' );
is   ( $busy_error_frame->cget ('-cursor'), undef, 'Busy restores state after a callback error' );
ok (
    !grep { $_ eq 'Busy' } $busy_error_frame->bindtags,
    'Busy removes its bindtag after a callback error'
);

my $nested_busy = $mw->Frame ( -width => 20, -height => 10 )->pack;
$mw->update;
$nested_busy->Busy ( -cursor => 'watch' );
$nested_busy->Busy;
$nested_busy->Unbusy;
is ( $nested_busy->cget ('-cursor'), undef, 'nested Busy restores on Unbusy' );
ok ( !grep { $_ eq 'Busy' } $nested_busy->bindtags, 'nested Busy removes its bindtag on Unbusy' );

my $wait_value = 'waiting';
my $wait_var   = Tk86::variable ( \$wait_value );
Tk86::after ( 20, sub { $wait_value = 'ready' } );
my $wait_result = $mw->waitVariable ($wait_var);
is ( $wait_result, '',      'waitVariable returns when the variable changes' );
is ( $wait_value,  'ready', 'waitVariable sees the new value' );

my $wait_ref = 'waiting-ref';
Tk86::after ( 20, sub { $wait_ref = 'ready-ref' } );
$mw->waitVariable ( \$wait_ref );
is ( $wait_ref, 'ready-ref', 'waitVariable accepts a variable reference' );

my $wait_window = $mw->Toplevel;
$wait_window->update;
Tk86::after ( 20, sub { $wait_window->destroy } );
is          ( $wait_window->waitWindow, '', 'waitWindow returns when the window is destroyed' );

my $grab_a = $mw->Frame->pack;
my $grab_b = $mw->Frame->pack;
$mw->update;
$grab_a->grabSet;
my $restore_grab = $grab_b->grabSave;
$grab_b->grabSet;
is ( $grab_b->grabCurrent->PathName, $grab_b->PathName, 'grabSave starts from a new grab' );
$restore_grab-> ();
is ( $grab_b->grabCurrent->PathName, $grab_a->PathName, 'grabSave restores the earlier grab' );
$grab_a->grabRelease;

is ( $frame->focusNext, undef, 'focusNext returns undef' );
is ( $frame->focusPrev, undef, 'focusPrev returns undef' );

my $top = $mw->Toplevel ( -title => 'High level child' );
isa_ok ( $top, 'Tk86::Toplevel' );
$top->update;
ok ( defined( $top->wmStackorder ), 'wm stackorder' );
$top->wmIconphoto ( $mw->Photo );
$top->destroy;

my $folder_image = $mw->Getimage ('act_folder');
isa_ok ( $folder_image, 'Tk86::Pixmap', 'Getimage loads an xpm resource' );
is     ( $mw->Getimage ('act_folder'), $folder_image, 'Getimage caches images by name' );
my $icon_image = $mw->Getimage ('tk86-icon');
isa_ok ( $icon_image, 'Tk86::Photo', 'Getimage loads a gif resource' );
ok     ( $mw->can ('ImageMethod'), 'ImageMethod is available' );
$mw->ImageMethod ( 'gif' => 'Photo' );
is ( $mw->Getimage ('tk86-icon'), $icon_image, 'ImageMethod registration keeps cached resources' );
require Tk86::Resources;
my $custom_name = 'tk86-image-method-test';
my $custom_path = Tk86::Resources::image_path ("$custom_name.tmt");
my $source_path = Tk86::Resources::image_path ('tk86-icon.gif');
copy ( $source_path, $custom_path ) or die "cannot create test image: $!";
END { unlink $custom_path if defined($custom_path); }
$mw->ImageMethod ( 'tmt' => 'Photo' );
isa_ok ( $mw->Getimage ($custom_name), 'Tk86::Photo', 'ImageMethod loads a custom extension' );
unlink $custom_path;
my $missing_image = eval { $mw->Getimage ('tk86-missing-resource') };
ok   ( !defined($missing_image), 'Getimage rejects missing resources' );
like ( $@, qr/cannot find image resource/, 'missing Getimage reports an error' );

is_deeply (
    [ $mw->UnderlineAmpersand ('&File') ],
    [ 'File', 0 ],
    'UnderlineAmpersand finds a leading mnemonic'
);
is_deeply (
    [ $mw->UnderlineAmpersand ('Save && Exit') ],
    [ 'Save & Exit', -1 ],
    'UnderlineAmpersand keeps escaped ampersands'
);
is_deeply (
    [ $mw->UnderlineAmpersand ('&&&') ],
    [ '&', 1 ],
    'UnderlineAmpersand handles a literal ampersand mnemonic'
);
my $amp_label = $mw->Label;
$amp_label->SetAmpText ('E&xit');
is ( $amp_label->cget ('-text'),      'Exit', 'SetAmpText strips the mnemonic' );
is ( $amp_label->cget ('-underline'), 1,      'SetAmpText sets the underline index' );

my $tag_frame = $mw->Frame;
$tag_frame->AddBindTag ('Tk86ExtraTag');
$tag_frame->AddBindTag ('Tk86ExtraTag');
is ( scalar( grep { $_ eq 'Tk86ExtraTag' } $tag_frame->bindtags ),
    1, 'AddBindTag adds a tag only once' );
$tag_frame->SetBindtags;
is (
    join( ',', $tag_frame->bindtags ),
    join(
        ',', 'Tk86::Frame', 'Frame', $tag_frame->PathName, $tag_frame->toplevel->PathName, 'all'
    ),
    'SetBindtags restores the standard tag list'
);

my $hierarchy   = $mw->Frame;
my $inner       = $hierarchy->Frame;
my $inner_label = $inner->Label;
my $outer_label = $hierarchy->Label;
my @descendants = $hierarchy->Descendants;
is ( scalar(@descendants), 3, 'Descendants returns the full hierarchy' );
my @labels = $hierarchy->Descendants ('Label');
is ( scalar(@labels), 2, 'Descendants filters by widget class' );
my @walked;
$hierarchy->Walk ( sub { push @walked, $_[0]->PathName } );
is ( scalar(@walked), 3,                      'Walk visits every descendant' );
is ( $walked[0],      $inner_label->PathName, 'Walk visits children before their parent' );
is ( $walked[-1],     $outer_label->PathName, 'Walk keeps sibling order' );

my $scroll_list = $mw->Listbox ( -height => 5 )->pack;
$scroll_list->insert ( 'end', map { "item $_" } 1 .. 100 );
$mw->update;
$scroll_list->MouseWheelBind ( $scroll_list->class );
my ($scroll_before) = $scroll_list->yview;
$scroll_list->eventGenerate ( '<Button-5>', -x => 5, -y => 5 );
$mw->update;
my ($scroll_after) = $scroll_list->yview;
cmp_ok ( $scroll_after, '>', $scroll_before, 'MouseWheelBind scrolls down on Button-5' );
$scroll_list->eventGenerate ( '<Button-4>', -x => 5, -y => 5 );
$mw->update;
cmp_ok ( ( $scroll_list->yview )[0],
    '<=', $scroll_before, 'MouseWheelBind scrolls back on Button-4' );
$scroll_list->YscrollBind ( $scroll_list->class );
like (
    Tk86::invoke ( 'bind', $scroll_list->class, '<Next>' ),
    qr/yview scroll\s+1 pages/,
    'YscrollBind binds Next to a page scroll'
);
like (
    Tk86::invoke ( 'bind', $scroll_list->class, '<Prior>' ),
    qr/yview scroll\s+-1 pages/,
    'YscrollBind binds Prior to a page scroll'
);

my $color_button = $mw->Button;
my $color_values = $color_button->ColorOptions;
is ( scalar( keys %{$color_values} ), 5, 'ColorOptions returns the standard colors' );
my $overridden = $color_button->ColorOptions ( { -foreground => '#123456' } );
is ( $overridden->{-foreground}, '#123456', 'ColorOptions keeps supplied values' );
my %color_hash = $color_button->ColorOptions;
is ( scalar( keys %color_hash ), 5, 'ColorOptions returns a hash in list context' );

my $tip_label = $mw->Label;
my $balloon   = $mw->Balloon;
$balloon->attach ( $tip_label, -msg => 'tip text' );
is ( $tip_label->BalloonInfo ( $balloon, 0, 0, '-balloonmsg' ),
    'tip text', 'BalloonInfo reads the balloon message' );
is ( $tip_label->BalloonInfo ( $balloon, 0, 0, '-statusmsg' ),
    'tip text', 'BalloonInfo reads the status message' );
ok ( !defined( $tip_label->BalloonInfo ( $balloon, 0, 0, '-missing' ) ),
    'BalloonInfo ignores unknown options' );

my $alt_frame  = $mw->Frame->pack;
my $alt_button = $alt_frame->Button;
$alt_button->SetAmpText ('&File');
$alt_button->pack;
$mw->update;
is ( $alt_frame->FindAltKeyTarget ('f')->PathName,
    $alt_button->PathName, 'FindAltKeyTarget locates an underlined button' );
ok (
    !defined( $alt_frame->FindAltKeyTarget ('z') ),
    'FindAltKeyTarget ignores unmatched characters'
);
my $alt_hits = 0;
$alt_button->bind          ( '<<AltUnderlined>>', sub { $alt_hits++ } );
$alt_frame->AltKeyInDialog ('f');
is ( $alt_hits, 1, 'AltKeyInDialog sends the virtual event' );

my $pop_target = $mw->Label;
my $pop_source = $mw->Button;
$pop_source->Popwidget ( 'configure', $pop_target, -text => 'popped' );
is ( $pop_target->cget ('-text'), 'popped', 'Popwidget forwards the method call' );
is ( $pop_target->EventWidget->PathName,
    $pop_source->PathName, 'Popwidget records the event widget' );

my $info_owner = $mw->Frame ( -width => 20, -height => 10 )->pack;
my $info_other = $mw->Frame ( -width => 20, -height => 10 )->pack;
$mw->update;
$info_owner->grabSet;
is ( $info_other->SaveGrabInfo, 'local', 'SaveGrabInfo returns the grab status' );
ok ( $mw->{_saved_grab} == $info_owner, 'SaveGrabInfo records the current grab' );
is ( $mw->{_saved_grab_status}, 'local', 'SaveGrabInfo records the grab status' );
$info_owner->grabRelease;

my $focus_dialog = $mw->Toplevel;
my $focus_entry  = $focus_dialog->Entry->pack;
$focus_dialog->update;
$info_owner->grabSet;
$focus_dialog->SetFocusGrab ( $focus_dialog, $focus_entry );
is ( $focus_dialog->grabCurrent->PathName,
    $focus_dialog->PathName, 'SetFocusGrab grabs the dialog' );
$focus_dialog->RestoreFocusGrab ( $focus_dialog, $focus_entry, 'withdraw' );
is ( $focus_dialog->state, 'withdrawn', 'RestoreFocusGrab can withdraw the dialog' );
is ( $info_other->grabCurrent->PathName,
    $info_owner->PathName, 'RestoreFocusGrab restores the previous grab' );
$info_owner->grabRelease;

my $destroy_dialog = $mw->Toplevel;
$destroy_dialog->update;
$destroy_dialog->SetFocusGrab     ( $destroy_dialog, $destroy_dialog );
$destroy_dialog->RestoreFocusGrab ( $destroy_dialog, $destroy_dialog );
ok ( !$destroy_dialog->Exists, 'RestoreFocusGrab destroys the dialog by default' );

my $amp_widget = $mw->AmpWidget ( 'Button', -text => '&Click', -command => sub { } );
is ( $amp_widget->cget ('-text'),      'Click', 'AmpWidget strips the mnemonic' );
is ( $amp_widget->cget ('-underline'), 0,       'AmpWidget sets the underline index' );

is_deeply ( [ $mw->MenuLabels ], [ '~File', '~Help' ], 'MenuLabels returns the default labels' );
my $file_items = $mw->FileMenuItems;
is ( $file_items->[0][0],    'command',        'FileMenuItems starts with a command' );
is ( $file_items->[0][1],    'E~xit',          'FileMenuItems keeps the mnemonic label' );
is ( $file_items->[0][2],    '-command',       'FileMenuItems sets the command option' );
is ( $file_items->[0][3][1], 'WmDeleteWindow', 'FileMenuItems exits through WmDeleteWindow' );

my $context = $mw->Frame->pack;
$mw->update;
my $context_menu = $context->menu;
isa_ok ( $context_menu, 'Tk86::Menu', 'menu creates a context menu' );
is     ( $context_menu->type (0), 'cascade', 'menu adds a File cascade' );
is     ( $context_menu->entrycget ( 0, '-label' ),     'File', 'menu cascade label is clean' );
is     ( $context_menu->entrycget ( 0, '-underline' ), 0,      'menu cascade underline is set' );
my $file_submenu = $context_menu->entrycget ( 0, '-menu' );
is ( Tk86::invoke ( $file_submenu, 'entrycget', 0, '-label' ),
    'Exit', 'menu submenu cleans the item label' );
is ( Tk86::invoke ( $file_submenu, 'entrycget', 0, '-underline' ),
    1, 'menu submenu sets the item underline' );
$context_menu->Post ( 20, 20 );
is ( $context_menu->grabCurrent->PathName,
    $context_menu->PathName, 'menu Post takes a global grab' );
$context_menu->Unpost;
ok ( !defined( $context_menu->grabCurrent ), 'menu Unpost releases the grab' );
my $grab_owner = $mw->Frame->pack;
$mw->update;
$grab_owner->grabSet;
$context_menu->Unpost;
is ( $grab_owner->grabCurrent->PathName,
    $grab_owner->PathName, 'Unpost on an unposted menu keeps another grab' );
$grab_owner->grabRelease;
my $custom_menu = $mw->Menu ( -tearoff => 0 );
is ( $context->menu ($custom_menu),      $custom_menu, 'menu accepts a custom menu' );
is ( $context->menu,                     $custom_menu, 'menu returns the custom menu' );
is ( $context->PostPopupMenu ( 20, 20 ), $custom_menu, 'PostPopupMenu posts the associated menu' );
$custom_menu->Unpost;

my $simple_menu = $mw->Menu ( -tearoff => 0 );
$simple_menu->Command ( -label => 'one' );
$simple_menu->Command ( -label => 'two' );
$mw->update;
ok ( defined( $simple_menu->xposition (0) ), 'menu xposition returns an offset' );
ok ( defined( $simple_menu->yposition (0) ), 'menu yposition returns an offset' );
my $menu_select_hits = 0;
$simple_menu->bind ( '<<MenuSelect>>', sub { $menu_select_hits++ } );
$simple_menu->GenerateMenuSelect;
$mw->update;
cmp_ok ( $menu_select_hits, '>', 0, 'GenerateMenuSelect fires <<MenuSelect>>' );
ok     ( $simple_menu->can ('PostOverPoint'), 'PostOverPoint is available' );
ok     ( eval { $simple_menu->PostOverPoint ( 20, 31, 0 ); 1 },
    'PostOverPoint accepts an entry index' );
$simple_menu->Unpost;

my @red = $mw->rgb ('red');
is_deeply ( [ map { 0 + $_ } @red ], [ 65535, 0, 0 ], 'rgb returns 16-bit components' );
is        ( $mw->Darken ( '#ffffff', 50 ), '#7f7f7f', 'Darken scales color components' );
my $palette = $mw->Palette;
is ( scalar( keys %{$palette} ), 12, 'Palette returns the standard palette keys' );
ok ( defined( $palette->{background} ), 'Palette provides a background color' );
ok ( defined( $palette->{foreground} ), 'Palette provides a foreground color' );
is ( $mw->Palette, $palette, 'Palette is cached per main window' );

my $clip_entry = $mw->Entry->pack;
$clip_entry->insert           ( 0, 'clipboard text' );
$clip_entry->selection        ( 'from', 0 );
$clip_entry->selection        ( 'to',   'end' );
$clip_entry->clipboardKeysyms ( 'Control-c', 'Control-x', 'Control-v' );
my $run_clip_binding = sub {
    my ($sequence) = @_;
    my $script     = Tk86::invoke ( 'bind', 'Entry', $sequence );
    my $path       = $clip_entry->PathName;
    $script =~ s/%W/$path/g;
    Tk86::eval ($script);
    return;
};
$run_clip_binding-> ('<Control-c>');
is ( $clip_entry->clipboardGet, 'clipboard text', 'clipboardKeysyms binds Control-c to copy' );
$clip_entry->selection ( 'from', 0 );
$clip_entry->selection ( 'to',   'end' );
$run_clip_binding-> ('<Control-x>');
is ( $clip_entry->get,          '',               'clipboardKeysyms cuts the selection' );
is ( $clip_entry->clipboardGet, 'clipboard text', 'clipboardKeysyms keeps cut text' );
$run_clip_binding-> ('<Control-v>');
is ( $clip_entry->get, 'clipboard text', 'clipboardKeysyms pastes the clipboard' );

my $path_frame = $mw->Frame->pack;
$mw->update;
my $path_name = $mw->pathname ( $path_frame->id );
is ( $path_name, $path_frame->PathName, 'pathname resolves an X window id' );
my $scrolled_list = $mw->ScrlListbox;
isa_ok ( $scrolled_list, 'Tk86::Scrolled', 'ScrlListbox builds a Scrolled widget' );
isa_ok ( $scrolled_list->Subwidget ('scrolled'), 'Tk86::Listbox', 'ScrlListbox wraps a Listbox' );
$path_frame->EventType ('motion');
is ( $path_frame->EventType, 'motion', 'EventType stores and returns a type' );

is ( $mw->tk ( 'busy', 'current' ), '', 'tk busy current' );

$frame->caret ( -x => 10, -y => 5, -height => 18 );
my %caret;
my @caret_options = Tk86::splitList ( $frame->caret );
for ( my $index = 0 ; $index < @caret_options ; $index += 2 ) {
    $caret{ $caret_options[$index] } = $caret_options[ $index + 1 ];
}
is ( $caret{-x},      10, 'widget caret sets x' );
is ( $caret{-y},      5,  'widget caret sets y' );
is ( $caret{-height}, 18, 'widget caret sets height' );
my %raw_caret;
my @raw_caret_options = Tk86::splitList ( Tk86::Tk->caret ( $frame->PathName ) );
for ( my $index = 0 ; $index < @raw_caret_options ; $index += 2 ) {
    $raw_caret{ $raw_caret_options[$index] } = $raw_caret_options[ $index + 1 ];
}
is ( $raw_caret{-x}, 10, 'Tk caret query sees the widget caret' );

is ( $frame->windowingsystem, $mw->windowingsystem,
    'widget windowingsystem matches the main window' );
is ( $frame->appname, $mw->appname, 'widget appname matches the main window' );
cmp_ok ( abs( $frame->scaling - $mw->scaling ),
    '<', 0.001, 'widget scaling matches the main window' );
ok ( defined( $frame->useinputmethods ), 'widget useinputmethods query' );
my $widget_inactive = $frame->inactive;
my $mw_inactive     = $mw->inactive;
cmp_ok ( abs( $widget_inactive - $mw_inactive ),
    '<=', 5, 'widget inactive matches the main window' );

is     ( $frame->class,     'Frame',           'winfo class convenience' );
is     ( $frame->width,     $frame->Width,     'winfo width convenience' );
is     ( $frame->height,    $frame->Height,    'winfo height convenience' );
is     ( $frame->reqwidth,  $frame->ReqWidth,  'winfo reqwidth convenience' );
is     ( $frame->reqheight, $frame->ReqHeight, 'winfo reqheight convenience' );
is     ( $frame->ismapped,  1,                 'winfo ismapped convenience' );
is     ( $frame->viewable,  1,                 'winfo viewable convenience' );
like   ( $frame->geometry, qr/^\d+x\d+[+-]\d+[+-]\d+$/, 'winfo geometry convenience' );
like   ( $frame->id,       qr/^0x[0-9a-f]+$/i,          'winfo id convenience' );
like   ( $frame->name,     qr/frame/,                   'winfo name convenience' );
cmp_ok ( $frame->depth,          '>', 0, 'winfo depth convenience' );
cmp_ok ( $frame->pixels ('2m'),  '>', 0, 'winfo pixels convenience' );
cmp_ok ( $frame->fpixels ('2m'), '>', 0, 'winfo fpixels convenience' );
my @pointerxy = $frame->pointerxy;
is ( scalar(@pointerxy), 2, 'winfo pointerxy returns two values' );
my @rgb = $frame->rgb ('red');
is     ( scalar(@rgb), 3, 'winfo rgb returns three values' );
ok     ( defined( $frame->pointerx ), 'winfo pointerx convenience' );
ok     ( defined( $frame->pointery ), 'winfo pointery convenience' );
ok     ( defined( $frame->server ),   'winfo server convenience' );
cmp_ok ( $frame->screenmmwidth,  '>', 0, 'winfo screenmmwidth convenience' );
cmp_ok ( $frame->screenmmheight, '>', 0, 'winfo screenmmheight convenience' );
cmp_ok ( $frame->screencells,    '>', 0, 'winfo screencells convenience' );
cmp_ok ( $frame->screendepth,    '>', 0, 'winfo screendepth convenience' );
ok     ( defined( $frame->screenvisual ), 'winfo screenvisual convenience' );
is     ( $frame->visual, $frame->screenvisual, 'winfo visual convenience' );
ok     ( scalar( $frame->visualsavailable ), 'winfo visualsavailable convenience' );
cmp_ok ( $frame->vrootheight, '>', 0, 'winfo vrootheight convenience' );
cmp_ok ( $frame->vrootwidth,  '>', 0, 'winfo vrootwidth convenience' );
ok     ( defined( $frame->vrootx ), 'winfo vrootx convenience' );
ok     ( defined( $frame->vrooty ), 'winfo vrooty convenience' );
like   ( $frame->colormapfull, qr/^[01]$/, 'winfo colormapfull convenience' );

ok ( $mw->can ('wmGrid'),             'wmGrid convenience exists' );
ok ( $mw->can ('wmIconposition'),     'wmIconposition convenience exists' );
ok ( $mw->can ('wmManage'),           'wmManage convenience exists' );
ok ( $mw->can ('wmForget'),           'wmForget convenience exists' );
ok ( !defined( $mw->wmGrid ),         'wmGrid query is empty before grid is set' );
ok ( !defined( $mw->wmIconposition ), 'wmIconposition query is empty before icon position is set' );

$mw->destroy;
done_testing;
