use v5.44;
use Test::More;
use Scalar::Util qw(refaddr);
use Tk86::MainWindow;
use Tk86::Derived;
use Tk86::Callback ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::Stage106Plain;

    use parent 'Tk86::Derived', 'Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'stage106Plain', %args );
    }

    sub Populate ( $self, $args ) {
        $self->ConfigSpecs ( '-passive' => [ 'PASSIVE', 'passive', 'Passive', 'v' ] );
        return;
    }

    package Local::Stage106Derived;

    use parent 'Tk86::Derived', 'Tk86::Frame';

    sub new ( $class, $parent, %args ) {
        return $class->_create ( $parent, 'frame', 'stage106Derived', %args );
    }

    sub Populate ( $self, $args ) {
        my $entry = $self->Component ( Entry => 'MyEntry', -width => 10 );
        my $label = $self->Component ( Label => 'MyLabel', -text  => 'label' );
        $self->Advertise ( extra => $label );
        $self->ConfigSpecs (
            DEFAULT       => [$entry],
            '-width'      => [ $entry,    'width',      'Width',      20 ],
            '-foreground' => [ $entry,    'foreground', 'Foreground', 'black' ],
            '-passive'    => [ 'PASSIVE', 'passive',    'Passive',    'fallback' ],
            '-mirrored'   => ['METHOD'],
            '-callback'   => [ 'CALLBACK', 'callback',   'Callback',   undef ],
            '-selfopt'    => [ 'SELF',     'background', 'Background', 'white' ],
            '-alias'      => '-foreground',
        );
        $self->ConfigAlias ( '-fg' => '-foreground' );
        $self->Delegates   ( DEFAULT => $entry );
        return;
    }

    sub mirrored ( $self, $value = undef ) {
        $self->{mirrored} = $value if defined($value);
        return $self->{mirrored};
    }

    sub ConfigChanged ( $self, $args, $changed ) {
        $self->{changed} = $changed;
        return;
    }
}

my $mw  = Tk86::MainWindow->new ( -title => 'Tk86 stage106' );
my $box = Local::Stage106Derived->new ($mw);

# 1. Component naming, Advertise return, Subwidget scalar/list contracts.
{
    my $entry = $box->Subwidget ('MyEntry');
    isa_ok ( $entry,         'Tk86::Entry', 'Component advertises named entry' );
    isa_ok ( $entry->parent, 'Tk86::Frame', 'Component parent is derived frame' );
    like   ( $entry->PathName, qr/\.myEntry\z/, 'Component lowercases first Name character' );
    my $label = $box->Subwidget ('MyLabel');
    isa_ok ( $label, 'Tk86::Label', 'Component advertises named label' );
    like   ( $label->PathName, qr/\.myLabel\z/, 'Component lowercases label path leaf' );
    is     ( ref( $box->Subwidget ('MyEntry') ),
        'Tk86::Entry', 'Subwidget scalar returns widget for one name' );
    my $missing_widget = $box->Subwidget ('missing');
    is ( $missing_widget, undef, 'Subwidget unknown scalar returns undef' );
    my @unknown = $box->Subwidget ('missing');
    is ( scalar(@unknown), 0, 'Subwidget unknown list returns empty list' );
    my @multiple = $box->Subwidget ( 'MyLabel', 'missing', 'MyEntry' );
    is_deeply (
        [ map { $_->PathName } @multiple ],
        [ $label->PathName, $entry->PathName ],
        'Subwidget multiple names skip missing in order'
    );
    my @all = $box->Subwidget;
    is_deeply (
        [ sort map { $_->PathName } @all ],
        [ sort ( $label->PathName, $entry->PathName, $box->Subwidget ('extra')->PathName ) ],
        'Subwidget no-arg list returns all advertised widgets'
    );
    isa_ok ( scalar $box->Subwidget,
        'Tk86::Widget', 'Subwidget no-arg scalar returns first advertised widget' );

    my $advertised = $box->Advertise ( probe => $entry );
    is ( refaddr ($advertised), refaddr ($entry), 'Advertise returns advertised widget' );
    is ( refaddr ( $box->Subwidget ('probe') ), refaddr ($entry), 'Advertise stores named widget' );
    my $advertise_ok = eval { $box->Advertise ( 'bad', undef ); 1 };
    ok   ( !$advertise_ok, 'Advertise rejects missing widget' );
    like ( $@, qr/No widget/, 'Advertise missing widget error' );
}

# 2. ConfigSpecs, ConfigAlias, ConfigDefault, and ConfigChanged contracts.
{
    my $specs = $box->ConfigSpecs;
    is ( ref($specs), 'HASH', 'ConfigSpecs getter returns hashref' );
    my $set_result =
        $box->ConfigSpecs ( '-stage106' => [ 'PASSIVE', 'stage106', 'Stage106', 'v' ] );
    is ( ref($set_result), 'HASH', 'ConfigSpecs setter returns hashref' );
    is (
        refaddr ($set_result),
        refaddr ( $box->ConfigSpecs ),
        'ConfigSpecs setter returns spec hashref'
    );
    $box->configure ( -stage106 => 'v' );
    is ( $box->cget ('-stage106'), 'v', 'ConfigSpecs added option is queryable' );
    $box->ConfigSpecs ( -extra => [ 'PASSIVE', 'extra', 'Extra', 'e' ] );
    $box->configure   ( -extra => 'e' );
    is ( $box->cget ('-extra'), 'e', 'ConfigSpecs merges additional options' );

    is ( $box->ConfigAlias ( '-alias2' => '-foreground' ),
        undef, 'ConfigAlias returns undef on success' );
    is ( $box->cget ('-alias2'), 'black', 'ConfigAlias creates alias' );
    my $alias_ok = eval { $box->ConfigAlias ( '-missing1' => '-missing2' ); 1 };
    ok   ( !$alias_ok, 'ConfigAlias rejects unknown options' );
    like ( $@, qr/Neither -missing1 nor -missing2 exist/, 'ConfigAlias unknown error' );
    my $odd_ok = eval { $box->ConfigAlias ('-foreground'); 1 };
    ok   ( !$odd_ok, 'ConfigAlias rejects odd argument count' );
    like ( $@, qr/Odd number of args to ConfigAlias/, 'ConfigAlias odd error' );

    my $configure_result = $box->configure ( -passive => 'p' );
    is ( refaddr ($configure_result), refaddr ($box), 'Derived configure setter returns self' );
    is ( $box->cget ('-passive'),     'p', 'Derived configure setter stores passive value' );
    $mw->update;
    ok ( exists $box->{changed}{-passive}, 'Derived Configured schedules ConfigChanged' );
    is ( $box->Configured ( {}, {} ),
        1, 'Configured no-change returns true for existing ConfigSpecs' );
    is ( $box->ConfigChanged ( {}, {} ), undef, 'ConfigChanged base method returns undef' );
}

# 3. Delegates, DelegateFor, Delegate, Subconfigure, and Callback contracts.
{
    my $entry = $box->Subwidget ('MyEntry');
    is (
        refaddr ( $box->DelegateFor ('Insert') ),
        refaddr ($entry),
        'DelegateFor resolves DEFAULT delegate'
    );
    is (
        refaddr ( $box->DelegateFor ('missing') ),
        refaddr ($entry),
        'DelegateFor unknown method uses DEFAULT delegate'
    );
    is ( ref( $box->Delegates ), 'HASH', 'Delegates getter returns hashref' );
    $box->configure ( -width => 40 );
    my $call = $box->Delegate ( 'cget', '-width' );
    is ( $call, '40', 'Delegate invokes delegated method result' );
    my @call = $box->Delegate ( 'cget', '-width' );
    is ( scalar(@call), 1,    'Delegate list context returns result list' );
    is ( $call[0],      '40', 'Delegate list result value' );
    my $delegate_error = eval { $box->Delegate (undef); 1 };
    ok   ( !$delegate_error, 'Delegate rejects missing method' );
    like ( $@, qr/Delegate requires a method name/, 'Delegate missing method error' );

    my @aliases = $box->Subconfigure ('-width');
    is     ( scalar(@aliases), 1, 'Subconfigure single option returns one alias' );
    isa_ok ( $aliases[0], 'Tk86::Configure', 'Subconfigure returns Configure alias' );
    my $scalar_alias = $box->Subconfigure ('-width');
    isa_ok ( $scalar_alias, 'Tk86::Configure', 'Subconfigure scalar returns first alias' );
    my $plain        = Local::Stage106Plain->new ($mw);
    my $bad_alias_ok = eval { $plain->Subconfigure ('-noSuchOption'); 1 };
    ok ( !$bad_alias_ok, 'Subconfigure rejects unresolved option' );
    like (
        $@,
        qr/No delegate subwidget for option '-noSuchOption'/,
        'Subconfigure unresolved option error'
    );
    $plain->destroy;

    my $callback_hits = 0;
    $box->configure ( -callback => sub { $callback_hits++; return 'cb-result' } );
    is ( $box->Callback ('-callback'), 'cb-result', 'Derived Callback returns CODE result' );
    is ( $callback_hits,               1,           'Derived Callback invokes CODE once' );
    my $cb_missing = $box->Callback ('-width');
    is ( $cb_missing, undef, 'Derived Callback non-callback spec returns undef' );
    my $wrapped = Tk86::Callback->new ( sub { return 'wrapped-result' } );
    $box->configure ( -callback => $wrapped );
    is ( $box->Callback ('-callback'),
        'wrapped-result', 'Derived Callback supports Callback object' );
    $box->configure ( -callback => undef );
    is ( $box->Callback ('-callback'), undef, 'Derived Callback cleared spec returns undef' );

    my $mirrored = $box->configure ('-mirrored');
    is ( $mirrored->[0], '-mirrored', 'METHOD option query row option' );
    $box->configure ( -mirrored => 'method-v' );
    is ( $box->cget ('-mirrored'), 'method-v', 'METHOD option cget uses method' );
    $box->configure ( -selfopt => '#111111' );
    is ( $box->cget ('-selfopt'),           '#111111',  'SELF option reaches widget cget' );
    is ( $box->configure ('-selfopt')->[0], '-selfopt', 'SELF option query row' );
}

$box->destroy;
ok ( !exists $box->{_config_specs}, 'destroy clears ConfigSpecs' );
ok ( !exists $box->{_advertised},   'destroy clears advertised widgets' );
ok ( !exists $box->{_delegates},    'destroy clears delegates' );
$mw->destroy;
done_testing ();
