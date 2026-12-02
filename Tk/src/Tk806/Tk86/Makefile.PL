use v5.44;
use Config;
use Cwd qw(getcwd);
use ExtUtils::MakeMaker;
use File::Spec;
use File::Temp       qw(tempdir);
use Text::ParseWords qw(shellwords);

die "Perl 5.44 or newer is required\n" if $] < 5.044;

my $prefix = $ENV{TK86_PREFIX}
    or die "TK86_PREFIX must point to a Tcl/Tk 8.6 development prefix\n";
die "Tcl/Tk 8.6 prefix not found: $prefix\n"
    unless -f "$prefix/include/tcl.h" && -f "$prefix/include/tk.h";

sub _quiet_system (@command) {
    my $ok;
    {
        open( my $saved_stdout, '>&', \*STDOUT )            or die "cannot save STDOUT: $!\n";
        open( my $saved_stderr, '>&', \*STDERR )            or die "cannot save STDERR: $!\n";
        open( STDOUT,           '>',  File::Spec->devnull ) or die "cannot redirect STDOUT: $!\n";
        open( STDERR,           '>&', \*STDOUT )            or die "cannot redirect STDERR: $!\n";
        $ok = system(@command) == 0;
        open( STDOUT, '>&', $saved_stdout ) or die "cannot restore STDOUT: $!\n";
        open( STDERR, '>&', $saved_stderr ) or die "cannot restore STDERR: $!\n";
    }
    return $ok;
}

sub _pkg_config ($option) {
    my $pipe;
    my $opened = eval { open( $pipe, '-|', 'pkg-config', $option, 'libjpeg' ); 1 };
    return [] unless $opened;
    local $/;
    my $text = <$pipe> // '';
    close($pipe);
    return [] if $? != 0;
    return [ shellwords ($text) ];
}

sub _jpeg_probe ( $cflags, $libs ) {
    my $directory  = tempdir ( CLEANUP => 1 );
    my $source     = File::Spec->catfile ( $directory, 'jpeg_probe.c' );
    my $executable = File::Spec->catfile ( $directory, 'jpeg_probe' . $Config{exe_ext} );
    open( my $fh, '>', $source ) or die "cannot create JPEG probe: $!\n";
    print {$fh} <<'C';
#include <stddef.h>
#include <stdio.h>
#include <jpeglib.h>

#if BITS_IN_JSAMPLE != 8
#error "Tk86 requires an 8-bit libjpeg build"
#endif

typedef char Tk86JpegSampleCheck[
    sizeof(JSAMPLE) == sizeof(unsigned char) ? 1 : -1
];

int
main(void)
{
    struct jpeg_compress_struct compress = {0};
    struct jpeg_decompress_struct decompress = {0};
    struct jpeg_error_mgr error;

    compress.err = jpeg_std_error(&error);
    decompress.err = &error;
    jpeg_create_compress(&compress);
    compress.image_width = 1;
    compress.image_height = 1;
    compress.input_components = 3;
    compress.in_color_space = JCS_RGB;
    jpeg_set_defaults(&compress);
    jpeg_set_quality(&compress, 75, FALSE);
    jpeg_set_colorspace(&compress, JCS_RGB);
    jpeg_simple_progression(&compress);
    jpeg_destroy_compress(&compress);
    jpeg_create_decompress(&decompress);
    jpeg_destroy_decompress(&decompress);
    return 0;
}
C
    close($fh) or die "cannot close JPEG probe: $!\n";
    my @compiler      = shellwords ( $Config{cc} );
    my @flags         = ( shellwords ( $Config{ccflags} ), '-std=gnu11', @{$cflags} );
    my @ldflags       = shellwords ( $Config{ldflags} );
    my @runtime_paths = map { /^-L(.+)\z/ ? ("-Wl,-rpath,$1") : () } @{$libs};
    return 0
        unless _quiet_system ( @compiler, @flags, $source, '-o', $executable,
        @ldflags, @runtime_paths, @{$libs} );
    return _quiet_system ($executable);
}

sub _prefix_candidate ( $jpeg_prefix, $label, $library = 'lib' ) {
    return {
        label  => "$label ($library)",
        cflags => ["-I$jpeg_prefix/include"],
        libs   => [ "-L$jpeg_prefix/$library", "-Wl,-rpath,$jpeg_prefix/$library", '-ljpeg' ],
    };
}

my $force_bundled = $ENV{TK86_BUNDLED_JPEG} // 0;
my $force_system  = $ENV{TK86_SYSTEM_JPEG}  // 0;
die "TK86_BUNDLED_JPEG and TK86_SYSTEM_JPEG cannot both be enabled\n"
    if $force_bundled && $force_system;

my @candidates;
my $pkg_cflags = _pkg_config ('--cflags');
my $pkg_libs   = _pkg_config ('--libs');
push @candidates, { label => 'pkg-config', cflags => $pkg_cflags, libs => $pkg_libs }
    if @{$pkg_cflags} || @{$pkg_libs};
push @candidates, _prefix_candidate ( $ENV{TK86_JPEG_PREFIX}, 'TK86_JPEG_PREFIX', 'lib64' )
    if $ENV{TK86_JPEG_PREFIX} && -d "$ENV{TK86_JPEG_PREFIX}/lib64";
push @candidates, _prefix_candidate ( $ENV{TK86_JPEG_PREFIX}, 'TK86_JPEG_PREFIX', 'lib' )
    if $ENV{TK86_JPEG_PREFIX};
push @candidates, _prefix_candidate ( $prefix, 'Tcl/Tk prefix', 'lib64' )
    if -d "$prefix/lib64";
push @candidates, _prefix_candidate ( $prefix, 'Tcl/Tk prefix', 'lib' );
push @candidates, { label => 'system linker path', cflags => [], libs => ['-ljpeg'] };

my $selected;
if ( !$force_bundled ) {
    for my $candidate (@candidates) {
        print "Checking system libjpeg via $candidate->{label} ...\n";
        if ( _jpeg_probe ( $candidate->{cflags}, $candidate->{libs} ) ) {
            $selected = $candidate;
            last;
        }
    }
}
die "system libjpeg is required by TK86_SYSTEM_JPEG but was not found\n"
    if $force_system && !$selected;

my $use_bundled = !$selected;
my $jpeg_dir    = File::Spec->catdir ( '..', 'JPEG', 'jpeg' );
if ($use_bundled) {
    die "bundled libjpeg source not found: $jpeg_dir\n"
        unless -f File::Spec->catfile ( $jpeg_dir, 'configure' );
    my $start = getcwd ();
    my $flags = join( ' ', shellwords ( $Config{ccflags} ), '-std=gnu11 -O2 -fPIC -Wall' );
    my $ok    = eval {
        chdir($jpeg_dir) or die "cannot enter $jpeg_dir: $!\n";
        local $ENV{CC}      = $Config{cc};
        local $ENV{CFLAGS}  = $flags;
        local $ENV{LDFLAGS} = $Config{ldflags};
        system('./configure') == 0;
    };
    my $error = $@;
    chdir($start) or die "cannot return to $start: $!\n";
    die "cannot configure bundled libjpeg: $error\n" unless $ok;
    print "Using bundled JPEG 6b with C11/PIC\n";
}
else {
    print "Using system libjpeg via $selected->{label}\n";
}

my @include =
    $use_bundled
    ? ( "-I$jpeg_dir", "-I$prefix/include", "-I$Config{archlibexp}/CORE" )
    : ( @{ $selected->{cflags} }, "-I$prefix/include", "-I$Config{archlibexp}/CORE" );
my $system_jpeg_libs = $use_bundled ? '' : join( ' ', @{ $selected->{libs} } );
my $libs =
      "-L$prefix/lib -Wl,-rpath,$prefix/lib "
    . "-ltk8.6 -ltcl8.6 -lX11 -lXft -lfontconfig"
    . ( $system_jpeg_libs ? " $system_jpeg_libs" : '' ) . ' -lm';

my %widget_pm = map { $_ => '$(INST_LIB)/Tk/Tk86/' . $_ } qw(
    AddScrollbars.pm Adjuster.pm After.pm Animation.pm Balloon.pm Binary.pm Bitmap.pm
    BrowseEntry.pm Button.pm Callback.pm Canvas.pm Checkbutton.pm Clipboard.pm ColorDialog.pm
    ColorEditor.pm ColorSelect.pm Dialog.pm DialogBox.pm DirTree.pm DirTreeDialog.pm Dirlist.pm
    DummyEncode.pm Entry.pm ErrorDialog.pm Ev.pm FBox.pm FDialog.pm FileSelect.pm
    FloatEntry.pm Font.pm FontChooser.pm Frame.pm HList.pm IconList.pm Image.pm ItemStyle.pm
    Label.pm LabEntry.pm LabFrame.pm
    Labelframe.pm LabRadiobutton.pm Listbox.pm
    MainWindow.pm Menu.pm Menubar.pm Menubutton.pm Message.pm MsgBox.pm NBFrame.pm NoteBook.pm
    Optionmenu.pm Pane.pm Panedwindow.pm
    Photo.pm Pixmap.pm Pretty.pm ProgressBar.pm Radiobutton.pm ROText.pm Region.pm Reindex.pm
    ReindexedROText.pm ReindexedText.pm Scale.pm Scrolled.pm Scrollbar.pm Spinbox.pm
    Stats.pm Table.pm Text.pm TextEdit.pm TextList.pm TextUndo.pm Tiler.pm TixGrid.pm TixPixmap.pm
    Tk.pm TList.pm Toplevel.pm Trace.pm Tree.pm Variable.pm Widget.pm WidgetOptions.pm Wm.pm
    X11Font.pm Xrm.pm widgets.pm
);

my @ttk_modules = qw(
    Button Combobox Checkbutton Entry Frame Label Labelframe Menubutton
    Notebook Panedwindow Progressbar Radiobutton Scale Scrollbar Separator
    Sizegrip Spinbox Style Treeview Widget
);
my %ttk_pm = map { ( "Ttk/$_.pm" => '$(INST_LIB)/Tk/Tk86/Ttk/' . $_ . '.pm' ) } @ttk_modules;

my %make_args = (
    NAME    => 'Tk::Tk86',
    VERSION => '0.01',
    XS      => { 'Tk86.xs' => 'Tk86.c' },
    PM      => {
        '../TkBackendGuard.pm' => '$(INST_LIB)/TkBackendGuard.pm',
        'Configure.pm'         => '$(INST_LIB)/Tk/Tk86/Configure.pm',
        'Derived.pm'           => '$(INST_LIB)/Tk/Tk86/Derived.pm',
        'Event/IO.pm'          => '$(INST_LIB)/Tk/Tk86/Event/IO.pm',
        'IO.pm'                => '$(INST_LIB)/Tk/Tk86/IO.pm',
        'Menu/Item.pm'         => '$(INST_LIB)/Tk/Tk86/Menu/Item.pm',
        'Submethods.pm'        => '$(INST_LIB)/Tk/Tk86/Submethods.pm',
        'Tk86.pm'              => '$(INST_LIB)/Tk/Tk86.pm',
        'Ttk.pm'               => '$(INST_LIB)/Tk/Tk86/Ttk.pm',
        %widget_pm,
        %ttk_pm,
    },
    INC       => join( ' ', @include ),
    LIBS      => [$libs],
    CCFLAGS   => '-std=gnu11 -Wall -O2',
    LDDLFLAGS => '-shared',
    PREREQ_PM => { 'TkBackendGuard' => 0 },
);
$make_args{MYEXTLIB} = '../JPEG/jpeg/libjpeg$(LIB_EXT)' if $use_bundled;
$make_args{clean}    = { FILES => '../JPEG/jpeg/libjpeg.a ../JPEG/jpeg/*.o' };

WriteMakefile (%make_args);

package MY;

sub postamble {
    return '' unless $use_bundled;
    return <<'MAKE';
TK86_JPEG_CFLAGS = $(CCFLAGS) $(OPTIMIZE) $(CCCDLFLAGS)

$(MYEXTLIB): ../JPEG/jpeg/Makefile FORCE
	cd ../JPEG/jpeg && $(MAKE) libjpeg.a CC="$(CC)" CFLAGS="$(TK86_JPEG_CFLAGS)"

FORCE:

clean ::
	cd ../JPEG/jpeg && $(MAKE) clean
MAKE
}
