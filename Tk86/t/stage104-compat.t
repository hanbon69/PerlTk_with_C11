use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Configure;
use Tk86::Submethods;
use Tk86::WidgetOptions;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage104' );

# 1. Configure alias argument translation and result contracts.
{
    {

        package Local::Stage104ConfigureTarget;

        sub new {
            return bless { calls => [], value => 'initial' }, shift;
        }

        sub configure {
            my ( $self, @args ) = @_;
            push @{ $self->{calls} }, [ configure => @args ];
            return ( [ '-x', 'X', 'X', 'def', $self->{value} ], [ '-y', 'Y', 'Y', 'def', 'y' ] )
                if !@args;
            return [ '-x', 'X', 'X', 'def', $self->{value} ] if @args == 1;
            die "configure boom\n"                           if $args[0] eq '-die';
            $self->{value} = $args[1]                        if @args >= 2;
            return 'configured';
        }

        sub cget {
            my ( $self, @args ) = @_;
            push @{ $self->{calls} }, [ cget => @args ];
            die "cget boom\n" if @args && $args[0] eq '-die';
            return 'initial' unless @args;
            return 'value:' . join( ',', @args );
        }
    }

    my $target = Local::Stage104ConfigureTarget->new;
    my $alias  = Tk86::Configure->new ($target);
    isa_ok ( $alias, 'Tk86::Configure', 'default Configure alias' );
    is     ( $alias->cget ('-x'), 'value:-x', 'default cget forwards option' );
    is     ( $alias->configure ( '-x', 'one' ),
        'configured', 'default configure returns setter result' );
    is        ( $target->{value}, 'one', 'default configure updates target' );
    is_deeply ( $target->{calls}[0], [ cget => '-x' ], 'default cget call arguments' );
    is_deeply (
        $target->{calls}[1],
        [ configure => '-x', 'one' ],
        'default configure call arguments'
    );
    my @rows = $alias->configure;
    is ( scalar(@rows), 2,    'default configure list query returns all rows' );
    is ( $rows[0][0],   '-x', 'default configure list query first row' );
    is ( $rows[1][0],   '-y', 'default configure list query second row' );
    is_deeply (
        $target->{calls}[2],
        [ configure => () ],
        'default configure query calls setter with no args'
    );
    my $default_first = $alias->configure;
    is_deeply (
        $default_first,
        [ '-x', 'X', 'X', 'def', 'one' ],
        'default configure scalar query returns first row'
    );

    my $fixed = Tk86::Configure->new ( $target, '-x' );
    isa_ok ( $fixed, 'Tk86::Configure', 'fixed option Configure alias' );
    is ( $fixed->cget,        'value:-x', 'fixed cget without key forwards fixed option' );
    is ( $fixed->cget ('-x'), 'value:-x', 'fixed cget with canonical key forwards fixed option' );
    is ( $fixed->configure ('two'), 'configured', 'fixed configure value returns setter result' );
    is ( $target->{value},          'two',        'fixed configure value updates target' );
    is ( $fixed->configure ( '-x', 'three' ),
        'configured', 'fixed configure with option key returns setter result' );
    is ( $target->{value}, 'three', 'fixed configure with option key updates target' );
    my $last_cget = $target->{calls}[-3];
    is_deeply ( $last_cget, [ cget => '-x' ], 'fixed cget call arguments' );
    my $last_configure_value = $target->{calls}[-2];
    is_deeply (
        $last_configure_value,
        [ configure => '-x', 'two' ],
        'fixed configure value call arguments'
    );
    my $last_configure_option = $target->{calls}[-1];
    is_deeply (
        $last_configure_option,
        [ configure => '-x', 'three' ],
        'fixed configure option call arguments'
    );
    my $fixed_first = $fixed->configure;
    is_deeply (
        $fixed_first,
        [ '-x', 'X', 'X', 'def', 'three' ],
        'fixed configure query forwards fixed option'
    );
    is_deeply (
        $target->{calls}[-1],
        [ configure => '-x' ],
        'fixed configure query calls target configure with fixed option'
    );

    my $custom = Tk86::Configure->new ( 'configure', 'cget', $target, '-a', '-b' );
    is        ( $custom->cget, 'value:-a,-b', 'custom alias getter passes fixed args' );
    is_deeply ( $target->{calls}[-1], [ cget => '-a', '-b' ], 'custom cget call arguments' );
    is        ( $custom->configure ('v'), 'configured', 'custom alias setter passes value' );
    is_deeply (
        $target->{calls}[-1],
        [ configure => '-a', '-b', 'v' ],
        'custom configure call arguments'
    );

    my $error_ok = eval { $alias->configure ( '-die', 'value' ); 1 };
    ok   ( !$error_ok, 'Configure configure propagates target error' );
    like ( $@, qr/configure boom/, 'Configure configure error text' );
    my $cget_error_ok = eval { $alias->cget ('-die'); 1 };
    ok   ( !$cget_error_ok, 'Configure cget propagates target error' );
    like ( $@, qr/cget boom/, 'Configure cget error text' );

    my $scalar = 'before';
    my $value  = 'before';
    {
        local $SIG{__WARN__} = sub { return };
        my $scalar_alias = tie $value, 'Tk86::Configure', $target, '-x';
        isa_ok ( $scalar_alias, 'Tk86::Configure', 'scalar tie creates Configure alias' );
        is     ( $value, 'value:-x', 'scalar tie FETCH forwards fixed option' );
        $value = 'after';
        is ( $target->{value}, 'after', 'scalar tie STORE forwards fixed option setter' );
    }

    my %hash;
    my $hash_alias = tie %hash, 'Tk86::Configure', $target;
    isa_ok ( $hash_alias, 'Tk86::Configure', 'hash tie creates Configure alias' );
    is     ( $hash{'-x'}, 'value:-x', 'hash tie FETCH forwards option key' );
    $hash{'-x'} = 'hashed';
    is ( $target->{value}, 'hashed', 'hash tie STORE forwards option key and value' );
}

# 2. Submethods import/Direct method generation and preservation contracts.
{
    {

        package Local::Stage104SubTarget;

        sub target {
            my ( $self, @args ) = @_;
            return join ':', @args;
        }

        sub rawTarget {
            my ( $self, @args ) = @_;
            return 'raw:' . join( ',', @args );
        }

        sub targetAlpha { return 'custom-alpha' }
        sub rawAlpha    { return 'custom-raw' }

        sub setup_import {
            Tk86::Submethods->import ( target => [qw(alpha beta -gamma)] );
            return;
        }

        sub setup_direct {
            Tk86::Submethods->Direct ( rawTarget => [qw(rawAlpha rawBeta)] );
            return;
        }

        sub setup_custom_direct {
            Tk86::Submethods->Direct ( rawTarget => [qw(rawAlpha rawBeta rawGamma)] );
            return;
        }
    }

    Local::Stage104SubTarget->setup_import;
    Local::Stage104SubTarget->setup_direct;
    my $sub = bless {}, 'Local::Stage104SubTarget';
    is ( $sub->targetAlpha (1),
        'custom-alpha', 'Submethods import preserves existing custom method' );
    is ( $sub->targetBeta (2), 'beta:2', 'Submethods import generates beta method' );
    is ( $sub->targetGamma (3), '-gamma:3',
        'Submethods import generates hyphenated suffix method' );
    is ( $sub->targetBeta, 'beta', 'Submethods import passes subcommand with no extra args' );
    ok ( !$sub->can ('targetDelta'), 'Submethods import does not generate unknown method' );

    is ( $sub->rawAlpha,    'custom-raw',    'Submethods Direct preserves existing custom method' );
    is ( $sub->rawBeta (4), 'raw:rawBeta,4', 'Submethods Direct generates exact method name' );
    Local::Stage104SubTarget->setup_custom_direct;
    is ( $sub->rawGamma (5), 'raw:rawGamma,5', 'Submethods Direct generates additional method' );
    my $sub2 = bless {}, 'Local::Stage104SubTarget';
    is ( $sub2->rawBeta (6), 'raw:rawBeta,6',
        'Submethods Direct method works on another instance' );
}

# 3. WidgetOptions registry inheritance, deduplication, and validation contracts.
{
    {

        package Local::Stage104WOBase;
        sub new { return bless {}, shift }

        package Local::Stage104WOOther;
        sub new { return bless {}, shift }

        package Local::Stage104WOChild;
        our @ISA = ('Local::Stage104WOBase');

        package Local::Stage104WOMulti;
        our @ISA = ( 'Local::Stage104WOChild', 'Local::Stage104WOOther' );

        package Local::Stage104WOEmpty;
    }

    is (
        Tk86::WidgetOptions::register ( 'Local::Stage104WOBase', '-b', '-a' ),
        'Local::Stage104WOBase',
        'WidgetOptions register returns class'
    );
    Tk86::WidgetOptions::register ( 'Local::Stage104WOBase',  '-a' );
    Tk86::WidgetOptions::register ( 'Local::Stage104WOChild', '-c' );
    Tk86::WidgetOptions::register ( 'Local::Stage104WOOther', '-d' );
    Tk86::WidgetOptions::register ( 'Local::Stage104WOMulti', '-e' );
    Tk86::WidgetOptions::register ( 'Local::Stage104WOMulti', '-c' );

    is_deeply (
        [ Tk86::WidgetOptions::names ('Local::Stage104WOBase') ],
        [ '-a', '-b' ],
        'WidgetOptions names sorted and deduplicated'
    );
    is_deeply (
        [ Tk86::WidgetOptions::names ('Local::Stage104WOChild') ],
        [ '-c', '-a', '-b' ],
        'WidgetOptions names include inherited options'
    );
    is_deeply (
        [ Tk86::WidgetOptions::names ('Local::Stage104WOMulti') ],
        [ '-c', '-e', '-d', '-a', '-b' ],
        'WidgetOptions names traverse multiple inheritance and shared bases'
    );
    is_deeply ( [ Tk86::WidgetOptions::names ('Local::Stage104WOEmpty') ],
        [], 'WidgetOptions names empty for unregistered class' );
    is ( Tk86::WidgetOptions::registered ( 'Local::Stage104WOMulti', '-e' ),
        1, 'WidgetOptions registered finds own option' );
    is ( Tk86::WidgetOptions::registered ( 'Local::Stage104WOMulti', '-d' ),
        1, 'WidgetOptions registered finds inherited option' );
    is ( Tk86::WidgetOptions::registered ( 'Local::Stage104WOMulti', '-z' ),
        0, 'WidgetOptions registered returns zero for unknown option' );
    is ( Tk86::WidgetOptions::registered ( 'Local::Stage104WOChild', '-d' ),
        0, 'WidgetOptions registered excludes sibling option' );

    my $bad_ok = eval { Tk86::WidgetOptions::register ( 'Local::Stage104WOBase', 'bad' ); 1 };
    ok ( !$bad_ok, 'WidgetOptions register rejects option without dash' );
    like (
        $@,
        qr/widget option must start with -: 'bad'/,
        'WidgetOptions register validation error'
    );
}

$mw->destroy;
done_testing ();
