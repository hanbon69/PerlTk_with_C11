use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Ttk;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 ttk options' );

my @widgets = qw(
    Button Checkbutton Combobox Entry Frame Label Labelframe Menubutton
    Notebook Panedwindow Progressbar Radiobutton Scale Scrollbar Separator
    Sizegrip Spinbox Treeview
);

for my $name (@widgets) {
    my $method = "Ttk$name";
    my $widget = eval { $mw->$method () };
    ok ( $widget, "$name creates" ) or next;
    my $rows = eval { $widget->configure };
    is ( ref($rows), 'ARRAY', "$name configure returns an option list" )
        or next;
    ok ( scalar @{$rows}, "$name exposes options" );
    for my $row ( @{$rows} ) {
        next unless ref($row) eq 'ARRAY' && defined( $row->[0] );
        my $option = $row->[0];
        next if $option eq '-class';
        next if $name eq 'Panedwindow' && $option eq '-orient';
        my $query = eval { $widget->configure ($option) };
        is ( ref($query) eq 'ARRAY' ? $query->[0] : undef,
            $option, "$name configure query $option" );
        my $value = eval { $widget->cget ($option) };
        is ( $@, '', "$name cget $option" );
        my $ok = eval { $widget->configure ( $option => $value ); 1 };
        ok ( $ok, "$name configure roundtrip $option" );
    }
    ok ( $widget->Exists, "$name exists before destroy" );
    $widget->destroy;
    ok ( !$widget->Exists, "$name is destroyed" );
    my $recreated = eval { $mw->$method () };
    ok ( $recreated, "$name can be recreated" );
    $recreated->destroy if $recreated;
}

$mw->destroy;
done_testing ();
