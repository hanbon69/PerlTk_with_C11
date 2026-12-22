use v5.44;
use utf8;
use Test::More;
use Cwd        qw(getcwd);
use File::Spec ();
use File::Temp qw(tempdir);
use Tk86::MainWindow;
use Tk86                ();
use Tk86::Button        ();
use Tk86::DirTree       ();
use Tk86::DirTreeDialog ();
use Tk86::Scrolled      ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw  = Tk86::MainWindow->new;
my $dir = tempdir ( CLEANUP => 1 );
mkdir File::Spec->catdir ( $dir, 'alpha' );
mkdir File::Spec->catdir ( $dir, 'beta' );

my @dtd_meta = (
    [ '-background',          'background',          'Background',  '#d9d9d9',  '#d9d9d9' ],
    [ '-bd',                  'borderWidth',         'BorderWidth', 0,          0 ],
    [ '-bg',                  'background',          'Background',  '#d9d9d9',  '#d9d9d9' ],
    [ '-borderwidth',         'borderWidth',         'BorderWidth', 0,          0 ],
    [ '-class',               'class',               'Class',       'Toplevel', '__CLASS__' ],
    [ '-colormap',            'colormap',            'Colormap',    '',         undef ],
    [ '-container',           'container',           'Container',   0,          0 ],
    [ '-cursor',              'cursor',              'Cursor',      '',         undef ],
    [ '-fg',                  'foreground',          'Foreground',  'Black',    'Black' ],
    [ '-foreground',          'foreground',          'Foreground',  'Black',    'Black' ],
    [ '-height',              'height',              'Height',      0,          0 ],
    [ '-highlightbackground', 'highlightBackground', 'HighlightBackground', '#d9d9d9', '#d9d9d9' ],
    [ '-highlightcolor',      'highlightColor',      'HighlightColor',      'Black',   'Black' ],
    [ '-highlightthickness',  'highlightThickness',  'HighlightThickness',  0,         0 ],
    [ '-menu',                'menu',                'Menu',                '',        undef ],
    [ '-padx',                'padX',                'Pad',                 0,         0 ],
    [ '-pady',                'padY',                'Pad',                 0,         0 ],
    [ '-relief',              'relief',              'Relief',              'flat',    'flat' ],
    [ '-screen',              'screen',              'Screen',              '',        undef ],
    [ '-takefocus',           'takeFocus',           'TakeFocus',           0,         0 ],
    [ '-use',                 'use',                 'Use',                 '',        undef ],
    [ '-visual',              'visual',              'Visual',              '',        undef ],
    [ '-width',               'width',               'Width',               0,         0 ],
);

sub resolve_expected {
    my ($value) = @_;
    return defined($value) && $value eq '__CLASS__' ? 'DirTreeDialog' : $value;
}

sub check_row_values {
    my ( $row, $spec, $label ) = @_;
    my ( $option, $db, $class, $default, $current ) = @{$spec};
    is ( $row->[0], $option,                     "$label $option row option" );
    is ( $row->[1], $db,                         "$label $option database name" );
    is ( $row->[2], $class,                      "$label $option class name" );
    is ( $row->[3], resolve_expected ($default), "$label $option row default" );
    is ( $row->[4], resolve_expected ($current), "$label $option row current" );
}

sub row_map {
    my ($widget) = @_;
    my $rows = $widget->configure;
    $rows = [] unless ref($rows) eq 'ARRAY';
    return { map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows} };
}

sub check_configure_shape {
    my ( $widget, $label ) = @_;
    my $rows = $widget->configure;
    my @bad  = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @{$rows};
    is ( scalar(@bad), 0, "$label configure rows all have five fields" );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } grep { ref($_) eq 'ARRAY' } @{$rows};
    is ( scalar(@dups), 0, "$label configure option names are unique" );
    return row_map ($widget);
}

sub descendants {
    my ($widget) = @_;
    my @out;
    for my $child ( $widget->children ) {
        push @out, $child;
        push @out, descendants ($child);
    }
    return @out;
}

# 1. DirTreeDialog Tk 8.4 defaults, option metadata, class, title, and transient.
{
    my $dialog = $mw->DirTreeDialog ( -initialdir => $dir );
    isa_ok ( $dialog, 'Tk86::DirTreeDialog' );
    is     ( $dialog->class,           'DirTreeDialog',     'DirTreeDialog class' );
    is     ( $dialog->winfo ('class'), 'DirTreeDialog',     'DirTreeDialog winfo class' );
    is     ( $dialog->cget ('-class'), 'DirTreeDialog',     'DirTreeDialog class option' );
    is     ( $dialog->title,           'Choose directory:', 'DirTreeDialog default title' );
    is     ( $dialog->cget ('-title'), 'Choose directory:', 'DirTreeDialog title option' );
    is     ( $dialog->{curr_dir},      $dir,                'DirTreeDialog initial directory' );
    my $transient = Tk86::invoke ( 'wm', 'transient', $dialog->PathName );
    is ( $transient, $mw->PathName, 'DirTreeDialog is transient for parent toplevel' );

    for my $spec (@dtd_meta) {
        my ( $option, $db, $class, $default, $current ) = @{$spec};
        is ( $dialog->cget ($option), resolve_expected ($current), "DirTreeDialog cget $option" );
        my $row = $dialog->configure ($option);
        if ( $option eq '-bd' || $option eq '-bg' ) {
            my $canonical = $option eq '-bd' ? '-borderwidth' : '-background';
            my $long      = $dialog->configure ($canonical);
            is ( $row->[0], $canonical, "DirTreeDialog query $option row canonical option" );
            for my $index ( 1 .. 4 ) {
                is ( $row->[$index], $long->[$index],
                    "DirTreeDialog query $option field $index matches canonical row" );
            }
        }
        else {
            check_row_values ( $row, $spec, 'DirTreeDialog query' );
        }
    }
    my $map = check_configure_shape ( $dialog, 'DirTreeDialog' );
    for my $spec (@dtd_meta) {
        my $option = $spec->[0];
        ok ( exists $map->{$option}, "DirTreeDialog configure exposes $option" );
        check_row_values ( $map->{$option}, $spec, 'DirTreeDialog list' );
    }
    for my $alias ( [ '-bd', '-borderwidth' ], [ '-bg', '-background' ], [ '-fg', '-foreground' ], )
    {
        my ( $short, $long ) = @{$alias};
        is ( $dialog->cget ($short), $dialog->cget ($long), "DirTreeDialog cget $short alias" );
        ok ( exists $map->{$short}, "DirTreeDialog configure exposes $short" );
        is ( $map->{$short}->[0], $short, "DirTreeDialog list $short option" );
        for my $index ( 1 .. 4 ) {
            is (
                $map->{$short}->[$index],
                $map->{$long}->[$index],
                "DirTreeDialog list $short field $index matches canonical"
            );
        }
        if ( $short ne '-fg' ) {
            my $short_row = $dialog->configure ($short);
            my $long_row  = $dialog->configure ($long);
            for my $index ( 0 .. 4 ) {
                is ( $short_row->[$index], $long_row->[$index],
                    "DirTreeDialog configure $short field $index resolves canonical" );
            }
        }
    }
    my $fg_row = $dialog->configure ('-fg');
    is ( $fg_row->[0], '-fg',        'DirTreeDialog configure -fg query names alias' );
    is ( $fg_row->[1], 'foreground', 'DirTreeDialog fg row database' );
    is ( $fg_row->[2], 'Foreground', 'DirTreeDialog fg row class' );
    is ( $fg_row->[3], 'Black',      'DirTreeDialog fg row default' );
    is ( $fg_row->[4], 'Black',      'DirTreeDialog fg row current' );

    for my $option (qw(-title -overanchor -popanchor -popover)) {
        ok ( exists $map->{$option}, "DirTreeDialog configure exposes extension $option" );
        is ( scalar( @{ $map->{$option} } ),
            5, "DirTreeDialog extension $option row has five fields" );
    }
    is ( $map->{'-title'}->[3], 'Choose directory:', 'DirTreeDialog title row default' );
    is ( $map->{'-title'}->[4], 'Choose directory:', 'DirTreeDialog title row current' );
    for my $option (qw(-overanchor -popanchor -popover)) {
        is ( $map->{$option}->[3], undef, "DirTreeDialog $option row default" );
        is ( $map->{$option}->[4], undef, "DirTreeDialog $option row current" );
    }
    $dialog->destroy;
}

# 2. DirTreeDialog constructor extensions and tree forwarding.
{
    my $default = $mw->DirTreeDialog;
    is ( $default->{curr_dir}, getcwd (), 'DirTreeDialog default initialdir is getcwd' );
    $default->destroy;

    my $titled = $mw->DirTreeDialog ( -initialdir => $dir, -title => 'Pick a directory' );
    is ( $titled->title,           'Pick a directory', 'DirTreeDialog custom title' );
    is ( $titled->cget ('-title'), 'Pick a directory', 'DirTreeDialog custom title option' );
    $titled->destroy;

    my $empty_title = $mw->DirTreeDialog ( -initialdir => $dir, -title => '' );
    is ( $empty_title->title, 'Choose directory:', 'DirTreeDialog empty title falls back' );
    $empty_title->destroy;

    my $custom = $mw->DirTreeDialog (
        -initialdir   => $dir,
        -showhidden   => 1,
        -sort         => 'size',
        -showsymlinks => 1,
        -dircmd       => sub { return ( 'alpha', 'beta' ) },
        -popover      => 'cursor',
    );
    my $tree = $custom->tree;
    isa_ok ( $tree, 'Tk86::DirTree' );
    is     ( $custom->directory,            $dir,   'DirTreeDialog directory accessor initial' );
    is     ( $tree->cget ('-showhidden'),   1,      'DirTreeDialog tree showhidden forwarded' );
    is     ( $tree->cget ('-sort'),         'size', 'DirTreeDialog tree sort forwarded' );
    is     ( $tree->cget ('-showsymlinks'), 1,      'DirTreeDialog tree showsymlinks forwarded' );
    ok     ( ref( $tree->cget ('-dircmd') ) eq 'CODE', 'DirTreeDialog tree dircmd forwarded' );
    is ( $tree->cget ('-width'),           35,       'DirTreeDialog tree width default' );
    is ( $tree->cget ('-height'),          20,       'DirTreeDialog tree height default' );
    is ( $tree->cget ('-selectmode'),      'browse', 'DirTreeDialog tree selectmode default' );
    is ( $tree->cget ('-exportselection'), 1,        'DirTreeDialog tree exportselection default' );
    is ( ref( $tree->configure ('-browsecmd')->[4] ),
        'CODE', 'DirTreeDialog tree browsecmd callback' );
    is ( ref( $tree->configure ('-command')->[4] ), 'CODE', 'DirTreeDialog tree command callback' );

    my $scrolled = $tree->Parent;
    isa_ok ( $scrolled, 'Tk86::Scrolled' );
    is     ( $scrolled->cget ('-scrollbars'), 'osoe', 'DirTreeDialog tree scrolled scrollbars' );
    my $browsecmd = $tree->cget ('-browsecmd');
    $browsecmd-> ( $tree, File::Spec->catdir ( $dir, 'alpha' ) );
    is (
        $custom->{curr_dir},
        File::Spec->catdir ( $dir, 'alpha' ),
        'DirTreeDialog browsecmd updates curr_dir'
    );

    my $command = $tree->cget ('-command');
    $command-> ( $tree, File::Spec->catdir ( $dir, 'beta' ) );
    is ( $custom->{ok},    1, 'DirTreeDialog tree command sets ok' );
    is ( $custom->{_done}, 1, 'DirTreeDialog tree command sets done' );

    my $other = File::Spec->catdir ( $dir, 'beta' );
    is ( $custom->directory ($other), $other, 'DirTreeDialog directory setter returns value' );
    is ( $custom->{curr_dir},         $other, 'DirTreeDialog directory setter updates curr_dir' );
    $custom->destroy;
}

# 3. DirTreeDialog bottom buttons and bindings match Tk 8.4 composition.
{
    my $dialog  = $mw->DirTreeDialog ( -initialdir => $dir );
    my @buttons = grep { $_->isa ('Tk86::Button') } descendants ($dialog);
    is_deeply (
        [ map { $_->cget ('-text') } @buttons ],
        [ 'Ok', 'Cancel' ],
        'DirTreeDialog buttons are Ok then Cancel'
    );
    for my $button (@buttons) {
        my %info = $button->packInfo;
        is ( $info{-side}, 'left', 'DirTreeDialog button packs on the left' );
    }
    $buttons[0]->invoke;
    is ( $dialog->{ok},    1, 'DirTreeDialog Ok button sets ok' );
    is ( $dialog->{_done}, 1, 'DirTreeDialog Ok button sets done' );
    $buttons[1]->invoke;
    is ( $dialog->{ok},    -1, 'DirTreeDialog Cancel button sets cancel' );
    is ( $dialog->{_done},  1, 'DirTreeDialog Cancel button sets done' );
    ok ( length( Tk86::invoke ( 'bind', $dialog->PathName, '<Return>' ) ),
        'DirTreeDialog binds Return' );
    ok ( length( Tk86::invoke ( 'bind', $dialog->PathName, '<Escape>' ) ),
        'DirTreeDialog binds Escape' );

    my $bottom     = ( $dialog->children )[0];
    my %frame_info = $bottom->packInfo;
    is ( $frame_info{-side}, 'bottom', 'DirTreeDialog button frame packs at bottom' );
    is ( $frame_info{-fill}, 'x',      'DirTreeDialog button frame fills horizontally' );
    my $tree      = $dialog->tree;
    my %tree_info = $tree->Parent->packInfo;
    is ( $tree_info{-side},   'top',  'DirTreeDialog scrolled tree packs at top' );
    is ( $tree_info{-expand}, 1,      'DirTreeDialog scrolled tree expands' );
    is ( $tree_info{-fill},   'both', 'DirTreeDialog scrolled tree fills both' );
    $dialog->destroy;
}

# 4. DirTreeDialog Show success, cancel, mustexist, and destruction lifecycle.
{
    my $dialog = $mw->DirTreeDialog ( -initialdir => $dir );
    $mw->after ( 10, sub { $dialog->{ok} = 1; return } );
    my $selected = $dialog->Show;
    is ( $selected, $dir, 'DirTreeDialog Show returns current directory' );
    ok ( !$dialog->Exists, 'DirTreeDialog Show destroys dialog' );
    is ( $dialog->{ok}, -1, 'DirTreeDialog OnDestroy sets cancel state' );

    my $cancel = $mw->DirTreeDialog ( -initialdir => $dir );
    $mw->after ( 10, sub { $cancel->{ok} = -1; return } );
    is ( $cancel->Show, undef, 'DirTreeDialog Show cancel returns undef' );
    ok ( !$cancel->Exists, 'DirTreeDialog Show cancel destroys dialog' );

    my $mustexist = $mw->DirTreeDialog (
        -initialdir => $dir,
        -mustexist  => 1,
    );
    $mw->after ( 10, sub { $mustexist->{curr_dir} = $dir; $mustexist->{ok} = 1; return } );
    is ( $mustexist->Show, $dir, 'DirTreeDialog mustexist accepts existing directory' );
    ok ( !$mustexist->Exists, 'DirTreeDialog mustexist Show destroys dialog' );

    my $missing = $mw->DirTreeDialog (
        -initialdir => $dir,
        -mustexist  => 1,
    );
    my $gone = File::Spec->catdir ( $dir, 'missing' );
    $mw->after ( 10, sub { $missing->{curr_dir} = $gone; $missing->{ok} = 1; return } );
    is ( $missing->Show, undef, 'DirTreeDialog mustexist rejects missing directory' );
    ok ( !$missing->Exists, 'DirTreeDialog mustexist rejected dialog destroyed' );

    my $parent = $mw->Toplevel;
    my $nested = $parent->DirTreeDialog ( -initialdir => $dir );
    is ( Tk86::invoke ( 'wm', 'transient', $nested->PathName ),
        $parent->PathName, 'DirTreeDialog transient follows parent Toplevel' );
    $nested->destroy;
    $parent->destroy;
}

$mw->destroy;
done_testing ();
