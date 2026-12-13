use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Derived;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::EntryBox;
    use parent 'Tk86::Derived', 'Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'entryBox', %args );
    }

    sub Populate ( $self, $args ) {
        my $entry = $self->Component ( Entry => 'entry', -width => 20 );
        my $label = $self->Component ( Label => 'label', -text  => 'caption' );
        my $deep  = $self->Component ( Frame => 'deep' );
        my $grand = $deep->Label     ( -text => 'grand' );
        $self->Advertise ( grand => $grand );
        $entry->pack     ( -expand => 1, -fill => 'both' );
        $label->pack     ( -fill   => 'x' );
        $self->ConfigSpecs (
            DEFAULT       => [$entry],
            '-width'      => [ $entry,              'width',      'Width',      25 ],
            '-foreground' => [ $entry,              'foreground', 'Foreground', 'black' ],
            '-caption'    => [ { -text => $label }, 'text',       'Text',       'caption' ],
            '-passive'    => [ 'PASSIVE',           'passive',    'Passive',    'fallback' ],
            '-mirrored'           => ['METHOD'],
            '-set_late'           => [ 'SETMETHOD', undef, undef, undef ],
            '-highlightthickness' =>
                [ [ 'SELF', 'CHILDREN' ], 'highlightThickness', 'HighlightThickness', 1 ],
            '-advfg'        => [ 'ADVERTISED',       'foreground', 'Foreground', 'black' ],
            '-descendantbg' => [ 'DESCENDANTS',      'background', 'Background', 'white' ],
            '-twofg'        => [ [ $label, $grand ], 'foreground', 'Foreground', 'black' ],
            '-pair'         => [
                { -foreground => $label, -background => $grand }, 'foreground',
                'Foreground',                                     'black'
            ],
        );
        $self->ConfigAlias ( '-fg' => '-foreground' );
        $self->ConfigAlias ( '-f1' => '-fg' );
        $self->ConfigAlias ( '-f2' => '-f1' );
        $self->Delegates   ( DEFAULT => $entry );
        return;
    }

    sub mirrored ( $self, $value = undef ) {
        $self->{mirrored} = $value if defined($value);
        return $self->{mirrored};
    }

    sub set_late ( $self, $value ) {
        $self->{late} = $value;
        return;
    }

    sub ConfigChanged ( $self, $args, $changed ) {
        $self->{config_changes}++;
        return;
    }
}

my $mw  = Tk86::MainWindow->new;
my $box = Local::EntryBox->new ( $mw, -width => 30 );
isa_ok ( $box, 'Local::EntryBox' );
isa_ok ( $box, 'Tk86::Derived' );
isa_ok ( $box->Subwidget ('entry'), 'Tk86::Entry', 'Component advertises a subwidget' );
is     ( $box->cget ('-width'), 30, 'DEFAULT ConfigSpecs cget delegates' );
$box->configure ( -width => 40 );
is ( $box->cget ('-width'), 40, 'DEFAULT ConfigSpecs configure delegates' );
$box->Insert ( 'end', 'derived' );
is ( $box->Get, 'derived', 'Delegates forwards unknown methods' );
my $delegate = $box->DelegateFor ('Insert');
isa_ok ( $delegate, 'Tk86::Entry', 'DelegateFor returns the delegated widget' );
is     ( $box->DelegateFor ('missing'), $delegate, 'DelegateFor uses the DEFAULT delegate' );
$box->Delegate ( 'Insert', 'end', '-delegated' );
is ( $box->Get, 'derived-delegated', 'Delegate invokes the delegated method' );
my $row = $box->configure ('-width');
is ( $row->[0], '-width', 'configure query is delegated' );

$box->configure ( -passive => 'stored' );
is ( $box->cget ('-passive'), 'stored', 'PASSIVE ConfigSpecs stores a value' );
$box->configure ( -mirrored => 'method-value' );
is ( $box->cget ('-mirrored'), 'method-value', 'METHOD ConfigSpecs calls methods' );

$box->configure ( -highlightthickness => 3 );
is ( $box->cget ('-highlightthickness'), 3, 'multi-target SELF receives the option' );
is ( $box->Subwidget ('entry')->cget ('-highlightthickness'),
    3, 'multi-target CHILDREN receives the option' );

is ( $box->cget ('-fg'), 'black', 'ConfigAlias resolves to the main option' );
is ( $box->cget ('-f2'), 'black', 'chained ConfigAlias resolves to the main option' );
$box->configure ( -f2 => 'green' );
is ( $box->Subwidget ('entry')->cget ('-foreground'),
    'green', 'chained ConfigAlias configures the main target' );

$box->configure ( -advfg => 'red' );
is ( $box->Subwidget ('entry')->cget ('-foreground'),
    'red', 'ADVERTISED target configures the entry' );
is ( $box->Subwidget ('label')->cget ('-foreground'),
    'red', 'ADVERTISED target configures the label' );
$box->configure ( -descendantbg => '#abcdef' );
is ( $box->Subwidget ('grand')->cget ('-background'),
    '#abcdef', 'DESCENDANTS target reaches a nested widget' );
$box->configure ( -twofg => 'purple' );
is ( $box->Subwidget ('label')->cget ('-foreground'),
    'purple', 'nested array target configures the first widget' );
is ( $box->Subwidget ('grand')->cget ('-foreground'),
    'purple', 'nested array target configures the second widget' );
$box->configure ( -pair => 'purple' );
is ( $box->Subwidget ('label')->cget ('-foreground'),
    'purple', 'hash target configures the first option' );
is ( $box->Subwidget ('grand')->cget ('-background'),
    'purple', 'hash target configures the second option' );

is ( $box->cget ('-caption'), 'caption', 'hash-target ConfigSpecs cget delegates' );
$box->configure ( -caption => 'changed caption' );
is (
    $box->Subwidget ('label')->cget ('-text'),
    'changed caption',
    'hash-target ConfigSpecs configures the target option'
);
is ( $box->configure ('-caption')->[0], '-caption', 'hash-target configure query' );

my $defaults = Local::EntryBox->new ($mw);
is ( $defaults->cget ('-width'),   25,         'ConfigDefault applies the configured default' );
is ( $defaults->cget ('-passive'), 'fallback', 'ConfigDefault applies passive defaults' );

$box->configure ( -set_late => 'late-value' );
is ( $box->cget ('-set_late'), 'late-value', 'SETMETHOD stores and returns its value' );
$mw->update;
cmp_ok ( $box->{config_changes}, '>', 0, 'Configured schedules ConfigChanged' );

my $unchanged_changes = $box->{config_changes};
$box->configure ( -passive => 'stored' );
$mw->update;
is ( $box->{config_changes}, $unchanged_changes,
    'unchanged configure does not fire ConfigChanged' );

$mw->update;
$box->destroy;
ok ( !exists $box->{_config_specs},  'destroy clears ConfigSpecs' );
ok ( !exists $box->{_config_values}, 'destroy clears ConfigSpecs values' );
ok ( !exists $box->{_advertised},    'destroy clears advertised subwidgets' );
$mw->destroy;
done_testing ();
