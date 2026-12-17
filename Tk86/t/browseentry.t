use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw          = Tk86::MainWindow->new;
my $listcmdHits = 0;
my $browseHits  = 0;
my $browseValue;
my $text = '';
my $be   = $mw->BrowseEntry (
    -choices      => [ 'alpha', 'beta', 'gamma' ],
    -textvariable => \$text,
    -listcmd      => sub { $listcmdHits++ },
    -browsecmd    => sub { $browseHits++; $browseValue = $_[1] },
);
$be->pack;
$mw->update;
isa_ok ( $be,                         'Tk86::BrowseEntry' );
isa_ok ( $be->Subwidget ('entry'),    'Tk86::LabEntry', 'entry subwidget' );
isa_ok ( $be->Subwidget ('arrow'),    'Tk86::Button',   'arrow subwidget' );
isa_ok ( $be->Subwidget ('slistbox'), 'Tk86::Scrolled', 'scrolled listbox subwidget' );
isa_ok ( $be->Subwidget ('slistbox')->Subwidget ('listbox'),
    'Tk86::Listbox', 'inner listbox subwidget' );
is ( $be->size, 3, 'choices initialize the listbox' );
my @first = $be->get (0);
is ( $first[0], 'alpha', 'listbox get delegates' );

$be->insert ( 'end', 'delta' );
is ( $be->size, 4, 'insert adds a choice' );
$be->BtnDown;
is ( $listcmdHits,      1,             'listcmd runs when the popup opens' );
is ( $be->grabCurrent,  $be->PathName, 'popup takes a global grab' );
is ( $be->LbChoose (1), 'beta',        'LbChoose returns the selected value' );
is ( $be->grabCurrent,  '',            'choosing releases the popup grab' );
is ( $text,             'beta',        'selection updates the textvariable' );
is ( $browseHits,       1,             'browsecmd runs on selection' );
is ( $browseValue,      'beta',        'browsecmd receives the selected value' );

$be->configure ( -state => 'disabled' );
is ( $be->state, 'disabled', 'state can be configured' );
$be->configure ( -choices => [ 'one', 'two' ] );
is ( $be->size, 2, 'choices can be replaced' );

my $image = $mw->Photo ( -width => 8, -height => 8 );
$be->configure ( -arrowimage => $image );
is ( $be->cget ('-arrowimage')->Name, $image->Name, 'arrowimage option is stored' );
$be->configure ( -state => 'readonly' );
is ( $be->state,                                'readonly', 'readonly state is supported' );
is ( $be->Subwidget ('entry')->cget ('-state'), 'readonly', 'readonly state reaches the entry' );
$be->configure ( -state => 'normal' );

$be->configure ( -autolimitheight => 1, -autolistwidth => 1, -listwidth => 40 );
$be->choices   ( [ map { "choice$_" } 1 .. 20 ] );
is ( $be->size, 20, 'autolimit choices are retained' );
$be->BtnDown;
my $popup      = $be->Subwidget ('choices');
my $popup_list = $be->Subwidget ('slistbox')->Subwidget ('listbox');
is ( $popup_list->cget ('-height'), 10, 'autolimit caps the popup height' );
$mw->update;
my $geometry = $popup->geometry;
my ($popup_width) = $geometry =~ /^(\d+)x/;
ok ( defined($popup_width) && $popup_width > 40, 'autolistwidth grows the popup' );

ok ( length( Tk86::invoke ( 'bind', $popup_list->PathName, '<Return>' ) ),
    'Return is bound on the popup listbox' );
ok ( length( Tk86::invoke ( 'bind', $popup_list->PathName, '<Escape>' ) ),
    'Escape is bound on the popup listbox' );
$popup_list->selectionClear ( 0, 'end' );
$popup_list->selectionSet   (2);
$be->LbChoose;
is ( $be->Subwidget ('entry')->get, 'choice3', 'LbChoose uses the listbox selection' );
ok ( !$be->{_popped}, 'LbChoose closes the popup' );

$be->BtnDown;
$be->ListboxRelease ( -1, -1 );
ok ( !$be->{_popped}, 'click outside the listbox closes the popup' );

$be->BtnDown;
$be->LbClose;
ok ( !$be->{_popped}, 'LbClose closes the popup' );

my $command_hits = 0;
$be->configure ( -command => sub { $command_hits++ } );
$be->LbChoose  (0);
is ( $command_hits, 1, '-command alias drives browsecmd' );
$be->configure ( -options => [ 'red', 'green' ] );
is ( $be->size, 2, '-options alias replaces choices' );

my $label_font = $mw->Font ( -family => 'Courier', -size => 9 );
my $labeled    = $mw->BrowseEntry (
    -label           => 'Pick',
    -choices         => [],
    -labelFont       => $label_font,
    -labelForeground => 'red',
    -labelBackground => '#eeeeee',
);
my $label_widget = $labeled->Subwidget ('entry')->Subwidget ('label');
isa_ok ( $label_widget, 'Tk86::Label', 'label subwidget' );
is     ( $label_widget->cget ('-font'), scalar $label_font->Name, 'labelFont reaches the label' );
is     ( $label_widget->cget ('-foreground'), 'red',     'labelForeground reaches the label' );
is     ( $label_widget->cget ('-background'), '#eeeeee', 'labelBackground reaches the label' );
is     ( $labeled->cget ('-labelForeground'), 'red',     'labelForeground is exposed' );
$labeled->configure ( -labelForeground => 'blue', -labelBackground => '#dddddd' );
is ( $label_widget->cget ('-foreground'), 'blue',    'label foreground reconfigures' );
is ( $label_widget->cget ('-background'), '#dddddd', 'label background reconfigures' );
is ( $labeled->cget ('-labelBackground'), '#dddddd', 'labelBackground cget follows configure' );

my $styled = $mw->BrowseEntry (
    -choices => [ 'left', 'right' ],
    -style   => 'MSWin32',
);
$styled->pack;
$mw->update;
is ( $styled->cget ('-style'), 'MSWin32', 'MSWin32 style is exposed' );
$styled->BtnDown;
$mw->update;
ok ( $styled->{_popped}, 'MSWin32 style opens the popup' );
$styled->Popdown;

my $unix_popup = $be->Subwidget ('choices');
is ( $unix_popup->cget ('-relief'), 'raised', 'unix popup uses raised relief' );

my $ms = $mw->BrowseEntry (
    -choices => [ 'a', 'b', 'c' ],
    -style   => 'MSWin32',
);
$ms->pack;
$mw->update;
is ( $ms->Subwidget ('choices')->cget ('-relief'), 'solid', 'MSWin32 popup uses solid relief' );
my $ms_list = $ms->Subwidget ('slistbox')->Subwidget ('listbox');
ok ( length( Tk86::invoke ( 'bind', $ms_list->PathName, '<Motion>' ) ),
    'MSWin32 binds listbox motion' );
$ms->BtnDown;
$mw->update;
$ms->grabRelease;
$mw->update;
my @bbox  = eval { $ms_list->bbox (1) };
my $row_y = defined( $bbox[1] ) ? $bbox[1] + 2 : 24;
$ms_list->eventGenerate ( '<Motion>', -x => 5, -y => $row_y );
$mw->update;
my @hovered = $ms_list->curselection;
is ( $hovered[0], 1, 'MSWin32 hover selects the nearest choice' );
$ms->Popdown;

my $helpers = $mw->BrowseEntry ( -choices => [qw(alpha beta gamma)] );
$helpers->pack;
$mw->update;
is ( $helpers->LabEntryWidget, 'LabEntry', 'BrowseEntry LabEntryWidget helper' );
is ( $helpers->ButtonWidget,   'Button',   'BrowseEntry ButtonWidget helper' );
is ( $helpers->ListboxWidget,  'Listbox',  'BrowseEntry ListboxWidget helper' );
$helpers->shrinkwrap;
is ( $helpers->cget ('-width'), length('gamma'), 'BrowseEntry shrinkwrap sizes the entry width' );
is ( $helpers->{_listbox}->cget ('-width'),
    length('gamma'), 'BrowseEntry shrinkwrap sizes the listbox width' );
$helpers->configure ( -listwidth => 40 );
$helpers->updateListWidth;
cmp_ok ( $helpers->cget ('-listwidth'),
    '>', 40, 'BrowseEntry updateListWidth grows the list width' );
is ( Tk86::BrowseEntry::_max ( 1, 7, 3 ), 7, 'BrowseEntry _max returns the maximum value' );
$helpers->space;
ok ( $helpers->{_popped}, 'BrowseEntry space opens the popup' );
$helpers->Popdown;
$helpers->{_listbox}->selectionClear ( 0, 'end' );
ok ( !defined $helpers->LbIndex ('emptyOK'), 'BrowseEntry LbIndex reports undef with emptyOK' );
is ( $helpers->LbIndex, 0, 'BrowseEntry LbIndex defaults to zero' );
$helpers->{_listbox}->selectionSet (1);
is ( $helpers->LbIndex,         1,      'BrowseEntry LbIndex returns the selected index' );
is ( $helpers->LbCopySelection, 'beta', 'BrowseEntry LbCopySelection returns the value' );
is ( $helpers->{_entry}->get,   'beta', 'BrowseEntry LbCopySelection copies the selection' );
ok ( !$helpers->{_popped}, 'BrowseEntry LbCopySelection closes the popup' );
$helpers->{_listbox}->selectionClear ( 0, 'end' );
$helpers->{_listbox}->selectionSet   (2);
is ( $helpers->Return ( $helpers->{_listbox} ),
    'gamma', 'BrowseEntry Return chooses the selected value' );
is ( $helpers->{_entry}->get, 'gamma', 'BrowseEntry Return updates the entry' );
$helpers->{_button_hack} = 1;
$helpers->ButtonHack;
pass ('BrowseEntry ButtonHack completes');
$helpers->{_button_hack} = 0;
is ( $helpers->SetBindings, $helpers, 'BrowseEntry SetBindings returns the widget' );
ok ( length( Tk86::invoke ( 'bind', $helpers->{_top}->PathName, '<ButtonRelease-1>' ) ),
    'BrowseEntry SetBindings binds popup release' );
ok ( length( Tk86::invoke ( 'bind', $helpers->{_arrow}->PathName, '<space>' ) ),
    'BrowseEntry SetBindings binds arrow space' );
$helpers->configure ( -autolimitheight => 1 );
$helpers->choices   ( [ map { "x$_" } 1 .. 20 ] );
is ( $helpers->{_listbox}->cget ('-height'), 10, 'BrowseEntry autolimit keeps the height cap' );
$helpers->limitheight (20);
is ( $helpers->{_listbox}->cget ('-height'), 10, 'BrowseEntry limitheight caps at 10' );
$helpers->limitheight (2);
is ( $helpers->{_listbox}->cget ('-height'), 2, 'BrowseEntry limitheight uses an explicit count' );

$mw->update;
$mw->destroy;
done_testing ();
