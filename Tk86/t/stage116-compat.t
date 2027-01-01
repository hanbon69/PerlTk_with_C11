use v5.44;
use Test::More;
use Tk86::MainWindow;
use Tk86::Canvas             ();
use Tk86::DummyEncode        ();
use Tk86::Canvas::Postscript ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

{

    package Local::Stage116Encoding;
    sub new { return bless {}, shift }

    sub decode {
        my ( $self, $char ) = @_;
        my $byte = ord($char);
        return chr(0x0391)     if $byte == 0x41;
        return chr(0x20AC)     if $byte == 0x42;
        return chr(0xFB4B)     if $byte == 0x43;
        return chr(0xE000)     if $byte == 0x44;
        return ''              if $byte == 0x45;
        return undef           if $byte == 0x46;
        die "decode failure\n" if $byte == 0x47;
        return $char;
    }
}

sub ps_glyphs {
    my ($encoding) = @_;
    my $output = Tk86::Canvas::CreatePostscriptEncoding ($encoding);
    like ( $output, qr/\A\/CurrentEncoding \[\n/, 'PostScript encoding header' );
    like ( $output, qr/\] def\n\z/,               'PostScript encoding footer' );
    my ($body) = $output =~ /\A\/CurrentEncoding \[\n(.*?)\] def\n\z/s;
    return () unless defined $body;
    my @glyphs = $body =~ m{/([^/\n]+)}g;
    return @glyphs;
}

# 1. PostScript glyph table metadata and lookup helper.
{
    is ( scalar( keys %Tk86::Canvas::Postscript::PSGLYPHS ),
        1051, 'Canvas PostScript glyph table exports 1051 glyph names' );
    is ( Tk86::Canvas::Postscript::glyph (0x20), 'space',  'PostScript glyph ASCII space' );
    is ( Tk86::Canvas::Postscript::glyph (0x41), 'A',      'PostScript glyph ASCII A' );
    is ( Tk86::Canvas::Postscript::glyph (0xA0), 'space',  'PostScript glyph non-breaking space' );
    is ( Tk86::Canvas::Postscript::glyph (0xE9), 'eacute', 'PostScript glyph Latin eacute' );
    is ( Tk86::Canvas::Postscript::glyph (0xDF),   'germandbls', 'PostScript glyph Latin sharp s' );
    is ( Tk86::Canvas::Postscript::glyph (0x391),  'Alpha',      'PostScript glyph Greek Alpha' );
    is ( Tk86::Canvas::Postscript::glyph (0x20AC), 'Euro',       'PostScript glyph Euro' );
    is ( Tk86::Canvas::Postscript::glyph (0xFB4B), 'afii57700',  'PostScript glyph FB4B' );
    is (
        Tk86::Canvas::Postscript::glyph (0xE000),
        'space',
        'PostScript glyph unknown falls back to space'
    );
    is (
        Tk86::Canvas::Postscript::glyph (0x0000),
        'space',
        'PostScript glyph NUL falls back to space'
    );
}

# 2. Class-level and canvas-instance PostScript encoding contracts.
{
    my @default = ps_glyphs (undef);
    is ( scalar(@default), 256,          'PostScript encoding returns 256 glyphs' );
    is ( $default[0x20],   'space',      'PostScript encoding default ASCII space' );
    is ( $default[0x21],   'exclam',     'PostScript encoding default ASCII exclam' );
    is ( $default[0x41],   'A',          'PostScript encoding default ASCII A' );
    is ( $default[0x7A],   'z',          'PostScript encoding default ASCII z' );
    is ( $default[0x7E],   'asciitilde', 'PostScript encoding default ASCII tilde' );
    is ( $default[0x7F],   'space',      'PostScript encoding default DEL falls back to space' );
    is ( $default[0xE9],   'eacute',     'PostScript encoding default high byte maps eacute' );

    my @iso = ps_glyphs ( Tk86::DummyEncode->getEncoding ('iso8859-1') );
    is ( scalar(@iso), 256,          'PostScript iso8859-1 encoding returns 256 glyphs' );
    is ( $iso[0xA0],   'space',      'PostScript iso8859-1 non-breaking space' );
    is ( $iso[0xA1],   'exclamdown', 'PostScript iso8859-1 exclamdown' );
    is ( $iso[0xDF],   'germandbls', 'PostScript iso8859-1 germandbls' );
    is ( $iso[0xE9],   'eacute',     'PostScript iso8859-1 eacute' );
    is ( $iso[0xFF],   'ydieresis',  'PostScript iso8859-1 ydieresis' );
    is ( $iso[0x41],   'A',          'PostScript iso8859-1 ASCII A' );

    my $mw              = Tk86::MainWindow->new;
    my $canvas          = $mw->Canvas;
    my @canvas_encoding = ps_glyphs ( $canvas, Tk86::DummyEncode->getEncoding ('iso8859-1') );
    is_deeply ( \@canvas_encoding, \@iso,
        'PostScript canvas-instance encoding matches class encoding' );
    $mw->destroy;
}

# 3. Custom encoding decode mapping and failure handling.
{
    my @custom = ps_glyphs ( Local::Stage116Encoding->new );
    is ( scalar(@custom), 256,         'PostScript custom encoding returns 256 glyphs' );
    is ( $custom[0x41],   'Alpha',     'PostScript decode maps Greek Alpha' );
    is ( $custom[0x42],   'Euro',      'PostScript decode maps Euro' );
    is ( $custom[0x43],   'afii57700', 'PostScript decode maps FB4B' );
    is ( $custom[0x44],   'space',     'PostScript decode unknown Unicode returns space' );
    is ( $custom[0x45],   'space',     'PostScript decode empty string returns space' );
    is ( $custom[0x46],   'space',     'PostScript decode undef returns space' );
    is ( $custom[0x47],   'space',     'PostScript decode exception returns space' );
    is ( $custom[0x48],   'H',         'PostScript decode passthrough maps ASCII' );
    is ( $custom[0xE9],   'eacute',    'PostScript decode passthrough maps Latin eacute' );
}

# 4. Output line/layout and repeated call contracts.
{
    my $first  = Tk86::Canvas::CreatePostscriptEncoding (undef);
    my $second = Tk86::Canvas::CreatePostscriptEncoding (undef);
    is ( $first, $second, 'PostScript encoding is deterministic' );
    my @lines = split /\n/, $first;
    is ( scalar(@lines), 34, 'PostScript encoding has header, 32 glyph lines, footer' );
    is ( $lines[0],      '/CurrentEncoding [', 'PostScript encoding first line' );
    is ( $lines[-1],     '] def',              'PostScript encoding final line' );
    ok ( ( $lines[1] =~ /^((?:\/[^\/]+){8})$/ ), 'PostScript encoding line has 8 glyphs' );
    is (
        length( $lines[1] ),
        length('/space/space/space/space/space/space/space/space'),
        'PostScript encoding glyph line length for all spaces'
    );
    like (
        $lines[5],
        qr{^/space/exclam/quotedbl/numbersign/dollar/percent/ampersand/quotesingle$},
        'PostScript encoding line maps ASCII punctuation block'
    );
    like ( $lines[32], qr{/ydieresis$}, 'PostScript encoding last glyph line ends ydieresis' );
}

done_testing ();
