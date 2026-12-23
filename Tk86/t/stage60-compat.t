use v5.44;
use utf8;
use Test::More;
use Scalar::Util qw(blessed refaddr);
use Tk86::MainWindow;
use Tk86              ();
use Tk86::Callback    ();
use Tk86::Font        ();
use Tk86::FontChooser ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::Stage60Target;

    sub new ( $class, $name = '' ) {
        return bless { name => $name, calls => [] }, $class;
    }

    sub record ( $self, @args ) {
        push @{ $self->{calls} }, [@args];
        return 'recorded';
    }
}

sub callback_count () {
    return Tk86::eval ('llength [info commands ::perlCallback*]');
}

sub option_pairs ($chooser) {
    my @items = $chooser->configure;
    my @pairs;
    for ( my $index = 0 ; $index + 1 < @items ; $index += 2 ) {
        push @pairs, [ $items[$index], $items[ $index + 1 ] ];
    }
    return @pairs;
}

my $mw       = Tk86::MainWindow->new;
my $top      = $mw->Toplevel;
my $child    = $top->Frame;
my $baseline = callback_count ();

# 1. FontChooser constructor and Tk 8.6 option contract.
{
    my $chooser = Tk86::fontChooser ();
    isa_ok ( $chooser, 'Tk86::FontChooser' );
    my @config = $chooser->configure;
    is ( scalar(@config), 10, 'FontChooser configure returns five option/value pairs' );
    my @names = map { $config[$_] } grep { $_ % 2 == 0 } 0 .. $#config;
    is_deeply (
        \@names,
        [qw(-parent -title -font -command -visible)],
        'FontChooser configure exposes Tk 8.6 option order'
    );
    my $config_ref = $chooser->configure;
    is ( ref($config_ref), 'ARRAY', 'FontChooser configure scalar context returns arrayref' );
    is_deeply ( $config_ref, \@config, 'FontChooser configure scalar matches list context' );
    is ( $chooser->cget ('-parent'),  '.',             'FontChooser default parent is root' );
    is ( $chooser->cget ('-font'),    'TkDefaultFont', 'FontChooser default font' );
    is ( $chooser->cget ('-command'), '',              'FontChooser default command is empty' );
    is ( $chooser->cget ('-visible'), 0,               'FontChooser default visibility is false' );

    for my $option (qw(-parent -title -font -command -visible)) {
        is (
            $chooser->configure ($option),
            $chooser->cget ($option),
            "FontChooser configure $option matches cget"
        );
    }

    my $result = $chooser->configure (
        -parent => $child,
        -title  => 'Stage60 Fonts',
        -font   => 'Courier 12',
    );
    is ( refaddr ($result), refaddr ($chooser),        'FontChooser configure pair returns self' );
    is ( $chooser->cget ('-parent'), $child->PathName, 'FontChooser parent accepts widget object' );
    is ( $chooser->cget ('-title'),  'Stage60 Fonts',  'FontChooser title update' );
    is ( $chooser->cget ('-font'),   'Courier 12',     'FontChooser font update' );
    my %pairs = map { @{$_} } option_pairs ($chooser);
    is ( $pairs{'-parent'},  $child->PathName, 'FontChooser list reflects parent' );
    is ( $pairs{'-title'},   'Stage60 Fonts',  'FontChooser list reflects title' );
    is ( $pairs{'-font'},    'Courier 12',     'FontChooser list reflects font' );
    is ( $pairs{'-command'}, '',               'FontChooser list reflects command' );
    is ( $pairs{'-visible'}, 0,                'FontChooser list reflects visibility' );

    my $font = $mw->Font ( family => 'Courier', size => 12 );
    $chooser->configure ( -font => $font );
    is ( $chooser->cget ('-font'),      $font->Name, 'FontChooser accepts Tk86::Font object' );
    is ( $chooser->configure ('-font'), $font->Name, 'FontChooser single query returns font name' );

    my $ok = eval { $chooser->configure ( -visible => 1 ); 1 };
    ok   ( !$ok, 'FontChooser -visible is read-only' );
    like ( $@, qr/-visible/, 'FontChooser read-only error names -visible' );

    $ok = eval { $chooser->configure ( -bogus => 1 ); 1 };
    ok   ( !$ok, 'FontChooser rejects unknown option' );
    like ( $@, qr/-bogus/, 'FontChooser unknown option error names -bogus' );

    $ok = eval { $chooser->configure ( -title => 'dangling', 1 ); 1 };
    ok   ( !$ok, 'FontChooser rejects odd option/value arguments' );
    like ( $@, qr/option\/value pairs/, 'FontChooser odd argument error' );

    $ok = eval {
        $chooser->configure (
            -title   => 'Rolled Back',
            -parent  => '.stage60_missing_window',
            -command => sub { return },
        );
        1;
    };
    ok   ( !$ok, 'FontChooser invalid parent configure fails' );
    like ( $@, qr/bad window path name/, 'FontChooser invalid parent error' );
    is ( callback_count (), $baseline, 'FontChooser failed configure releases temporary callback' );
    is ( $chooser->cget ('-title'),  'Stage60 Fonts',  'FontChooser rollback restores title' );
    is ( $chooser->cget ('-parent'), $child->PathName, 'FontChooser rollback restores parent' );
    $chooser->destroy;

    my $positional = Tk86::FontChooser->new (
        $child,
        -title => 'Positional',
        -font  => 'Courier 12',
    );
    isa_ok ( $positional, 'Tk86::FontChooser' );
    is ( $positional->cget ('-parent'),
        $child->PathName, 'FontChooser constructor positional parent' );
    is ( $positional->cget ('-title'), 'Positional', 'FontChooser constructor positional title' );
    is ( $positional->cget ('-font'),  'Courier 12', 'FontChooser constructor positional font' );
    $positional->destroy;

    my $functional = Tk86::fontChooser (
        $child,
        -title => 'Functional',
        -font  => 'Courier 12',
    );
    isa_ok ( $functional, 'Tk86::FontChooser' );
    is ( $functional->cget ('-parent'),
        $child->PathName, 'Tk86::fontChooser accepts positional parent' );
    is ( $functional->cget ('-title'), 'Functional', 'Tk86::fontChooser forwards title' );
    is ( $functional->cget ('-font'),  'Courier 12', 'Tk86::fontChooser forwards font' );
    $functional->destroy;

    my $legacy = Tk86::FontChooser->new ( -title => 'Legacy', -font => 'Courier 12' );
    isa_ok ( $legacy, 'Tk86::FontChooser' );
    is ( $legacy->cget ('-title'), 'Legacy',     'FontChooser constructor keeps option hash form' );
    is ( $legacy->cget ('-font'),  'Courier 12', 'FontChooser constructor option hash font' );
    $legacy->destroy;

    $ok = eval { Tk86::FontChooser->new ( -title => 'Odd', 'dangling' ); 1 };
    ok   ( !$ok, 'FontChooser constructor rejects odd arguments' );
    like ( $@, qr/key\/value pairs/, 'FontChooser constructor odd argument error' );

    $ok = eval {
        Tk86::FontChooser->new (
            $child,
            -parent  => '.stage60_missing_ctor',
            -command => sub { return },
        );
        1;
    };
    ok   ( !$ok, 'FontChooser constructor invalid parent fails' );
    like ( $@, qr/bad window path name/, 'FontChooser constructor invalid parent error' );
    is   ( callback_count (), $baseline, 'FontChooser constructor failure releases callback' );
}

# 2. FontChooser callback conversion, invocation, rollback, and cleanup.
{
    my $chooser = Tk86::fontChooser (
        -parent => $child,
        -title  => 'Callback Contract',
        -font   => 'Courier 12',
    );
    my $before = callback_count ();

    my @hits;
    my $result = $chooser->configure ( -command => sub { push @hits, [@_]; return 'ignored' } );
    is ( refaddr ($result), refaddr ($chooser), 'FontChooser callback configure returns self' );
    is ( callback_count (), $before + 1,        'FontChooser CODE callback registers one token' );
    my $getter = $chooser->cget ('-command');
    isa_ok ( $getter, 'Tk86::Callback', 'FontChooser cget -command returns Callback' );
    my ($command_pair) = grep { $_->[0] eq '-command' } option_pairs ($chooser);
    isa_ok ( $command_pair->[1], 'Tk86::Callback',
        'FontChooser configure list command is Callback' );
    my $config_ref = scalar $chooser->configure;
    is ( ref($config_ref), 'ARRAY', 'FontChooser scalar configure with callback returns arrayref' );
    my @scalar_names = map { $config_ref->[$_] } grep { $_ % 2 == 0 } 0 .. $#$config_ref;
    is_deeply (
        \@scalar_names,
        [qw(-parent -title -font -command -visible)],
        'FontChooser scalar configure preserves option names'
    );

    my @manual;
    $chooser->configure ( -command => sub { push @manual, [@_] } );
    is (
        callback_count (),
        $before + 1,
        'FontChooser callback replacement releases previous token'
    );
    my $manual_callback = $chooser->cget ('-command');
    isa_ok ( $manual_callback, 'Tk86::Callback', 'FontChooser replaced callback getter' );
    $manual_callback->Call ('suffix');
    is_deeply ( \@manual, [ ['suffix'] ], 'FontChooser Callback preserves call semantics' );

    @hits = ();
    $chooser->configure ( -command => sub { push @hits, [@_]; return 'ignored' } );
    $chooser->show;
    $mw->update;
    is ( $chooser->cget ('-visible'), 1, 'FontChooser show marks visible' );
    my $dialog = $chooser->cget ('-parent') . '.__tk__fontchooser';
    ok ( Tk86::eval ("winfo exists $dialog"), 'FontChooser dialog exists under configured parent' );
    is ( Tk86::invoke ( 'wm', 'title', $dialog ), 'Callback Contract', 'FontChooser dialog title' );
    my $selected_font = Tk86::eval ('set ::tk::fontchooser::S(result)');
    my $apply_ok      = eval { Tk86::invoke ('::tk::fontchooser::Apply'); 1 };
    ok ( $apply_ok, 'FontChooser Apply invokes callback without error' );
    is ( scalar(@hits),           1,  'FontChooser CODE callback invoked on Apply' );
    is ( scalar( @{ $hits[0] } ), 1,  'FontChooser CODE callback excludes Tcl command name' );
    is ( $hits[0][0], $selected_font, 'FontChooser CODE callback receives selected font spec' );

    my @array_hits;
    $chooser->configure ( -command => [ sub { push @array_hits, [@_]; return }, 'extra' ] );
    is ( callback_count (), $before + 1, 'FontChooser array callback replacement owns one token' );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is_deeply (
        \@array_hits,
        [ [ 'extra', $selected_font ] ],
        'FontChooser CODE array callback appends extra before font'
    );

    my $object_target = Local::Stage60Target->new ('object');
    $chooser->configure ( -command => [ $object_target, 'record', 'one' ] );
    is ( callback_count (), $before + 1, 'FontChooser object callback replacement owns one token' );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is_deeply (
        $object_target->{calls},
        [ [ 'one', $selected_font ] ],
        'FontChooser object-first callback passes extra and font'
    );

    my $method_target = Local::Stage60Target->new ('method');
    $chooser->configure ( -command => [ 'record', $method_target, 'two' ] );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is_deeply (
        $method_target->{calls},
        [ [ 'two', $selected_font ] ],
        'FontChooser method-first callback passes extra and font'
    );

    my @wrapped_hits;
    my $wrapped = Tk86::Callback->new ( sub { push @wrapped_hits, [@_] }, 'prefix' );
    $chooser->configure ( -command => $wrapped );
    is           ( callback_count (), $before + 1, 'FontChooser Callback object owns one token' );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is_deeply (
        \@wrapped_hits,
        [ [ 'prefix', $selected_font ] ],
        'FontChooser Callback object prepends stored arguments'
    );
    isa_ok ( $chooser->cget ('-command'), 'Tk86::Callback', 'FontChooser Callback object getter' );

    $chooser->configure ( -command => 'set ::stage60_raw' );
    is ( callback_count (),           $before, 'FontChooser raw script releases Perl token' );
    is ( $chooser->cget ('-command'), 'set ::stage60_raw', 'FontChooser raw script round-trips' );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is ( Tk86::eval ('set ::stage60_raw'),
        $selected_font, 'FontChooser raw script receives font spec' );

    $chooser->configure ( -command => '' );
    is           ( $chooser->cget ('-command'), '', 'FontChooser empty command clears callback' );
    Tk86::invoke ( 'set', '::stage60_raw', 'unchanged' );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is (
        Tk86::eval ('set ::stage60_raw'),
        'unchanged',
        'FontChooser cleared callback does not run'
    );

    my @old_hits;
    my $new_called = 0;
    $chooser->configure ( -command => sub { push @old_hits, @_ } );
    is ( callback_count (), $before + 1, 'FontChooser rollback baseline callback registered' );
    isa_ok ( $chooser->cget ('-command'), 'Tk86::Callback',
        'FontChooser rollback baseline getter' );
    my $ok = eval {
        $chooser->configure (
            -title   => 'Bad Rollback',
            -parent  => '.stage60_missing_parent',
            -command => sub { $new_called++ },
        );
        1;
    };
    ok   ( !$ok, 'FontChooser invalid parent configure fails with callback' );
    like ( $@, qr/bad window path name/, 'FontChooser invalid parent callback error' );
    is (
        callback_count (),
        $before + 1,
        'FontChooser failed configure releases new callback token'
    );
    is ( $chooser->cget ('-title'),  'Callback Contract', 'FontChooser callback rollback title' );
    is ( $chooser->cget ('-parent'), $child->PathName,    'FontChooser callback rollback parent' );
    isa_ok ( $chooser->cget ('-command'),
        'Tk86::Callback', 'FontChooser callback rollback keeps old' );
    Tk86::invoke ('::tk::fontchooser::Apply');
    is ( scalar(@old_hits), 1, 'FontChooser old callback still active after rollback' );
    is ( $new_called,       0, 'FontChooser rejected callback not installed' );

    Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-command', '' );
    is ( $chooser->cget ('-command'), '', 'FontChooser query observes external command clear' );
    is ( callback_count (),
        $before, 'FontChooser external command clear prunes stale callback on query' );

    $chooser->configure ( -command => sub { return } );
    is ( callback_count (), $before + 1, 'FontChooser callback registered before stale destroy' );
    Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-command', '' );
    $chooser->destroy;
    is ( callback_count (), $before, 'FontChooser destroy releases stale callback token' );
}

# 3. FontChooser visibility, parent lifetime, destroy, and post-destroy guards.
{
    my $before  = callback_count ();
    my $chooser = Tk86::fontChooser (
        -parent => $child,
        -title  => 'Lifecycle',
        -font   => 'Courier 12',
    );
    my $dialog = $child->PathName . '.__tk__fontchooser';

    my $ok = eval { $chooser->hide; 1 };
    ok ( $ok, 'FontChooser hide before show is a no-op' );
    is ( $chooser->cget ('-visible'), 0, 'FontChooser stays hidden before show' );

    $chooser->show;
    $mw->update;
    is ( $chooser->cget ('-visible'), 1, 'FontChooser show marks visible' );
    ok ( Tk86::eval ("winfo exists $dialog"), 'FontChooser child-parent dialog exists' );
    is ( Tk86::eval ("winfo ismapped $dialog"), 1, 'FontChooser child-parent dialog is mapped' );
    ok (
        !Tk86::eval ('winfo exists .__tk__fontchooser'),
        'FontChooser does not use root path for child parent'
    );

    $chooser->hide;
    $mw->update;
    is ( $chooser->cget ('-visible'), 0, 'FontChooser hide clears visible for child parent' );
    ok ( Tk86::eval ("winfo exists $dialog"), 'FontChooser hidden dialog retains window path' );
    is ( Tk86::eval ("winfo ismapped $dialog"), 0, 'FontChooser hidden dialog is unmapped' );

    $chooser->show;
    $mw->update;
    is ( $chooser->cget ('-visible'), 1, 'FontChooser reshows child-parent dialog' );
    my @hits;
    $chooser->configure ( -command => sub { push @hits, @_ } );
    is ( callback_count (), $before + 1, 'FontChooser callback registered before destroy' );
    $chooser->destroy;
    $mw->update;
    is ( Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-visible' ),
        0, 'FontChooser destroy hides visible dialog' );
    is ( Tk86::eval ("winfo ismapped $dialog"), 0, 'FontChooser destroy unmaps dialog' );
    is ( callback_count (), $before,               'FontChooser destroy releases callback token' );
    is (
        Tk86::invoke ( 'tk', 'fontchooser', 'configure', '-command' ),
        '',
        'FontChooser destroy clears native callback command'
    );
    my $fresh = Tk86::fontChooser ();
    is ( $fresh->cget ('-command'), '', 'FontChooser after destroy sees empty command' );
    $fresh->destroy;

    for my $case ( [ 'configure', '-title' ], [ 'cget', '-title' ], [ 'show', () ],
        [ 'hide', () ], )
    {
        my ( $method, @args ) = @{$case};
        my $alive = eval { $chooser->$method (@args); 1 };
        ok   ( !$alive, "FontChooser destroyed object rejects $method" );
        like ( $@, qr/destroyed font chooser/, "FontChooser destroyed $method error" );
    }
    my $again = eval { $chooser->destroy; 1 };
    ok ( $again, 'FontChooser destroy is idempotent' );

    my $other_parent = $mw->Frame;
    my $reparented   = Tk86::fontChooser (
        -parent => $child,
        -title  => 'Reparented',
        -font   => 'Courier 12',
    );
    $reparented->show;
    $mw->update;
    ok ( Tk86::eval ("winfo exists $dialog"), 'FontChooser reparent fixture dialog exists' );
    $reparented->configure ( -parent => $other_parent );
    is ( $reparented->cget ('-parent'),
        $other_parent->PathName, 'FontChooser parent reconfigures while visible' );
    ok ( Tk86::eval ("winfo exists $dialog"), 'FontChooser existing dialog keeps original path' );
    $ok = eval { $reparented->hide; 1 };
    ok ( $ok, 'FontChooser hide succeeds after parent reconfiguration' );
    $mw->update;
    is ( $reparented->cget ('-visible'), 0,
        'FontChooser hide clears visibility after reparenting' );
    is ( Tk86::eval ("winfo ismapped $dialog"),
        0, 'FontChooser hide unmaps original dialog after reparenting' );
    $reparented->destroy;
    Tk86::invoke ( 'destroy', $dialog ) if Tk86::eval ("winfo exists $dialog");
    $mw->update;
    $other_parent->destroy;

    my $parent_top   = $mw->Toplevel;
    my $parent_child = $parent_top->Frame;
    my $pdialog      = $parent_child->PathName . '.__tk__fontchooser';
    my $pchooser     = Tk86::fontChooser (
        -parent => $parent_child,
        -title  => 'Parent Destroy',
        -font   => 'Courier 12',
    );
    $pchooser->show;
    $mw->update;
    is ( $pchooser->cget ('-visible'), 1, 'FontChooser parent-destroy fixture visible' );
    ok ( Tk86::eval ("winfo exists $pdialog"), 'FontChooser parent-destroy fixture dialog exists' );
    $parent_child->destroy;
    $mw->update;
    is ( $pchooser->cget ('-visible'), 0, 'FontChooser parent destruction hides dialog' );
    ok ( !Tk86::eval ("winfo exists $pdialog"), 'FontChooser parent destruction removes dialog' );
    $ok = eval { $pchooser->hide; 1 };
    ok ( $ok, 'FontChooser hide after parent destruction is a no-op' );
    is ( $pchooser->cget ('-visible'), 0, 'FontChooser remains hidden after parent destruction' );
    $pchooser->destroy;
    $parent_top->destroy;
}

is ( callback_count (), $baseline, 'FontChooser tests release all callback tokens' );
$mw->destroy;
done_testing ();
