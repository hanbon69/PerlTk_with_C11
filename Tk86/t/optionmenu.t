use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

my $value = 0;
my $hits  = 0;
my $menu  = $mw->Optionmenu (
    -variable => \$value,
    -command  => sub { $hits++ },
    -options  => [ [ 'One', 1 ], [ 'Two', 2 ] ],
);
isa_ok ( $menu, 'Tk86::Optionmenu' );
is     ( $value, 1, 'initial option is selected' );

my $state = $menu->configure ('-state');
is ( ref($state), 'ARRAY',  'single-option configure returns a row' );
is ( $state->[0], '-state', 'single-option configure names the option' );

my $options = $menu->configure ('-options');
is ( $options->[0], '-options', 'custom option query returns a row' );
is_deeply (
    $menu->cget ('-options'),
    [ [ 'One', 1 ], [ 'Two', 2 ] ],
    'custom option query returns the option list'
);

my $rows = $menu->configure;
is ( ref($rows), 'ARRAY', 'configure without arguments returns rows' );
my %rows = map { $_->[0] => $_ } @{$rows};
ok ( exists $rows{-command},      'configure exposes -command' );
ok ( exists $rows{-options},      'configure exposes -options' );
ok ( exists $rows{-textvariable}, 'configure exposes -textvariable' );
ok ( exists $rows{-variable},     'configure exposes -variable' );

$menu->configure ( -relief => 'sunken' );
is ( $menu->cget ('-relief'), 'sunken', 'configure delegates native options' );
$menu->configure ( -width => 12 );
is ( $menu->cget ('-width'), 12, 'configure updates width' );

$menu->configure ( -options => [ [ 'Three', 3 ] ] );
is_deeply ( $menu->cget ('-options'), [ [ 'Three', 3 ] ], 'options are replaced' );
is        ( $value, 3, 'replacement selects the first option' );

my $new_value = 0;
$menu->configure ( -variable => \$new_value );
$menu->setOption ( 'Three', 3 );
is ( $new_value, 3, 'configure replaces the option variable' );

my $new_text = '';
$menu->configure ( -textvariable => \$new_text, -variable => \$new_value );
$menu->setOption ( 'Four', 4 );
is ( $new_text,  'Four', 'configure replaces the text variable' );
is ( $new_value, 4,      'configure keeps the value variable' );

my $command_hits = 0;
$menu->configure ( -command => sub { $command_hits++ } );
$menu->setOption ( 'Four', 4 );
is ( $command_hits, 1, 'configure replaces the command callback' );

my $bad = eval { $menu->configure ('-bogus') };
ok   ( !$bad, 'unknown native option query fails' );
like ( $@, qr/unknown|bogus/i, 'unknown option reports an error' );

$mw->destroy;
done_testing ();
