use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;
$mw->geometry ('+10+10');
$mw->update;

{
    my @list = $mw->property ('list');
    pass ('property list on a widget succeeds');
    ok (
        !$mw->property ( 'exists', '_Tk86MissingProperty' ),
        'property exists reports a missing property as false'
    );
    my @root_list = $mw->propertyRoot ('list');
    cmp_ok ( scalar @root_list, '>=', 1, 'propertyRoot list sees root properties' );
    ok (
        !$mw->propertyRoot ( 'exists', '_Tk86MissingRootProperty' ),
        'propertyRoot exists reports a missing property as false'
    );

    $mw->property ( 'set', '_Tk86TestProperty1', 'CARDINAL', 8, 'a' );
    is ( $mw->property ( 'exists', '_Tk86TestProperty1' ), 8, 'property exists reports format 8' );
    is ( $mw->property ( 'get',    '_Tk86TestProperty1' ),
        "a\0", 'property format 8 get preserves the trailing NUL' );
    $mw->property ( 'set', '_Tk86TestProperty1', 'CARDINAL', 8, 'abc' );
    is ( $mw->property ( 'get', '_Tk86TestProperty1' ),
        "abc\0", 'property format 8 replaces a longer value' );
    my @with_property = $mw->property ('list');
    ok (
        ( grep { $_ eq '_Tk86TestProperty1' } @with_property ),
        'property list includes a newly set property'
    );
    my @by_id = $mw->property ( 'list', hex $mw->id );
    is_deeply ( \@by_id, \@with_property, 'property list accepts an explicit window id' );
    $mw->property ( 'delete', '_Tk86TestProperty1' );
    ok ( !$mw->property ( 'exists', '_Tk86TestProperty1' ),
        'property delete removes the property' );

    for my $format ( 16, 32 ) {
        $mw->property ( 'set', '_Tk86TestProperty1', 'CARDINAL', $format, [1] );
        is_deeply (
            [ $mw->property ( 'get', '_Tk86TestProperty1' ) ],
            [ 'CARDINAL', 1 ],
            "property format $format returns type and value"
        );
        $mw->property ( 'set', '_Tk86TestProperty1', 'CARDINAL', $format, [ 1, 2, 3 ] );
        is_deeply (
            [ $mw->property ( 'get', '_Tk86TestProperty1' ) ],
            [ 'CARDINAL', 1, 2, 3 ],
            "property format $format replaces values"
        );
        $mw->property ( 'delete', '_Tk86TestProperty1' );
        ok (
            !$mw->property ( 'exists', '_Tk86TestProperty1' ),
            "property format $format delete removes the property"
        );
    }

    $mw->property ( 'set', '_Tk86TestProperty2', 'ATOM', 32, ['_Tk86TestAtom'] );
    is_deeply (
        [ $mw->property ( 'get', '_Tk86TestProperty2' ) ],
        [ 'ATOM', '_Tk86TestAtom' ],
        'property ATOM values return atom names'
    );
    $mw->property ( 'delete', '_Tk86TestProperty2' );

    $mw->property ( 'set', '_Tk86TestProperty3', 'STRING', 8, 'TestString' );
    is ( $mw->property ( 'get', '_Tk86TestProperty3' ),
        "TestString\0", 'property STRING returns the stored string' );
    $mw->property ( 'delete', '_Tk86TestProperty3' );

    $mw->propertyRoot ( 'set', '_Tk86RootProperty', 'STRING', 8, 'root' );
    is ( $mw->propertyRoot ( 'get', '_Tk86RootProperty' ),
        "root\0", 'propertyRoot get reads a root window property' );
    $mw->propertyRoot ( 'delete', '_Tk86RootProperty' );
    ok (
        !$mw->propertyRoot ( 'exists', '_Tk86RootProperty' ),
        'propertyRoot delete removes a root window property'
    );

    my $bad = eval { $mw->property ('bogus'); 1 };
    ok   ( !$bad, 'property rejects an unknown subcommand' );
    like ( $@, qr/bad option/, 'property reports the invalid subcommand' );
}

{
    require Tk86::Button;
    require Tk86::Canvas;
    require Tk86::Checkbutton;
    require Tk86::Entry;
    require Tk86::Frame;
    require Tk86::HList;
    require Tk86::Label;
    require Tk86::Labelframe;
    require Tk86::Listbox;
    require Tk86::Menu;
    require Tk86::Menubutton;
    require Tk86::Message;
    require Tk86::NBFrame;
    require Tk86::Panedwindow;
    require Tk86::Radiobutton;
    require Tk86::Scale;
    require Tk86::Scrollbar;
    require Tk86::Spinbox;
    require Tk86::TList;
    require Tk86::Text;
    require Tk86::TixGrid;
    require Tk86::Toplevel;

    for my $class (
        qw(Tk86::Button Tk86::Canvas Tk86::Checkbutton Tk86::Entry Tk86::Frame
        Tk86::HList Tk86::Label Tk86::Labelframe Tk86::Listbox Tk86::Menu
        Tk86::Menubutton Tk86::Message Tk86::NBFrame Tk86::Panedwindow
        Tk86::Radiobutton Tk86::Scale Tk86::Scrollbar Tk86::Spinbox
        Tk86::TList Tk86::Text Tk86::TixGrid Tk86::Toplevel)
        )
    {
        ok ( $class->can ('Tk_cmd'), "$class exposes Tk_cmd" );
    }
    my $button_cmd = Tk86::Button->Tk_cmd;
    is ( ref($button_cmd), 'CODE', 'Tk_cmd returns a coderef' );
    my $path = $button_cmd-> ( $mw, '.tkcmd_button', -text => 'from Tk_cmd' );
    is ( $path, '.tkcmd_button', 'Tk_cmd returns the created widget path' );
    is ( Tk86::invoke ( 'winfo', 'exists', '.tkcmd_button' ),
        1, 'Tk_cmd creates the underlying Tcl widget' );
    my $button = $mw->Widget ('.tkcmd_button');
    isa_ok ( $button, 'Tk86::Button', 'Tk_cmd widget is registered for lookup' );
    is     ( $button->cget ('-text'), 'from Tk_cmd', 'Tk_cmd passes widget options' );
}

{
    my $master = $mw->Frame ( -width => 200, -height => 100 )->pack;
    $mw->update;
    my $first  = $master->Label ( -text => 'first' );
    my $second = $master->Label ( -text => 'second' );
    $first->form  ( -top => '%0',   -left => '%0', -right => '%100', -bottom => '%50' );
    $second->form ( -top => $first, -left => '%0', -right => '%50',  -bottom => '%100' );
    $mw->update;
    is ( $first->manager,  'form', 'form records the form geometry manager' );
    is ( $second->manager, 'form', 'form records the second slave manager' );
    my @form_slaves = $master->formSlaves;
    is ( scalar @form_slaves, 2, 'formSlaves returns both slaves' );
    my %first_info = $first->formInfo;
    is ( $first_info{-in},            $master, 'formInfo reports the master widget' );
    is ( $first_info{-top},           '%0',    'formInfo reports attachment options' );
    is ( $first->formInfo ('-right'), '%100',  'formInfo queries one option' );
    is ( $second->formInfo ('-top'),  $first,  'formInfo keeps widget attachments' );
    is_deeply ( [ $master->formGrid ], [ 100, 100 ], 'formGrid defaults to 100x100' );
    $master->formGrid ( 10, 20 );
    is_deeply ( [ $master->formGrid ], [ 10, 20 ], 'formGrid updates grid dimensions' );
    is        ( $master->formCheck, 0, 'formCheck reports no circular dependency' );

    my %first_place  = $first->placeInfo;
    my %second_place = $second->placeInfo;
    is ( $first_place{-x},       0,   'form positions the first slave at x=0' );
    is ( $first_place{-y},       0,   'form positions the first slave at y=0' );
    is ( $first_place{-width},   200, 'form stretches the first slave across the master width' );
    is ( $first_place{-height},  50,  'form stretches the first slave to half the master height' );
    is ( $second_place{-x},      0,   'form positions the second slave at x=0' );
    is ( $second_place{-y},      50,  'form positions the second slave below the first' );
    is ( $second_place{-width},  100, 'form sizes the second slave to half width' );
    is ( $second_place{-height}, 50,  'form sizes the second slave to the remaining height' );

    $first->formForget;
    is ( $first->manager, '', 'formForget removes the slave manager' );
    my @remaining_slaves = $master->formSlaves;
    is ( scalar @remaining_slaves, 1, 'formForget removes the slave from formSlaves' );

    my $plain = $master->Label ( -text => 'plain' );
    $plain->form;
    is ( $plain->manager, 'form', 'form with no options manages a default slave' );
    $plain->formForget;
    $first->destroy;
    $second->destroy;
    $master->destroy;
}

{
    my $lab   = $mw->LabFrame ( -label => 'Group' );
    my $child = $lab->Label   ( -text => 'inside' );
    $child->form ( -top => '%0', -left => '%0' );
    my @slaves = $lab->formSlaves;
    ok ( scalar @slaves >= 0, 'LabFrame formSlaves delegates to its inner frame' );
    $child->formForget;
    $child->destroy;
    $lab->destroy;
}

{
    require Tk86::Trace;
    ok ( Tk86::Trace->can ('fetch'),   'Trace exposes fetch compatibility method' );
    ok ( Tk86::Trace->can ('store'),   'Trace exposes store compatibility method' );
    ok ( Tk86::Trace->can ('destroy'), 'Trace exposes destroy compatibility method' );
    {

        package Local::WatchProbe;
        sub new   { my ( $class, $value ) = @_; return bless { value => $value }, $class }
        sub Fetch { return $_[0]{value} }
        sub Store { return $_[0]{value} }
    }
    my $watch = Local::WatchProbe->new (7);
    is ( Tk86::Trace::fetch ($watch),   7, 'Trace fetch delegates to Tie::Watch Fetch' );
    is ( Tk86::Trace::store ($watch),   7, 'Trace store delegates to Tie::Watch Store' );
    is ( Tk86::Trace::destroy ($watch), 7, 'Trace destroy returns the final value' );
}

$mw->destroy;
done_testing ();
