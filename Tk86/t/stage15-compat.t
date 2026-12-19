use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86          ();
use Tk86::Derived ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::Stage15Box;
    use parent 'Tk86::Derived', 'Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'stage15box', %args );
    }

    sub Populate ( $self, $args ) {
        my $child = Tk86::Frame->new ($self);
        $child->pack;
        $self->{_child} = $child;
        return;
    }
}

my $mw = Tk86::MainWindow->new;

sub color_values {
    my ($widget) = @_;
    return ( eval { $widget->cget ('-background') }, eval { $widget->cget ('-foreground') } );
}

# 1. Tk::Derived ConfigDefault auto background/foreground specs and child propagation.
{
    my $box   = Local::Stage15Box->new ($mw);
    my $child = $box->{_child};
    isa_ok ( $child, 'Tk86::Frame', 'Derived widget creates a child' );
    is     ( $box->cget ('-background'), '#d9d9d9', 'Derived auto background default' );
    is     ( $box->cget ('-foreground'), '#000000', 'Derived auto foreground default' );
    is (
        $child->cget ('-background'),
        $box->cget ('-background'),
        'Derived initial background reaches child'
    );
    is (
        $child->cget ('-foreground'),
        $box->cget ('-foreground'),
        'Derived initial foreground reaches child'
    );

    my $specs = $box->ConfigSpecs;
    ok ( exists $specs->{-background}, 'Derived ConfigSpecs exposes auto -background' );
    ok ( exists $specs->{-foreground}, 'Derived ConfigSpecs exposes auto -foreground' );
    ok ( exists $specs->{-bg},         'Derived ConfigSpecs exposes auto -bg alias' );
    ok ( exists $specs->{-fg},         'Derived ConfigSpecs exposes auto -fg alias' );

    $box->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $box->cget ('-background'),   '#112233', 'Derived configure background' );
    is ( $box->cget ('-foreground'),   '#445566', 'Derived configure foreground' );
    is ( $child->cget ('-background'), '#112233', 'Derived background propagates to child' );
    is ( $child->cget ('-foreground'), '#445566', 'Derived foreground propagates to child' );

    $box->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $box->cget ('-background'),   '#223344', 'Derived -bg alias updates background' );
    is ( $child->cget ('-background'), '#223344', 'Derived -bg propagates to child' );
    is ( $child->cget ('-foreground'), '#556677', 'Derived -fg propagates to child' );

    my $rows = $box->configure;
    my %rows = map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows};
    ok ( exists $rows{-background}, 'Derived full configure lists -background' );
    ok ( exists $rows{-foreground}, 'Derived full configure lists -foreground' );
    ok ( exists $rows{-bg},         'Derived full configure lists -bg' );
    ok ( exists $rows{-fg},         'Derived full configure lists -fg' );
    $box->destroy;
}

# 2. Labelframe constructor foreground/fg native parity.
{
    my $lf =
        $mw->Labelframe ( -label => 'Group', -foreground => '#102030', -background => '#405060' );
    is ( $lf->cget ('-foreground'), '#102030', 'Labelframe constructor foreground' );
    is ( $lf->cget ('-fg'),         '#102030', 'Labelframe constructor fg alias' );
    is ( $lf->cget ('-background'), '#405060', 'Labelframe constructor background' );
    is ( $lf->cget ('-label'),      'Group',   'Labelframe constructor label' );

    my $lf_alias = $mw->Labelframe ( -fg => '#708090' );
    is ( $lf_alias->cget ('-foreground'), '#708090', 'Labelframe constructor -fg alias' );
    $lf_alias->configure ( -fg => '#abcdef' );
    is ( $lf_alias->cget ('-foreground'), '#abcdef', 'Labelframe configure -fg' );

    my $query = $lf->configure ('-foreground');
    is ( $query->[4], '#102030', 'Labelframe configure -foreground query value' );
    my $default = $mw->Labelframe;
    is ( $default->cget ('-foreground'), '#000000', 'Labelframe default foreground' );
    $default->destroy;
    $lf_alias->destroy;
    $lf->destroy;
}

# 3. LabEntry initial and runtime color propagation.
{
    my $entry = $mw->LabEntry (
        -label      => 'Name',
        -background => '#101010',
        -foreground => '#202020',
    );
    my $inner = $entry->Subwidget ('entry');
    my $label = $entry->Subwidget ('label');
    is ( $inner->cget ('-background'), '#101010', 'LabEntry constructor background reaches entry' );
    is ( $inner->cget ('-foreground'), '#202020', 'LabEntry constructor foreground reaches entry' );
    is ( $label->cget ('-foreground'), '#202020', 'LabEntry constructor foreground reaches label' );
    is ( $label->cget ('-background'),
        '#d9d9d9', 'LabEntry constructor keeps default label background' );
    is ( $entry->cget ('-background'), '#101010', 'LabEntry root background delegates entry' );
    is ( $entry->cget ('-foreground'), '#202020', 'LabEntry root foreground delegates entry' );

    $entry->configure ( -background => '#111111', -foreground => '#222222' );
    is ( $inner->cget ('-background'), '#111111', 'LabEntry configure background reaches entry' );
    is ( $inner->cget ('-foreground'), '#222222', 'LabEntry configure foreground reaches entry' );
    is ( $label->cget ('-background'), '#111111', 'LabEntry configure background reaches label' );
    is ( $label->cget ('-foreground'), '#222222', 'LabEntry configure foreground reaches label' );

    $label->configure ( -background => '#333333', -foreground => '#444444' );
    $entry->configure ( -bg         => '#555555', -fg         => '#666666' );
    is ( $label->cget ('-background'), '#555555',
        'LabEntry -bg alias overwrites label background' );
    is ( $label->cget ('-foreground'), '#666666',
        'LabEntry -fg alias overwrites label foreground' );
    is ( $inner->cget ('-background'), '#555555', 'LabEntry -bg alias updates entry' );
    $entry->destroy;

    my $default = $mw->LabEntry ( -label => 'Default' );
    is ( $default->Subwidget ('entry')->cget ('-background'),
        '#d9d9d9', 'LabEntry default background follows frame background' );
    is ( $default->Subwidget ('label')->cget ('-background'),
        '#d9d9d9', 'LabEntry default label background' );
    $default->destroy;
}

# 4. Pane option construction and inner/canvas/scrollbar color propagation.
{
    my $pane = $mw->Pane (
        -label      => 'PaneLabel',
        -background => '#102030',
        -foreground => '#405060',
    );
    my $inner  = $pane->Subwidget ('frame');
    my $canvas = $pane->Subwidget ('canvas');
    isa_ok ( $inner, 'Tk86::Frame', 'Pane with label constructs inner frame' );
    is ( $pane->Subwidget ('label')->cget ('-text'),
        'PaneLabel', 'Pane label option created label' );
    is ( $inner->cget ('-background'),
        '#102030', 'Pane constructor background reaches inner frame' );
    is ( $inner->cget ('-foreground'),
        '#405060', 'Pane constructor foreground reaches inner frame' );
    is ( $canvas->cget ('-background'), '#102030', 'Pane constructor background reaches canvas' );

    $pane->configure ( -background => '#223344', -foreground => '#556677' );
    is ( $inner->cget ('-background'), '#223344', 'Pane configure background reaches inner frame' );
    is ( $inner->cget ('-foreground'), '#556677', 'Pane configure foreground reaches inner frame' );
    is ( $canvas->cget ('-background'), '#223344', 'Pane configure background reaches canvas' );
    is ( $pane->Subwidget ('xscrollbar')->cget ('-background'),
        '#223344', 'Pane configure background reaches horizontal scrollbar' );
    is ( $pane->Subwidget ('yscrollbar')->cget ('-background'),
        '#223344', 'Pane configure background reaches vertical scrollbar' );

    $pane->configure ( -bg => '#667788', -fg => '#99aabb' );
    is ( $inner->cget ('-background'), '#667788', 'Pane -bg alias reaches inner frame' );
    is ( $inner->cget ('-foreground'), '#99aabb', 'Pane -fg alias reaches inner frame' );
    $pane->destroy;

    my $plain = $mw->Pane;
    is (
        $plain->Subwidget ('frame')->cget ('-background'),
        $plain->cget ('-background'),
        'Pane default inner frame background matches root'
    );
    $plain->destroy;
}

# 5. ColorSelect construction/configuration propagation to visible children.
{
    my $select = $mw->ColorSelect ( -background => '#101010', -foreground => '#202020' );
    my $names  = $select->{_names};
    is ( $names->cget ('-background'),
        '#101010', 'ColorSelect constructor background reaches listbox' );
    is ( $names->cget ('-foreground'),
        '#202020', 'ColorSelect constructor foreground reaches listbox' );
    my ($entry_widget) = grep { ref($_) eq 'Tk86::Entry' } $select->children;
    isa_ok ( $entry_widget, 'Tk86::Entry', 'ColorSelect has an entry child' );
    is ( $entry_widget->cget ('-background'), '#101010', 'ColorSelect background reaches entry' );
    is ( $entry_widget->cget ('-foreground'), '#202020', 'ColorSelect foreground reaches entry' );
    my @labels = grep { ref($_) eq 'Tk86::Label' } $select->children;
    ok ( scalar(@labels), 'ColorSelect has label children' );

    for my $label (@labels) {
        is ( $label->cget ('-background'), '#101010', 'ColorSelect background reaches label' );
        is ( $label->cget ('-foreground'), '#202020', 'ColorSelect foreground reaches label' );
    }
    ok (
        scalar(
            grep { $_->cget ('-background') eq '#101010' }
            grep { ref($_) eq 'Tk86::Frame' } $select->children
        ),
        'ColorSelect background reaches frame children'
    );

    $select->configure ( -fg => '#334455' );
    is ( $names->cget ('-foreground'),        '#334455', 'ColorSelect -fg alias reaches listbox' );
    is ( $entry_widget->cget ('-foreground'), '#334455', 'ColorSelect -fg alias reaches entry' );
    $select->configure ( -bg => '#667788' );
    is ( $names->cget ('-background'),        '#667788', 'ColorSelect -bg alias reaches listbox' );
    is ( $entry_widget->cget ('-background'), '#667788', 'ColorSelect -bg alias reaches entry' );
    is ( $select->cget ('-background'), '#667788',
        'ColorSelect root background follows configure' );
    is ( $select->cget ('-foreground'), '#334455',
        'ColorSelect root foreground follows configure' );
    $select->destroy;

    my $default = $mw->ColorSelect;
    my ($default_entry) = grep { ref($_) eq 'Tk86::Entry' } $default->children;
    is (
        $default_entry->cget ('-background'),
        $default->cget ('-background'),
        'ColorSelect default entry background follows root'
    );
    $default->destroy;
}

# 6. FileSelect propagation (initial/runtime, aliases, labels, entries, lists).
{
    my $select = $mw->FileSelect (
        -directory  => '.',
        -background => '#101010',
        -foreground => '#202020',
    );
    is ( $select->Subwidget ('dir_entry')->cget ('-background'),
        '#101010', 'FileSelect constructor background reaches dir entry' );
    is ( $select->Subwidget ('dir_entry')->cget ('-foreground'),
        '#202020', 'FileSelect constructor foreground reaches dir entry' );
    is ( $select->Subwidget ('file_entry')->cget ('-background'),
        '#101010', 'FileSelect constructor background reaches file entry' );
    is ( $select->Subwidget ('file_list')->cget ('-foreground'),
        '#202020', 'FileSelect constructor foreground reaches file list' );
    is ( $select->Subwidget ('file_list')->cget ('-background'),
        '#101010', 'FileSelect constructor background reaches file list' );

    $select->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $select->cget ('-background'), '#112233', 'FileSelect configure root background' );
    is ( $select->cget ('-foreground'), '#445566', 'FileSelect configure root foreground' );
    is ( $select->Subwidget ('dir_entry')->cget ('-background'),
        '#112233', 'FileSelect configure background reaches dir entry' );
    is ( $select->Subwidget ('file_entry')->cget ('-foreground'),
        '#445566', 'FileSelect configure foreground reaches file entry' );
    is ( $select->Subwidget ('file_list')->cget ('-background'),
        '#112233', 'FileSelect configure background reaches file list' );
    is ( $select->Subwidget ('file_list')->cget ('-foreground'),
        '#445566', 'FileSelect configure foreground reaches file list' );

    for my $button ( grep { ref($_) eq 'Tk86::Button' } $select->children ) {
        is ( $button->cget ('-background'), '#112233', 'FileSelect background reaches button' );
        is ( $button->cget ('-foreground'), '#445566', 'FileSelect foreground reaches button' );
    }

    $select->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $select->Subwidget ('dir_entry')->cget ('-background'),
        '#223344', 'FileSelect -bg alias reaches dir entry' );
    is ( $select->Subwidget ('dir_entry')->cget ('-foreground'),
        '#556677', 'FileSelect -fg alias reaches dir entry' );
    $select->destroy;

    my $default = $mw->FileSelect ( -directory => '.' );
    is (
        $default->Subwidget ('dir_entry')->cget ('-background'),
        $default->cget ('-background'),
        'FileSelect default dir entry background follows root'
    );
    is (
        $default->Subwidget ('file_list')->cget ('-background'),
        $default->cget ('-background'),
        'FileSelect default file list background follows root'
    );
    $default->destroy;
}

# 7. BrowseEntry propagation while preserving explicit label colors.
{
    my $browse = $mw->BrowseEntry (
        -choices    => [ 'a', 'b' ],
        -background => '#101010',
        -foreground => '#202020',
    );
    my $entry = $browse->Subwidget ('entry');
    my $arrow = $browse->Subwidget ('arrow');
    my $top   = $browse->Subwidget ('choices');
    is ( $entry->cget ('-background'), '#101010', 'BrowseEntry background reaches entry' );
    is ( $entry->cget ('-foreground'), '#202020', 'BrowseEntry foreground reaches entry' );
    is ( $arrow->cget ('-background'), '#101010', 'BrowseEntry background reaches arrow' );
    is ( $arrow->cget ('-foreground'), '#202020', 'BrowseEntry foreground reaches arrow' );
    is ( $top->cget ('-background'),   '#101010', 'BrowseEntry background reaches popup toplevel' );
    is ( $top->cget ('-foreground'),   '#202020', 'BrowseEntry foreground reaches popup toplevel' );

    $browse->configure ( -background => '#334455', -foreground => '#667788' );
    is ( $arrow->cget ('-background'), '#334455',
        'BrowseEntry configure background reaches arrow' );
    is ( $arrow->cget ('-foreground'), '#667788',
        'BrowseEntry configure foreground reaches arrow' );
    is ( $top->cget ('-background'), '#334455', 'BrowseEntry configure background reaches popup' );
    $browse->configure ( -bg => '#112233', -fg => '#445566' );
    is ( $arrow->cget ('-background'), '#112233', 'BrowseEntry -bg alias reaches arrow' );
    is ( $arrow->cget ('-foreground'), '#445566', 'BrowseEntry -fg alias reaches arrow' );
    $browse->destroy;

    my $labeled = $mw->BrowseEntry (
        -choices         => [],
        -label           => 'Pick',
        -labelForeground => 'red',
        -labelBackground => '#eeeeee',
    );
    my $label_widget = $labeled->Subwidget ('entry')->Subwidget ('label');
    is ( $label_widget->cget ('-foreground'), 'red',     'BrowseEntry label foreground preserved' );
    is ( $label_widget->cget ('-background'), '#eeeeee', 'BrowseEntry label background preserved' );
    $labeled->destroy;
}

# 8. IconList background propagation to canvas/scrollbar.
{
    my $icon = $mw->IconList ( -background => '#101010', -foreground => '#202020' );
    is ( $icon->cget ('-foreground'), '#202020', 'IconList constructor foreground' );
    is ( $icon->Subwidget ('canvas')->cget ('-background'),
        '#101010', 'IconList constructor background reaches canvas' );
    is ( $icon->Subwidget ('sbar')->cget ('-background'),
        '#101010', 'IconList constructor background reaches scrollbar' );
    $icon->configure ( -background => '#334455' );
    is ( $icon->Subwidget ('canvas')->cget ('-background'),
        '#334455', 'IconList configure background reaches canvas' );
    is ( $icon->Subwidget ('sbar')->cget ('-background'),
        '#334455', 'IconList configure background reaches scrollbar' );
    $icon->configure ( -bg => '#556677' );
    is ( $icon->Subwidget ('canvas')->cget ('-background'),
        '#556677', 'IconList -bg alias reaches canvas' );
    $icon->destroy;
}

# 9. ErrorDialog and ColorEditor direct-child color propagation.
{
    my $error = $mw->ErrorDialog ( -background => '#101010', -foreground => '#202020' );
    my $text  = $error->Subwidget ('text');
    is ( $text->cget ('-background'), '#101010', 'ErrorDialog background reaches text' );
    is ( $text->cget ('-foreground'), '#202020', 'ErrorDialog foreground reaches text' );
    my ($button) = grep { ref($_) eq 'Tk86::Button' } $error->children;
    isa_ok ( $button, 'Tk86::Button', 'ErrorDialog has close button child' );
    is     ( $button->cget ('-background'), '#101010', 'ErrorDialog background reaches button' );
    is     ( $button->cget ('-foreground'), '#202020', 'ErrorDialog foreground reaches button' );
    $error->configure ( -background => '#334455', -foreground => '#667788' );
    is ( $text->cget ('-background'), '#334455', 'ErrorDialog configure background reaches text' );
    is ( $button->cget ('-foreground'),
        '#667788', 'ErrorDialog configure foreground reaches button' );
    $error->destroy;

    my $editor = $mw->ColorEditor ( -background => '#101010', -foreground => '#202020' );
    my $select = $editor->Subwidget ('colorselect');
    is ( $select->cget ('-background'), '#101010', 'ColorEditor background reaches ColorSelect' );
    is ( $select->cget ('-foreground'), '#202020', 'ColorEditor foreground reaches ColorSelect' );
    is ( $editor->Subwidget ('status')->cget ('-foreground'),
        '#202020', 'ColorEditor foreground reaches status label' );
    $editor->configure ( -background => '#334455', -foreground => '#667788' );
    is ( $select->cget ('-background'),
        '#334455', 'ColorEditor configure background reaches ColorSelect' );
    is ( $select->cget ('-foreground'),
        '#667788', 'ColorEditor configure foreground reaches ColorSelect' );
    $editor->destroy;
}

# 10. Frames and Tilers without construction-time children do not propagate colors.
{
    my $frame = $mw->Frame ( -label => 'Caption' );
    my $label = $frame->Subwidget ('label');
    $frame->configure ( -background => '#101010', -foreground => '#202020' );
    is ( $label->cget ('-background'), '#d9d9d9', 'Frame label background stays independent' );
    is ( $label->cget ('-foreground'), '#000000', 'Frame label foreground stays independent' );
    $frame->destroy;

    my $tiler = $mw->Tiler;
    my $child = $tiler->Label ( -text => 'child' );
    $tiler->configure ( -background => '#101010', -foreground => '#202020' );
    is ( $child->cget ('-background'), '#d9d9d9', 'Tiler configure does not recolor later child' );
    is ( $child->cget ('-foreground'), '#000000', 'Tiler foreground does not recolor later child' );
    $tiler->destroy;
}

# 11. HList/TList/Dirlist internal child color propagation and ColorDialog.
{
    my $hlist = $mw->HList ( -background => '#101010', -foreground => '#202020' );
    is ( $hlist->Subwidget ('canvas')->cget ('-background'),
        '#101010', 'HList constructor background reaches canvas' );
    is ( $hlist->Subwidget ('sbar')->cget ('-background'),
        '#101010', 'HList constructor background reaches scrollbar' );
    $hlist->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $hlist->Subwidget ('canvas')->cget ('-background'),
        '#112233', 'HList configure background reaches canvas' );
    is ( $hlist->cget ('-foreground'), '#445566', 'HList configure foreground' );
    $hlist->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $hlist->Subwidget ('canvas')->cget ('-background'),
        '#223344', 'HList -bg alias reaches canvas' );
    is ( $hlist->cget ('-foreground'), '#556677', 'HList -fg alias configures foreground' );
    $hlist->destroy;

    my $tlist = $mw->TList ( -background => '#101010', -foreground => '#202020' );
    is ( $tlist->Subwidget ('listbox')->cget ('-background'),
        '#101010', 'TList constructor background reaches listbox' );
    is ( $tlist->Subwidget ('listbox')->cget ('-foreground'),
        '#202020', 'TList constructor foreground reaches listbox' );
    is ( $tlist->Subwidget ('sbar')->cget ('-background'),
        '#101010', 'TList constructor background reaches scrollbar' );
    $tlist->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $tlist->Subwidget ('listbox')->cget ('-background'),
        '#112233', 'TList configure background reaches listbox' );
    is ( $tlist->Subwidget ('listbox')->cget ('-foreground'),
        '#445566', 'TList configure foreground reaches listbox' );
    $tlist->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $tlist->Subwidget ('listbox')->cget ('-background'),
        '#223344', 'TList -bg alias reaches listbox' );
    is ( $tlist->Subwidget ('listbox')->cget ('-foreground'),
        '#556677', 'TList -fg alias reaches listbox' );
    $tlist->destroy;

    my $dirlist =
        $mw->Dirlist ( -directory => '.', -background => '#101010', -foreground => '#202020' );
    is ( $dirlist->Subwidget ('canvas')->cget ('-background'),
        '#101010', 'Dirlist constructor background reaches canvas' );
    $dirlist->configure ( -background => '#112233' );
    is ( $dirlist->Subwidget ('canvas')->cget ('-background'),
        '#112233', 'Dirlist configure background reaches canvas' );
    $dirlist->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $dirlist->Subwidget ('canvas')->cget ('-background'),
        '#223344', 'Dirlist -bg alias reaches canvas' );
    is ( $dirlist->cget ('-foreground'), '#556677', 'Dirlist -fg alias configures foreground' );
    $dirlist->destroy;

    my $dialog = $mw->ColorDialog (
        -initialcolor => 'red',
        -title        => 'Choose',
        -background   => '#101010',
        -foreground   => '#202020',
    );
    is ( $dialog->title,                'Choose',  'ColorDialog constructor title' );
    is ( $dialog->cget ('-background'), '#101010', 'ColorDialog constructor background' );
    is ( $dialog->cget ('-foreground'), '#202020', 'ColorDialog constructor foreground' );
    my $select = $dialog->{_select};
    is ( $select->cget ('-background'), '#101010', 'ColorDialog background reaches ColorSelect' );
    is ( $select->cget ('-foreground'), '#202020', 'ColorDialog foreground reaches ColorSelect' );
    $dialog->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $dialog->cget ('-background'), '#112233', 'ColorDialog configure background' );
    is ( $dialog->cget ('-foreground'), '#445566', 'ColorDialog configure foreground' );
    is ( $select->cget ('-background'),
        '#112233', 'ColorDialog configure background reaches ColorSelect' );
    is ( $select->cget ('-foreground'),
        '#445566', 'ColorDialog configure foreground reaches ColorSelect' );
    $dialog->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $select->cget ('-background'), '#223344', 'ColorDialog -bg alias reaches ColorSelect' );
    is ( $select->cget ('-foreground'), '#556677', 'ColorDialog -fg alias reaches ColorSelect' );
    $dialog->destroy;

    my $option = $mw->Optionmenu (
        -options    => [ 'a', 'b' ],
        -background => '#101010',
        -foreground => '#202020',
    );
    my $menu = $option->menu;
    isa_ok ( $menu, 'Tk86::Menu', 'Optionmenu exposes child menu' );
    is     ( $menu->cget ('-background'), '#101010', 'Optionmenu background reaches menu' );
    is     ( $menu->cget ('-foreground'), '#202020', 'Optionmenu foreground reaches menu' );
    $option->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $menu->cget ('-background'), '#112233', 'Optionmenu configure background reaches menu' );
    is ( $menu->cget ('-foreground'), '#445566', 'Optionmenu configure foreground reaches menu' );
    $option->configure ( -bg => '#223344', -fg => '#556677' );
    is ( $menu->cget ('-background'), '#223344', 'Optionmenu -bg alias reaches menu' );
    is ( $menu->cget ('-foreground'), '#556677', 'Optionmenu -fg alias reaches menu' );
    $option->destroy;

    my $fbox = $mw->FBox (
        -directory  => '.',
        -background => '#101010',
        -foreground => '#202020',
    );
    is ( $fbox->Subwidget ('dir_entry')->cget ('-background'),
        '#101010', 'FBox constructor background reaches dir entry' );
    is ( $fbox->Subwidget ('dir_entry')->cget ('-foreground'),
        '#202020', 'FBox constructor foreground reaches dir entry' );
    $fbox->configure ( -background => '#112233', -foreground => '#445566' );
    is ( $fbox->Subwidget ('file_list')->cget ('-background'),
        '#112233', 'FBox configure background reaches file list' );
    is ( $fbox->Subwidget ('file_list')->cget ('-foreground'),
        '#445566', 'FBox configure foreground reaches file list' );
    $fbox->destroy;
}

$mw->destroy;
done_testing ();
