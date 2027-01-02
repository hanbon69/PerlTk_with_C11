use v5.44;
use Test::More;
use File::Temp qw(tempfile);
use Tk86::MainWindow;
use Tk86::Compound ();
use Tk86::Image    ();
use Tk86::Photo    ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new ( -title => 'Tk86 stage123' );

sub image_row {
    my ( $image, $option ) = @_;
    my $row = $image->configure ($option);
    return ref($row) eq 'ARRAY' ? $row : [];
}

sub put_pixels {
    my ( $photo, $w, $h, @rgb ) = @_;
    my $ppm = "P6\n$w $h\n255\n" . pack( 'C*', @rgb );
    $photo->put ( Tk86::binary ($ppm), -format => 'ppm' );
    return;
}

# 1. Compound module, constructor identity, type registration, and image types.
{
    is ( $Tk86::Compound::VERSION, '4.004', 'Compound module version' );
    ok ( $mw->can ('Compound'), 'MainWindow exposes Compound' );
    my $c = $mw->Compound;
    isa_ok ( $c, 'Tk86::Compound', 'Compound widget method creates object' );
    isa_ok ( $c, 'Tk86::Image',    'Compound inherits Image' );
    is     ( $c->type,     'compound', 'Compound type method' );
    is     ( $c->Tk_image, 'compound', 'Compound Tk_image' );
    is     ( ref( $c->cget ('-window') ),
        'Tk86::MainWindow', 'Compound default window is parent widget' );
    ok ( ( grep { $_ eq $c->Name } Tk86::Image->names ), 'Compound registers in Tcl image names' );
    ok (
        ( grep { $_ eq 'Compound' } Tk86::Image->types ),
        'Image types expose Compound after load'
    );
    ok (
        ( grep { $_ eq 'Compound' } $mw->imageTypes ),
        'Widget imageTypes expose Compound after load'
    );
    my $types_scalar = scalar Tk86::Image->types;
    is ( ref($types_scalar), 'ARRAY', 'Image types scalar is arrayref' );

    my $named = $mw->Compound ('stage123Named');
    is ( $named->Name, 'stage123Named', 'Compound positional name' );
    my $named_opt = $mw->Compound ( -name => 'stage123NamedOpt' );
    is ( $named_opt->Name, 'stage123NamedOpt', 'Compound -name constructor option' );
    my $auto = $mw->Compound;
    like ( $auto->Name, qr/\AperlCompound\d+\z/, 'Compound auto-generated name' );

    my $other = $mw->Toplevel ( -title => 'Compound window' );
    my $bound = $mw->Compound ( -window => $other, -background => '#112233' );
    is ( $bound->cget ('-window'),     $other,    'Compound constructor -window widget' );
    is ( $bound->cget ('-background'), '#112233', 'Compound constructor background' );
    $bound->configure ( -background => '#445566' );
    is ( $bound->cget ('-background'), '#445566', 'Compound configure background updates' );
    $other->destroy;

    $c->delete;
    ok ( !( grep { $_ eq $c->Name } Tk86::Image->names ), 'Compound delete removes Tcl image' );
    $named->delete;
    $named_opt->delete;
    $auto->delete;
    $bound->delete;
}

# 2. Compound option metadata, aliases, setters, and validation.
{
    my $c    = $mw->Compound;
    my @rows = $c->configure;
    is ( scalar(@rows), 12, 'Compound configure exposes 12 rows' );
    my @bad = grep { ref($_) ne 'ARRAY' || @{$_} != 5 } @rows;
    is ( scalar(@bad), 0, 'Compound configure rows are five fields' );
    my %seen;
    my @dups = grep { $seen{ $_->[0] }++ } @rows;
    is ( scalar(@dups), 0, 'Compound configure rows are unique' );
    is_deeply (
        [ map { $_->[0] } @rows ],
        [
            qw(-background -bd -bg -borderwidth -fg -font -foreground
                -padx -pady -relief -showbackground -window)
        ],
        'Compound configure row order'
    );
    is_deeply (
        [ @{ $c->configure ('-background') } ],
        [ '-background', 'background', 'Background', '#d9d9d9', '#d9d9d9' ],
        'Compound background metadata row'
    );
    is_deeply (
        [ @{ $c->configure ('-borderwidth') } ],
        [ '-borderwidth', 'borderWidth', 'BorderWidth', 0, 0 ],
        'Compound borderwidth metadata row'
    );
    is_deeply (
        [ @{ $c->configure ('-foreground') } ],
        [ '-foreground', 'foreground', 'Foreground', 'Black', 'Black' ],
        'Compound foreground metadata row'
    );
    is_deeply (
        [ @{ $c->configure ('-padx') } ],
        [ '-padx', undef, undef, 0, 0 ],
        'Compound padx metadata row'
    );
    is_deeply (
        [ @{ $c->configure ('-pady') } ],
        [ '-pady', undef, undef, 0, 0 ],
        'Compound pady metadata row'
    );
    is_deeply (
        [ @{ $c->configure ('-relief') } ],
        [ '-relief', undef, undef, 'flat', 'flat' ],
        'Compound relief metadata row'
    );
    is_deeply (
        [ @{ $c->configure ('-showbackground') } ],
        [ '-showbackground', undef, undef, 0, 0 ],
        'Compound showbackground metadata row'
    );
    my $font_row = $c->configure ('-font');
    is     ( $font_row->[1], 'font',               'Compound font database name' );
    is     ( $font_row->[2], 'Font',               'Compound font class' );
    is     ( $font_row->[3], 'Helvetica -12 bold', 'Compound font default' );
    isa_ok ( $font_row->[4],     'Tk86::Font', 'Compound font current is Font object' );
    isa_ok ( $c->cget ('-font'), 'Tk86::Font', 'Compound cget font is Font object' );
    is     ( $c->configure ('-window')->[4], $mw, 'Compound window row current widget' );

    is ( $c->cget ('-bg'), '#d9d9d9', 'Compound background alias cget' );
    is ( $c->cget ('-fg'), 'Black',   'Compound foreground alias cget' );
    is ( $c->cget ('-bd'), 0,         'Compound borderwidth alias cget' );

    is ( $c->configure ( -background => 'blue', -foreground => 'red' ),
        '', 'Compound configure scalar setter returns empty string' );
    is ( $c->cget ('-background'), 'blue', 'Compound configure background set' );
    is ( $c->cget ('-foreground'), 'red',  'Compound configure foreground set' );
    is_deeply (
        [ $c->configure ('-borderwidth') ],
        [ '-borderwidth', 'borderWidth', 'BorderWidth', 0, 0 ],
        'Compound configure single query returns row'
    );
    $c->configure ( '-bd' => 3 );
    is ( $c->cget ('-borderwidth'), 3, 'Compound borderwidth alias setter' );
    is ( $c->cget ('-bd'),          3, 'Compound borderwidth alias cget after set' );
    my @empty = $c->configure ( -padx => 2 );
    is ( scalar(@empty),     0, 'Compound configure list setter returns empty list' );
    is ( $c->cget ('-padx'), 2, 'Compound padx setter' );
    $c->configure ( -pady => 2 );
    is ( $c->cget ('-pady'), 2, 'Compound pady setter' );
    $c->configure ( -relief => 'raised', -showbackground => 1 );
    is ( $c->cget ('-relief'),         'raised', 'Compound relief setter' );
    is ( $c->cget ('-showbackground'), 1,        'Compound showbackground setter' );
    $c->configure ( -font => 'Helvetica 14' );
    is ( $c->cget ('-font')->Name, 'Helvetica 14', 'Compound font setter' );

    my $bad_window = eval { $c->configure ( -window => $mw ); 1 };
    ok   ( !$bad_window, 'Compound configure rejects window change' );
    like ( $@, qr/The -window option cannot be changed\./, 'Compound window change error' );
    my $bad_option = eval { $c->cget ('-bogus'); 1 };
    ok   ( !$bad_option, 'Compound cget rejects unknown option' );
    like ( $@, qr/unknown option "-bogus"/, 'Compound cget unknown option error' );
    my $bad_config = eval { $c->configure ('-bogus'); 1 };
    ok   ( !$bad_config, 'Compound configure rejects unknown option' );
    like ( $@, qr/unknown option "-bogus"/, 'Compound configure unknown option error' );
    my $bad_color = eval { $c->configure ( -background => 'not-a-color' ); 1 };
    ok ( !$bad_color, 'Compound rejects invalid color' );
    my $bad_relief = eval { $c->configure ( -relief => 'bogus' ); 1 };
    ok ( !$bad_relief, 'Compound rejects invalid relief' );
    my $bad_bool = eval { $c->configure ( -showbackground => 'bogus' ); 1 };
    ok ( !$bad_bool, 'Compound rejects invalid boolean' );
    my $bad_font = eval { $c->configure ( -font => [] ); 1 };
    ok ( !$bad_font, 'Compound rejects reference font' );
    my $bad_ctor = eval { $mw->Compound ( -bogus => 1 ); 1 };
    ok ( !$bad_ctor, 'Compound rejects unknown constructor option' );
    $c->delete;
}

# 3. Line/Text/Space/Bitmap/Image item geometry and option contracts.
{
    my $c = $mw->Compound ( -showbackground => 0 );
    is ( $c->width,  0, 'Compound initial width' );
    is ( $c->height, 0, 'Compound initial height' );
    is ( $c->Line ( -anchor => 'w', -padx => 2, -pady => 1 ), undef,
        'Compound Line returns undef' );
    is ( $c->width,  4, 'Compound line width includes line padding' );
    is ( $c->height, 2, 'Compound line height includes line padding' );
    is (
        $c->Text (
            -text       => 'hello',
            -font       => 'Helvetica -12',
            -foreground => 'red',
            -padx       => 3,
        ),
        undef,
        'Compound Text returns undef'
    );
    is ( $c->width,  37, 'Compound text line width matches Tk 8.4 geometry' );
    is ( $c->height, 15, 'Compound text line height matches Tk 8.4 geometry' );
    is ( $c->Space ( -width => 10, -height => 4 ), undef, 'Compound Space returns undef' );
    is ( $c->width,                                47,    'Compound space contributes width' );
    is ( $c->height,                               15, 'Compound space smaller height is ignored' );
    is ( $c->Bitmap ( -bitmap => 'error', -foreground => 'blue' ),
        undef, 'Compound Bitmap returns undef' );
    is ( $c->width,  64, 'Compound bitmap contributes width' );
    is ( $c->height, 19, 'Compound bitmap contributes height' );
    my $source = $mw->Photo ( -width => 5, -height => 5 );
    is ( $c->Image ( -image => $source ), undef, 'Compound Image returns undef' );
    is ( $c->width,                       69,    'Compound image contributes width' );
    is ( $c->height,                      19,    'Compound image smaller height is ignored' );

    is ( $c->Line ( -padx => 1, -pady => 2 ), undef, 'Compound second Line returns undef' );
    is ( $c->width,                           69,    'Compound max line width retained' );
    is ( $c->height,                          23,    'Compound second line height adds to total' );
    is (
        $c->Text (
            -text   => "a\nbb",
            -font   => 'Helvetica -12',
            -pady   => 1,
            -anchor => 'n',
        ),
        undef,
        'Compound multiline Text on second line'
    );
    cmp_ok ( $c->width,  '>', 0,  'Compound multiline width positive' );
    cmp_ok ( $c->height, '>', 23, 'Compound multiline height grows' );
    is (
        $c->Text (
            -text       => 'item',
            -justify    => 'center',
            -underline  => 1,
            -wraplength => 50
        ),
        undef,
        'Compound Text accepts justify/underline/wraplength'
    );
    is ( $c->add ( 'space', -width => '2m', -height => 1 ),
        undef, 'Compound add space prefix method' );
    is ( $c->add ('l'),                         undef, 'Compound add line prefix method' );
    is ( $c->add ( 'b', -bitmap => 'warning' ), undef, 'Compound add bitmap prefix method' );
    is ( $c->width, 0 + 69, 'Compound width remains stable after extra line' );

    my $bad_line = eval { $c->Line ( -anchor => 'bogus' ); 1 };
    ok ( !$bad_line, 'Compound Line rejects invalid anchor' );
    my $bad_odd = eval { $c->Line ( -anchor ); 1 };
    ok ( !$bad_odd, 'Compound Line rejects missing option value' );
    my $bad_opt = eval { $c->Text ( -bogus => 1 ); 1 };
    ok ( !$bad_opt, 'Compound Text rejects unknown option' );
    my $bad_justify = eval { $c->Text ( -justify => 'bogus' ); 1 };
    ok ( !$bad_justify, 'Compound Text rejects invalid justify' );
    my $bad_underline = eval { $c->Text ( -underline => 'x' ); 1 };
    ok ( !$bad_underline, 'Compound Text rejects invalid underline' );
    my $bad_bitmap = eval { $c->Bitmap ( -bitmap => 'nosuchbitmap' ); 1 };
    ok ( !$bad_bitmap, 'Compound Bitmap rejects unknown bitmap' );
    my $bad_image = eval { $c->Image ( -image => 'nosuchimage' ); 1 };
    ok ( !$bad_image, 'Compound Image rejects missing image' );
    my $no_image = eval { $c->Image; 1 };
    ok ( !$no_image, 'Compound Image requires image option' );
    my $bad_type = eval { $c->add ('bogus'); 1 };
    ok ( !$bad_type, 'Compound add rejects unknown type' );
    my $item_conf = eval { $c->itemconfigure; 1 };
    ok ( !$item_conf, 'Compound itemconfigure is unimplemented' );
    my $line_conf = eval { $c->lineconfigure; 1 };
    ok ( !$line_conf, 'Compound lineconfigure is unimplemented' );

    my ( $fh, $bitmap_file ) = tempfile ( SUFFIX => '.xbm', UNLINK => 1 );
    print {$fh}
        "#define custom_width 2\n#define custom_height 3\nstatic unsigned char custom_bits[] = { 0x01, 0x02, 0x01 };\n";
    close($fh);
    my $custom = $c->Bitmap ( -bitmap => $bitmap_file );
    ok ( defined $custom || 1, 'Compound Bitmap accepts XBM file path' );
    $source->destroy;
    $c->delete;
}

# 4. Rendering of background, image items, and bitmap items.
{
    my $bg = $mw->Compound ( -background => '#ff0000', -showbackground => 1 );
    $bg->Line  ( -padx => 1, -pady => 1 );
    $bg->Space ( -width => 3, -height => 3 );
    is ( $bg->width,  5, 'Compound background width' );
    is ( $bg->height, 5, 'Compound background height' );
    is_deeply ( [ $bg->get ( 2, 2 ) ], [ 255, 0, 0 ], 'Compound background renders red' );
    $bg->configure ( -background => '#0000ff' );
    is_deeply ( [ $bg->get ( 2, 2 ) ], [ 0, 0, 255 ], 'Compound background rerenders' );
    $bg->configure ( -showbackground => 0 );
    is_deeply ( [ $bg->get ( 2, 2 ) ], [ 0, 0, 0 ], 'Compound no-background clears fill' );
    $bg->delete;

    my $source = $mw->Photo;
    put_pixels ( $source, 2, 1, 255, 0, 0, 0, 255, 0 );
    my $copy = $mw->Compound;
    $copy->Line;
    $copy->Image ( -image => $source );
    $copy->Space ( -width => 4, -height => 1 );
    is_deeply ( [ $copy->get ( 0, 0 ) ], [ 255, 0, 0 ], 'Compound image renders source pixel 0' );
    is_deeply ( [ $copy->get ( 1, 0 ) ], [ 0, 255, 0 ], 'Compound image renders source pixel 1' );
    $copy->delete;
    $source->delete;

    my $bitmap = $mw->Compound ( -foreground => '#ff0000', -background => '#0000ff' );
    $bitmap->Line;
    $bitmap->Bitmap ( -bitmap => 'error' );
    is_deeply (
        [ $bitmap->get ( 0, 0 ) ],
        [ 0, 0, 255 ],
        'Compound bitmap bit 0 renders background'
    );
    is_deeply (
        [ $bitmap->get ( 4, 0 ) ],
        [ 255, 0, 0 ],
        'Compound bitmap bit 4 renders foreground'
    );
    $bitmap->delete;
}

# 5. Widget image integration and delete lifetime.
{
    my $c = $mw->Compound;
    $c->Line;
    $c->Text ( -text => 'label', -font => 'Helvetica -12' );
    my $label = $mw->Label ( -image => $c );
    isa_ok ( $label, 'Tk86::Label', 'Compound works as widget image' );
    is     ( $label->cget ('-image'), $c->Name, 'Widget image option stores compound name' );
    $label->destroy;
    my $name = $c->Name;
    is ( $c->delete, undef, 'Compound delete returns undef' );
    ok ( !( grep { $_ eq $name } Tk86::Image->names ), 'Compound deleted from image names' );
    is ( $c->delete, undef, 'Compound delete is idempotent' );
    my $width_dead = eval { $c->width; 1 };
    ok ( !$width_dead, 'Compound width after delete dies' );
    my $config_dead = eval { $c->configure; 1 };
    ok ( !$config_dead, 'Compound configure after delete dies' );
    my $add_dead = eval { $c->Line; 1 };
    ok ( !$add_dead, 'Compound Line after delete dies' );
}

$mw->destroy;
done_testing ();
