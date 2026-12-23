use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Derived;
use Tk86::Configure;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::P3Mega;
    use parent 'Tk86::Derived', 'Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'p3mega', %args );
    }

    sub Populate ( $self, $args ) {
        my $entry = $self->Component ( Entry => 'entry' );
        my $label = $self->Component ( Label => 'label', -text => 'label' );
        $self->ConfigSpecs (
            '-width'    => [ $entry,     'width',    'Width',    20 ],
            '-passive'  => [ 'PASSIVE',  'passive',  'Passive',  'p' ],
            '-callback' => [ 'CALLBACK', 'callback', 'Callback', undef ],
            '-method'   => ['METHOD'],
            '-set'      => [ 'SETMETHOD',  'set',        'Set',        0 ],
            '-selfopt'  => [ 'SELF',       'background', 'Background', 'white' ],
            '-child'    => [ 'CHILDREN',   'background', 'Background', 'white' ],
            '-adv'      => [ 'ADVERTISED', 'background', 'Background', 'white' ],
            DEFAULT     => [$entry],
        );
        $self->Delegates      ( DEFAULT => $entry );
        $self->ConfigDelegate ('label');
        return;
    }

    sub method ( $self, @args ) {
        $self->{_method} = $args[0] if @args;
        return $self->{_method};
    }

    sub set ( $self, @args ) {
        $self->{_set} = $args[0] if @args;
        return $self->{_set};
    }

    sub callback_target ( $self, @args ) {
        $self->{callback_args} = [@args];
        return 'callback-ok';
    }

    Tk86::Widget::Construct ( 'Tk86::Widget', 'Mega' );
}

my $mw = Tk86::MainWindow->new;

for my $name (
    qw(Button Canvas Checkbutton Entry Frame Label Labelframe Listbox Menu
    Menubutton Message Optionmenu Panedwindow Photo Pixmap Bitmap
    Radiobutton Scale Scrollbar Spinbox Text Toplevel)
    )
{
    ok ( Tk86::Widget->can ($name), "Widget exposes explicit $name constructor" );
}
isa_ok ( $mw->Photo ( -width => 2, -height => 2 ),
    'Tk86::Photo', 'explicit Photo constructor still creates a Photo' );
isa_ok ( $mw->Toplevel, 'Tk86::Toplevel', 'explicit Toplevel constructor creates a Toplevel' );
for my $spec (
    [ ScrlText    => 'Tk86::Text' ],
    [ ScrlROText  => 'Tk86::ROText' ],
    [ ScrlTiler   => 'Tk86::Tiler' ],
    [ SrclTixGrid => 'Tk86::TixGrid' ],
    )
{
    my ( $method, $class ) = @{$spec};
    my $scrolled = $mw->$method ();
    isa_ok ( $scrolled, 'Tk86::Scrolled',               "$method creates a Scrolled container" );
    isa_ok ( $scrolled->Subwidget ('scrolled'), $class, "$method wraps $class" );
    $scrolled->destroy;
}
isa_ok ( $mw->Mega, 'Local::P3Mega', 'Construct installs a widget factory' );
ok     ( $mw->can ('IsMega'), 'Construct installs the Is<name> predicate' );
ok     ( !$mw->IsMega,        'Construct predicate rejects unrelated widgets' );
ok     ( $mw->Mega->IsMega,   'Construct predicate accepts the constructed widget' );

my $plain = $mw->Frame;
my $child = $plain->Label ( -text => 'delegate' );
$plain->Advertise ( child => $child );
$plain->Delegates ( target => 'child' );
is ( ref( $plain->Delegates ),       'HASH', 'Widget Delegates returns the delegate hash' );
is ( $plain->DelegateFor ('target'), $child, 'Widget DelegateFor resolves advertised names' );
is ( $plain->_AutoloadTkWidget ('Label'),
    'Tk86::Widget::Label', '_AutoloadTkWidget returns the widget method name' );
$plain->_busy (0);
pass ('_busy handles a false bell flag');

my $box = Local::P3Mega->new ($mw);
isa_ok    ( $box, 'Local::P3Mega' );
is_deeply ( [ Tk86::Derived::_makelist ( [ 1, 2 ] ) ], [ 1, 2 ], '_makelist expands arrays' );
my %specs = ( '-a' => '-b', '-b' => ['target'] );
ok ( Tk86::Derived::_alias ( \%specs, '-a', '-c' ), '_alias links an alias chain' );
is ( $specs{'-c'}, '-b', '_alias copies the alias target' );
my $extra = $mw->Label ( -text => 'extra' );
is ( $box->Advertise ( extra => $extra ), $extra, 'Derived Advertise returns the widget' );
is ( $box->Subwidget ('extra'),           $extra, 'Derived Advertise registers the subwidget' );

my $width_alias = $box->Subconfigure ('-width');
isa_ok ( $width_alias, 'Tk86::Configure', 'Subconfigure returns a Configure alias' );
is     ( $width_alias->cget, 20, 'Subconfigure alias cget reaches the target' );
$width_alias->configure (33);
is ( $box->cget ('-width'), 33, 'Subconfigure alias configure updates the target' );
my $passive_alias = $box->Subconfigure ('-passive');
is ( $passive_alias->cget, 'p', 'PASSIVE Subconfigure cget' );
$passive_alias->configure ('stored');
is ( $box->cget ('-passive'), 'stored', 'PASSIVE Subconfigure configure' );
$box->_configure ( '-passive', 'direct' );
is ( $box->_cget ('-passive'), 'direct', 'Derived _configure/_cget helpers' );
my $callback_alias = $box->Subconfigure ('-callback');
$callback_alias->configure ( [ $box, 'callback_target', 'extra' ] );
is ( $box->Callback ( '-callback', 'arg' ), 'callback-ok', 'CALLBACK Subconfigure configure' );
$box->_callback ( '-callback', sub { return 'direct-callback' } );
is ( $box->Callback ('-callback'), 'direct-callback', 'Derived _callback helper' );
my $method_alias = $box->Subconfigure ('-method');
$method_alias->configure ('method-value');
is ( $box->cget ('-method'), 'method-value', 'METHOD Subconfigure configure' );
my $set_alias = $box->Subconfigure ('-set');
$set_alias->configure (7);
is ( $box->cget ('-set'), 7, 'SETMETHOD Subconfigure configure' );
my $self_alias = $box->Subconfigure ('-selfopt');
$self_alias->configure ('#112233');
is ( $box->cget ('-selfopt'), '#112233', 'SELF Subconfigure configure' );
my @child_alias = $box->Subconfigure ('-child');
$_->configure ('#223344') for @child_alias;
is ( $box->Subwidget ('entry')->cget ('-background'), '#223344',
    'CHILDREN Subconfigure configure' );
my @adv_alias = $box->Subconfigure ('-adv');
$_->configure ('#334455') for @adv_alias;
is ( $box->Subwidget ('entry')->cget ('-background'),
    '#334455', 'ADVERTISED Subconfigure configure' );
my @subconfigure = $box->Subconfigure;
ok (
    scalar @subconfigure && ref( $subconfigure[0] ) eq 'Tk86::Configure',
    'Subconfigure with no option returns default aliases'
);
is ( $box->cget ('-labelText'), '', 'Frame ConfigDelegate exposes subwidget options' );
$box->configure ( '-labelText' => 'delegated' );
is ( $box->Subwidget ('label')->cget ('-text'),
    'delegated', 'Frame ConfigDelegate configures the subwidget' );

$mw->command ( [ $^X, '-p3-test' ] );
is ( $mw->CmdLine->[1], '-p3-test', 'CmdLine returns the command array' );
$mw->command ( [] );
$mw->apply_command_line;
ok (
    ref( $mw->CmdLine ) eq 'ARRAY' && @{ $mw->CmdLine },
    'apply_command_line initializes the command'
);
$mw->command ( [ $^X, '-geometry', '200x100', '-iconic', '-keep' ] );
$mw->WMSaveYourself;
my $saved = join ' ', @{ $mw->CmdLine };
like ( $saved, qr/-geometry\s+\d+x\d+/, 'WMSaveYourself records geometry' );
like ( $saved, qr/-keep/,               'WMSaveYourself preserves unrelated arguments' );
$mw->InitBindings;
like (
    Tk86::invoke ( 'event', 'info', '<<Cut>>' ),
    qr/Control-Key-x/,
    'InitBindings adds Cut virtual event'
);
like (
    Tk86::invoke ( 'bind', 'all', '<<LeftTab>>' ),
    qr/^::tk86MainWindowAction FocusPrev /,
    'InitBindings binds LeftTab traversal'
);
like (
    Tk86::invoke ( 'bind', 'all', '<Tab>' ),
    qr/^::tk86MainWindowAction FocusNext /,
    'InitBindings binds Tab focus traversal'
);
my $menu_button = $mw->Menubutton ( -text => 'File', -underline => 0, -menuitems => [] );
is ( $mw->TraverseToMenu ('f'), $menu_button, 'TraverseToMenu finds the matching menubutton' );
is ( $mw->FirstMenu,            $menu_button, 'FirstMenu finds the first menubutton' );

{
    require Tk86::After;
    my $cancelled = 0;
    my $after     = Tk86::After->new ( $mw, 1000, sub { $cancelled++ } );
    is ( $after->submit, $after, 'After submit resubmits and returns the object' );
    Tk86::After::_cancelAll ($mw);
    $mw->update;
    is ( $cancelled, 0, 'After _cancelAll cancels pending callbacks' );
    ok ( !keys %{ $mw->{_after_objects} // {} },
        'After _cancelAll clears widget callback registry' );
}

{
    my $animation = $mw->Animation;
    is ( $animation->gif_sequence ( -file => 't/data/anim3.gif' ),
        3, 'Animation gif_sequence loads frames through Tcl' );
    $animation->_get_gif_info;
    ok (
        defined( $animation->{_period_} ) && defined( $animation->{_loop_} ),
        'Animation _get_gif_info fills compatibility metadata'
    );
    is ( $animation->_next_image ( 1, 1 ), 1, 'Animation _next_image advances a frame' );
    is ( $animation->next_image_in_animation (1),
        '', 'Animation next_image_in_animation advances a frame' );
    $animation->destroy;
}

{
    my $balloon = $mw->Balloon;
    $balloon->_destroyed;
    $balloon->destroy;
    pass ('Balloon _destroyed compatibility hook');
}

{
    require Tk86::Canvas;
    my $encoding = Tk86::Canvas::CreatePostscriptEncoding (undef);
    like ( $encoding, qr/\A\/CurrentEncoding \[\n/, 'Canvas CreatePostscriptEncoding header' );
    like ( $encoding, qr/\] def\n\z/,               'Canvas CreatePostscriptEncoding footer' );
}

{
    require Tk86::Clipboard;
    is_deeply ( [ Tk86::Clipboard->clipEvents ], [qw(Copy Cut Paste)],
        'Clipboard clipEvents list' );
    is ( Tk86::Clipboard->ClassInit ($mw), 'Tk86::Clipboard', 'Clipboard ClassInit returns class' );
    my $entry = $mw->Entry;
    Tk86::Clipboard::clipboardSet ( $entry, '--', 'clip-value' );
    is (
        Tk86::Clipboard::clipboardGet ($entry),
        'clip-value',
        'Clipboard class clipboardGet delegates to the widget'
    );
    $entry->destroy;
}

{
    require Tk86::ColorSelect;
    my @paths = Tk86::ColorSelect::_rgbTxtPath ();
    ok (
        ( grep { $_ eq '/usr/share/X11/rgb.txt' } @paths ),
        'ColorSelect _rgbTxtPath includes the Debian rgb.txt path'
    );
}

{
    require Tk86::DummyEncode;
    is ( Tk86::DummyEncode->encode ('abc'), 'abc', 'DummyEncode top-level encode' );
    is ( Tk86::DummyEncode->decode ('xyz'), 'xyz', 'DummyEncode top-level decode' );
    require Tk86::Event::IO;
    my $out = '';
    {
        local *STDOUT;
        open STDOUT, '>', \$out or die "cannot capture STDOUT: $!";
        _p3_print_args_probe ( 'a', 'b' );
    }
    like ( $out, qr/\(a,b\)\n\z/, 'Event::IO PrintArgs prints arguments' );
    require Tk86::Font;
    is ( Tk86::Font::_xonly (), '*', 'Font _xonly returns the wildcard pattern' );
}

sub _p3_print_args_probe {
    Tk86::Event::IO::PrintArgs (@_);
    return;
}

{
    require Tk86::Image;
    require Tk86::ItemStyle;
    is ( Tk86::Image->ClassInit ($mw), 'Tk86::Image', 'Image ClassInit returns class' );
    ok ( !defined( Tk86::Image->Install ($mw) ), 'Image Install is a no-op' );
    is ( Tk86::ItemStyle->ClassInit ($mw), 'Tk86::ItemStyle', 'ItemStyle ClassInit returns class' );
    ok ( !defined( Tk86::ItemStyle->Install ($mw) ), 'ItemStyle Install is a no-op' );
    ok ( Tk86::Image->can ('Construct'),             'Image exposes Construct' );
}

{
    require Tk86::MsgBox;
    ok ( Tk86::MsgBox->can ('_tk_messageBox'), 'MsgBox exposes _tk_messageBox' );
    $mw->after (
        1,
        sub {
            my ($dialog) = grep { $_->isa ('Tk86::MsgBox') } $mw->children;
            $dialog->Subwidget ('ok')->invoke if $dialog;
            return;
        }
    );
    is ( Tk86::MsgBox::_tk_messageBox ( -parent => $mw, -type => 'ok', -message => 'probe' ),
        'ok', 'MsgBox _tk_messageBox shows and returns the button value' );
}

{
    my $value = 0;
    my $bar   = $mw->ProgressBar ( -from => 0, -to => 100, -variable => \$value );
    $bar->_layoutRequest (4);
    $mw->update;
    is ( $bar->_arrange, $bar, 'ProgressBar _arrange returns the widget' );
    $bar->ConfigChanged ( {}, { '-from' => 10 } );
    $mw->update;
    ok ( defined( $bar->cget ('-from') ), 'ProgressBar ConfigChanged compatibility method' );
    $bar->Destroyed;
    ok ( !tied($value), 'ProgressBar Destroyed releases the variable trace' );
    $bar->destroy;
}

{
    require Tk86::Reindex;
    require Tk86::ReindexedText;
    is ( Tk86::Reindex::_count_options ( '-count', '2', '-x' ),
        3, 'Reindex _count_options counts option arguments' );
    is_deeply (
        Tk86::Reindex::_find_dump_index ( '-count', '2' ),
        [ 2, 3 ],
        'Reindex _find_dump_index'
    );
    is_deeply ( Tk86::Reindex::_find_search_index ('-all'), [ 2, 3 ],
        'Reindex _find_search_index' );
    is_deeply ( Tk86::Reindex::_find_tag_index ('names'), [1], 'Reindex _find_tag_index names' );
    is_deeply ( Tk86::Reindex::_find_tag_index ('add'),   [ 2, 3 ], 'Reindex _find_tag_index add' );
    is_deeply ( Tk86::Reindex::_find_tag_index ('ranges'), [-1], 'Reindex _find_tag_index ranges' );
    is_deeply ( Tk86::Reindex::_find_mark_index ('set'),   [ 2], 'Reindex _find_mark_index set' );
    is_deeply ( Tk86::Reindex::_find_mark_index ('next'),  [ 1], 'Reindex _find_mark_index next' );
    my $reindexed = $mw->ReindexedText ( -linestart => 0 );
    $reindexed->insert ( 'end', "alpha\nbeta\n" );
    is ( $reindexed->cget ('-linestart'), 0, 'ReindexedText cget -linestart' );
    is ( $reindexed->configure ('-linestart')->[0],
        '-linestart', 'ReindexedText configure query -linestart' );
    is ( $reindexed->get ( '0.0', '0.0 lineend' ),
        'alpha', 'ReindexedText translates user index 0 to native line 1' );
    is ( $reindexed->index ('1.0'), '1.0', 'ReindexedText translates returned indexes' );
    $reindexed->destroy;
}

{
    my $tree = $mw->Tree;
    $tree->add ( 'root',   -text => 'root' );
    $tree->add ( 'root.a', -text => 'a' );
    $tree->add ( 'root.b', -text => 'b' );
    is_deeply (
        [ $tree->_get_childinfos ( 2, 0, 'root' ) ],
        [ 'root.a', 'root.b' ],
        'Tree _get_childinfos collects descendants'
    );
    $tree->destroy;
}

{
    require Tk86::Wm;
    Tk86::Wm->Populate ($mw);
    pass ('Wm Populate compatibility method');
}

{
    is_deeply (
        [ Tk86::SplitString ('a "b c" {d e}') ],
        [ 'a', 'b c', 'd e' ],
        'Tk SplitString parses a Tcl-style list'
    );
    like (
        Tk86::TranslateFileName ('~/probe'),
        qr{/probe\z},
        'Tk TranslateFileName expands a home-relative path'
    );
    ok ( defined( Tk86::findINC ('strict.pm') ),     'Tk findINC locates a module' );
    ok ( defined( Tk86::getEncoding ('iso8859-1') ), 'Tk getEncoding resolves iso8859-1' );
    ok (
        defined( Tk86::getEncoding ('X11ControlChars') ),
        'Tk getEncoding resolves X11ControlChars'
    );
    ok ( defined(Tk86::ImageNames),      'Tk ImageNames is available' );
    ok ( defined(Tk86::ImageTypes),      'Tk ImageTypes is available' );
    ok ( defined(Tk86::Time_So_Far),     'Tk Time_So_Far is available' );
    ok ( defined( Tk86::interps ($mw) ), 'Tk interps returns a list' );
    is ( Tk86::updateWidgets ($mw), $mw, 'Tk updateWidgets returns the widget' );
    is ( Tk86::idletasks ($mw),     $mw, 'Tk idletasks returns the widget' );
    my %adapted = Tk86::_adapt_path_to_os ( -initialdir => '/tmp' );
    is   ( $adapted{-initialdir}, '/tmp', 'Tk _adapt_path_to_os keeps Unix paths' );
    like ( $mw->backtrace ('probe'), qr/^probe\n/, 'Widget backtrace adds a trace header' );
    ok   ( !eval { Tk86::BackTrace ( $mw, 'boom' ); 1 }, 'Tk BackTrace throws an error' );
    like ( $@, qr/boom/, 'Tk BackTrace includes the message' );
    my $take_button = $mw->Button ( -takefocus => 0 )->pack;
    $mw->update;
    is ( $take_button->FocusOK, 0, 'Widget FocusOK honors -takefocus 0' );
    $take_button->configure ( -takefocus => 1 );
    is ( $take_button->FocusOK, 1, 'Widget FocusOK honors -takefocus 1' );
    is ( ref( $take_button->getNextFocus ), 'Tk86::Button',
        'Widget getNextFocus returns a widget' );
    is ( ref( $take_button->getPrevFocus ), 'Tk86::Button',
        'Widget getPrevFocus returns a widget' );
    ok              ( defined( Tk86->can ('FDialog') ),         'Tk FDialog is available' );
    ok              ( defined( Tk86->can ('ColorDialog') ),     'Tk ColorDialog is available' );
    ok              ( defined( Tk86->can ('DirDialog') ),       'Tk DirDialog is available' );
    ok              ( defined( Tk86->can ('MessageBox') ),      'Tk MessageBox is available' );
    ok              ( defined( Tk86->can ('messageBox') ),      'Tk messageBox is available' );
    ok              ( defined( Tk86->can ('chooseColor') ),     'Tk chooseColor is available' );
    ok              ( defined( Tk86->can ('chooseDirectory') ), 'Tk chooseDirectory is available' );
    ok              ( defined( Tk86->can ('getOpenFile') ),     'Tk getOpenFile is available' );
    ok              ( defined( Tk86->can ('getSaveFile') ),     'Tk getSaveFile is available' );
    ok              ( defined( Tk86->can ('InitClass') ),       'Tk InitClass is available' );
    ok              ( defined( Tk86->can ('Methods') ),         'Tk Methods is available' );
    ok              ( defined( Tk86->can ('SelectionOwn') ),    'Tk SelectionOwn is available' );
    ok              ( defined( Tk86->can ('SelectionOwner') ),  'Tk SelectionOwner is available' );
    Tk86::InitClass ( 'Tk86::Widget', $mw );
    pass            ('Tk InitClass accepts a widget parent');
    Tk86::Methods   ();
    pass            ('Tk Methods accepts an empty method list');
    my $selection_error = eval { Tk86::Selection ( $mw, 'own' ); 1 };
    ok   ( !$selection_error, 'Tk Selection rejects the own alias' );
    like ( $@, qr/Use SelectionOwn/, 'Tk Selection reports the replacement' );
}

$mw->destroy;
done_testing ();
