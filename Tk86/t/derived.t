use v5.44;
use Test::More;
use Tk::Tk86::MainWindow;
use Tk::Tk86::Derived;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::EntryBox;
    use parent 'Tk::Tk86::Derived', 'Tk::Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'entryBox', %args );
    }

    sub Populate ( $self, $args ) {
        my $entry = $self->Component ( Entry => 'entry', -width => 20 );
        $entry->pack ( -expand => 1, -fill => 'both' );
        $self->ConfigSpecs (
            DEFAULT               => [$entry],
            '-width'              => [ $entry,    'width',      'Width',      25 ],
            '-foreground'         => [ $entry,    'foreground', 'Foreground', 'black' ],
            '-passive'            => [ 'PASSIVE', 'passive',    'Passive',    'fallback' ],
            '-mirrored'           => ['METHOD'],
            '-set_late'           => [ 'SETMETHOD', undef, undef, undef ],
            '-highlightthickness' =>
                [ [ 'SELF', 'CHILDREN' ], 'highlightThickness', 'HighlightThickness', 1 ],
        );
        $self->ConfigAlias ( '-fg' => '-foreground' );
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

my $mw  = Tk::Tk86::MainWindow->new;
my $box = Local::EntryBox->new ( $mw, -width => 30 );
isa_ok ( $box, 'Local::EntryBox' );
isa_ok ( $box, 'Tk::Tk86::Derived' );
isa_ok ( $box->Subwidget ('entry'), 'Tk::Tk86::Entry', 'Component advertises a subwidget' );
is     ( $box->cget ('-width'), 30, 'DEFAULT ConfigSpecs cget delegates' );
$box->configure ( -width => 40 );
is ( $box->cget ('-width'), 40, 'DEFAULT ConfigSpecs configure delegates' );
$box->Insert ( 'end', 'derived' );
is ( $box->Get, 'derived', 'Delegates forwards unknown methods' );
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

my $defaults = Local::EntryBox->new ($mw);
is ( $defaults->cget ('-width'),   25,         'ConfigDefault applies the configured default' );
is ( $defaults->cget ('-passive'), 'fallback', 'ConfigDefault applies passive defaults' );

$box->configure ( -set_late => 'late-value' );
is ( $box->cget ('-set_late'), 'late-value', 'SETMETHOD stores and returns its value' );
$mw->update;
cmp_ok ( $box->{config_changes}, '>', 0, 'Configured schedules ConfigChanged' );

$mw->update;
$mw->destroy;
done_testing ();
