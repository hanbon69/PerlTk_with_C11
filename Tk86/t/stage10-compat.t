use v5.44;
use Test::More;
use File::Temp  qw(tempfile);
use Time::HiRes qw(time);
use Tk86::MainWindow;
use Tk86::Font;
use Tk86::Image;
use Tk86::Photo;

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

my $mw = Tk86::MainWindow->new;

{
    my $basename = $0;
    $basename =~ s{.*[/\\]}{};
    $basename =~ s/\.[^.]*\z//;
    is   ( $mw->appname, $basename, 'MainWindow appname derives from the script name' );
    is   ( $mw->name,    $basename, 'MainWindow name matches appname' );
    like ( $basename, qr/\A\w+/, 'script appname has a word prefix' );
}

{
    my $frame = $mw->Frame->pack;
    $mw->update;
    my $pathname = $mw->pathname ( $frame->id );
    is ( ref($pathname), '',               'pathname returns a plain pathname string' );
    is ( $pathname,      $frame->PathName, 'pathname matches the widget PathName' );
}

{
    my $button = $mw->Button->pack;
    my $label  = $mw->Label->pack;
    $mw->update;
    my @button_dump = $button->bindDump;
    ok (
        ( grep { /Binding information for/ } @button_dump ),
        'bindDump includes a binding information header'
    );
    ok ( ( grep { /Binding tag 'Button' has these bindings:/ } @button_dump ),
        'bindDump reports a tag with bindings' );
    my @label_dump = $label->bindDump;
    ok ( ( grep { /Binding tag 'Label' has no bindings\./ } @label_dump ),
        'bindDump reports a tag without bindings' );
}

{
    my $font       = $mw->Font  ( -family => 'Courier', -size => 10 );
    my $label      = $mw->Label ( -font => $font, -text => 'font' )->pack;
    my $font_value = $label->cget ('-font');
    isa_ok ( $font_value, 'Tk86::Font', 'widget cget -font returns a Font object' );
    is (
        scalar $font_value->Name,
        scalar $font->Name,
        'widget cget -font stringifies to the font name'
    );
    is ( $font_value->cget ('-family'), 'Courier',
        'widget cget -font object exposes font methods' );
    my $font_row = $label->configure ('-font');
    isa_ok ( $font_row->[4], 'Tk86::Font', 'configure -font row contains a Font object' );
    my @all_rows = $label->configure;
    my ($all_font) = grep { ref($_) eq 'ARRAY' && $_->[0] eq '-font' } @all_rows;
    isa_ok ( $all_font->[4], 'Tk86::Font', 'full configure list contains a Font object' );
    my $xfont = $mw->Label ( -font => '{Helvetica} 8 {bold}' );
    isa_ok ( $xfont->cget ('-font'), 'Tk86::Font',
        'X font description cget returns a Font object' );
    ok ( defined( scalar $xfont->cget ('-font')->actual ('-family') ),
        'X font description wrapper supports actual' );

    my $photo       = $mw->Photo ( -name => 'stage10Photo', -width => 2, -height => 2 );
    my $image_label = $mw->Label ( -image => $photo )->pack;
    my $image_value = $image_label->cget ('-image');
    isa_ok ( $image_value, 'Tk86::Image', 'widget cget -image returns an Image object' );
    isa_ok ( $image_value, 'Tk86::Photo', 'Photo cget value uses the Photo subclass' );
    is     ( "$image_value", $photo->Name, 'Image stringifies to its name' );
    my $image_row = $image_label->configure ('-image');
    isa_ok ( $image_row->[4], 'Tk86::Image', 'configure -image row contains an Image object' );
    is     ( "$image_row->[4]", $photo->Name, 'configure -image row stringifies to name' );
    $image_label->destroy;
    $label->destroy;
    $xfont->destroy;
}

{
    my ( $fh, $cursor_file ) = tempfile ( SUFFIX => '.xbm', UNLINK => 1 );
    print {$fh} <<'XBM';
#define cursor_width 2
#define cursor_height 2
#define cursor_x_hot 0
#define cursor_y_hot 0
static unsigned char cursor_bits[] = {
  0x01, 0x02
};
XBM
    close $fh;
    my $cursor_frame = $mw->Frame->pack;
    $cursor_frame->configure ( -cursor => [ '@' . $cursor_file, 'black' ] );
    $mw->update;
    my $cursor = $cursor_frame->cget ('-cursor');
    is_deeply (
        $cursor,
        [ '@' . $cursor_file, 'black' ],
        'cget -cursor returns an array spec for a file cursor'
    );
    my $ok = eval { $cursor_frame->configure ( -cursor => $cursor ); 1 };
    ok ( $ok, 'cget -cursor array spec can be configured back' );
    $cursor_frame->configure ( -cursor => 'watch' );
    is ( $cursor_frame->cget ('-cursor'), 'watch', 'named cursor cget remains a string' );
    $cursor_frame->destroy;
}

{
    my $tracing = eval { $mw->wmTracing };
    is ( $@, '', 'wmTracing is available' );
    $mw->wmTracing (1);
    is ( $mw->wmTracing, 1, 'wmTracing enables tracing' );
    $mw->wmTracing (0);
    ok ( !$mw->wmTracing, 'wmTracing disables tracing' );
}

{
    my $labelframe     = $mw->Labelframe;
    my %create_options = map { $_ => 1 } $labelframe->CreateOptions;
    ok ( $create_options{-colormap},  'Labelframe CreateOptions includes -colormap' );
    ok ( $create_options{-visual},    'Labelframe CreateOptions includes -visual' );
    ok ( $create_options{-container}, 'Labelframe CreateOptions includes -container' );
    $labelframe->destroy;

    my $optionmenu = $mw->Optionmenu ( -options => [ [ 'One', 1 ], [ 'Two', 2 ] ], );
    my @rows       = $optionmenu->configure;
    my %rows       = map { ref($_) eq 'ARRAY' ? ( $_->[0] => $_ ) : () } @rows;
    is ( ref( $rows{-textvariable}[4] ),
        'SCALAR', 'Optionmenu configure row returns a scalar variable ref' );
    my $err = '';
    for my $row (@rows) {
        next unless ref($row) eq 'ARRAY' && @{$row} >= 5;
        eval { $optionmenu->configure ( $row->[0], $row->[4] ); 1 }
            or $err .= "$row->[0]: $@\n";
    }
    is ( $err, '', 'Optionmenu can reconfigure every configure row value' );
    $optionmenu->destroy;
}

{
    my $check    = $mw->Checkbutton->pack;
    my $variable = $check->cget ('-variable');
    is ( ref($variable), 'SCALAR', 'default Checkbutton variable is a scalar ref' );
    ok ( !defined $check->{Value}, 'Checkbutton Value starts undefined' );
    $check->select;
    is ( $check->{Value}, 1, 'Checkbutton select updates Value' );
    is ( $$variable,      1, 'Checkbutton select updates its variable' );
    $check->deselect;
    is ( $check->{Value}, 0, 'Checkbutton deselect updates Value' );
    is ( $$variable,      0, 'Checkbutton deselect updates its variable' );
    $check->toggle;
    is ( $check->{Value}, 1, 'Checkbutton toggle updates Value' );
    $check->invoke;
    is ( $check->{Value}, 0, 'Checkbutton invoke updates Value' );
    $check->destroy;

    my $radio = $mw->Radiobutton;
    is ( ref( $radio->cget ('-variable') ),
        'SCALAR', 'default Radiobutton variable is a scalar ref' );
    $radio->destroy;
}

{
    my $items = [qw(a b)];
    my $list  = $mw->Listbox ( -listvariable => $items )->pack;
    is ( $list->size, 2, 'Listbox initializes from an array listvariable' );
    my $ok = eval { @{$items} = qw(c d e); 1 };
    ok        ( $ok, 'tied array listvariable accepts whole-array assignment' );
    is        ( $list->size, 3, 'Listbox follows whole-array assignment' );
    is_deeply ( [ $list->get ( 0, 'end' ) ],
        [qw(c d e)], 'Listbox contains assigned listvariable items' );
    push @{$items}, 'f';
    is ( $list->size, 4, 'Listbox follows listvariable push' );
    $list->destroy;
}

{
    require Tk86::Trace;
    my $value = 0;
    my ( $reads, $writes, $undos ) = ( 0, 0, 0 );
    my $entry = $mw->Entry ( -textvariable => \$value )->pack;
    $entry->traceVariable (
        \$value,
        'rwu',
        sub {
            my ( $index, $new, $op ) = @_;
            $reads++  if $op eq 'r';
            $writes++ if $op eq 'w';
            $undos++  if $op eq 'u';
            return $new;
        }
    );
    $value++ for 1 .. 5;
    $entry->traceVdelete ( \$value );
    is ( $value,  5, 'trace delete keeps the final value' );
    is ( $reads,  5, 'trace read count matches reads before delete' );
    is ( $writes, 6, 'trace delete performs the final write' );
    is ( $undos,  1, 'trace delete performs the destroy trace' );
    $entry->destroy;
}

{
    my $hits  = 0;
    my $extra = 'unset';
    $mw->after ( 0, sub { $hits++; $extra = $_[0] }, 'argument' );
    for ( 1 .. 100 ) {
        $mw->doOneEvent (Tk86::DONT_WAIT);
        last if $hits;
        select undef, undef, undef, 0.002;
    }
    is ( $hits,  1,          'after invokes a callback with extra arguments' );
    is ( $extra, 'argument', 'after passes extra callback arguments' );

    package Local::Stage10Target;
    sub new { my ( $class, $log ) = @_; return bless { log => $log }, $class }
    sub record { my ( $self, $value ) = @_; push @{ $self->{log} }, $value; return }

    package main;
    my $log    = [];
    my $target = Local::Stage10Target->new ($log);
    $mw->after ( 0, [ $target, 'record', 'object' ] );
    $mw->after ( 0, [ 'record', $target, 'method-first' ] );
    for ( 1 .. 100 ) {
        $mw->doOneEvent (Tk86::DONT_WAIT);
        last if @{$log} >= 2;
        select undef, undef, undef, 0.002;
    }
    is_deeply (
        $log,
        [ 'object', 'method-first' ],
        'after supports object/method and method/object array callbacks'
    );

    my $cancelled = 0;
    my $id        = $mw->after ( 0, sub { $cancelled++ } );
    $mw->after ( 'cancel', $id );
    for ( 1 .. 20 ) {
        $mw->doOneEvent (Tk86::DONT_WAIT);
        select undef, undef, undef, 0.001;
    }
    is ( $cancelled, 0, 'after cancel list form cancels the timer' );

    my $start = time;
    $mw->after (20);
    my $elapsed = time - $start;
    cmp_ok ( $elapsed, '>=', 0.005, 'bare after delay waits before returning' );

    my $idle_hits = 0;
    $mw->afterIdle ( sub { $idle_hits++; return }, 'idle' );
    $mw->updateIdletasks;
    is ( $idle_hits, 1, 'afterIdle runs an idle callback' );
}

$mw->destroy;
done_testing ();
