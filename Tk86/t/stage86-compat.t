use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::LabEntry       ();
use Tk86::LabRadiobutton ();
use Tk86::Dialog         ();
use Tk86::MsgBox         ();
use Tk86::ErrorDialog    ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

# 1. LabEntry configure/cget and label delegation return contracts.
{
    my $entry = $mw->LabEntry ( -label => 'Name', -width => 20 );
    $entry->pack;
    $mw->update;
    isa_ok ( $entry->Subwidget ('entry'), 'Tk86::Entry', 'LabEntry entry subwidget' );
    isa_ok ( $entry->Subwidget ('label'), 'Tk86::Label', 'LabEntry label subwidget' );
    is     ( $entry->cget ('-label'),   'Name',    'LabEntry label cget' );
    is     ( $entry->cget ('-width'),   20,        'LabEntry entry width cget' );
    is     ( $entry->cget ('-nosuch'),  undef,     'LabEntry cget unknown option returns undef' );
    is     ( $entry->label,             'Name',    'LabEntry label getter' );
    is     ( $entry->label ('Changed'), 'Changed', 'LabEntry label setter returns new label' );
    is     ( $entry->label,             'Changed', 'LabEntry label getter follows setter' );
    is     ( $entry->cget ('-label'),   'Changed', 'LabEntry label cget follows setter' );

    is ( ref( $entry->configure ( -label => 'Renamed' ) ),
        'ARRAY', 'LabEntry configure setter returns arrayref in scalar context' );
    my @configure_result = $entry->configure ( -label => 'Renamed2' );
    is ( scalar(@configure_result), 0,          'LabEntry configure setter returns empty list' );
    is ( $entry->cget ('-label'),   'Renamed2', 'LabEntry configure updates label' );
    my $label_row = $entry->configure ('-label');
    is ( $label_row->[0], '-label',   'LabEntry label query row option' );
    is ( $label_row->[4], 'Renamed2', 'LabEntry label query row current' );
    my $width_row = $entry->configure ('-width');
    is ( $width_row->[0], '-width', 'LabEntry width query row option' );
    is ( $width_row->[4], 20,       'LabEntry width query row current' );
    is ( ref( $entry->cget ('-labelPack') ),
        'ARRAY', 'LabEntry labelPack returns pack info arrayref' );
    is ( $entry->label ('Again'), 'Again', 'LabEntry label setter remains callable' );
    $entry->destroy;
}

# 2. LabRadiobutton configure/cget and child button query contracts.
{
    my $value = 'A';
    my $radio = $mw->LabRadiobutton (
        -radiobuttons => [ 'A', 'B', 'C' ],
        -variable     => \$value,
    );
    $radio->pack;
    $mw->update;
    isa_ok ( $radio->Subwidget ('A'), 'Tk86::Radiobutton', 'LabRadiobutton first child' );
    isa_ok ( $radio->Subwidget ('C'), 'Tk86::Radiobutton', 'LabRadiobutton last child' );
    is_deeply (
        $radio->cget ('-radiobuttons'),
        [ 'A', 'B', 'C' ],
        'LabRadiobutton radiobuttons cget'
    );
    is ( $radio->cget ('-variable'), \$value, 'LabRadiobutton variable cget' );
    is ( $radio->cget ('-value'),    'C',     'LabRadiobutton default value is last label' );
    is ( $radio->cget ('-nosuch'),   undef,   'LabRadiobutton cget unknown option returns undef' );
    my $buttons_scalar = $radio->buttons;
    is ( ref($buttons_scalar),         'ARRAY', 'LabRadiobutton buttons scalar returns arrayref' );
    is ( scalar( @{$buttons_scalar} ), 3,       'LabRadiobutton buttons scalar count' );
    is (
        ( $radio->buttons )[0],
        $radio->Subwidget ('A'),
        'LabRadiobutton buttons list returns child widgets'
    );

    is ( ref( $radio->configure ( -state => 'disabled' ) ),
        'ARRAY', 'LabRadiobutton configure setter returns arrayref in scalar context' );
    my @configure_result = $radio->configure ( -state => 'normal' );
    is ( scalar(@configure_result), 0, 'LabRadiobutton configure setter returns empty list' );
    is ( $radio->Subwidget ('A')->cget ('-state'),
        'normal', 'LabRadiobutton configure delegates to children' );
    $radio->configure ( -value => 'manual' );
    is ( $radio->cget ('-value'), 'manual', 'LabRadiobutton value configures' );

    my $replacement = 'B';
    is ( ref( $radio->configure ( -variable => \$replacement ) ),
        'ARRAY', 'LabRadiobutton variable configure returns arrayref' );
    is ( $radio->cget ('-variable'),
        \$replacement, 'LabRadiobutton variable configure updates option' );
    my $value_row = $radio->configure ('-value');
    is ( $value_row->[0],         '-value', 'LabRadiobutton value query row option' );
    is ( $value_row->[4],         'manual', 'LabRadiobutton value query row current' );
    is ( $radio->cget ('-state'), 'normal', 'LabRadiobutton state query follows children' );
    $radio->destroy;
}

# 3. Dialog configure/cget return contracts and subwidget queries.
{
    my $dialog = $mw->Dialog (
        -title   => 'Question',
        -text    => 'Proceed?',
        -bitmap  => 'questhead',
        -buttons => [ 'Yes', 'No' ],
    );
    isa_ok ( $dialog,                        'Tk86::Dialog', 'Dialog class' );
    isa_ok ( $dialog->Subwidget ('message'), 'Tk86::Label',  'Dialog message subwidget' );
    isa_ok ( $dialog->Subwidget ('bitmap'),  'Tk86::Label',  'Dialog bitmap subwidget' );
    is     ( $dialog->cget ('-title'),  'Question',  'Dialog title cget' );
    is     ( $dialog->cget ('-text'),   'Proceed?',  'Dialog text cget' );
    is     ( $dialog->cget ('-bitmap'), 'questhead', 'Dialog bitmap cget' );
    is     ( $dialog->cget ('-nosuch'), undef,       'Dialog cget unknown option returns undef' );
    my $title_row = $dialog->configure ('-title');
    is ( $title_row->[0], '-title',   'Dialog title query row option' );
    is ( $title_row->[4], 'Question', 'Dialog title query row current' );
    is ( ref( $dialog->configure ( -text => 'Continue?' ) ),
        'ARRAY', 'Dialog configure setter returns arrayref in scalar context' );
    my @configure_result = $dialog->configure ( -text => 'Proceed?' );
    is ( scalar(@configure_result), 0,          'Dialog configure setter returns empty list' );
    is ( $dialog->cget ('-text'),   'Proceed?', 'Dialog configure updates text' );
    $dialog->destroy;
}

# 4. MsgBox configure/cget return contracts.
{
    my $box = $mw->MsgBox (
        -title   => 'Message',
        -message => 'Hello',
        -detail  => 'Detail',
        -type    => 'okcancel',
    );
    isa_ok ( $box, 'Tk86::MsgBox', 'MsgBox class' );
    is     ( $box->cget ('-message'), 'Hello',    'MsgBox message cget' );
    is     ( $box->cget ('-detail'),  'Detail',   'MsgBox detail cget' );
    is     ( $box->cget ('-title'),   'Message',  'MsgBox title cget' );
    is     ( $box->cget ('-type'),    'okcancel', 'MsgBox type cget' );
    is     ( $box->cget ('-nosuch'),  undef,      'MsgBox cget unknown option returns undef' );
    my $message_row = $box->configure ('-message');
    is ( $message_row->[0], '-message', 'MsgBox message query row option' );
    is ( $message_row->[4], 'Hello',    'MsgBox message query row current' );

    is ( ref( $box->configure ( -message => 'Bye' ) ),
        'ARRAY', 'MsgBox configure setter returns arrayref in scalar context' );
    my @configure_result = $box->configure ( -message => 'Hello' );
    is ( scalar(@configure_result), 0,       'MsgBox configure setter returns empty list' );
    is ( $box->cget ('-message'),   'Hello', 'MsgBox configure updates message' );
    is ( ref( $box->configure ( -detail => 'More' ) ),
        'ARRAY', 'MsgBox detail configure returns arrayref' );
    is ( $box->cget ('-detail'), 'More', 'MsgBox configure updates detail' );
    $box->destroy;
}

# 5. ErrorDialog configure/cget return contracts and cleanup option clearing.
{
    my $cleanup = 0;
    my $dialog  = $mw->ErrorDialog (
        -cleanupcode     => sub { $cleanup++ },
        -appendtraceback => 0,
    );
    isa_ok ( $dialog, 'Tk86::ErrorDialog', 'ErrorDialog class' );
    isa_ok ( $dialog->Subwidget ('error_dialog'),
        'Tk86::Dialog', 'ErrorDialog error dialog subwidget' );
    is ( ref( $dialog->cget ('-cleanupcode') ), 'CODE', 'ErrorDialog cleanupcode cget' );
    is ( $dialog->cget ('-appendtraceback'),    0,      'ErrorDialog appendtraceback cget' );
    is ( $dialog->cget ('-title'),              'Stack Trace for Error', 'ErrorDialog title cget' );
    is ( $dialog->cget ('-nosuch'), undef, 'ErrorDialog cget unknown option returns undef' );
    my $cleanup_row = $dialog->configure ('-cleanupcode');
    is ( $cleanup_row->[0],        '-cleanupcode', 'ErrorDialog cleanupcode query row option' );
    is ( ref( $cleanup_row->[4] ), 'CODE',         'ErrorDialog cleanupcode query row current' );

    is ( ref( $dialog->configure ( -appendtraceback => 1 ) ),
        'ARRAY', 'ErrorDialog configure setter returns arrayref in scalar context' );
    my @configure_result = $dialog->configure ( -appendtraceback => 0 );
    is ( scalar(@configure_result),          0, 'ErrorDialog configure setter returns empty list' );
    is ( $dialog->cget ('-appendtraceback'), 0, 'ErrorDialog configure updates appendtraceback' );
    is ( ref( $dialog->configure ( -cleanupcode => undef ) ),
        'ARRAY', 'ErrorDialog cleanupcode clear returns arrayref' );
    is ( $dialog->cget ('-cleanupcode'), undef, 'ErrorDialog cleanupcode clear resets option' );
    is ( ref( $dialog->configure ( -title => 'Renamed' ) ),
        'ARRAY', 'ErrorDialog title configure returns arrayref' );
    is ( $dialog->cget ('-title'), 'Renamed', 'ErrorDialog title configure updates title' );
    $dialog->destroy;
}

$mw->destroy;
done_testing ();
