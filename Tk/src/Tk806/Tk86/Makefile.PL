use v5.44;
use Config;
use ExtUtils::MakeMaker;

die "Perl 5.44 or newer is required\n" if $] < 5.044;

my $prefix = $ENV{TK86_PREFIX}
    or die "TK86_PREFIX must point to a Tcl/Tk 8.6 development prefix\n";
die "Tcl/Tk 8.6 prefix not found: $prefix\n"
    unless -f "$prefix/include/tcl.h" && -f "$prefix/include/tk.h";

my $libs =
    "-L$prefix/lib -Wl,-rpath,$prefix/lib " . "-ltk8.6 -ltcl8.6 -ljpeg -lX11 -lXft -lfontconfig -lm";

my %widget_pm = map { $_ => '$(INST_LIB)/Tk/Tk86/' . $_ } qw(
    Binary.pm Bitmap.pm Button.pm Canvas.pm Checkbutton.pm ColorDialog.pm
    ColorSelect.pm Dialog.pm DialogBox.pm Entry.pm ErrorDialog.pm FileSelect.pm
    Font.pm FontChooser.pm Frame.pm Image.pm Label.pm Labelframe.pm Listbox.pm
    MainWindow.pm Menu.pm Menubutton.pm Message.pm Optionmenu.pm Panedwindow.pm
    Photo.pm Radiobutton.pm ROText.pm Scale.pm Scrolled.pm Scrollbar.pm Spinbox.pm
    Text.pm TextUndo.pm Toplevel.pm Variable.pm Widget.pm
);

my @ttk_modules = qw(
    Button Combobox Checkbutton Entry Frame Label Labelframe Menubutton
    Notebook Panedwindow Progressbar Radiobutton Scale Scrollbar Separator
    Sizegrip Spinbox Style Treeview Widget
);
my %ttk_pm = map { ( "Ttk/$_.pm" => '$(INST_LIB)/Tk/Tk86/Ttk/' . $_ . '.pm' ) } @ttk_modules;

WriteMakefile (
    NAME    => 'Tk::Tk86',
    VERSION => '0.01',
    XS      => { 'Tk86.xs' => 'Tk86.c' },
    PM      => {
        '../TkBackendGuard.pm' => '$(INST_LIB)/TkBackendGuard.pm',
        'Event/IO.pm'          => '$(INST_LIB)/Tk/Tk86/Event/IO.pm',
        'IO.pm'                => '$(INST_LIB)/Tk/Tk86/IO.pm',
        'Menu/Item.pm'         => '$(INST_LIB)/Tk/Tk86/Menu/Item.pm',
        'Tk86.pm'              => '$(INST_LIB)/Tk/Tk86.pm',
        'Ttk.pm'               => '$(INST_LIB)/Tk/Tk86/Ttk.pm',
        %widget_pm,
        %ttk_pm,
    },
    INC       => "-I$prefix/include -I$Config{archlibexp}/CORE",
    LIBS      => [$libs],
    CCFLAGS   => '-std=gnu11 -Wall -O2',
    LDDLFLAGS => '-shared',
    PREREQ_PM => { 'TkBackendGuard' => 0 },
);
