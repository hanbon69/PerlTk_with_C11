use v5.44;
use utf8;
use Test::More;
use Tk86::MainWindow;
use Tk86            ();
use Tk86::Clipboard ();
use Tk86::Pretty    qw(Pretty PrintArgs);
use Tk86::Stats     ();

plan skip_all => 'DISPLAY is required for Tk 8.6' if !$ENV{DISPLAY};

sub capture_stdout ($code) {
    my $output = '';
    open( my $fh, '>', \$output ) or die "capture stdout: $!";
    {
        local *STDOUT = $fh;
        $code-> ();
    }
    close($fh);
    return $output;
}

sub stage66_print_args {
    return PrintArgs (@_);
}

{

    package Local::Stage66ArrayObj;
    sub new { return bless [ 1, 2 ], shift }
}

{

    package Local::Stage66HashObj;
    sub new { return bless { a => 'b c' }, shift }
}

# 1. Pretty scalar quoting, containers, references, blessed objects, and PrintArgs.
{
    is ( Pretty (undef),         'undef',         'Pretty formats undef' );
    is ( Pretty ('hello'),       "'hello'",       'Pretty quotes lowercase scalar' );
    is ( Pretty ('hello world'), "'hello world'", 'Pretty quotes scalar with space' );
    is ( Pretty ('123'),         '123',           'Pretty leaves integer unquoted' );
    is ( Pretty ('-12.5'),       '-12.5',         'Pretty leaves decimal unquoted' );
    is ( Pretty ('foo'),         "'foo'",         'Pretty quotes lowercase identifier' );
    is ( Pretty ('Foo'),         'Foo',           'Pretty leaves capitalized identifier unquoted' );
    is ( Pretty ('fooBar'),      'fooBar',        'Pretty leaves mixed-case identifier unquoted' );
    is ( Pretty ('FOO_BAR'),     'FOO_BAR',       'Pretty leaves uppercase identifier unquoted' );
    is ( Pretty ('a_b'),         'a_b',           'Pretty leaves underscore identifier unquoted' );
    is ( Pretty ('abc123'),      "'abc123'",      'Pretty quotes identifier ending digits' );
    is ( Pretty (''),            "''", 'Pretty formats empty string as quoted empty scalar' );
    is ( Pretty ( [ 1, 'a b' ] ), "[1,'a b']", 'Pretty quotes array elements' );
    is ( Pretty ( { a => 1 } ),   '{a=>1}',    'Pretty formats hash' );
    is (
        Pretty ( { a => 1, b => 'x y' } ),
        "{a=>1,b=>'x y'}",
        'Pretty formats sorted hash entries'
    );
    is (
        Pretty ( [ 'x', { b => 'y z' } ] ),
        "['x',{b=>'y z'}]",
        'Pretty formats nested array and hash'
    );

    my $scalar     = 'scalar';
    my $scalar_ref = \$scalar;
    is ( Pretty ($scalar_ref), "'scalar'", 'Pretty dereferences scalar reference with quoting' );

    is (
        Pretty ( Local::Stage66ArrayObj->new ),
        'bless([1,2],Local::Stage66ArrayObj)',
        'Pretty formats blessed array reference'
    );
    is (
        Pretty ( Local::Stage66HashObj->new ),
        "bless({a=>'b c'},Local::Stage66HashObj)",
        'Pretty formats blessed hash reference'
    );
    is (
        Pretty ( 'a b', 2, 'Foo' ),
        "'a b',2,Foo",
        'Pretty multiple arguments delegates to pretty_list'
    );

    my $output = capture_stdout (
        sub {
            stage66_print_args ( 'a b', 2 );
            return;
        }
    );
    is (
        $output,
        "main::stage66_print_args('a b',2)\n",
        'Pretty PrintArgs prints caller name and pretty arguments'
    );
}

# 2. Stats output format matches Tk 8.4 CPU time report.
{
    my $output = capture_stdout (
        sub {
            Tk86::Stats::stats ('stage66 stats');
            return;
        }
    );
    like (
        $output,
        qr/^ dt=\s*\d+\.\d{2} du=\s*\d+\.\d{2}  ds=\s*\d+\.\d{2}  t=\s*\d+\.\d{2} u=\s*\d+\.\d{2}   s=\s*\d+\.\d{2} stage66 stats\n\z/,
        'Stats stats prints Tk 8.4 dt/du/ds/t/u/s line'
    );

    $output = capture_stdout (
        sub {
            Tk86::Stats::stats ('one');
            Tk86::Stats::stats ('two');
            return;
        }
    );
    my @lines = split /\n/, $output;
    is   ( scalar(@lines), 2, 'Stats stats prints one line per call' );
    like ( $lines[0], qr/ one\z/,                 'Stats first line label' );
    like ( $lines[1], qr/ two\z/,                 'Stats second line label' );
    like ( $lines[0], qr/^ dt=\s*\d+\.\d{2} du=/, 'Stats first line keeps process fields' );

    $output = capture_stdout (
        sub {
            Tk86::Stats->import ('stage66 import');
            return;
        }
    );
    like (
        $output,
        qr/^ dt=\s*\d+\.\d{2} du=\s*\d+\.\d{2}  ds=\s*\d+\.\d{2}  t=\s*\d+\.\d{2} u=\s*\d+\.\d{2}   s=\s*\d+\.\d{2} stage66 import\n\z/,
        'Stats import invokes stats with label'
    );

    $output = capture_stdout (
        sub {
            Tk86::Stats::stats ();
            return;
        }
    );
    like ( $output, qr/^ dt=.*   s=\s*\d+\.\d{2} \n\z/, 'Stats stats accepts missing label' );
}

# 3. Clipboard safe paste, selection operations, and Tk 8.4 return values.
{
    my $mw    = Tk86::MainWindow->new;
    my $entry = $mw->Entry;
    $entry->pack;
    $entry->clipboardClear;

    my $ok = eval { $entry->clipboardPaste; 1 };
    ok ( $ok, 'Clipboard empty clipboard paste is a no-op' );
    is ( $@,          '', 'Clipboard empty paste leaves no error' );
    is ( $entry->get, '', 'Clipboard empty paste does not insert text' );

    $entry->insert ( 0, 'keep' );
    $entry->clipboardClear;
    $ok = eval { $entry->clipboardPaste; 1 };
    ok ( $ok, 'Clipboard empty paste with existing text is a no-op' );
    is ( $entry->get, 'keep', 'Clipboard empty paste preserves existing text' );

    my $text = $mw->Text;
    $text->insert ( '1.0', 'stay' );
    $text->clipboardClear;
    $ok = eval { $text->clipboardPaste; 1 };
    ok ( $ok, 'Clipboard Text empty paste is a no-op' );
    is ( $text->Get ( '1.0', 'end-1c' ), 'stay', 'Clipboard Text empty paste preserves content' );

    my $set_result = $entry->clipboardSet ( '--', 'newclip' );
    is ( $set_result,          undef,     'Clipboard clipboardSet returns undef' );
    is ( $entry->clipboardGet, 'newclip', 'Clipboard clipboardSet stores text' );

    $entry->delete         ( 0, 'end' );
    $entry->insert         ( 0, 'abc' );
    $entry->selectionRange ( 0, 'end' );
    my $copied = $entry->clipboardCopy;
    is ( $copied,              'abc', 'Clipboard clipboardCopy returns selected text' );
    is ( $entry->clipboardGet, 'abc', 'Clipboard clipboardCopy stores selected text' );
    my $cut = $entry->clipboardCut;
    is ( $cut,                 'abc', 'Clipboard clipboardCut returns selected text' );
    is ( $entry->get,          '',    'Clipboard clipboardCut deletes selection' );
    is ( $entry->clipboardGet, 'abc', 'Clipboard clipboardCut keeps clipboard text' );

    $entry->delete ( 0, 'end' );
    $entry->clipboardPaste;
    is ( $entry->get, 'abc', 'Clipboard paste inserts clipboard text' );

    $entry->delete ( 0, 'end' );
    $entry->insert ( 0, 'xy' );
    $entry->selectionClear;
    $entry->clipboardSet ( '--', 'sticky' );
    my $no_copy = $entry->clipboardCopy;
    is ( $no_copy,             undef, 'Clipboard clipboardCopy without selection returns undef' );
    is ( $entry->clipboardGet, 'sticky', 'Clipboard copy without selection keeps clipboard' );
    my $no_cut = $entry->clipboardCut;
    is ( $no_cut,              undef,    'Clipboard clipboardCut without selection returns undef' );
    is ( $entry->get,          'xy',     'Clipboard cut without selection keeps text' );
    is ( $entry->clipboardGet, 'sticky', 'Clipboard cut without selection keeps clipboard' );

    my $ops_entry = Tk86::Clipboard::clipboardOperations ( $entry, 'Copy' );
    is ( $ops_entry, $entry, 'Clipboard widget operations form returns widget' );
    is (
        Tk86::Clipboard->clipboardOperations ( $mw, 'Paste' ),
        'Tk86::Clipboard',
        'Clipboard class operations form returns class'
    );
    ok ( length( Tk86::invoke ( 'bind', 'Tk86::Clipboard', '<<Paste>>' ) ),
        'Clipboard class operations binds class tag' );

    $entry->destroy;
    $text->destroy;
    $mw->destroy;
}

done_testing ();
