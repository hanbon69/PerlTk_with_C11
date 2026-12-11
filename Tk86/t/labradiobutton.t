use v5.44;
use Test::More;
use Tk86::MainWindow;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw     = Tk86::MainWindow->new;
my $value  = 'A';
my $widget = $mw->LabRadiobutton (
    -radiobuttons => [ 'A', 'B', 'C' ],
    -variable     => \$value,
);
isa_ok ( $widget,                  'Tk86::LabRadiobutton' );
isa_ok ( $widget->Subwidget ('A'), 'Tk86::Radiobutton', 'first radiobutton' );
isa_ok ( $widget->Subwidget ('C'), 'Tk86::Radiobutton', 'last radiobutton' );
my @buttons = $widget->buttons;
is ( scalar(@buttons),            3,       'all radiobuttons are exposed' );
is ( $widget->cget ('-variable'), \$value, 'variable retains its Perl reference' );

$widget->Subwidget ('B')->invoke;
is ( $value, 'B', 'invoking a child updates the variable' );
$widget->configure ( -state => 'disabled' );
is ( $widget->Subwidget ('C')->cget ('-state'), 'disabled', 'configure delegates to children' );

{
    my $default  = $mw->LabRadiobutton ( -radiobuttons => [ 'x', 'y', 'z' ] );
    my $variable = $default->cget ('-variable');
    is ( ref($variable),            'SCALAR', 'default variable is an internal scalar' );
    is ( $$variable,                'z',      'default variable selects the last label' );
    is ( $default->cget ('-value'), 'z',      'value defaults to the last label' );
    $default->Subwidget ('x')->invoke;
    is ( $$variable, 'x', 'default variable tracks child selection' );

    $default->configure ( -value => 'manual' );
    is ( $default->cget ('-value'), 'manual', 'value is a passive option' );

    my $replacement = 'y';
    $default->configure ( -variable => \$replacement );
    is ( $default->cget ('-variable'), \$replacement, 'configure replaces the variable' );
    $default->Subwidget ('x')->invoke;
    is ( $replacement, 'x', 'replaced variable tracks child selection' );

    $default->configure ( -radiobuttons => ['ignored'] );
    is_deeply (
        $default->cget ('-radiobuttons'),
        [ 'x', 'y', 'z' ],
        'radiobuttons stay fixed at creation'
    );
}

$mw->update;
$mw->destroy;
done_testing ();
