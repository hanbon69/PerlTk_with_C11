use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::WidgetOptions;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 widget options' );

my @widgets = (
    [ 'Frame'          => sub { $mw->Frame } ],
    [ 'LabEntry'       => sub { $mw->LabEntry ( -label => 'Name' ) } ],
    [ 'LabFrame'       => sub { $mw->LabFrame ( -label => 'Group' ) } ],
    [ 'LabRadiobutton' => sub { $mw->LabRadiobutton ( -radiobuttons => [ 'A', 'B' ] ) } ],
    [ 'BrowseEntry'    => sub { $mw->BrowseEntry ( -choices => [ 'A', 'B' ] ) } ],
    [ 'Scrolled'       => sub { $mw->Scrolled ( 'Text', -scrollbars => 'se' ) } ],
    [ 'MsgBox'         => sub { $mw->MsgBox } ],
    [ 'Balloon'        => sub { $mw->Balloon } ],
    [ 'Pane'           => sub { $mw->Pane } ],
    [ 'NoteBook'       => sub { $mw->NoteBook } ],
    [ 'NBFrame'        => sub { $mw->NBFrame } ],
    [ 'TixGrid'        => sub { $mw->TixGrid } ],
    [ 'ProgressBar'    => sub { $mw->ProgressBar } ],
    [ 'HList'          => sub { $mw->HList } ],
    [ 'TList'          => sub { $mw->TList } ],
    [ 'Tree'           => sub { $mw->Tree } ],
    [ 'FloatEntry'     => sub { $mw->FloatEntry } ],
    [ 'Table'          => sub { $mw->Table } ],
    [ 'Tiler'          => sub { $mw->Tiler } ],
    [ 'IconList'       => sub { $mw->IconList } ],
    [ 'Dirlist'        => sub { $mw->Dirlist ( -directory => '.' ) } ],
    [ 'DirTree'        => sub { $mw->DirTree ( -directory => '.' ) } ],
    [ 'TextList'       => sub { $mw->TextList } ],
    [ 'Animation'      => sub { $mw->Animation } ],
    [ 'Adjuster'       => sub { $mw->Frame->Adjuster } ],
    [ 'ColorSelect'    => sub { $mw->ColorSelect } ],
    [ 'FBox'           => sub { $mw->FBox ( -initialdir => '.' ) } ],
    [ 'FileSelect'     => sub { $mw->FileSelect ( -directory => '.' ) } ],
);

for my $spec (@widgets) {
    my ( $name, $factory ) = @{$spec};
    my $widget = eval { $factory-> () };
    ok ( $widget, "$name creates for option exposure" ) or next;

    my @registered = Tk86::WidgetOptions::names ( ref($widget) );
    if ( !@registered ) {
        pass ("$name has no custom options to verify");
        my $exists = eval { $widget->Exists };
        $widget->destroy if $widget->can ('destroy') && $exists;
        next;
    }
    ok ( scalar @registered, "$name registers custom options" );

    my $rows = $widget->configure;
    is ( ref($rows), 'ARRAY', "$name configure returns an option list" );
    my %seen;
    for my $row ( @{$rows} ) {
        next unless ref($row) eq 'ARRAY';
        is ( $seen{ $row->[0] }++, 0, "$name option " . $row->[0] . " appears once" );
    }
    my %options = map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{$rows};
    for my $option (@registered) {
        ok ( exists $options{$option}, "$name exposes $option in configure" );
        my $row = $widget->configure ($option);
        is ( $row->[0], $option, "$name configure query returns $option" );
        my $value = eval { $widget->cget ($option) };
        is ( $@, '', "$name cget $option" );
        my $ok = eval { $widget->configure ( $option => $value ); 1 };
        ok ( $ok, "$name configure $option with its current value" );
    }

    my $exists = eval { $widget->Exists };
    $widget->destroy if $widget->can ('destroy') && $exists;
}

my $frame  = $mw->Frame;
my %native = map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @{ $frame->configure };
for my $option (qw(-background -borderwidth -relief -width -height -cursor -takefocus)) {
    ok ( exists $native{$option}, "native Frame option $option is exposed" );
    my $value = eval { $frame->cget ($option) };
    is ( $@, '', "native Frame cget $option" );
}
for my $row ( values %native ) {
    is ( scalar @{$row}, 5, "native option row " . $row->[0] . " has five fields" );
}
$frame->destroy;

$mw->destroy;
done_testing;
